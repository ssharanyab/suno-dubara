import asyncio
import io
from pathlib import Path
import subprocess
import tempfile
import wave
import pytest
import httpx
from fastapi import HTTPException
from fastapi.testclient import TestClient

from app.main import app
from app.services.audio import chunk_ranges, prepare_audio_chunks
from app.services.providers import extract, speech, transcribe
from app.services.sample import SAMPLE_TRANSCRIPT, sample_extraction

client = TestClient(app)


class MockAsyncClient:
    def __init__(self, response):
        self.response = response
        self.url = None
        self.kwargs = None

    async def __aenter__(self):
        return self

    async def __aexit__(self, *_):
        return None

    async def post(self, url, **kwargs):
        self.url = url
        self.kwargs = kwargs
        self.response.request = httpx.Request("POST", url)
        return self.response


def mock_provider_client(monkeypatch, response):
    mock_client = MockAsyncClient(response)
    monkeypatch.setattr(
        "app.services.providers.httpx.AsyncClient",
        lambda **_: mock_client,
    )
    return mock_client


def test_health():
    response = client.get("/health")
    assert response.status_code == 200
    assert response.json() == {"status": "ok"}


def test_extract_is_labelled_demo_without_keys(monkeypatch):
    monkeypatch.setattr("app.routes.api.settings.sarvam_api_key", None)
    response = client.post("/api/extract", json={"transcript": "some words"})
    assert response.status_code == 200
    assert response.json()["sample_mode"] is True
    assert "Sample mode" in response.json()["context"]


def test_sarvam_transcription_request_uses_documented_endpoint_and_headers(monkeypatch):
    monkeypatch.setattr("app.services.providers.settings.sarvam_api_key", "test-key")
    mock = mock_provider_client(
        monkeypatch,
        httpx.Response(
            200,
            json={"transcript": "नमस्ते", "language_code": "hi-IN"},
        ),
    )

    result = asyncio.run(transcribe([(b"wav", "chunk.wav")]))

    assert result == ("नमस्ते", "hi", False)
    assert mock.url == "https://api.sarvam.ai/speech-to-text"
    assert mock.kwargs["headers"]["api-subscription-key"] == "test-key"
    assert mock.kwargs["data"] == {
        "model": "saaras:v4",
        "mode": "codemix",
        "language_code": "unknown",
    }


def test_sarvam_chat_request_uses_the_same_key_and_validates_output(monkeypatch):
    monkeypatch.setattr("app.services.providers.settings.sarvam_api_key", "test-key")
    extraction = sample_extraction().model_copy(update={"sample_mode": False})
    mock = mock_provider_client(
        monkeypatch,
        httpx.Response(
            200,
            json={
                "choices": [
                    {"message": {"content": extraction.model_dump_json()}}
                ]
            },
        ),
    )

    result = asyncio.run(extract(SAMPLE_TRANSCRIPT))

    assert result.sample_mode is False
    assert mock.url == "https://api.sarvam.ai/v1/chat/completions"
    assert mock.kwargs["headers"]["api-subscription-key"] == "test-key"
    assert mock.kwargs["json"]["model"] == "sarvam-105b-conversations"
    assert mock.kwargs["json"]["response_format"] == {"type": "json_object"}


def test_sarvam_speech_uses_hindi_voice_and_keeps_all_audio(monkeypatch):
    monkeypatch.setattr("app.services.providers.settings.sarvam_api_key", "test-key")
    mock = mock_provider_client(
        monkeypatch,
        httpx.Response(200, json={"audios": ["first", "second"]}),
    )

    result = asyncio.run(speech("नमस्ते", "hi"))

    assert result["audio_base64"] == "firstsecond"
    assert result["provider"] == "sarvam"
    assert mock.url == "https://api.sarvam.ai/text-to-speech"
    assert mock.kwargs["headers"]["api-subscription-key"] == "test-key"
    assert mock.kwargs["json"]["language_code"] == "hi-IN"
    assert mock.kwargs["json"]["model"] == "bulbul:v4-flash"
    assert mock.kwargs["json"]["speaker"] == "ritu_hi_conversation"


def test_configured_provider_failure_is_not_replaced_with_sample(monkeypatch):
    monkeypatch.setattr("app.routes.api.settings.sarvam_api_key", "test-key")

    async def fail_extraction(_transcript):
        raise HTTPException(502, "Provider request failed.")

    monkeypatch.setattr("app.routes.api.extract", fail_extraction)
    response = client.post("/api/extract", json={"transcript": "real words"})

    assert response.status_code == 502
    assert response.json()["detail"] == "Provider request failed."
    assert "sample_mode" not in response.json()


def test_seventy_seconds_are_split_without_dropping_time():
    chunks = chunk_ranges(70, [25.0, 51.0])
    assert all(duration <= 28 for _, duration in chunks)
    assert sum(duration for _, duration in chunks) == 70
    assert chunks == [(0.0, 25.0), (25.0, 26.0), (51.0, 19.0)]


def test_real_seventy_second_wav_is_split_into_sub_thirty_second_parts():
    with tempfile.TemporaryDirectory() as directory:
        source = Path(directory) / "seventy-seconds.wav"
        subprocess.run(
            [
                "ffmpeg", "-nostdin", "-y", "-f", "lavfi", "-i",
                "sine=frequency=440:duration=70", "-ac", "1", "-ar", "16000",
                "-c:a", "pcm_s16le", str(source),
            ],
            check=True,
            capture_output=True,
        )
        parts = prepare_audio_chunks(source.read_bytes(), "seventy-seconds.wav")
    durations = []
    for data, _ in parts:
        with wave.open(io.BytesIO(data)) as wav:
            durations.append(wav.getnframes() / wav.getframerate())
    assert len(durations) >= 3
    assert all(0 < duration < 30 for duration in durations)
    assert abs(sum(durations) - 70) < 0.1


def test_silence_only_audio_is_rejected():
    response = client.post(
        "/api/transcribe",
        files={"file": ("silence.wav", b"", "audio/wav")},
    )
    assert response.status_code == 422


def test_correction_is_targeted_and_can_be_undone(monkeypatch):
    monkeypatch.setattr("app.routes.api.settings.sarvam_api_key", None)
    extraction = client.post("/api/extract", json={"transcript": "sample"}).json()
    response = client.post(
        "/api/correct",
        json={
            "extraction": extraction,
            "item_id": "blood-test",
            "field": "date",
            "value": "2026-11-30",
        },
    )
    assert response.status_code == 200
    result = response.json()
    assert result["extraction"]["items"][2]["date"] == "2026-11-30"
    assert result["extraction"]["items"][0] == extraction["items"][0]
    assert result["undo"]["items"][2]["date"] is None


def test_correction_rejects_unknown_item(monkeypatch):
    monkeypatch.setattr("app.routes.api.settings.sarvam_api_key", None)
    extraction = client.post("/api/extract", json={"transcript": "sample"}).json()
    response = client.post(
        "/api/correct",
        json={"extraction": extraction, "item_id": "missing", "field": "date", "value": "2026-11-30"},
    )
    assert response.status_code == 404


def test_source_phrases_must_be_present_in_the_original_transcript():
    from app.services.providers import _verify_sources
    from app.services.sample import sample_extraction

    with pytest.raises(HTTPException) as error:
        _verify_sources(sample_extraction(), "a different conversation")
    assert error.value.status_code == 502


def test_next_monday_is_ambiguous_on_sunday():
    from datetime import date

    from app.services.dates import clarify_ambiguous_weekday
    from app.services.sample import sample_extraction

    result = clarify_ambiguous_weekday(
        sample_extraction(),
        "Blood test next Monday.",
        today=date(2026, 11, 29),
    )
    assert result.items[2].date is None
    assert result.items[2].status == "unclear"
    assert result.questions[-1].choices == [
        "Monday, 30 November 2026",
        "Monday, 7 December 2026",
    ]
