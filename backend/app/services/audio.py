import array
import math
import re
import subprocess
import sys
import tempfile
import wave
from pathlib import Path

from fastapi import HTTPException


def chunk_ranges(duration: float, silence_points: list[float], limit: float = 28.0) -> list[tuple[float, float]]:
    if duration <= 0 or duration > 120:
        raise ValueError("Audio duration must be greater than zero and at most 120 seconds.")
    ranges: list[tuple[float, float]] = []
    start = 0.0
    while duration - start > limit:
        candidates = [point for point in silence_points if start + 8 < point <= start + limit]
        end = min(candidates, key=lambda point: abs(point - (start + 24))) if candidates else start + limit
        ranges.append((start, end - start))
        start = end
    ranges.append((start, duration - start))
    return ranges


def _run(command: list[str]) -> str:
    try:
        result = subprocess.run(command, capture_output=True, text=True, check=False)
    except FileNotFoundError as exc:
        raise HTTPException(503, "Audio processing is unavailable; please try again later.") from exc
    if result.returncode:
        raise HTTPException(422, "The audio could not be decoded. Please try recording it again.")
    return result.stderr + result.stdout


def prepare_audio_chunks(data: bytes, filename: str) -> list[tuple[bytes, str]]:
    with tempfile.TemporaryDirectory(prefix="suno-audio-") as directory:
        source = Path(directory) / (Path(filename).suffix.lstrip(".") or "upload")
        normalized = Path(directory) / "normalized.wav"
        source.write_bytes(data)
        _run(["ffmpeg", "-nostdin", "-y", "-i", str(source), "-ac", "1", "-ar", "16000", str(normalized)])
        probe = _run([
            "ffprobe", "-v", "error", "-show_entries", "format=duration",
            "-of", "default=noprint_wrappers=1:nokey=1", str(normalized),
        ])
        try:
            duration = float(probe.strip())
        except ValueError as exc:
            raise HTTPException(422, "Could not determine audio duration.") from exc
        if not _has_audio_activity(normalized):
            return []
        try:
            ranges = chunk_ranges(duration, _silence_points(normalized))
        except ValueError as exc:
            raise HTTPException(413, str(exc)) from exc
        chunks = []
        for index, (start, length) in enumerate(ranges):
            output = Path(directory) / f"part-{index}.wav"
            _run([
                "ffmpeg", "-nostdin", "-y", "-ss", str(start), "-i", str(normalized),
                "-t", str(length), "-ac", "1", "-ar", "16000", str(output),
            ])
            chunks.append((output.read_bytes(), f"part-{index}.wav"))
        return chunks


def _has_audio_activity(path: Path) -> bool:
    with wave.open(str(path), "rb") as audio:
        sample_rate = audio.getframerate()
        if audio.getsampwidth() != 2 or audio.getnchannels() != 1:
            return True
        samples = array.array("h")
        samples.frombytes(audio.readframes(audio.getnframes()))
    if sys.byteorder != "little":
        samples.byteswap()

    frame_size = max(1, sample_rate // 50)
    threshold = 32768 * 10 ** (-42 / 20)
    active_samples = 0
    for offset in range(0, len(samples), frame_size):
        frame = samples[offset : offset + frame_size]
        if not frame:
            continue
        rms = math.sqrt(sum(sample * sample for sample in frame) / len(frame))
        if rms >= threshold:
            active_samples += len(frame)
    return active_samples >= sample_rate // 10


def _silence_points(path: Path) -> list[float]:
    result = subprocess.run(
        ["ffmpeg", "-nostdin", "-i", str(path), "-af", "silencedetect=noise=-35dB:d=0.35", "-f", "null", "-"],
        capture_output=True,
        text=True,
        check=False,
    )
    if result.returncode:
        return []
    return [float(value) for value in re.findall(r"silence_start:\s*([0-9.]+)", result.stderr)]
