"""
Home Guardian - 数据库模型
"""
from datetime import datetime
from sqlalchemy import Column, Integer, String, DateTime, Boolean, Text, Float
from sqlalchemy.ext.asyncio import create_async_engine, AsyncSession
from sqlalchemy.orm import sessionmaker, declarative_base
from app.config import settings

engine = create_async_engine(settings.db_url, echo=False)
async_session = sessionmaker(engine, class_=AsyncSession, expire_on_commit=False)
Base = declarative_base()


class Camera(Base):
    """摄像头设备"""
    __tablename__ = "cameras"
    
    id = Column(Integer, primary_key=True)
    camera_id = Column(String(64), unique=True, index=True)
    name = Column(String(128), default="")
    location = Column(String(128), default="")
    ip_address = Column(String(45), default="")
    last_seen = Column(DateTime, default=datetime.utcnow)
    is_online = Column(Boolean, default=True)
    wifi_rssi = Column(Integer, default=0)


class Frame(Base):
    """抓取的帧"""
    __tablename__ = "frames"
    
    id = Column(Integer, primary_key=True)
    camera_id = Column(String(64), index=True)
    filename = Column(String(256))
    file_path = Column(String(512))
    file_size = Column(Integer)
    captured_at = Column(DateTime, default=datetime.utcnow, index=True)
    motion_detected = Column(Boolean, default=False)
    analyzed = Column(Boolean, default=False)


class Analysis(Base):
    """AI分析结果"""
    __tablename__ = "analyses"
    
    id = Column(Integer, primary_key=True)
    camera_id = Column(String(64), index=True)
    analysis_type = Column(String(32))  # scheduled, motion, query
    prompt = Column(Text, default="")
    result = Column(Text, default="")
    frame_count = Column(Integer, default=0)
    model = Column(String(64), default="")
    tokens_used = Column(Integer, default=0)
    cost_usd = Column(Float, default=0.0)
    created_at = Column(DateTime, default=datetime.utcnow, index=True)


class Event(Base):
    """检测到的事件"""
    __tablename__ = "events"
    
    id = Column(Integer, primary_key=True)
    camera_id = Column(String(64), index=True)
    event_type = Column(String(32))  # motion, person, pet, package, anomaly
    description = Column(Text, default="")
    severity = Column(String(16), default="info")  # info, warning, alert
    analysis_id = Column(Integer, nullable=True)
    created_at = Column(DateTime, default=datetime.utcnow, index=True)
    acknowledged = Column(Boolean, default=False)


async def init_db():
    async with engine.begin() as conn:
        await conn.run_sync(Base.metadata.create_all)
