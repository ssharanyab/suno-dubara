"""Hear one Hindi line in several Gemini voices, to choose GEMINI_TTS_VOICE.

Run from backend/:  ../.venv/bin/python -m scripts.voice_samples [Voice ...]
Writes backend/.tts_cache/samples/<Voice>.wav and index.html (gitignored), then open index.html.
Each voice costs one request from the free TTS quota; voices already sampled are skipped.
"""

import asyncio
import html
import sys

import httpx

from app.services import providers

LINE = "नमस्ते अम्मा। डॉक्टर ने कहा है, सुबह नाश्ते के बाद एक गोली लेनी है। क्या यह सही है?"
# Female voices first (the app's spoken lines are written in a female voice), then male.
DEFAULT_VOICES = ["Leda", "Sulafat", "Aoede", "Kore", "Achird"]
OUT = providers.TTS_CACHE_DIR / "samples"


async def sample(client: httpx.AsyncClient, voice: str) -> str:
    target = OUT / f"{voice}.wav"
    if target.exists():
        return "already sampled"
    providers.GEMINI_TTS_VOICE = voice  # read by the request builders
    for model in providers.GEMINI_TTS_MODELS:
        try:
            audio = await providers._speak_once(client, model, LINE, "hi")
        except httpx.HTTPStatusError as exc:
            if exc.response.status_code == 429:
                continue  # this model is out of quota today; try the next
            return f"failed ({exc.response.status_code})"
        target.write_bytes(audio)
        return f"saved with {model}"
    return "every model is out of quota; try after 1:30 PM IST"


async def main(voices: list[str]) -> None:
    if not providers.settings.gemini_api_key:
        sys.exit("GEMINI_API_KEY is not set in the root .env")
    OUT.mkdir(parents=True, exist_ok=True)
    async with httpx.AsyncClient(timeout=60) as client:
        for voice in voices:
            print(f"{voice}: {await sample(client, voice)}")
    rows = "".join(
        f"<p><b>{html.escape(f.stem)}</b><br><audio controls src='{html.escape(f.name)}'></audio></p>"
        for f in sorted(OUT.glob("*.wav"))
    )
    page = OUT / "index.html"
    page.write_text(
        f"<meta charset='utf-8'><title>Voice samples</title><h2>{html.escape(LINE)}</h2>{rows}"
        "<p>Pick one and set GEMINI_TTS_VOICE=&lt;name&gt; in the root .env, then restart the backend.</p>",
        encoding="utf-8",
    )
    print(f"Open {page}")


if __name__ == "__main__":
    asyncio.run(main(sys.argv[1:] or DEFAULT_VOICES))
