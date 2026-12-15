"""Build the pro reference swings in references/ from the pro clips.

    python build_references.py --videos C:\\Users\\you\\Downloads

Each source below is a pro clip. Every complete swing found in it is
time-normalized and averaged into references/<stroke>.json, which the server
compares user swings against. To make a reference stricter or fairer, add more
pro clips here and run the script again. The clips stay out of git; only the
small JSON summaries are committed.
"""
from __future__ import annotations

import argparse
import json
from pathlib import Path

import numpy as np

from pose import analyze_video
from scoring import REFERENCE_DIR
from swing_metrics import (
    FEATURES,
    PHASE_SAMPLES,
    build_track,
    checkpoints,
    find_swings,
    frames_to_array,
    normalized_curves,
)

# file, crop (left, top, right, bottom as fractions) or None, stroke, note.
# Swings listed in "skip" (0-based, in clip order) are left out.
SOURCES = [
    # Split screen: the bottom half replays the same swing, so only the top is used.
    {"file": "tennis_test2.mp4", "crop": (0.0, 0.055, 1.0, 0.535), "stroke": "fh",
     "note": "Pro forehand, front view, slow motion (top half of split screen)"},
    {"file": "tennis_test3.mp4", "crop": None, "stroke": "fh",
     "note": "Pro forehand, front-side view, slow motion"},
    {"file": "tennis_test4.mp4", "crop": None, "stroke": "bh",
     "note": "Pro two-handed backhand, front view, slow motion (two swings)"},
]


def _pose(video: Path, crop, cache_dir: Path) -> dict:
    """Pose for every frame of a clip (cached, since slow-motion clips are long)."""
    tag = "full" if crop is None else "_".join(f"{c:g}" for c in crop)
    cache = cache_dir / f"{video.stem}_{tag}.json"
    if cache.exists() and cache.stat().st_mtime > video.stat().st_mtime:
        return json.loads(cache.read_text())
    result = analyze_video(str(video), target_fps=30.0, max_frames=3000, crop=crop)
    cache_dir.mkdir(parents=True, exist_ok=True)
    cache.write_text(json.dumps(result))
    return result


def _stats(values: list[float]) -> dict:
    v = np.array([x for x in values if x is not None and not np.isnan(x)])
    if not len(v):
        return {"mean": None, "std": 0.0, "values": []}
    return {"mean": round(float(v.mean()), 3), "std": round(float(v.std()), 3),
            "values": [round(float(x), 3) for x in v]}


def build(videos: Path, cache_dir: Path) -> None:
    by_stroke: dict[str, dict] = {}
    for src in SOURCES:
        video = videos / src["file"]
        if not video.exists():
            print(f"Missing {video}, skipped")
            continue
        pose = _pose(video, src["crop"], cache_dir)
        w, h = pose["video"]["width"], pose["video"]["height"]
        times, lm, cuts = frames_to_array(pose["frames"], w, h, hand="right")
        track = build_track(times, lm, cuts)
        swings = find_swings(track, src["stroke"], allow_partial=True)
        bucket = by_stroke.setdefault(src["stroke"], {"curves": [], "points": [], "sources": []})
        for i, sw in enumerate(swings):
            if i in src.get("skip", ()):
                continue
            bucket["curves"].append(normalized_curves(track, sw))
            bucket["points"].append(checkpoints(track, sw))
            bucket["sources"].append({"clip": src["file"], "note": src["note"], **sw.ms(track)})
            print(f"{src['stroke']}: {src['file']} swing {i + 1}: {sw.ms(track)}")

    REFERENCE_DIR.mkdir(exist_ok=True)
    for stroke, b in by_stroke.items():
        curves = np.stack(b["curves"])
        with np.errstate(all="ignore"):
            mean = np.nanmean(curves, axis=0)
            std = np.nanstd(curves, axis=0)
        ref = {
            "stroke": stroke,
            "features": FEATURES,
            "phaseSamples": list(PHASE_SAMPLES),
            "sources": b["sources"],
            "mean": [[None if np.isnan(x) else round(float(x), 3) for x in row] for row in mean],
            "std": np.round(np.nan_to_num(std), 3).tolist(),
            "checkpoints": {k: _stats([p[k] for p in b["points"]]) for k in b["points"][0]},
        }
        out = REFERENCE_DIR / f"{stroke}.json"
        out.write_text(json.dumps(ref, indent=1))
        print(f"Wrote {out} from {len(b['curves'])} swings")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("--videos", type=Path, default=Path.home() / "Downloads",
                        help="folder holding the pro clips (default: your Downloads)")
    parser.add_argument("--cache", type=Path, default=Path(__file__).parent / "output" / "pose_cache")
    args = parser.parse_args()
    build(args.videos, args.cache)
