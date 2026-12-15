"""Score a swing against the pro reference for its stroke.

Two things are compared, both after each swing is found and time-normalized
(see ``swing_metrics``):

1. **Motion match**: the full curve of each body feature (elbow angles, knee
   bend, shoulder turn, wrist height...) through preparation, forward swing
   and follow-through, against the pro average at the same point of the swing.
2. **Key positions**: single numbers at the moments coaches look at, such as
   the shoulder turn at the end of the take-back or the elbow angle at
   contact. These drive the written feedback.

Every difference is divided by a tolerance before scoring. The tolerance
combines how much the pros themselves vary with a fixed floor, so that a
reference built from a few clips isn't impossibly strict. A difference of one
tolerance scores 80, two tolerances score 41.

``matchPercent`` = 60% motion match + 40% key positions.
"""
from __future__ import annotations

import json
import math
from pathlib import Path

import numpy as np

from swing_metrics import (
    FEATURES,
    FI,
    PHASE_SAMPLES,
    PHASES,
    SWEEP_DIRECTION,
    build_track,
    checkpoints,
    find_swings,
    frames_to_array,
    normalized_curves,
)

REFERENCE_DIR = Path(__file__).parent / "references"
SCORED_STROKES = ("fh", "bh")

# Smallest tolerance per feature, so a reference built from a handful of pro
# swings still allows normal variation between players.
FEATURE_FLOOR = {
    "hit_elbow": 15.0,
    "off_elbow": 20.0,
    "hit_shoulder": 15.0,
    "off_shoulder": 20.0,
    "knee_flex": 10.0,
    "separation": 12.0,
    "shoulder_turn": 15.0,
    "wrist_height": 0.3,
    "wrist_reach": 0.25,
}
FEATURE_WEIGHT = {
    "hit_elbow": 1.5,
    "off_elbow": 0.6,
    "hit_shoulder": 1.2,
    "off_shoulder": 0.6,
    "knee_flex": 1.0,
    "separation": 0.8,
    "shoulder_turn": 1.2,
    "wrist_height": 1.2,
    "wrist_reach": 1.0,
}

# Rough torso length (mid-shoulder to mid-hip) used to show distances in
# inches. Measurements are really in torso lengths; inches are an estimate.
TORSO_INCHES = 18.0

# Key positions: label, unit, tolerance floor, weight.
CHECKPOINTS = {
    "unit_turn": ("Shoulder turn (take-back)", "°", 12.0, 1.2),
    "knee_load": ("Knee bend (loading)", "°", 10.0, 1.0),
    "separation": ("Hip-shoulder separation", "°", 10.0, 0.8),
    "contact_elbow": ("Elbow angle at contact", "°", 15.0, 1.3),
    "contact_height": ("Contact height (vs hip)", "in", 0.3, 1.0),
    "contact_reach": ("Contact distance from body", "in", 0.25, 1.0),
    "finish_height": ("Follow-through height", "in", 0.3, 1.0),
}

# Feedback for the biggest gap, by key position and direction (user minus pro).
ADVICE = {
    ("unit_turn", -1): ("Short shoulder turn", "Turn your shoulders further on the take-back so your back starts to face the net."),
    ("unit_turn", 1): ("Over-rotated take-back", "Your shoulders turn further than the pros on the take-back. Keep the turn compact."),
    ("knee_load", 1): ("Not enough knee bend", "Bend your knees more as you load so the legs can drive the swing."),
    ("knee_load", -1): ("Sitting too low", "You bend lower than the pros. Load the legs, but stay balanced and athletic."),
    ("separation", -1): ("Hips and shoulders turn together", "Let the shoulders turn further than the hips on the take-back to store more power."),
    ("separation", 1): ("More coil than the pros", "Your shoulders turn much further than your hips. That stores power, but keep it controlled so you unwind on time."),
    ("contact_elbow", -1): ("Cramped elbow at contact", "Your hitting arm is more bent than the pros at contact. Give yourself room and extend through the ball."),
    ("contact_elbow", 1): ("Straighter arm at contact", "Your hitting arm is straighter than the reference at contact. Keep a relaxed bend."),
    ("contact_height", -1): ("Low contact", "You meet the ball lower than the pros. Move your feet to take the ball nearer waist height."),
    ("contact_height", 1): ("High contact", "You meet the ball higher than the pros. Move back or let the ball drop into your strike zone."),
    ("contact_reach", -1): ("Contact too close", "The ball is too close to your body at contact. Meet it further out in front."),
    ("contact_reach", 1): ("Reaching for the ball", "You reach further for the ball than the pros. Move your feet to get closer."),
    ("finish_height", -1): ("Short follow-through", "Finish higher: bring the racket up and over your shoulder."),
    ("finish_height", 1): ("Very high finish", "Your follow-through finishes higher than the reference. Swing through toward the target."),
}


def _score(z: float) -> float:
    """Distance in tolerances to a 0-100 score (1 -> 80, 2 -> 41)."""
    return 100.0 * math.exp(-0.5 * (z / 1.5) ** 2)


def _tolerance(std, floor):
    return np.sqrt(np.square(std) + floor ** 2)


def load_reference(stroke: str) -> dict | None:
    path = REFERENCE_DIR / f"{stroke}.json"
    if not path.exists():
        return None
    with open(path, encoding="utf-8") as f:
        return json.load(f)


def swing_measurements(frames: list[dict], width: int, height: int, stroke: str, hand: str):
    """Track and swings for one clip, for one handedness."""
    times, lm, cuts = frames_to_array(frames, width, height, hand=hand)
    track = build_track(times, lm, cuts)
    return track, find_swings(track, stroke)


def detect_hand(frames: list[dict], width: int, height: int, stroke: str) -> str:
    """Pick the racket hand: the one that makes the bigger sweep for this stroke.

    Ties (a two-handed backhand moves both hands together) go to right.
    """
    best = {}
    for hand in ("right", "left"):
        _, swings = swing_measurements(frames, width, height, stroke, hand)
        best[hand] = max((s.sweep for s in swings), default=0.0)
    return "left" if best["left"] > best["right"] * 1.2 else "right"


def _compare_curves(curves: np.ndarray, ref: dict) -> tuple[float, dict, dict]:
    mean = np.asarray(ref["mean"], dtype=float)
    std = np.asarray(ref["std"], dtype=float)
    floors = np.array([FEATURE_FLOOR[f] for f in FEATURES])
    z = (curves - mean) / _tolerance(std, floors)

    feature_scores = {}
    for name in FEATURES:
        col = z[:, FI[name]]
        col = col[~np.isnan(col)]
        if len(col):
            feature_scores[name] = _score(float(np.sqrt(np.mean(col ** 2))))
    total_w = sum(FEATURE_WEIGHT[n] for n in feature_scores)
    motion = sum(FEATURE_WEIGHT[n] * s for n, s in feature_scores.items()) / total_w if total_w else float("nan")

    phase_scores = {}
    weights = np.array([FEATURE_WEIGHT[f] for f in FEATURES])
    start = 0
    for phase, n in zip(PHASES, PHASE_SAMPLES):
        block = z[start:start + n]
        start += n
        per_feature = []
        for j in range(block.shape[1]):
            col = block[:, j][~np.isnan(block[:, j])]
            if len(col):
                per_feature.append((weights[j], _score(float(np.sqrt(np.mean(col ** 2))))))
        if per_feature:
            phase_scores[phase] = sum(w * s for w, s in per_feature) / sum(w for w, _ in per_feature)
    return motion, feature_scores, phase_scores


def _display(metric: str, value: float) -> float:
    unit = CHECKPOINTS[metric][1]
    if unit == "in":
        return value * TORSO_INCHES
    return value


def _compare_checkpoints(values: dict, ref: dict) -> list[dict]:
    out = []
    for metric, (label, unit, floor, weight) in CHECKPOINTS.items():
        r = ref["checkpoints"].get(metric)
        v = values.get(metric)
        if r is None or v is None or math.isnan(v) or r["mean"] is None:
            continue
        tol = float(_tolerance(r["std"], floor))
        delta = v - r["mean"]
        z = abs(delta) / tol
        shown_value, shown_ref = _display(metric, v), _display(metric, r["mean"])
        shown_delta = shown_value - shown_ref
        out.append({
            "id": metric,
            "label": label,
            "unit": unit,
            "value": round(shown_value, 2),
            "reference": round(shown_ref, 2),
            "delta": round(shown_delta, 1),
            "score": round(_score(z)),
            "z": z,
            "weight": weight,
            "direction": 1 if delta > 0 else -1,
        })
    return out


def score_swing(track, swing, ref: dict) -> dict:
    curves = normalized_curves(track, swing)
    motion, feature_scores, phase_scores = _compare_curves(curves, ref)
    metrics = _compare_checkpoints(checkpoints(track, swing), ref)

    total_w = sum(m["weight"] for m in metrics)
    positions = sum(m["weight"] * m["score"] for m in metrics) / total_w if total_w else float("nan")
    parts = [(0.6, motion), (0.4, positions)]
    parts = [(w, s) for w, s in parts if not math.isnan(s)]
    match = sum(w * s for w, s in parts) / sum(w for w, _ in parts) if parts else 0.0

    worst = max(metrics, key=lambda m: m["weight"] * m["z"], default=None)
    deviation = None
    if worst is not None and worst["z"] > 0.5:
        title, detail = ADVICE[(worst["id"], worst["direction"])]
        deviation = {"metric": worst["id"], "title": title, "detail": detail}
    for m in metrics:
        del m["z"], m["weight"], m["direction"]

    return {
        **swing.ms(track),
        "matchPercent": round(match),
        "motionScore": round(motion),
        "positionScore": round(positions) if not math.isnan(positions) else None,
        "phaseScores": {k: round(v) for k, v in phase_scores.items()},
        "featureScores": {k: round(v) for k, v in feature_scores.items()},
        "metrics": metrics,
        "largestDeviation": deviation,
    }


def score_clip(frames: list[dict], width: int, height: int, stroke: str, hand: str = "right") -> dict:
    """Score every swing in a clip. Returns the ``scoring`` part of /analyze."""
    ref = load_reference(stroke)
    if ref is None:
        return {"available": False, "reason": f"No pro reference for '{stroke}' yet.", "swings": []}
    if hand == "auto":
        # Careful: a right-hander's two-handed backhand looks just like a
        # left-hander's forehand, so prefer the player's known hand.
        hand = detect_hand(frames, width, height, stroke)
    elif hand not in ("right", "left"):
        hand = "right"

    track, swings = swing_measurements(frames, width, height, stroke, hand)
    result = {"available": True, "hand": hand, "referenceSwings": len(ref["sources"]), "swings": []}
    if not swings:
        other = "bh" if stroke == "fh" else "fh"
        _, other_swings = swing_measurements(frames, width, height, other, hand)
        names = {"fh": "forehand", "bh": "backhand"}
        result["reason"] = (
            f"This looks like a {names[other]}, not a {names[stroke]}."
            if other_swings and stroke in SWEEP_DIRECTION
            else "No full swing found. Film the whole swing from in front or behind, with the full body in frame."
        )
        return result

    scored = [score_swing(track, sw, ref) for sw in swings]
    result["swings"] = scored
    matches = [s["matchPercent"] for s in scored]
    result["matchPercent"] = round(float(np.mean(matches)))
    result["bestSwing"] = int(np.argmax(matches))
    result["consistency"] = round(max(0.0, 100.0 - 2.0 * float(np.std(matches)))) if len(matches) > 1 else None
    return result
