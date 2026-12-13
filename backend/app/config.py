import os
from dataclasses import dataclass
from pathlib import Path

from dotenv import load_dotenv

load_dotenv(Path(__file__).resolve().parents[2] / ".env")


def _positive_int(name: str, default: int) -> int:
    try:
        value = int(os.getenv(name, str(default)))
    except ValueError as exc:
        raise RuntimeError(f"{name} must be a positive integer.") from exc
    if value <= 0:
        raise RuntimeError(f"{name} must be a positive integer.")
    return value


@dataclass
class Settings:
    gemini_api_key: str | None = os.getenv("GEMINI_API_KEY") or None
    gemini_model: str = os.getenv("GEMINI_MODEL") or "gemini-3.1-flash-lite"
    # Second model with its own quota, tried after the main model fails twice.
    gemini_fallback_model: str = os.getenv("GEMINI_FALLBACK_MODEL") or "gemini-3.5-flash-lite"
    max_audio_bytes: int = _positive_int("MAX_AUDIO_BYTES", 16 * 1024 * 1024)
    max_text_request_bytes: int = _positive_int("MAX_TEXT_REQUEST_BYTES", 128 * 1024)
    requests_per_minute: int = _positive_int("REQUESTS_PER_MINUTE", 60)
    daily_request_cap: int = _positive_int("DAILY_REQUEST_CAP", 1000)


settings = Settings()
