# SunoDobara API

The backend is stateless and exposes JSON under `/api/`, except `/health`. Start it locally with `uvicorn app.main:app --app-dir backend --reload`. Uploads are limited to two minutes and 32 MiB. Audio is handled in memory/temp files and temporary files are removed after the request.

## `GET /health`

Returns `200 {"status":"ok"}` when the API process is ready. This does not verify third-party provider credentials.

## `POST /api/transcribe`

Multipart field `file`: WebM or WAV audio. Up to 120 seconds / 32 MiB. With `GEMINI_API_KEY`, audio is normalized to mono 16 kHz WAV and split into chunks shorter than 30 seconds; each chunk is sent to Gemini `GEMINI_MODEL` (default `gemini-3.1-flash-lite`). The WAV format is supported by Gemini. A silent recording returns an empty transcript without a model request.

```json
{"transcript":"...","language":"hi","sample_mode":false}
```

`language` is `hi` for Hindi/Hinglish or `en` for English. The transcript preserves spoken words and does not translate Hindi/Hinglish. Without a key, the response is explicitly marked `sample_mode: true` and returns the included demonstration transcript; this is not transcription of the uploaded audio. Errors use a useful 4xx/5xx detail and never fall back to a sample when configured providers fail.

## `POST /api/extract`

JSON body: `{"transcript":"..."}`. Returns `context`, `emergency`, `items`, `questions`, and `sample_mode`. An action item contains `id`, `category`, `status` (`clear`, `unclear`, `missing`, `conflicting`), `source_phrase`, `display_text`, `spoken_text`, `date`, `time`, `amount`, and `risk`; unknown values are `null`. Gemini must return valid schema JSON, and every source phrase must appear in the transcript. Dates and ambiguous weekday choices are resolved in Python using Asia/Kolkata. Without `GEMINI_API_KEY`, a clearly labeled sample response is returned.

## `POST /api/answer`

JSON body: `{"transcript":"...","item_id":"...","answer":"...","extraction":{...}}`. `extraction` is optional for older clients. When provided, the backend updates only the targeted item, preserves all other items, and returns a directly selected date choice without another model call. Other clarification answers are evaluated against that item by Gemini. If omitted, the endpoint re-extracts from the combined transcript and answer. In sample mode, targeted answers use the supplied extraction and are explicitly marked as samples.

## `POST /api/correct`

JSON body: `{"extraction":{...},"item_id":"...","field":"date","value":"2026-11-30"}`. Updates only the requested item/field and returns both `extraction` and the previous `undo` extraction. Editable fields: `display_text`, `spoken_text`, `date`, `time`, `amount`, `source_phrase`, `status`.

## `POST /api/tts`

JSON body: `{"text":"...","language":"hi"}`. The client uses browser TTS first. If it has no suitable voice and `GEMINI_API_KEY` is configured, this endpoint returns `provider: "gemini"`, base64 WAV audio, and content type. Otherwise it returns `provider: "browser"` and `audio_base64: null`. A speech-generation error is returned as a retryable failure; the client continues to display the text.

## Configuration and privacy

`GEMINI_API_KEY` enables Gemini requests; `GEMINI_MODEL` defaults to `gemini-3.1-flash-lite`. Gemini 3.8 Flash-Lite TTS is used only when the browser has no suitable voice. Corrections remain targeted local field updates and return an undo snapshot. No transcript, audio, or key is written to logs or a database. Audio goes to Google for transcription, transcript text for extraction/answers, and speech text for server TTS only when needed. Google's free tier may use prompts, audio, and generated responses to improve its products and services; human reviewers may process some data. Do not send sensitive, confidential, or personal information. Provider/network/validation errors are returned as retryable failures, not replaced with sample output.

## Natural voice (`/api/tts`)

- Gemini speaks every read-back and question in a warm voice (default `Aoede`; set `GEMINI_TTS_VOICE`, e.g. `Leda`, `Sulafat` or `Achird`). The delivery style is sent as a separate style tag, never inside the spoken words; models that do not accept a style tag get the words alone.
- Each Gemini TTS model has its own small free daily quota, so four are tried in turn (`GEMINI_TTS_MODELS`, default `gemini-3.8-flash-tts, gemini-3.8-flash-lite-tts, gemini-3.1-flash-tts-preview, gemini-2.5-flash-preview-tts`). A model that answers 429 is skipped until its quota resets (midnight US Pacific).
- Every clip is cached on disk (`backend/.tts_cache`, gitignored), so a repeated line plays instantly and costs nothing.
- Audio far longer than its text (a model reading its instructions aloud) is rejected and retaken.
- Only if every model is out of quota does the app use the browser voice, choosing the most natural one installed (Google, Natural, Enhanced or Online voices first). For an unlimited natural voice, enable billing on the Gemini key.

## Deterministic layer, fallback chain and errors

Every `/api/extract` result passes through a Python layer (`backend/app/services/slots.py`, `hinglish.py`) before it is returned. Source phrases are still checked to be verbatim substrings of the transcript, before and after this layer.

- **Values from each task's own words.** Hindi/Hinglish numbers and money are normalised (`dedh` 1.5, `dhai sau` ₹250, `sawa do hazaar` ₹2,250, `saade teen sau` ₹350, `pandrah`, `pachaas`, Devanagari digits and words). Relative dates are resolved in Asia/Kolkata: `aaj`, `kal`/`parso` (tomorrow or day after when the verb looks ahead, yesterday when it looks back, otherwise asked with both choices), `N din baad`, `15 tarikh`, `20 December`, weekdays. `agle hafte` is vague and asked. Clock times need a part of day (`6 baje` alone is never guessed). A date the model copied from another task's words is cleared.
- **Conflicts.** Two different amounts, dates or times in one task's words set `status: "conflicting"` and ask with both values as `choices`; nothing is chosen silently.
- **Slot templates.** `medicine` (name, dose, timing, before/after food), `health` tests and appointments (date), `bank`/KYC (documents when something must be brought, deadline, amount for a money task), `government` (documents, deadline, amount for a money task), `school` (date, amount for fees), `garage` (amount for a cost, ready date otherwise). The first empty slot becomes a question with `slot` set, and a Hindi `spoken_prompt` for Hindi speakers. A model's own specific question is kept; a generic fallback question gives way to a slot question, or is dropped when every slot is filled. A clear item with an empty slot becomes `missing`. Questions are ordered medicine, health, bank, government, school, garage; at most five; one per item; duplicates removed.
- **Fallback chain.** Main model (`GEMINI_MODEL`) is retried once, then the second model (`GEMINI_FALLBACK_MODEL`, default `gemini-3.5-flash-lite`) is tried once. If both fail, `/api/extract` returns a rule-based result with `limited_mode: true` (items keep the person's own words, nothing is marked clear), `/api/answer` fills only a date, amount or time Python can read and otherwise keeps the words with the item (`limited_mode: true`), and `/api/ask` falls back to a word search (`limited_mode: true`). Transcription tries each audio segment on the main model twice, then the second model; a segment is never dropped.
- **Friendly, retryable errors.** Rate limits return `429` with `Retry-After: 30` ("The service is busy right now… Your words are saved."), timeouts return `504`, other provider failures `502`. `/api/extract` returns `422` for empty or off-topic speech (only fillers, noise markers or symbols). Transcription markers such as `[music]` or `(inaudible)` are removed.
