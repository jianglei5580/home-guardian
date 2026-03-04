"""
Home Guardian - 后端配置
"""
from pydantic_settings import BaseSettings
from pathlib import Path


class Settings(BaseSettings):
    # 服务器
    host: str = "0.0.0.0"
    port: int = 8000
    
    # Claude API
    anthropic_api_key: str = ""
    ai_model: str = "claude-sonnet-4-20250514"
    
    # 数据
    data_dir: str = "./data"
    db_url: str = "sqlite+aiosqlite:///./data/guardian.db"
    
    # AI分析
    analysis_interval_minutes: int = 5
    analysis_on_motion: bool = True
    max_frames_per_analysis: int = 6
    
    class Config:
        env_file = ".env"
    
    @property
    def frames_dir(self) -> Path:
        p = Path(self.data_dir) / "frames"
        p.mkdir(parents=True, exist_ok=True)
        return p
    
    @property
    def analysis_dir(self) -> Path:
        p = Path(self.data_dir) / "analysis"
        p.mkdir(parents=True, exist_ok=True)
        return p


settings = Settings()
