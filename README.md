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

The web image uses Flutter `3.27.1`, Nginx, and a version-matched Drift SQLite WASM file. Compose routes `/api/` to FastAPI and allows audio uploads up to 32 MiB. The web server adds the headers Drift uses for browser storage. No database or audio is stored by the backend; saved summaries stay in browser storage.

## Provider setup

Set `GEMINI_API_KEY` in the root `.env` file. `GEMINI_MODEL` defaults to `gemini-3.1-flash-lite`, which handles audio transcription, extraction, and answers. The backend normalizes uploads to mono 16 kHz WAV and splits them into chunks under 30 seconds; Gemini supports `audio/wav`. Browser speech synthesis is tried first; if no matching browser voice exists, the backend uses Gemini 3.8 Flash-Lite TTS on its free tier.

The backend loads the root `.env` for local runs. Docker Compose reads that same file and passes the variables to the backend container; the key is not copied into either image. `.env` is ignored by Git. The backend does not log keys, audio, or transcripts. Audio is sent to Google for transcription; transcript text is sent for extraction and answers; speech text is sent for TTS only when no suitable browser voice is available.

This project uses Gemini's unpaid API tier with no billing enabled. Google states that content submitted to unpaid services and generated responses may be used to improve its products and services, and that human reviewers may process some data. **Do not submit sensitive, confidential, or personal information**; the free tier is not appropriate for sensitive medical conversations. See Google's [Gemini API terms](https://ai.google.dev/gemini-api/docs/terms), [pricing](https://ai.google.dev/gemini-api/docs/pricing), [audio guide](https://ai.google.dev/gemini-api/docs/audio), and [Gemini 3.1 Flash-Lite model details](https://ai.google.dev/gemini-api/docs/models/gemini-3.1-flash-lite).

## Local development and tests

Flutter Web (requires Flutter `3.27.1`):

```powershell
Set-Location app
flutter pub get
dart compile js -O4 web/drift_worker.dart -o web/drift_worker.dart.js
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

The backend tests include a real 70-second WAV that is decoded and split into sub-30-second parts. The Docker image installs `ffmpeg` for upload processing. Docker Compose/build could not be run in the current development environment because Docker is not installed.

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

Implemented: voice capture UI, silence/timeout handling, WebM/WAV backend upload, FFmpeg chunking, Gemini transcription/extraction/answers, extraction contract, source-phrase validation, ambiguous weekday choices, one-at-a-time questions, targeted corrections with Undo, browser/Gemini speech fallback, Drift browser persistence, Home, Settings privacy/Delete All, and consent-based copy.

Not implemented: scheduled reminders (including snooze, Done, and “remind me to ask”), editable reminder times, save-source/time verification reports, and persistent voice-reply preference. Closed-browser notifications are unsupported. These are identified in the UI rather than presented as working features.
