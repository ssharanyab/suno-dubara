# SunoDobara API

The backend is stateless and exposes JSON under `/api/`, except `/health`. Start it locally with `uvicorn app.main:app --app-dir backend --reload`. Uploads are limited to two minutes and 32 MiB. Audio is handled in memory/temp files and temporary files are removed after the request.

## `GET /health`

Returns `200 {"status":"ok"}` when the API process is ready. This does not verify third-party provider credentials.

## `POST /api/transcribe`

Multipart field `file`: WebM or WAV audio. Up to 120 seconds / 32 MiB. With `SARVAM_API_KEY`, audio is normalized and split into chunks shorter than 30 seconds; each chunk must transcribe successfully. Uses Sarvam `saaras:v4` in `codemix` mode.

```json
{"transcript":"...","language":"hi","sample_mode":false}
```

`language` is `hi` for Hindi/Hinglish or `en` for English. Without a key, the response is explicitly marked `sample_mode: true` and returns the included demonstration transcript; this is not transcription of the uploaded audio. Errors use a useful 4xx/5xx detail and never fall back to a sample when configured providers fail.

## `POST /api/extract`

JSON body: `{"transcript":"..."}`. Returns `context`, `emergency`, `items`, `questions`, and `sample_mode`. An action item contains `id`, `category`, `status` (`clear`, `unclear`, `missing`, `conflicting`), `source_phrase`, `display_text`, `spoken_text`, `date`, `time`, `amount`, and `risk`; unknown values are `null`. The configured LLM must return valid schema JSON, and every source phrase must appear in the transcript. With no `LLM_API_KEY` and `LLM_MODEL`, a clearly labeled sample response is returned.

## `POST /api/answer`

JSON body: `{"transcript":"...","item_id":"...","answer":"..."}`. Re-evaluates the source transcript with the supplied clarification. In sample mode it returns a labeled demonstration only.

## `POST /api/correct`

JSON body: `{"extraction":{...},"item_id":"...","field":"date","value":"2026-11-30"}`. Updates only the requested item/field and returns both `extraction` and the previous `undo` extraction. Editable fields: `display_text`, `spoken_text`, `date`, `time`, `amount`, `source_phrase`, `status`.

## `POST /api/tts`

JSON body: `{"text":"...","language":"hi"}`. With `SARVAM_API_KEY`, returns `provider: "sarvam"`, base64 WAV audio, and content type. Otherwise returns `provider: "browser"` and `audio_base64: null`; the client should use browser speech synthesis.

## Configuration and privacy

`SARVAM_API_KEY` enables Sarvam transcription and synthesis. `LLM_API_KEY`, `LLM_BASE_URL`, and `LLM_MODEL` enable OpenAI-compatible chat-completions extraction; set all three. No transcript, audio, or key is written to logs or a database. Audio is sent to configured providers only. Provider/network/validation errors are returned as retryable failures, not replaced with sample output.
