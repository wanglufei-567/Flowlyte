#!/usr/bin/env python3
from __future__ import annotations

import argparse
import array
import math
import shutil
import subprocess
import sys
import wave
from pathlib import Path


ROOT = Path(__file__).resolve().parents[2]
APP_AUDIO_DIR = ROOT / "Sources/Flowlyte/Resources/Audio"
FFMPEG = shutil.which("ffmpeg")

SOURCE_MAP = {
    "_local/project-inputs/audio-sources/cafe-noise.mp3": "cafe",
    "_local/project-inputs/audio-sources/chimney-fire.wav": "fireplace",
    "_local/project-inputs/audio-sources/flowing-water.mp3": "stream",
    "_local/project-inputs/audio-sources/forest-bird.mp3": "forest",
    "_local/project-inputs/audio-sources/light-rain-in-a-field-of-bananas-trees.wav": "rain",
    "_local/project-inputs/audio-sources/my-room-and-its-noisy-fan.mp3": "fan",
    "_local/project-inputs/audio-sources/oceanwavescrushing.wav": "ocean",
    "_local/project-inputs/audio-sources/rain-and-thunder.mp3": "thunderstorm",
    "_local/project-inputs/audio-sources/wind-grass.mp3": "wind",
}

PROCESSING_SAMPLE_RATE = 44100
APP_SAMPLE_RATE = 22050
TARGET_SECONDS = 60.0
MIN_LOOP_SECONDS = 8.0
CROSSFADE_SECONDS = 3.0
EDGE_ANALYSIS_SECONDS = 0.5
EDGE_TRIM_RELATIVE_DB = -8.0
TARGET_MEDIAN_RMS_DBFS = -28.0
LIMIT_CEILING_DBFS = -1.0

TARGET_MEDIAN_RMS = 10 ** (TARGET_MEDIAN_RMS_DBFS / 20.0)
LIMIT_CEILING = 10 ** (LIMIT_CEILING_DBFS / 20.0)
EDGE_TRIM_RATIO = 10 ** (EDGE_TRIM_RELATIVE_DB / 20.0)


def run(command: list[str]) -> bytes:
    result = subprocess.run(command, stdout=subprocess.PIPE, stderr=subprocess.PIPE, check=False)
    if result.returncode != 0:
        stderr = result.stderr.decode("utf-8", errors="replace").strip()
        raise RuntimeError(f"Command failed: {' '.join(command)}\n{stderr}")
    return result.stdout


def run_with_input(command: list[str], input_data: bytes) -> bytes:
    result = subprocess.run(
        command,
        input=input_data,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        check=False,
    )
    if result.returncode != 0:
        stderr = result.stderr.decode("utf-8", errors="replace").strip()
        raise RuntimeError(f"Command failed: {' '.join(command)}\n{stderr}")
    return result.stdout


def require_ffmpeg() -> str:
    if not FFMPEG:
        raise SystemExit("ffmpeg is required for audio processing")
    return FFMPEG


def decode_source(path: Path) -> tuple[array.array, int]:
    raw = run([
        require_ffmpeg(),
        "-hide_banner",
        "-loglevel",
        "error",
        "-i",
        str(path),
        "-ac",
        "1",
        "-ar",
        str(PROCESSING_SAMPLE_RATE),
        "-f",
        "s16le",
        "pipe:1",
    ])
    samples = array.array("h")
    samples.frombytes(raw)
    if sys.byteorder != "little":
        samples.byteswap()
    return samples, PROCESSING_SAMPLE_RATE


def read_wav_i16(path: Path) -> tuple[array.array, int]:
    with wave.open(str(path), "rb") as input_file:
        channels = input_file.getnchannels()
        sample_width = input_file.getsampwidth()
        sample_rate = input_file.getframerate()
        raw = input_file.readframes(input_file.getnframes())
    if channels != 1 or sample_width != 2:
        raise RuntimeError(f"{path} must be mono 16-bit WAV after processing")
    samples = array.array("h")
    samples.frombytes(raw)
    if sys.byteorder != "little":
        samples.byteswap()
    return samples, sample_rate


def write_wav_i16(path: Path, samples: array.array, sample_rate: int) -> None:
    data = samples
    if sys.byteorder != "little":
        data = array.array("h", samples)
        data.byteswap()
    with wave.open(str(path), "wb") as output:
        output.setnchannels(1)
        output.setsampwidth(2)
        output.setframerate(sample_rate)
        output.writeframes(data.tobytes())


def rms(samples: array.array) -> float:
    if not samples:
        return 0.0
    return math.sqrt(sum(sample * sample for sample in samples) / len(samples)) / 32768.0


def dbfs(value: float) -> float:
    return 20 * math.log10(max(value, 1e-9))


def peak(samples: array.array) -> float:
    if not samples:
        return 0.0
    return max(abs(sample) for sample in samples) / 32768.0


def window_rms(samples: array.array, sample_rate: int, seconds: float) -> list[float]:
    window = max(1, int(sample_rate * seconds))
    return [
        rms(samples[index:index + window])
        for index in range(0, max(0, len(samples) - window + 1), window)
    ]


def median_window_rms(samples: array.array, sample_rate: int, seconds: float = 0.5) -> float:
    windows = sorted(window_rms(samples, sample_rate, seconds))
    if not windows:
        return rms(samples)
    midpoint = len(windows) // 2
    if len(windows) % 2:
        return windows[midpoint]
    return (windows[midpoint - 1] + windows[midpoint]) / 2


def trim_quiet_edges(samples: array.array, sample_rate: int) -> tuple[array.array, int, int, dict[str, float | bool]]:
    window = max(1, int(sample_rate * EDGE_ANALYSIS_SECONDS))
    window_count = len(samples) // window
    if window_count < 4:
        return samples, 0, len(samples), {
            "edge_trimmed": False,
            "edge_trim_start_sec": 0.0,
            "edge_trim_end_sec": len(samples) / sample_rate,
            "edge_trim_threshold_dbfs": dbfs(0),
        }

    windows = [
        rms(samples[index * window:(index + 1) * window])
        for index in range(window_count)
    ]
    sorted_windows = sorted(windows)
    midpoint = len(sorted_windows) // 2
    median = sorted_windows[midpoint] if len(sorted_windows) % 2 else (sorted_windows[midpoint - 1] + sorted_windows[midpoint]) / 2
    threshold = median * EDGE_TRIM_RATIO

    start_window = 0
    end_window = window_count
    while start_window < end_window - 1 and windows[start_window] < threshold:
        start_window += 1
    while end_window > start_window + 1 and windows[end_window - 1] < threshold:
        end_window -= 1

    start = start_window * window
    end = end_window * window
    min_frames = int(MIN_LOOP_SECONDS * sample_rate)
    if end - start < min_frames:
        return samples, 0, len(samples), {
            "edge_trimmed": False,
            "edge_trim_start_sec": 0.0,
            "edge_trim_end_sec": len(samples) / sample_rate,
            "edge_trim_threshold_dbfs": dbfs(threshold),
        }

    trimmed = start > 0 or end < len(samples)
    return samples[start:end], start, end, {
        "edge_trimmed": trimmed,
        "edge_trim_start_sec": start / sample_rate,
        "edge_trim_end_sec": end / sample_rate,
        "edge_trim_threshold_dbfs": dbfs(threshold),
    }


def boundary_diff(samples: array.array, start: int, end: int, sample_rate: int, seconds: float = 0.5) -> float:
    window = min(int(sample_rate * seconds), max(1, (end - start) // 3))
    if window <= 96:
        return 1.0
    tail_start = end - window
    total = 0.0
    count = 0
    for offset in range(0, window, 96):
        total += abs(samples[start + offset] - samples[tail_start + offset]) / 32768.0
        count += 1
    return total / max(count, 1)


def zero_candidates(samples: array.array, index: int, sample_rate: int) -> list[int]:
    radius = int(sample_rate * 0.35)
    low = max(1, index - radius)
    high = min(len(samples) - 1, index + radius)
    candidates: list[tuple[float, int]] = []
    previous = samples[low - 1]
    for cursor in range(low, high):
        current = samples[cursor]
        if (previous <= 0 < current) or (previous >= 0 > current) or current == 0:
            score = abs(current) / 32768.0 + abs(cursor - index) / max(radius, 1) * 0.02
            candidates.append((score, cursor))
        previous = current
    candidates.sort()
    return [cursor for _, cursor in candidates[:80]] or [index]


def choose_segment(samples: array.array, sample_rate: int) -> tuple[int, int, dict[str, float | bool]]:
    duration = len(samples) / sample_rate
    if duration <= TARGET_SECONDS:
        return 0, len(samples), {
            "source_duration_sec": duration,
            "selected_duration_sec": duration,
            "loop_start_sec": 0.0,
            "loop_end_sec": duration,
            "source_shorter_than_target": True,
        }

    desired_frames = int(TARGET_SECONDS * sample_rate)
    margin_seconds = 8.0 if duration >= 90 else 4.0
    start_min = int(margin_seconds * sample_rate)
    start_max = len(samples) - desired_frames - int(margin_seconds * sample_rate)
    if start_max < start_min:
        start_min = 0
        start_max = len(samples) - desired_frames

    rms_windows = window_rms(samples, sample_rate, 0.5)
    prefix = [0.0]
    prefix_squared = [0.0]
    for value in rms_windows:
        prefix.append(prefix[-1] + value)
        prefix_squared.append(prefix_squared[-1] + value * value)

    def rms_variability(start: int, end: int) -> float:
        first = max(0, int(start / sample_rate / 0.5))
        last = min(len(rms_windows), max(first + 1, int(end / sample_rate / 0.5)))
        count = max(1, last - first)
        mean = (prefix[last] - prefix[first]) / count
        variance = max(0.0, (prefix_squared[last] - prefix_squared[first]) / count - mean * mean)
        return math.sqrt(variance)

    best: tuple[float, int, int, float, float] | None = None
    step = max(1, int(sample_rate * 0.5))
    for start in range(start_min, start_max + 1, step):
        end = start + desired_frames
        boundary_score = boundary_diff(samples, start, end, sample_rate)
        variability = rms_variability(start, end)
        score = boundary_score * 6.0 + variability * 1.8
        if best is None or score < best[0]:
            best = (score, start, end, boundary_score, variability)

    if best is None:
        return 0, len(samples), {"source_duration_sec": duration, "selected_duration_sec": duration}

    _, rough_start, rough_end, rough_boundary, variability = best
    refined: tuple[float, int, int, float] | None = None
    for start in zero_candidates(samples, rough_start, sample_rate):
        for end in zero_candidates(samples, rough_end, sample_rate):
            if end - start < sample_rate * MIN_LOOP_SECONDS:
                continue
            boundary_score = boundary_diff(samples, start, end, sample_rate, seconds=0.25)
            click_score = (abs(samples[start]) + abs(samples[end - 1])) / 32768.0
            duration_penalty = abs((end - start) - desired_frames) / sample_rate * 0.005
            score = boundary_score * 7.0 + click_score * 0.3 + duration_penalty
            if refined is None or score < refined[0]:
                refined = (score, start, end, boundary_score)

    if refined is None:
        start, end, refined_boundary = rough_start, rough_end, rough_boundary
    else:
        _, start, end, refined_boundary = refined

    return start, end, {
        "source_duration_sec": duration,
        "selected_duration_sec": (end - start) / sample_rate,
        "loop_start_sec": start / sample_rate,
        "loop_end_sec": end / sample_rate,
        "rough_boundary_score": rough_boundary,
        "refined_boundary_score": refined_boundary,
        "rms_variability_score": variability,
        "source_shorter_than_target": False,
    }


def clamp_i16(value: float) -> int:
    return max(-32768, min(32767, int(round(value))))


def crossfade_tail_to_head(samples: array.array, sample_rate: int) -> tuple[array.array, float]:
    output = array.array("h", samples)
    fade_frames = min(int(sample_rate * CROSSFADE_SECONDS), max(128, len(output) // 6))
    if fade_frames * 2 >= len(output):
        fade_frames = max(1, len(output) // 8)
    for index in range(fade_frames):
        t = (index + 1) / fade_frames
        tail_weight = math.cos(t * math.pi / 2)
        head_weight = math.sin(t * math.pi / 2)
        tail_index = len(output) - fade_frames + index
        output[tail_index] = clamp_i16(output[tail_index] * tail_weight + output[index] * head_weight)
    return output, fade_frames / sample_rate


def endpoint_match(samples: array.array, sample_rate: int) -> array.array:
    output = array.array("h", samples)
    if len(output) < 4:
        return output
    ceiling_sample = int(round(LIMIT_CEILING * 32767))
    for index, sample in enumerate(output):
        output[index] = max(-ceiling_sample, min(ceiling_sample, sample))
    fade_frames = min(int(sample_rate * 0.03), max(32, len(output) // 200))
    delta = output[-1] - output[0]
    for index in range(fade_frames):
        sample_index = len(output) - fade_frames + index
        t = (index + 1) / fade_frames
        output[sample_index] = max(
            -ceiling_sample,
            min(ceiling_sample, clamp_i16(output[sample_index] - delta * t)),
        )
    output[-1] = max(-ceiling_sample, min(ceiling_sample, output[0]))
    return output


def normalize_switching_volume(samples: array.array, sample_rate: int) -> tuple[array.array, dict[str, float | bool]]:
    before_median = median_window_rms(samples, sample_rate)
    gain = TARGET_MEDIAN_RMS / max(before_median, 1e-9)
    ceiling_sample = int(round(LIMIT_CEILING * 32767))
    output = array.array("h")
    limited = 0
    for sample in samples:
        value = int(round(sample * gain))
        if value > ceiling_sample:
            value = ceiling_sample
            limited += 1
        elif value < -ceiling_sample:
            value = -ceiling_sample
            limited += 1
        output.append(value)
    total = max(1, len(samples))
    return output, {
        "normalization": True,
        "normalization_target_median_rms_dbfs": TARGET_MEDIAN_RMS_DBFS,
        "normalization_input_median_rms_dbfs": dbfs(before_median),
        "normalization_gain_db": dbfs(gain),
        "limit_ceiling_dbfs": LIMIT_CEILING_DBFS,
        "limited_sample_ratio": limited / total,
        "limiting": limited > 0,
    }


def samples_to_little_endian_bytes(samples: array.array) -> bytes:
    data = samples
    if sys.byteorder != "little":
        data = array.array("h", samples)
        data.byteswap()
    return data.tobytes()


def write_app_asset(samples: array.array, sample_rate: int, app_path: Path) -> tuple[array.array, int]:
    raw = run_with_input([
        require_ffmpeg(),
        "-y",
        "-hide_banner",
        "-loglevel",
        "error",
        "-f",
        "s16le",
        "-ac",
        "1",
        "-ar",
        str(sample_rate),
        "-i",
        "pipe:0",
        "-ac",
        "1",
        "-ar",
        str(APP_SAMPLE_RATE),
        "-sample_fmt",
        "s16",
        "-f",
        "s16le",
        "pipe:1",
    ], samples_to_little_endian_bytes(samples))
    app_samples = array.array("h")
    app_samples.frombytes(raw)
    if sys.byteorder != "little":
        app_samples.byteswap()
    app_samples = endpoint_match(app_samples, APP_SAMPLE_RATE)
    write_wav_i16(app_path, app_samples, APP_SAMPLE_RATE)
    return app_samples, APP_SAMPLE_RATE


def process_one(source: Path, output_name: str) -> dict[str, float | str | bool]:
    samples, sample_rate = decode_source(source)
    source_duration = len(samples) / sample_rate
    trimmed_samples, trim_start, _, trim_info = trim_quiet_edges(samples, sample_rate)
    start, end, info = choose_segment(trimmed_samples, sample_rate)
    loop, crossfade_seconds = crossfade_tail_to_head(trimmed_samples[start:end], sample_rate)
    normalized, volume_info = normalize_switching_volume(loop, sample_rate)
    finalized = endpoint_match(normalized, sample_rate)

    app_path = APP_AUDIO_DIR / f"{output_name}.wav"
    app_samples, app_sample_rate = write_app_asset(finalized, sample_rate, app_path)

    return {
        **info,
        **trim_info,
        "name": output_name,
        "source": str(source.relative_to(ROOT)),
        "source_duration_sec": source_duration,
        "trimmed_duration_sec": len(trimmed_samples) / sample_rate,
        "loop_start_sec": (trim_start + start) / sample_rate,
        "loop_end_sec": (trim_start + end) / sample_rate,
        "app_output": str(app_path.relative_to(ROOT)),
        "app_format": f"{APP_SAMPLE_RATE} Hz mono Int16 WAV",
        "crossfade_sec": crossfade_seconds,
        **volume_info,
        "compression": False,
        "special_processing": False,
        "final_app_duration_sec": len(app_samples) / app_sample_rate,
        "final_app_rms_dbfs": dbfs(rms(app_samples)),
        "final_app_peak_dbfs": dbfs(peak(app_samples)),
        "final_app_boundary_jump": abs(app_samples[-1] - app_samples[0]) / 32768.0,
    }


def main() -> int:
    parser = argparse.ArgumentParser(description="Process source recordings into loopable Flowlyte audio assets.")
    parser.add_argument("--source", choices=sorted(SOURCE_MAP.values()), help="Process only one output asset name")
    parser.add_argument("--dry-run", action="store_true", help="Validate inputs and print the processing plan")
    args = parser.parse_args()

    require_ffmpeg()
    APP_AUDIO_DIR.mkdir(parents=True, exist_ok=True)

    selected = {
        source: name
        for source, name in SOURCE_MAP.items()
        if args.source is None or name == args.source
    }
    missing = [source for source in selected if not (ROOT / source).exists()]
    if missing:
        raise SystemExit("Missing source files:\n" + "\n".join(missing))

    if args.dry_run:
        for source, name in selected.items():
            print(f"{source} -> {APP_AUDIO_DIR.relative_to(ROOT)}/{name}.wav")
        return 0

    for source, name in selected.items():
        item = process_one(ROOT / source, name)
        print(
            f"{name:12s} {item['final_app_duration_sec']:6.2f}s "
            f"rms={item['final_app_rms_dbfs']:6.2f}dBFS "
            f"peak={item['final_app_peak_dbfs']:6.2f}dBFS"
        )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
