"""Isolated native Movie Maker worker + strict MP4 verification, no publishing."""
import argparse
from fractions import Fraction
import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys

SIZE = (1080, 1920)
FPS = 60
ROOT = Path(__file__).resolve().parents[1]


def command(args, timeout=900, capture=False):
    return subprocess.run([str(x) for x in args], check=True, timeout=timeout,
                          stdout=subprocess.PIPE if capture else None)


def probe(path):
    value = json.loads(command(["ffprobe", "-v", "error", "-select_streams", "v:0",
        "-count_frames", "-show_entries", "stream=width,height,r_frame_rate,avg_frame_rate,nb_read_frames,codec_name",
        "-of", "json", path], capture=True).stdout)
    if len(value["streams"]) != 1:
        raise ValueError("Expected exactly one video stream")
    stream = value["streams"][0]
    if (stream["width"], stream["height"]) != SIZE or Fraction(stream["r_frame_rate"]) != FPS or Fraction(stream["avg_frame_rate"]) != FPS:
        raise ValueError("Expected native 1080x1920 at 60 FPS without upscale/resampling")
    if int(stream["nb_read_frames"]) < 1:
        raise ValueError("No frames decoded")
    return stream


def marker_bounds(raw):
    # Geometric worker emits full-screen magenta/cyan guards. Average each
    # whole frame; ordinary pitch frames must not be treated as marker frames.
    binary = command(["ffmpeg", "-v", "error", "-i", raw, "-map", "0:v:0",
        "-vf", "scale=1:1:flags=area,format=rgb24", "-an", "-f", "rawvideo", "pipe:1"], capture=True).stdout
    if len(binary) % 3:
        raise ValueError("Partial marker scan")
    colors = [tuple(binary[i:i+3]) for i in range(0, len(binary), 3)]
    begin = [i for i, (r, g, b) in enumerate(colors) if r > 215 and g < 35 and b > 215]
    end = [i for i, (r, g, b) in enumerate(colors) if r < 35 and g > 215 and b > 215]
    if not begin or not end or max(begin) >= min(end):
        raise ValueError("Missing ordered Movie Maker timeline markers")
    if begin != list(range(begin[0], begin[-1]+1)) or end != list(range(end[0], end[-1]+1)):
        raise ValueError("Ambiguous marker runs")
    return begin[-1]+1, end[0], len(colors)


def encode(raw, target, expected_frames):
    raw_probe = probe(raw)
    start, end, scanned = marker_bounds(raw)
    if scanned != int(raw_probe["nb_read_frames"]) or end - start != expected_frames:
        raise ValueError(f"Timeline mismatch: {end-start} captured frames, {expected_frames} planned")
    command(["ffmpeg", "-v", "error", "-n", "-i", raw, "-map", "0:v:0",
        "-vf", f"trim=start_frame={start}:end_frame={end},setpts=N/(60*TB)",
        "-an", "-r", "60", "-fps_mode", "cfr", "-video_track_timescale", "60000", "-c:v", "libx264", "-preset", "fast", "-crf", "18", "-pix_fmt", "yuv420p",
        "-movflags", "+faststart", target])
    result = probe(target)
    if int(result["nb_read_frames"]) != expected_frames or result["codec_name"] != "h264":
        raise ValueError("Encoded frame count or codec mismatch; do not publish")
    with target.open("rb") as fh:
        hasher = hashlib.sha256()
        for block in iter(lambda: fh.read(1024 * 1024), b""):
            hasher.update(block)
        digest = hasher.hexdigest()
    return {"start_frame": start, "end_frame_exclusive": end, "raw_frames": scanned,
            "encoded": result, "sha256": digest}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("batch", type=Path)
    parser.add_argument("shot", type=int)
    parser.add_argument("out", type=Path)
    parser.add_argument("--godot", default="godot")
    parser.add_argument("--dry-run", action="store_true", help="Sample archive only; no video")
    a = parser.parse_args()
    if a.shot < 1:
        parser.error("Positive shot ID required")
    if a.out.exists():
        parser.error("Choose a fresh output directory")
    if not (a.batch / "report.json").is_file() or not (a.batch / "camera-plan.json").is_file():
        parser.error("Batch report and camera-plan.json required")
    if not a.dry_run:
        if sys.platform.startswith("linux") and not (os.getenv("DISPLAY") or os.getenv("WAYLAND_DISPLAY")):
            parser.error("No graphical display: use --dry-run; a real output needs a display")
        if not all(shutil.which(c) for c in ("ffmpeg", "ffprobe")):
            parser.error("FFmpeg and ffprobe required")
    a.out.mkdir(parents=True)
    manifest = a.out.resolve() / "playback.json"
    raw = a.out.resolve() / "movie-maker.avi"
    godot = [a.godot, "--path", ROOT, "--script", "scripts/studio/render_replay.gd"]
    if a.dry_run:
        godot += ["--headless"]
    else:
        godot += ["--write-movie", raw, "--fixed-fps", str(FPS), "--resolution", "1080x1920", "--windowed"]
    godot += ["--", a.batch.resolve(), str(a.shot), manifest, "dry-run" if a.dry_run else "movie"]
    command(godot)
    result = json.loads(manifest.read_text())
    if result["dry_run"] != a.dry_run or result["shot_id"] != a.shot:
        raise ValueError("Playback manifest mismatch")
    if a.dry_run:
        print(f"Dry-run verified {result['expected_frames']} native pose samples; no video created.")
        return
    target = a.out.resolve() / "studio.mp4"
    verified = encode(raw, target, result["expected_frames"])
    (a.out / "encoding.json").write_text(json.dumps({"schema": 1, "shot_id": a.shot,
        "frame_metadata_verified": True, "visual_quality_reviewed": False,
        "audio": "no audio", **verified}, indent=2), encoding="utf-8")
    print(f"Frame metadata verified: {target}. Visual review remains required.")


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError, subprocess.SubprocessError, KeyError) as exc:
        raise SystemExit(f"Studio video stopped: {exc}") from None
