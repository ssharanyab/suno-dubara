import os
from dataclasses import dataclass


@dataclass
class Settings:
    sarvam_api_key: str | None = os.getenv("SARVAM_API_KEY") or None
    llm_api_key: str | None = os.getenv("LLM_API_KEY") or None
    llm_base_url: str = os.getenv("LLM_BASE_URL", "https://api.openai.com/v1").rstrip("/")
    llm_model: str = os.getenv("LLM_MODEL", "")
    max_audio_bytes: int = 32 * 1024 * 1024


settings = Settings()
