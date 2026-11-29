import os
from dataclasses import dataclass
from pathlib import Path

from dotenv import load_dotenv

load_dotenv(Path(__file__).resolve().parents[2] / ".env")


@dataclass
class Settings:
    sarvam_api_key: str | None = os.getenv("SARVAM_API_KEY") or None
    sarvam_chat_model: str = os.getenv(
        "SARVAM_CHAT_MODEL", "sarvam-105b-conversations"
    )
    sarvam_tts_model: str = os.getenv("SARVAM_TTS_MODEL", "bulbul:v4-flash")
    sarvam_tts_hi_speaker: str = os.getenv(
        "SARVAM_TTS_HI_SPEAKER", "ritu_hi_conversation"
    )
    sarvam_tts_en_speaker: str = os.getenv(
        "SARVAM_TTS_EN_SPEAKER", "simran_en_conversation"
    )
    max_audio_bytes: int = 32 * 1024 * 1024


settings = Settings()
