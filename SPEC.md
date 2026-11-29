<current_datetime>2026-11-29T13:31:16.478+05:30</current_datetime>

Save this whole message as SPEC.md, then build the project in this empty folder.

CONTEXT
Submission is today at [DEADLINE TIME] IST. Language model provider: [PROVIDER], model: [MODEL]. Favour a simple, working app.

WORKING RULES
- Work through the phases in order without waiting, unless you need keys or a decision from me.
- Test each phase, fix failures, then commit locally. Do not push.
- Create .gitignore before the first commit. Never commit or print secrets. I will fill .env myself.
- Check current official docs before using external APIs or packages.
- Never claim something works unless tested. For microphone or audio checks you cannot run, give me exact test steps.
- If time is short, prioritise record → transcribe → questions → summary → save → Home. Report anything cut.

PRODUCT
SunoDobara: "Hear It. Understand It. Get It Right." Users retell an important conversation. The app creates a summary and actions, asking about unclear details instead of guessing. Users: elderly people, Hindi speakers, patients and caregivers. Large buttons, labelled icons, high contrast, phone-first layout.

STACK AND STRUCTURE
- app/: Flutter web for Chrome (Android optional), Riverpod, Drift stored in browser. lib/ has core, data, models, services and features.
- backend/: FastAPI and Pydantic. app/ has main.py, config.py, schemas.py, routes/, services/. Tests in backend/tests/.
- Root: SPEC.md, API.md, README.md, docker-compose.yml, .env.example.
- `docker compose up --build` runs web on 8080 and backend on 8000. Multi-stage web build with pinned Flutter version and Nginx; proxy /api/ to backend; allow audio uploads. Add healthchecks and .dockerignore files. Do not use cirruslabs images.

BACKEND
Stateless, no database. Define the contract in API.md for /health, /transcribe, /extract, /answer, /correct and /tts.
- STT: Sarvam POST /speech-to-text, saaras:v4, codemix. Accept WebM/WAV up to two minutes; use ffmpeg to split into chunks under 30 seconds, preferably at pauses. Never silently drop chunks.
- Reply language comes from the first recording: Hindi/Hinglish → hi; English → en.
- Extraction returns context, emergency and items: category, status (clear/unclear/missing/conflicting), exact source phrase, English display text, spoken text, date, time, amount, risk. Unknown is null.
- Validate LLM output; verify source phrases. Resolve dates in Python using Asia/Kolkata. Clarify ambiguous dates with choices.
- Corrections change only the targeted item and support Undo.
- Delete temporary audio. Do not log audio, transcripts or keys. Return clear retryable errors.
- Without keys, use clearly labelled sample responses. With keys, never replace errors with samples.

SCREENS
- Bottom bar: Home, centre mic FAB, Settings.
- Home: three upcoming actions (overdue first), three recent conversations, See all pages. Empty state: instruction and samples. Drafts show Incomplete.
- Settings: voice replies, reminder times, privacy, Delete All.

VOICE FLOW
1. FAB opens full-screen voice page and immediately records, with no greeting or beep. Request permission first.
2. Show waveform, timer, Done, Pause, Cancel. Use voice-activity detection. After 2 seconds silence show a 3-second countdown, then process at 5 seconds. Maximum two minutes.
3. If no speech for 8 seconds or transcript is empty, discard and show Try Again. Keep short valid answers.
4. Process without transcript approval. If nothing actionable, offer Save as Note or Record Again.
5. Ask up to five questions, one at a time: medicine, money, deadlines, others. Show source phrase, option chips, I don't know, Skip to Summary and editable transcript.
6. Speak each question, then open mic automatically. Process answers after 3 seconds silence; after 8 seconds without speech, close it. Re-ask unclear answers once, then offer typing. Never repeat after I don't know.
7. Preview: To Confirm, To Do, To Bring, Payments, Notes. Cards have status, date, You said, Listen and Edit. Speak the action and unresolved counts. A mic accepts corrections. Confirm & Save stores and opens Summary.
Never listen during playback or while the page is hidden. Preserve data for retry after errors. Cancel asks before discarding speech. Denied mic permission offers typing or Wispr Flow dictation.

LANGUAGE AND TRUST
UI and summaries are English. English input gets English voice; Hindi/Hinglish gets Hindi voice. Use browser TTS, with Sarvam /tts when no suitable voice exists. Preserve original transcript and names.
Default label: Remembered, not verified. Checked with source requires the user's report; save source and time. Never invent or silently correct. Medicines need professional confirmation; emergencies advise calling 112. Ask again for unclear audio without criticising accents.

REMINDERS AND SHARING
Approved clear actions can have in-app reminders: previous day 7 PM and same day 9 AM, editable, future only. Support Done, Snooze, Edit, Delete. Unresolved items use Remind me to ask. Medicine reminders require source checking and confirmed times. State that closed-browser notifications are unsupported. Copy summary after preview and consent.

PHASES
1. Scaffold, API contract and Compose; both services healthy.
2. Backend and tests.
3. Voice screen end to end.
4. Saving, Summary, Home, reminders.
5. Settings, sharing, errors.
6. Clean Docker build, all tests, README.

ACCEPTANCE
Test silence, 70-second audio, noisy speech, English, Hinglish, I don't know, correction and refresh persistence.
Sample: "Doctor bola subah tablet khane ke baad leni hai, dusri raat ko. Blood test next Monday." On 29 November 2026, ask whether Monday means 30 November or 7 December.
