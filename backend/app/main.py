"""
============================================
 Home Guardian - 后端主程序
 家庭智能监控系统 API 服务
============================================
"""
import os
import asyncio
from datetime import datetime
from pathlib import Path
from contextlib import asynccontextmanager

from fastapi import FastAPI, Request, HTTPException, WebSocket, WebSocketDisconnect
from fastapi.responses import JSONResponse, FileResponse
from fastapi.staticfiles import StaticFiles
from fastapi.middleware.cors import CORSMiddleware
from sqlalchemy import select, desc, func
from apscheduler.schedulers.asyncio import AsyncIOScheduler

from app.config import settings
from app.database import init_db, async_session, Camera, Frame, Analysis, Event
from app.ai_analyzer import analyzer


# ===== 定时任务 =====
scheduler = AsyncIOScheduler()


async def scheduled_analysis():
    """定时分析所有在线摄像头"""
    async with async_session() as session:
        result = await session.execute(
            select(Camera).where(Camera.is_online == True)
        )
        cameras = result.scalars().all()
    
    for camera in cameras:
        try:
            result = await analyzer.analyze_frames(camera.camera_id)
            if result.get("result"):
                print(f"[AI] Analyzed {camera.camera_id}: {result['result'][:100]}...")
        except Exception as e:
            print(f"[AI] Error analyzing {camera.camera_id}: {e}")


# ===== WebSocket 连接管理 =====
class ConnectionManager:
    def __init__(self):
        self.active_connections: list[WebSocket] = []
    
    async def connect(self, websocket: WebSocket):
        await websocket.accept()
        self.active_connections.append(websocket)
    
    def disconnect(self, websocket: WebSocket):
        self.active_connections.remove(websocket)
    
    async def broadcast(self, message: dict):
        for conn in self.active_connections:
            try:
                await conn.send_json(message)
            except:
                pass

ws_manager = ConnectionManager()


# ===== App 生命周期 =====
@asynccontextmanager
async def lifespan(app: FastAPI):
    # 启动
    Path(settings.data_dir).mkdir(parents=True, exist_ok=True)
    await init_db()
    
    scheduler.add_job(
        scheduled_analysis,
        'interval',
        minutes=settings.analysis_interval_minutes,
        id='scheduled_analysis'
    )
    scheduler.start()
    print(f"[APP] Home Guardian started on {settings.host}:{settings.port}")
    print(f"[APP] AI analysis every {settings.analysis_interval_minutes} min")
    
    yield
    
    scheduler.shutdown()


app = FastAPI(
    title="Home Guardian API",
    version="1.0.0",
    lifespan=lifespan
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


# ===== 摄像头接口 =====

@app.post("/api/v1/camera/upload")
async def upload_frame(request: Request):
    """接收ESP32-CAM上传的帧"""
    camera_id = request.headers.get("X-Camera-Id", "unknown")
    motion = request.headers.get("X-Motion", "false") == "true"
    
    body = await request.body()
    if not body:
        raise HTTPException(400, "Empty frame")
    
    # 保存文件
    timestamp = datetime.utcnow()
    filename = f"{camera_id}_{timestamp.strftime('%Y%m%d_%H%M%S_%f')}.jpg"
    
    camera_dir = settings.frames_dir / camera_id
    camera_dir.mkdir(exist_ok=True)
    
    # 按日期分目录
    date_dir = camera_dir / timestamp.strftime('%Y-%m-%d')
    date_dir.mkdir(exist_ok=True)
    
    file_path = date_dir / filename
    with open(file_path, "wb") as f:
        f.write(body)
    
    # 入库
    async with async_session() as session:
        frame = Frame(
            camera_id=camera_id,
            filename=filename,
            file_path=str(file_path),
            file_size=len(body),
            captured_at=timestamp,
            motion_detected=motion
        )
        session.add(frame)
        await session.commit()
    
    # 运动触发分析
    if motion and settings.analysis_on_motion:
        asyncio.create_task(
            analyzer.analyze_frames(camera_id, analysis_type="motion")
        )
    
    # 通知WebSocket客户端
    await ws_manager.broadcast({
        "type": "new_frame",
        "camera_id": camera_id,
        "motion": motion,
        "timestamp": timestamp.isoformat()
    })
    
    return {"status": "ok"}


@app.post("/api/v1/camera/heartbeat")
async def camera_heartbeat(request: Request):
    """摄像头心跳"""
    data = await request.json()
    camera_id = data.get("camera_id", "unknown")
    
    async with async_session() as session:
        result = await session.execute(
            select(Camera).where(Camera.camera_id == camera_id)
        )
        camera = result.scalar_one_or_none()
        
        if not camera:
            camera = Camera(
                camera_id=camera_id,
                ip_address=request.client.host
            )
            session.add(camera)
        
        camera.last_seen = datetime.utcnow()
        camera.is_online = True
        camera.wifi_rssi = data.get("wifi_rssi", 0)
        camera.ip_address = request.client.host
        await session.commit()
    
    return {"status": "ok"}


# ===== API 接口（给App用）=====

@app.get("/api/v1/cameras")
async def list_cameras():
    """获取所有摄像头"""
    async with async_session() as session:
        result = await session.execute(select(Camera))
        cameras = result.scalars().all()
    
    return [{
        "camera_id": c.camera_id,
        "name": c.name or c.camera_id,
        "location": c.location,
        "is_online": c.is_online,
        "last_seen": c.last_seen.isoformat() if c.last_seen else None,
        "wifi_rssi": c.wifi_rssi,
        "ip_address": c.ip_address
    } for c in cameras]


@app.get("/api/v1/cameras/{camera_id}/latest")
async def get_latest_frame(camera_id: str):
    """获取最新一帧"""
    async with async_session() as session:
        result = await session.execute(
            select(Frame)
            .where(Frame.camera_id == camera_id)
            .order_by(desc(Frame.captured_at))
            .limit(1)
        )
        frame = result.scalar_one_or_none()
    
    if not frame:
        raise HTTPException(404, "No frames")
    
    return FileResponse(frame.file_path, media_type="image/jpeg")


@app.get("/api/v1/cameras/{camera_id}/frames")
async def list_frames(camera_id: str, limit: int = 20, offset: int = 0):
    """获取帧列表"""
    async with async_session() as session:
        result = await session.execute(
            select(Frame)
            .where(Frame.camera_id == camera_id)
            .order_by(desc(Frame.captured_at))
            .offset(offset)
            .limit(limit)
        )
        frames = result.scalars().all()
    
    return [{
        "id": f.id,
        "filename": f.filename,
        "captured_at": f.captured_at.isoformat(),
        "motion": f.motion_detected,
        "analyzed": f.analyzed,
        "url": f"/api/v1/frames/{f.id}/image"
    } for f in frames]


@app.get("/api/v1/frames/{frame_id}/image")
async def get_frame_image(frame_id: int):
    """获取指定帧图片"""
    async with async_session() as session:
        result = await session.execute(
            select(Frame).where(Frame.id == frame_id)
        )
        frame = result.scalar_one_or_none()
    
    if not frame:
        raise HTTPException(404, "Frame not found")
    
    return FileResponse(frame.file_path, media_type="image/jpeg")


@app.post("/api/v1/cameras/{camera_id}/analyze")
async def trigger_analysis(camera_id: str):
    """手动触发AI分析"""
    result = await analyzer.analyze_frames(camera_id, analysis_type="manual")
    return result


@app.post("/api/v1/cameras/{camera_id}/ask")
async def ask_camera(camera_id: str, request: Request):
    """自然语言提问"""
    data = await request.json()
    question = data.get("question", "")
    if not question:
        raise HTTPException(400, "Question required")
    
    result = await analyzer.ask_question(camera_id, question)
    return result


@app.get("/api/v1/analyses")
async def list_analyses(camera_id: str = None, limit: int = 20):
    """获取AI分析记录"""
    async with async_session() as session:
        query = select(Analysis).order_by(desc(Analysis.created_at)).limit(limit)
        if camera_id:
            query = query.where(Analysis.camera_id == camera_id)
        result = await session.execute(query)
        analyses = result.scalars().all()
    
    return [{
        "id": a.id,
        "camera_id": a.camera_id,
        "type": a.analysis_type,
        "result": a.result,
        "frames": a.frame_count,
        "tokens": a.tokens_used,
        "created_at": a.created_at.isoformat()
    } for a in analyses]


@app.get("/api/v1/events")
async def list_events(camera_id: str = None, limit: int = 50):
    """获取事件列表"""
    async with async_session() as session:
        query = select(Event).order_by(desc(Event.created_at)).limit(limit)
        if camera_id:
            query = query.where(Event.camera_id == camera_id)
        result = await session.execute(query)
        events = result.scalars().all()
    
    return [{
        "id": e.id,
        "camera_id": e.camera_id,
        "type": e.event_type,
        "description": e.description,
        "severity": e.severity,
        "created_at": e.created_at.isoformat(),
        "acknowledged": e.acknowledged
    } for e in events]


@app.get("/api/v1/stats")
async def get_stats():
    """系统统计"""
    async with async_session() as session:
        cameras = (await session.execute(select(func.count(Camera.id)))).scalar()
        frames = (await session.execute(select(func.count(Frame.id)))).scalar()
        analyses = (await session.execute(select(func.count(Analysis.id)))).scalar()
        events = (await session.execute(select(func.count(Event.id)))).scalar()
    
    return {
        "cameras": cameras,
        "total_frames": frames,
        "total_analyses": analyses,
        "total_events": events
    }


# ===== WebSocket（实时推送）=====

@app.websocket("/ws")
async def websocket_endpoint(websocket: WebSocket):
    await ws_manager.connect(websocket)
    try:
        while True:
            data = await websocket.receive_text()
            # 可以处理来自App的实时消息
    except WebSocketDisconnect:
        ws_manager.disconnect(websocket)


# ===== 启动 =====
if __name__ == "__main__":
    import uvicorn
    uvicorn.run("app.main:app", host=settings.host, port=settings.port, reload=True)
