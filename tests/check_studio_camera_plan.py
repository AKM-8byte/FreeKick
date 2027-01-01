"""Validate two plan_cameras.gd outputs from matching real Studio batches."""
import json
import math
from pathlib import Path
import sys


def check(directory):
    manifest = json.loads((directory / "camera-plan.json").read_text())
    report = json.loads((directory / "report.json").read_text())
    assert manifest["rendered"] is False and manifest["method"] == "geometric_projection_only_no_occlusion"
    assert (manifest["target_width"], manifest["target_height"], manifest["target_fps"]) == (1080, 1920, 60)
    assert manifest["seed"] == report["seed"]
    assert [plan["shot_id"] for plan in manifest["plans"]] == [pick["id"] for pick in report["selected"]]
    for plan in manifest["plans"]:
        seconds = 0
        previous = None
        for segment in plan["segments"]:
            assert previous is None or math.isclose(previous, segment["from_s"], abs_tol=0.03)
            assert segment["from_s"] < segment["to_s"] and 0 < segment["speed"] <= 1
            previous = segment["to_s"]
            seconds += (segment["to_s"] - segment["from_s"]) / segment["speed"]
            candidates = segment["candidates"]
            assert {c["angle_index"] for c in candidates} == set(range(7))
            assert [c["score"] for c in candidates] == sorted((c["score"] for c in candidates), reverse=True)
            acceptable = [c for c in candidates if c["ball_safe"] >= 9 / 11]
            assert segment["selected"] == (acceptable or candidates)[0]
            assert segment["needs_reframe"] == (not acceptable)
            assert all(0 <= c["ball_safe"] <= c["ball_visible"] <= 1 and 0 <= c["score"] <= 100 for c in candidates)
        assert math.isclose(plan["duration_s"], seconds, abs_tol=1e-6)
        assert plan["ready_for_visual_review"] == (not any(s["needs_reframe"] for s in plan["segments"]))
    return manifest


if __name__ == "__main__":
    if len(sys.argv) != 3:
        raise SystemExit("Usage: python tests/check_studio_camera_plan.py DIR_A DIR_B")
    a, b = map(check, map(Path, sys.argv[1:]))
    assert a == b
    windows = [s for p in a["plans"] for s in p["segments"]]
    assert windows, "Expected at least one actual scored replay"
    print(f"PASS: {len(a['plans'])} replay plans, {len(windows)} windows, "
          f"{7 * len(windows)} candidate evaluations; identical on repeated pilot archives")
