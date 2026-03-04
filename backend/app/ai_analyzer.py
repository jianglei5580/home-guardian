"""
Home Guardian - AI 视觉分析模块
调用 Claude Vision API 分析摄像头画面
"""
import base64
import asyncio
from datetime import datetime, timedelta
from pathlib import Path
from typing import Optional

import anthropic
from sqlalchemy import select, desc
from sqlalchemy.ext.asyncio import AsyncSession

from app.config import settings
from app.database import async_session, Frame, Analysis, Event


class AIAnalyzer:
    def __init__(self):
        self.client = anthropic.AsyncAnthropic(api_key=settings.anthropic_api_key)
        self.model = settings.ai_model
    
    async def analyze_frames(
        self,
        camera_id: str,
        prompt: str = "",
        analysis_type: str = "scheduled",
        max_frames: int = None
    ) -> dict:
        """
        分析指定摄像头的最近几帧画面
        """
        max_frames = max_frames or settings.max_frames_per_analysis
        
        # 获取最近的帧
        async with async_session() as session:
            result = await session.execute(
                select(Frame)
                .where(Frame.camera_id == camera_id)
                .order_by(desc(Frame.captured_at))
                .limit(max_frames)
            )
            frames = result.scalars().all()
        
        if not frames:
            return {"error": "No frames available", "result": ""}
        
        # 构建多帧消息
        content = []
        
        # 系统提示
        if not prompt:
            prompt = self._get_default_prompt(analysis_type)
        
        # 添加帧图片
        for i, frame in enumerate(reversed(frames)):  # 按时间顺序
            frame_path = Path(frame.file_path)
            if not frame_path.exists():
                continue
            
            with open(frame_path, "rb") as f:
                image_data = base64.standard_b64encode(f.read()).decode("utf-8")
            
            content.append({
                "type": "text",
                "text": f"[帧 {i+1}/{len(frames)} - {frame.captured_at.strftime('%H:%M:%S')}]"
            })
            content.append({
                "type": "image",
                "source": {
                    "type": "base64",
                    "media_type": "image/jpeg",
                    "data": image_data
                }
            })
        
        content.append({
            "type": "text",
            "text": prompt
        })
        
        # 调用 Claude
        try:
            response = await self.client.messages.create(
                model=self.model,
                max_tokens=1024,
                system="""你是一个家庭安全监控AI助手。你的任务是分析家庭摄像头画面，
                识别重要事件并提供简洁的中文描述。
                
                关注点：
                - 人物出入（家人、陌生人）
                - 宠物活动
                - 异常情况（门窗未关、物品掉落、烟雾等）
                - 快递/包裹
                - 环境变化
                
                回复格式：
                1. 场景概述（一句话）
                2. 检测到的事件列表（如果有）
                3. 是否需要告警（仅异常时）
                
                如果画面正常无异常，简短说明即可。""",
                messages=[{"role": "user", "content": content}]
            )
            
            result_text = response.content[0].text
            tokens = response.usage.input_tokens + response.usage.output_tokens
            
            # 保存分析结果
            async with async_session() as session:
                analysis = Analysis(
                    camera_id=camera_id,
                    analysis_type=analysis_type,
                    prompt=prompt,
                    result=result_text,
                    frame_count=len(frames),
                    model=self.model,
                    tokens_used=tokens,
                )
                session.add(analysis)
                
                # 标记帧已分析
                for frame in frames:
                    frame.analyzed = True
                    session.add(frame)
                
                # 解析是否有告警事件
                if any(kw in result_text for kw in ["告警", "异常", "注意", "警告", "陌生人"]):
                    event = Event(
                        camera_id=camera_id,
                        event_type="anomaly",
                        description=result_text[:500],
                        severity="warning",
                        analysis_id=analysis.id
                    )
                    session.add(event)
                
                await session.commit()
            
            return {
                "result": result_text,
                "tokens": tokens,
                "frames_analyzed": len(frames),
                "camera_id": camera_id
            }
            
        except Exception as e:
            return {"error": str(e), "result": ""}
    
    async def ask_question(self, camera_id: str, question: str) -> dict:
        """
        用自然语言提问关于摄像头画面的问题
        例如："今天家里来过什么人？" "猫在做什么？"
        """
        prompt = f"""用户提问：{question}

请根据以上画面回答用户的问题。用中文简洁回答。"""
        
        return await self.analyze_frames(
            camera_id=camera_id,
            prompt=prompt,
            analysis_type="query",
            max_frames=settings.max_frames_per_analysis
        )
    
    def _get_default_prompt(self, analysis_type: str) -> str:
        if analysis_type == "motion":
            return """检测到运动！请分析：
1. 画面中有什么在移动？
2. 是人、动物还是其他？
3. 是否有安全隐患？
请简洁回答。"""
        
        return """请分析这些监控画面：
1. 当前场景描述
2. 画面中的人/物变化
3. 是否有异常情况
请简洁回答。"""


# 全局实例
analyzer = AIAnalyzer()
