import asyncio
import base64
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
from app.middleware import RequestQuota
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


def test_request_quota_limits_each_ip_and_resets_the_daily_cap():
    from datetime import date

    quota = RequestQuota(requests_per_minute=2, daily_cap=3)
    today = date(2026, 11, 30)

    assert quota.check("192.0.2.1", now=0, today=today) == (None, 0)
    assert quota.check("192.0.2.1", now=0, today=today) == (None, 0)
    assert quota.check("192.0.2.1", now=0, today=today) == ("ip", 30)
    assert quota.check("192.0.2.2", now=0, today=today) == (None, 0)
    assert quota.check("192.0.2.3", now=0, today=today)[0] == "daily"
    assert quota.check("192.0.2.3", now=0, today=date(2026, 12, 1)) == (None, 0)


def test_api_rejects_oversized_text_request(monkeypatch):
    monkeypatch.setattr("app.middleware.settings.max_text_request_bytes", 16)
    response = client.post("/api/extract", json={"transcript": "some words"})
    assert response.status_code == 413


def test_api_rejects_transcripts_over_character_limit():
    response = client.post("/api/extract", json={"transcript": "x" * 20001})
    assert response.status_code == 422


def test_transcription_rejects_uploads_over_configured_limit(monkeypatch):
    monkeypatch.setattr("app.routes.api.settings.max_audio_bytes", 4)
    response = client.post(
        "/api/transcribe",
        files={"file": ("recording.wav", b"12345", "audio/wav")},
    )
    assert response.status_code == 413


def test_extract_is_labelled_demo_without_keys(monkeypatch):
    monkeypatch.setattr("app.routes.api.settings.gemini_api_key", None)
    response = client.post("/api/extract", json={"transcript": "some words"})
    assert response.status_code == 200
    assert response.json()["sample_mode"] is True
    assert "Sample mode" in response.json()["context"]


def test_gemini_transcription_uses_wav_inline_data_and_preserves_hinglish(monkeypatch):
    monkeypatch.setattr("app.services.providers.settings.gemini_api_key", "test-key")
    mock = mock_provider_client(
        monkeypatch,
        httpx.Response(
            200,
            json={
                "candidates": [
                    {"content": {"parts": [{"text": "Doctor bola subah tablet leni hai."}]}}
                ]
            },
        ),
    )

    result = asyncio.run(transcribe([(b"wav", "chunk.wav")]))

    assert result == ("Doctor bola subah tablet leni hai.", "hi", False)
    assert mock.url == (
        "https://generativelanguage.googleapis.com/v1beta/models/"
        "gemini-3.1-flash-lite:generateContent"
    )
    assert mock.kwargs["headers"]["x-goog-api-key"] == "test-key"
    audio_part = mock.kwargs["json"]["contents"][0]["parts"][0]["inline_data"]
    assert audio_part == {"mime_type": "audio/wav", "data": "d2F2"}
    assert "do not translate" in mock.kwargs["json"]["systemInstruction"]["parts"][0]["text"]


def test_gemini_extraction_request_validates_schema_and_sources(monkeypatch):
    monkeypatch.setattr("app.services.providers.settings.gemini_api_key", "test-key")
    extraction = sample_extraction().model_copy(update={"sample_mode": False})
    mock = mock_provider_client(
        monkeypatch,
        httpx.Response(
            200,
            json={
                "candidates": [
                    {
                        "content": {
                            "parts": [{"text": extraction.model_dump_json()}]
                        }
                    }
                ]
            },
        ),
    )

    result = asyncio.run(extract(SAMPLE_TRANSCRIPT))

    assert result.sample_mode is False
    assert mock.url.endswith("/v1beta/models/gemini-3.1-flash-lite:generateContent")
    assert mock.kwargs["headers"]["x-goog-api-key"] == "test-key"
    assert mock.kwargs["json"]["generationConfig"]["responseMimeType"] == "application/json"


@pytest.mark.parametrize("language", ["hi", "en"])
def test_read_back_text_is_written_for_the_ear_in_the_reply_language(monkeypatch, language):
    monkeypatch.setattr("app.services.providers.settings.gemini_api_key", "test-key")
    extraction = sample_extraction().model_copy(update={"sample_mode": False})
    mock = mock_provider_client(
        monkeypatch,
        httpx.Response(200, json={"candidates": [{"content": {"parts": [{"text": extraction.model_dump_json()}]}}]}),
    )

    asyncio.run(extract(SAMPLE_TRANSCRIPT, language=language))

    prompt = mock.kwargs["json"]["contents"][0]["parts"][0]["text"]
    if language == "hi":
        assert "spoken_text: the same action in natural spoken Hindi" in prompt
        assert "सुबह आठ बजे" in prompt  # numbers and times written as they are said
    else:
        assert "English spoken_text" in prompt and "Devanagari" not in prompt


def _pcm_seconds(seconds: float) -> bytes:
    return b"\x00\x00" * int(24000 * seconds)


def _speech_response(seconds: float) -> httpx.Response:
    audio = base64.b64encode(_pcm_seconds(seconds)).decode("ascii")
    return httpx.Response(200, json={"steps": [{"type": "model_output", "content": [{"type": "audio", "data": audio}]}]})


def test_gemini_speech_uses_natural_voice_and_returns_wav(monkeypatch, tmp_path):
    monkeypatch.setattr("app.services.providers.settings.gemini_api_key", "test-key")
    monkeypatch.setattr("app.services.providers.TTS_CACHE_DIR", tmp_path)
    monkeypatch.setattr("app.services.providers._tts_exhausted", {})
    mock = mock_provider_client(monkeypatch, _speech_response(1.5))

    result = asyncio.run(speech("नमस्ते", "hi"))

    audio = base64.b64decode(result["audio_base64"])
    assert audio[:4] == b"RIFF" and result["provider"] == "gemini"
    assert mock.url == "https://generativelanguage.googleapis.com/v1beta/interactions"
    assert mock.kwargs["headers"]["x-goog-api-key"] == "test-key"
    body = mock.kwargs["json"]
    assert body["model"] == "gemini-3.8-flash-tts"
    assert body["generation_config"]["speech_config"] == [{"voice": "Aoede"}]
    # the style rides as a separate tag, never inside the spoken words
    part = body["input"][0]["content"][0]
    assert part["text"] == "नमस्ते" and "granddaughter" in part["annotations"][0]["style"]


def test_speech_rotates_models_on_quota_and_caches(monkeypatch, tmp_path):
    from app.services import providers
    monkeypatch.setattr(providers.settings, "gemini_api_key", "test-key")
    monkeypatch.setattr(providers, "TTS_CACHE_DIR", tmp_path)
    monkeypatch.setattr(providers, "_tts_exhausted", {})
    calls = []

    class Quota(MockAsyncClient):
        async def post(self, url, **kwargs):
            model = kwargs["json"]["model"]
            calls.append(model)
            self.response = httpx.Response(429, json={}) if model == "gemini-3.8-flash-tts" else _speech_response(2)
            return await super().post(url, **kwargs)

    monkeypatch.setattr(providers.httpx, "AsyncClient", lambda **_: Quota(None))
    first = asyncio.run(speech("दवा सुबह लेनी है", "hi"))
    assert calls == ["gemini-3.8-flash-tts", "gemini-3.8-flash-lite-tts"]
    assert first["provider"] == "gemini" and first["cached"] is False

    calls.clear()
    asyncio.run(speech("कल डॉक्टर के पास जाना है", "hi"))
    assert calls == ["gemini-3.8-flash-lite-tts"]  # exhausted model skipped until its quota resets

    calls.clear()
    again = asyncio.run(speech("दवा सुबह लेनी है", "hi"))
    assert calls == [] and again["cached"] is True and again["audio_base64"] == first["audio_base64"]


def test_quota_wait_follows_googles_retry_hint():
    from app.services.providers import _next_quota_reset, _retry_after

    per_minute = httpx.Response(429, json={"error": {"details": [
        {"@type": "type.googleapis.com/google.rpc.RetryInfo", "retryDelay": "21s"}]}})
    daily = httpx.Response(429, json={"error": {"message": "limit: 10 requests per day. Please retry in 2h15m59s or upgrade"}})
    no_hint = httpx.Response(429, json={})

    assert _retry_after(per_minute) == 21
    assert _retry_after(daily) == 2 * 3600 + 15 * 60 + 59
    assert _retry_after(no_hint, now=1_000) == _next_quota_reset(1_000) - 1_000


def test_speech_rejects_audio_that_read_its_instructions_aloud(monkeypatch, tmp_path):
    from app.services import providers
    monkeypatch.setattr(providers.settings, "gemini_api_key", "test-key")
    monkeypatch.setattr(providers, "TTS_CACHE_DIR", tmp_path)
    monkeypatch.setattr(providers, "_tts_exhausted", {})
    takes = []

    class Chatty(MockAsyncClient):
        async def post(self, url, **kwargs):
            takes.append(kwargs["json"]["model"])
            self.response = _speech_response(30 if len(takes) == 1 else 1.2)  # first take far too long
            return await super().post(url, **kwargs)

    monkeypatch.setattr(providers.httpx, "AsyncClient", lambda **_: Chatty(None))
    result = asyncio.run(speech("हाँ", "hi"))
    assert takes == ["gemini-3.8-flash-tts", "gemini-3.8-flash-tts"]
    assert 1.1 < providers._wav_seconds(base64.b64decode(result["audio_base64"])) < 1.3


def test_speech_model_without_style_support_gets_plain_words(monkeypatch, tmp_path):
    from app.services import providers
    monkeypatch.setattr(providers.settings, "gemini_api_key", "test-key")
    monkeypatch.setattr(providers, "TTS_CACHE_DIR", tmp_path)
    monkeypatch.setattr(providers, "_tts_exhausted", {})
    monkeypatch.setattr(providers, "_TTS_NO_STYLE", set())
    monkeypatch.setattr(providers, "GEMINI_TTS_MODELS", ["gemini-2.5-flash-preview-tts"])
    sent = []

    class Old(MockAsyncClient):
        async def post(self, url, **kwargs):
            sent.append((url, kwargs["json"]))
            if url.endswith("/interactions"):
                self.response = httpx.Response(400, text='{"error":{"message":"Speech annotations are not supported"}}')
            else:
                pcm = base64.b64encode(_pcm_seconds(1)).decode()
                self.response = httpx.Response(200, json={"candidates": [{"content": {"parts": [
                    {"inlineData": {"mimeType": "audio/L16;rate=24000", "data": pcm}}]}}]})
            return await super().post(url, **kwargs)

    monkeypatch.setattr(providers.httpx, "AsyncClient", lambda **_: Old(None))
    result = asyncio.run(speech("हाँ", "hi"))
    assert base64.b64decode(result["audio_base64"])[:4] == b"RIFF"
    plain_url, plain_body = sent[-1]
    assert plain_url.endswith("/models/gemini-2.5-flash-preview-tts:generateContent")
    assert plain_body["contents"] == [{"parts": [{"text": "हाँ"}]}]  # only the words, no style text


def test_speech_out_of_quota_everywhere_is_a_friendly_429(monkeypatch, tmp_path):
    from app.services import providers
    monkeypatch.setattr(providers.settings, "gemini_api_key", "test-key")
    monkeypatch.setattr(providers, "TTS_CACHE_DIR", tmp_path)
    monkeypatch.setattr(providers, "_tts_exhausted", {})
    mock_provider_client(monkeypatch, httpx.Response(429, json={}))
    import pytest
    with pytest.raises(HTTPException) as err:
        asyncio.run(speech("नमस्ते", "hi"))
    assert err.value.status_code == 429


def test_same_line_requested_twice_at_once_is_generated_once(monkeypatch, tmp_path):
    from app.services import providers
    monkeypatch.setattr(providers.settings, "gemini_api_key", "test-key")
    monkeypatch.setattr(providers, "TTS_CACHE_DIR", tmp_path)
    monkeypatch.setattr(providers, "_tts_exhausted", {})
    calls = []

    class Slow(MockAsyncClient):
        async def post(self, url, **kwargs):
            calls.append(kwargs["json"]["input"][0]["content"][0]["text"])
            await asyncio.sleep(0.01)
            self.response = _speech_response(1)
            return await super().post(url, **kwargs)

    monkeypatch.setattr(providers.httpx, "AsyncClient", lambda **_: Slow(None))

    async def both():
        return await asyncio.gather(speech("Kal subah", "hi"), speech("Kal subah", "hi"))

    first, second = asyncio.run(both())
    assert calls == ["Kal subah"]
    assert first["audio_base64"] == second["audio_base64"]


def test_configured_provider_failure_is_not_replaced_with_sample(monkeypatch):
    monkeypatch.setattr("app.routes.api.settings.gemini_api_key", "test-key")

    async def fail_extraction(_transcript, _language=None):
        raise HTTPException(502, "Provider request failed.")

    monkeypatch.setattr("app.routes.api.extract", fail_extraction)
    response = client.post("/api/extract", json={"transcript": "real words"})

    assert response.status_code == 502
    assert response.json()["detail"] == "Provider request failed."
    assert "sample_mode" not in response.json()


def test_gemini_outage_falls_back_to_labelled_limited_mode_not_sample(monkeypatch):
    """Main model fails twice, the second model once: rules read the real transcript, clearly labelled."""
    monkeypatch.setattr("app.services.providers.settings.gemini_api_key", "test-key")
    monkeypatch.setattr("app.services.providers.asyncio.sleep", _no_sleep)
    calls = []

    class Failing(MockAsyncClient):
        async def post(self, url, **kwargs):
            calls.append(url)
            return await super().post(url, **kwargs)

    failing = Failing(httpx.Response(503, json={"error": {"message": "unavailable"}}))
    monkeypatch.setattr("app.services.providers.httpx.AsyncClient", lambda **_: failing)

    response = client.post("/api/extract", json={"transcript": "Bijli ka bill 2400 rupees parso tak bharna hai."})

    assert response.status_code == 200
    body = response.json()
    assert body["limited_mode"] is True and body["sample_mode"] is False
    assert [u.split("/models/")[1].split(":")[0] for u in calls] == [
        "gemini-3.1-flash-lite", "gemini-3.1-flash-lite", "gemini-3.5-flash-lite"]
    item = body["items"][0]
    assert item["source_phrase"] == "Bijli ka bill 2400 rupees parso tak bharna hai"
    assert item["amount"] == "₹2,400" and item["status"] != "clear"
    assert "Doctor bola" not in str(body)  # never the sample


async def _no_sleep(*_):
    return None


def test_answer_uses_gemini_with_original_transcript_and_reply(monkeypatch):
    monkeypatch.setattr("app.routes.api.settings.gemini_api_key", "test-key")
    extraction = sample_extraction().model_copy(update={"sample_mode": False})
    mock = mock_provider_client(
        monkeypatch,
        httpx.Response(
            200,
            json={
                "candidates": [
                    {
                        "content": {
                            "parts": [{"text": extraction.model_dump_json()}]
                        }
                    }
                ]
            },
        ),
    )

    response = client.post(
        "/api/answer",
        json={
            "transcript": SAMPLE_TRANSCRIPT,
            "item_id": "medicine-morning",
            "answer": "I don't know",
        },
    )

    assert response.status_code == 200
    assert response.json()["sample_mode"] is False
    prompt = mock.kwargs["json"]["contents"][0]["parts"][0]["text"]
    assert (
        "Clarification answer for item medicine-morning (verbatim):\nI don't know"
        in prompt
    )


def test_gemini_speech_failure_returns_error_instead_of_browser_sample(monkeypatch):
    monkeypatch.setattr("app.services.providers.settings.gemini_api_key", "test-key")
    mock_provider_client(monkeypatch, httpx.Response(503, json={"error": "unavailable"}))

    with pytest.raises(HTTPException) as error:
        asyncio.run(speech("Hello", "en"))

    assert error.value.status_code == 502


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


def test_wav_silence_returns_empty_without_calling_gemini(monkeypatch):
    with tempfile.TemporaryDirectory() as directory:
        source = Path(directory) / "silence.wav"
        subprocess.run(
            [
                "ffmpeg", "-nostdin", "-y", "-f", "lavfi", "-i",
                "anullsrc=r=16000:cl=mono:d=1", "-c:a", "pcm_s16le", str(source),
            ],
            check=True,
            capture_output=True,
        )
        chunks = prepare_audio_chunks(source.read_bytes(), "silence.wav")

    monkeypatch.setattr("app.services.providers.settings.gemini_api_key", "test-key")
    assert chunks == []
    assert asyncio.run(transcribe(chunks)) == ("", "en", False)


def test_correction_is_targeted_and_can_be_undone(monkeypatch):
    monkeypatch.setattr("app.routes.api.settings.gemini_api_key", None)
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
    monkeypatch.setattr("app.routes.api.settings.gemini_api_key", None)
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


def test_out_of_credit_402_also_falls_back_to_limited_mode(monkeypatch):
    """A project with no prepaid credit answers 402: still a labelled basic reading, never a crash."""
    monkeypatch.setattr("app.services.providers.settings.gemini_api_key", "test-key")
    monkeypatch.setattr("app.services.providers.asyncio.sleep", _no_sleep)
    mock_provider_client(
        monkeypatch, httpx.Response(402, json={"error": {"message": "Your prepayment credits are depleted."}}))

    response = client.post("/api/extract", json={"transcript": "Kal subah 8 baje Dolo 650 ek goli khane ke baad leni hai."})

    assert response.status_code == 200
    body = response.json()
    assert body["limited_mode"] is True and body["sample_mode"] is False
    assert body["items"] and all(i["status"] != "clear" for i in body["items"])
