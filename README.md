# SunoDobara

**Hear It. Understand It. Get It Right.**

SunoDobara helps people retell important conversations and review possible actions. Unclear details stay unresolved and are shown with the original phrase rather than silently guessed. The app is designed for larger text and touch targets, Hindi/Hinglish and English recordings, patients, older adults, and caregivers.

## Run the services

Docker Compose is the supported all-in-one run path:

```powershell
if (!(Test-Path .env)) { Copy-Item .env.example .env }
# Fill GEMINI_API_KEY in .env before using live provider calls.
docker compose up --build
```

Open [http://localhost:8080](http://localhost:8080). The API health check is [http://localhost:8000/health](http://localhost:8000/health). Without keys, transcription and extraction are clearly labelled examples; they are not results from your recording. Provider failures are shown as errors rather than replaced with examples.

The web image uses Flutter `3.29.2`, Nginx, and the SQLite WASM file matched to the locked `sqlite3` package. Compose routes `/api/` to FastAPI. Audio uploads are limited to 16 MiB. Conversations and settings stay in this browser's IndexedDB; no database or audio is stored by the backend. The app is currently web-only.

## Render single-container deployment

Create a Render **Web Service** for this repository and use the root `Dockerfile`. The image builds the Flutter web app with Flutter `3.29.2`, points it at the same-origin `/api/` path, then serves the web assets and FastAPI API from one Python container. It listens on `0.0.0.0` and uses Render's `PORT`. `/health` remains available; production disables `/docs`, `/redoc`, and `/openapi.json`. The static server serves `.wasm` as `application/wasm` and JavaScript worker files as `text/javascript`.

Set `GEMINI_API_KEY` as a secret in the Render service's environment settings if live Gemini calls are wanted. Never pass it as a build argument or Flutter `--dart-define`; it is read only by the backend at runtime. The root `.dockerignore` excludes `.env`, Git metadata, virtual environments, and build output.

The public API uses a per-IP token bucket (60 requests/minute by default), a 1,000 accepted-request daily cap (UTC), a 16 MiB audio upload limit, a 128 KiB request-body limit for other API calls, and field-level text limits. Override `REQUESTS_PER_MINUTE`, `DAILY_REQUEST_CAP`, `MAX_AUDIO_BYTES`, or `MAX_TEXT_REQUEST_BYTES` in the Render environment if needed. The quotas are in-memory and intended for one Render instance/worker; they reset when the process restarts and are not shared across instances. Use a durable shared quota store for a strict billing/security budget across restarts or scaled instances.

Before first use, the app requires acknowledgement that it is demo-only, for adults 18+, and must use made-up details only. It also discloses that audio and text are sent to Google and may be used to improve Google's products and services. The acknowledgement is stored with this browser's local settings.

## Provider setup

Set `GEMINI_API_KEY` in the root `.env` file. `GEMINI_MODEL` defaults to `gemini-3.1-flash-lite`, which handles audio transcription, extraction, and answers. The backend normalizes uploads to mono 16 kHz WAV and splits them into chunks under 30 seconds; Gemini supports `audio/wav`. Browser speech synthesis is tried first; if no matching browser voice exists, the backend uses Gemini 3.8 Flash-Lite TTS on its free tier.

The backend loads the root `.env` for local runs. Docker Compose reads that same file and passes the variables to the backend container; the key is not copied into either image. `.env` is ignored by Git. The backend does not log keys, audio, or transcripts. Audio is sent to Google for transcription; transcript text is sent for extraction and answers; speech text is sent for TTS only when no suitable browser voice is available.

This project uses Gemini's unpaid API tier with no billing enabled. Google states that content submitted to unpaid services and generated responses may be used to improve its products and services, and that human reviewers may process some data. **Do not submit sensitive, confidential, or personal information**; the free tier is not appropriate for sensitive medical conversations. See Google's [Gemini API terms](https://ai.google.dev/gemini-api/docs/terms), [pricing](https://ai.google.dev/gemini-api/docs/pricing), [audio guide](https://ai.google.dev/gemini-api/docs/audio), and [Gemini 3.1 Flash-Lite model details](https://ai.google.dev/gemini-api/docs/models/gemini-3.1-flash-lite).

## Local development and tests

Flutter Web (requires Flutter `3.29.2`):

```powershell
Set-Location app
flutter pub get
flutter run -d web-server --web-port 8080 --dart-define=API_BASE_URL=http://localhost:8000/api/
```

Start the backend in another PowerShell window:

```powershell
Set-Location backend
python -m venv ..\.venv
..\.venv\Scripts\python.exe -m pip install -r requirements.txt
$env:WEB_ORIGIN = "http://localhost:8080"
..\.venv\Scripts\python.exe -m uvicorn app.main:app --host 0.0.0.0 --port 8000
```

Checks:

```powershell
Set-Location app
flutter analyze
flutter test
flutter build web --release

Set-Location ..\backend
..\.venv\Scripts\python.exe -m pytest -q tests
```

The backend tests include a real 70-second WAV that is decoded and split into sub-30-second parts. The Docker image installs `ffmpeg` for upload processing.

## Manual microphone acceptance checks

Use Chrome on `http://localhost:8080` (localhost is treated as a secure context) and allow microphone access:

1. Tap the centre microphone and remain silent for 8 seconds. The recording should be discarded and offer **Try again**.
2. Record approximately 70 seconds of speech. With a Gemini key configured, verify the transcript includes both the beginning and the end; the backend splits the file and fails the request if any segment fails.
3. Repeat with background noise. If speech is unclear, the app should offer retry without criticizing the speaker.
4. Record the sample sentence, then verify the Monday question offers **Monday, 30 November 2026** and **Monday, 7 December 2026**.
5. Test English and Hindi/Hinglish and listen to a spoken question; the reply language should follow the first recording.
6. Choose **I don't know** and verify the same question is not repeated.
7. Edit an item, use **Undo last correction**, then confirm and save.
8. Refresh the browser after saving. The conversation should still appear on Home; use Settings → **Delete all saved conversations** to verify removal.
9. Deny microphone access and verify that text entry remains available.

Microphone and acoustic/noisy-room behavior have not been exercised by automated tests in this environment. If no provider keys are set, the app intentionally displays sample-mode output, not a transcription of the test recording.

## Current scope

Implemented: voice capture with silence and timeout handling, WAV upload and FFmpeg chunking, Gemini transcription/extraction/answers, source-phrase validation, ambiguous weekday choices, one-at-a-time questions, targeted corrections with Undo, browser-first speech with Gemini fallback, IndexedDB persistence, drafts, Home, Settings, privacy/Delete All, and consent-based summary sharing. Clear dated actions can have in-app reminders; unresolved actions can use “Remind me to ask.” Medicine reminders require source checking and a confirmed time. Reminder times are editable, and reminders support Done and Snooze while the app is open.

Closed-browser notifications and Android support are not included. Microphone and acoustic/noisy-room behavior require manual testing in Chrome; they are not exercised by automated tests.
