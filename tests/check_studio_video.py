"""Tests for real archive dry-run and obviously synthetic encoder fixture."""
import importlib.util
import json
from pathlib import Path
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[1]
spec = importlib.util.spec_from_file_location("studio_video", ROOT / "tools" / "studio_video.py")
studio = importlib.util.module_from_spec(spec)
spec.loader.exec_module(studio)


def verify_dry_run(manifest):
    d = json.loads(manifest.read_text())
    assert d["dry_run"] and not d["capture_attempted"] and not d["render_verified"]
    assert d["target_size"] == [1080, 1920] and d["fps"] == 60
    assert len(d["samples"]) == d["expected_frames"]
    assert abs(d["output_seconds"] - d["expected_frames"] / 60) < 1e-9
    for i, frame in enumerate(d["samples"]):
        assert frame["frame"] == i and abs(frame["time_s"] - i / 60) < 1e-9
        if i:
            assert frame["source_s"] >= d["samples"][i-1]["source_s"] - 0.04
    return d


def fixture(directory):
    raw = directory / "synthetic-only.avi"
    w, h = studio.SIZE
    palette = [(0,0,0), (255,0,255), (0,120,0), (15,155,5), (20,90,30), (0,255,255), (0,0,0)]
    proc = subprocess.Popen(["ffmpeg", "-v", "error", "-f", "rawvideo", "-pixel_format", "rgb24",
        "-video_size", f"{w}x{h}", "-framerate", "60", "-i", "pipe:0", "-c:v", "mjpeg", "-q:v", "3", str(raw)],
        stdin=subprocess.PIPE)
    for c in palette:
        proc.stdin.write(bytes(c) * (w*h))
    proc.stdin.close()
    assert proc.wait(timeout=30) == 0
    start,end,scanned = studio.marker_bounds(raw)
    assert (start,end,scanned) == (2,5,7)
    try:
        studio.encode(raw, directory / "must-not-exist.mp4", 4)
        assert False, "bad capture length accepted"
    except ValueError:
        assert not (directory / "must-not-exist.mp4").exists()
    result=studio.encode(raw,directory / "synthetic-only.mp4",3)
    assert result["encoded"]["nb_read_frames"] == "3"
    print("PASS: synthetic-only marker detection, wrong count rejection, H.264 encoding and ffprobe 1080x1920 60 FPS / 3 frames")


if __name__ == "__main__":
    if len(sys.argv) != 2:
        raise SystemExit("Usage: python tests/check_studio_video.py PATH_TO_DRY_RUN_MANIFEST")
    d=verify_dry_run(Path(sys.argv[1]))
    print(f"PASS: actual archive dry-run {d['expected_frames']} timestamped poses (no rendering)")
    with tempfile.TemporaryDirectory(prefix="studio-video-test-") as p:
        fixture(Path(p))
