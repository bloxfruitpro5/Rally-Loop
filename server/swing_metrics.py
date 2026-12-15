"""Turn pose frames into swing features: find each swing and its phases.

Everything here works on the ``frames`` list that ``pose.analyze_video``
returns. Positions are scaled back to pixels, then measured in torso lengths
(mid-shoulder to mid-hip), so the numbers don't depend on how far the camera
is from the player.

A swing is split at three moments:

* ``backswing``: the racket hand is as far back as it goes (end of the take-back)
* ``contact``: the racket hand reaches 75% of its top speed, which lines up
  with ball contact in the pro clips (the hand keeps speeding up just after)
* ``finish``: the hand has swept as far across the body as it goes

``start`` is where the take-back begins. The four moments give three phases
(preparation, forward swing, follow-through) that are stretched to a fixed
number of samples, so a slow-motion pro swing and a real-time swing line up.
"""
from __future__ import annotations

import math
from dataclasses import dataclass

import numpy as np

from pose import IDX

# Feature names, in column order. "hit" is the racket hand's side, "off" the
# other side. For a left-hander the body is mirrored first, so "hit" is always
# comparable with a right-handed reference.
FEATURES = [
    "hit_elbow",      # elbow angle of the racket arm, degrees (180 = straight)
    "off_elbow",      # elbow angle of the other arm
    "hit_shoulder",   # angle between racket upper arm and torso side
    "off_shoulder",
    "knee_flex",      # mean of both knee angles (lower = more bent)
    "separation",     # shoulder turn minus hip turn, degrees
    "shoulder_turn",  # how far the shoulders are turned away from the camera, 0 to 90
    "wrist_height",   # racket wrist above mid-hip, torso lengths
    "wrist_reach",    # racket wrist distance from its shoulder, torso lengths
]
FI = {name: i for i, name in enumerate(FEATURES)}

# Samples per phase after time-normalising a swing.
PHASE_SAMPLES = (20, 15, 15)  # preparation, forward swing, follow-through
PHASES = ("preparation", "forward", "follow")


def _mirror_index(name: str) -> str:
    if name.startswith("left_"):
        return "right_" + name[5:]
    if name.startswith("right_"):
        return "left_" + name[6:]
    return name


# MediaPipe index order with left and right swapped (for left-handers).
_MIRROR = [IDX[_mirror_index(n)] for n in sorted(IDX, key=IDX.get)]


def frames_to_array(frames: list[dict], width: int, height: int, hand: str = "right"):
    """Frame times (ms), landmarks as an array (n_frames, 33, 4) with x, y, z in
    pixels and visibility, and the camera-cut flag of each frame.

    Frames without a pose are NaN. For ``hand="left"`` the body is mirrored
    (left/right swapped, x flipped) so it matches a right-handed reference.
    """
    out = np.full((len(frames), 33, 4), np.nan)
    times = np.array([f["tMs"] for f in frames], dtype=float)
    cuts = np.array([bool(f.get("cut")) for f in frames])
    for i, f in enumerate(frames):
        lms = f.get("landmarks")
        if not lms:
            continue
        a = np.asarray(lms, dtype=float)
        out[i, :, 0] = a[:, 0] * width
        out[i, :, 1] = a[:, 1] * height
        # MediaPipe's z uses roughly the same scale as x.
        out[i, :, 2] = a[:, 2] * width
        out[i, :, 3] = a[:, 3]
    if hand == "left":
        out = out[:, _MIRROR, :]
        out[:, :, 0] = -out[:, :, 0]
    return times, out, cuts


def _fill_gaps(a: np.ndarray, max_gap: int = 4) -> np.ndarray:
    """Linearly fill short runs of NaN frames along axis 0."""
    a = a.copy()
    n = a.shape[0]
    flat = a.reshape(n, -1)
    valid = ~np.isnan(flat[:, 0])
    idx = np.arange(n)
    if valid.sum() < 2:
        return a
    for col in range(flat.shape[1]):
        flat[~valid, col] = np.interp(idx[~valid], idx[valid], flat[valid, col])
    # Put the NaNs back for gaps that are too long to trust.
    run = 0
    for i in range(n + 1):
        if i < n and not valid[i]:
            run += 1
            continue
        if run > max_gap:
            flat[i - run:i] = np.nan
        run = 0
    # Leading/trailing gaps were extrapolated flat by np.interp; drop them.
    first, last = np.argmax(valid), n - 1 - np.argmax(valid[::-1])
    flat[:first] = np.nan
    flat[last + 1:] = np.nan
    return flat.reshape(a.shape)


def _smooth(a: np.ndarray, k: int) -> np.ndarray:
    """Centered moving average along axis 0 (k odd), NaN-aware at the edges."""
    if k <= 1:
        return a
    pad = k // 2
    out = np.full_like(a, np.nan)
    for i in range(a.shape[0]):
        win = a[max(0, i - pad): i + pad + 1]
        with np.errstate(all="ignore"):
            if np.isnan(a[i]).all():
                continue
            out[i] = np.nanmean(win, axis=0)
    return out


def _angle(a, b, c):
    """Angle ABC in degrees for arrays of 2D points (n, 2)."""
    v1, v2 = a - b, c - b
    n1 = np.linalg.norm(v1, axis=-1)
    n2 = np.linalg.norm(v2, axis=-1)
    with np.errstate(all="ignore"):
        cos = np.sum(v1 * v2, axis=-1) / (n1 * n2)
    return np.degrees(np.arccos(np.clip(cos, -1, 1)))


def _turn(width_ratio: np.ndarray, square_ratio: float) -> np.ndarray:
    """Turn of a left-right body line, 0 (square to camera) to 90 (side on).

    A shoulder or hip line looks shorter as the body turns away from the
    camera, so the turn is arccos(seen width / width when square). Widths are
    in torso lengths. MediaPipe's depth (z) was too noisy for this.
    """
    return np.degrees(np.arccos(np.clip(width_ratio / square_ratio, 0.0, 1.0)))


# Shoulder and hip widths (in torso lengths) when square to the camera. A clip
# where the player never squares up uses these instead of its own widest frame.
SQUARE_SHOULDERS = 0.6
SQUARE_HIPS = 0.38


@dataclass
class Track:
    """Per-frame body measurements for one clip."""

    times: np.ndarray        # ms
    torso: np.ndarray        # torso length in px per frame
    hip_center: np.ndarray   # (n, 2) px
    wrist: np.ndarray        # (n, 2) racket wrist px
    speed: np.ndarray        # racket wrist speed relative to hips, torso lengths / s
    base: np.ndarray         # (n, len(FEATURES)) features
    valid: np.ndarray        # bool, frame has a usable pose
    hip_dx: np.ndarray       # off-side hip x minus racket-side hip x, px
    cuts: np.ndarray         # bool, camera cut just before this frame


def build_track(times: np.ndarray, lm: np.ndarray, cuts: np.ndarray | None = None) -> Track:
    lm = _fill_gaps(lm)
    n = len(times)
    fps = 1000.0 / np.median(np.diff(times)) if n > 1 else 15.0
    lm = _smooth(lm, 3 if fps < 20 else 5)

    def p(name, dims=2):
        return lm[:, IDX[name], :dims]

    sh_c = (p("left_shoulder") + p("right_shoulder")) / 2
    hip_c = (p("left_hip") + p("right_hip")) / 2
    torso = np.linalg.norm(sh_c - hip_c, axis=1)

    f = np.full((n, len(FEATURES)), np.nan)
    f[:, FI["hit_elbow"]] = _angle(p("right_shoulder"), p("right_elbow"), p("right_wrist"))
    f[:, FI["off_elbow"]] = _angle(p("left_shoulder"), p("left_elbow"), p("left_wrist"))
    f[:, FI["hit_shoulder"]] = _angle(p("right_elbow"), p("right_shoulder"), p("right_hip"))
    f[:, FI["off_shoulder"]] = _angle(p("left_elbow"), p("left_shoulder"), p("left_hip"))
    f[:, FI["knee_flex"]] = (
        _angle(p("left_hip"), p("left_knee"), p("left_ankle"))
        + _angle(p("right_hip"), p("right_knee"), p("right_ankle"))
    ) / 2
    sh_w = np.linalg.norm(p("right_shoulder") - p("left_shoulder"), axis=1) / torso
    hip_w = np.linalg.norm(p("right_hip") - p("left_hip"), axis=1) / torso
    with np.errstate(all="ignore"):
        sh_sq = max(SQUARE_SHOULDERS, float(np.nanpercentile(sh_w, 95)))
        hip_sq = max(SQUARE_HIPS, float(np.nanpercentile(hip_w, 95)))
    sh_turn = _turn(sh_w, sh_sq)
    f[:, FI["shoulder_turn"]] = sh_turn
    f[:, FI["separation"]] = sh_turn - _turn(hip_w, hip_sq)
    wrist = p("right_wrist")
    f[:, FI["wrist_height"]] = (hip_c[:, 1] - wrist[:, 1]) / torso
    f[:, FI["wrist_reach"]] = np.linalg.norm(wrist - p("right_shoulder"), axis=1) / torso

    # Wrist speed relative to the hips, so running to the ball doesn't count.
    rel = (wrist - hip_c) / torso[:, None]
    dt = np.gradient(times) / 1000.0
    speed = np.linalg.norm(np.gradient(rel, axis=0), axis=1) / dt

    valid = ~np.isnan(f).any(axis=1) & ~np.isnan(speed) & (torso > 0)
    hip_dx = p("left_hip")[:, 0] - p("right_hip")[:, 0]
    if cuts is None:
        cuts = np.zeros(n, bool)
    return Track(times, torso, hip_c, wrist, speed, f, valid, hip_dx, cuts)


@dataclass
class Swing:
    start: int
    backswing: int
    contact: int
    finish: int
    sweep: float  # how far the hand swept across the body, torso lengths

    def ms(self, track: Track) -> dict:
        t = track.times
        return {
            "startMs": int(t[self.start]),
            "backswingMs": int(t[self.backswing]),
            "contactMs": int(t[self.contact]),
            "finishMs": int(t[self.finish]),
        }


def _segments(track: Track) -> list[tuple[int, int]]:
    """Runs of usable frames, split at camera cuts (sudden jumps in the body)."""
    segs, start = [], None
    n = len(track.times)
    for i in range(n):
        ok = track.valid[i]
        if ok and start is not None and track.cuts[i]:
            segs.append((start, i - 1))
            start = i
            continue
        if ok and start is not None and i > 0 and track.valid[i - 1]:
            jump = np.linalg.norm(track.hip_center[i] - track.hip_center[i - 1]) / track.torso[i - 1]
            scale = track.torso[i] / track.torso[i - 1]
            if jump > 0.6 or not 0.8 < scale < 1.25:
                segs.append((start, i - 1))
                start = i
                continue
        if ok and start is None:
            start = i
        if not ok and start is not None:
            segs.append((start, i - 1))
            start = None
    if start is not None:
        segs.append((start, n - 1))
    return [(a, b) for a, b in segs if b - a >= 4]


# A forehand sweeps the racket hand from the racket side of the body across to
# the other side; a backhand sweeps the other way.
SWEEP_DIRECTION = {"fh": 1, "bh": -1}


def _sweep_signal(track: Track, a: int, b: int) -> np.ndarray:
    """Racket wrist position across the body, in torso lengths.

    Positive is toward the off side. Seen from the front or from behind, a
    forehand makes this rise steeply and a backhand makes it fall, whatever
    the camera angle, because it is measured along the player's own hip line.
    """
    # Hips square to the camera give the widest, most trustworthy hip line, so
    # a plain sum (not a median) lets those frames decide.
    side = np.sign(np.nansum(track.hip_dx[a:b + 1])) or 1.0
    u = (track.wrist[a:b + 1, 0] - track.hip_center[a:b + 1, 0]) / track.torso[a:b + 1]
    return u * side


def _pivots(u: np.ndarray, reverse: float) -> list[int]:
    """Turning points of ``u``: a move back of more than ``reverse`` ends a run."""
    if len(u) < 2:
        return []
    piv = [0]
    ext = 0
    direction = 0
    for i in range(1, len(u)):
        if direction >= 0 and u[i] > u[ext]:
            ext = i
            if direction == 0 and u[i] - u[piv[-1]] > reverse:
                direction = 1
        elif direction <= 0 and u[i] < u[ext]:
            ext = i
            if direction == 0 and u[piv[-1]] - u[i] > reverse:
                direction = -1
        if direction == 1 and u[ext] - u[i] > reverse:
            piv.append(ext)
            ext, direction = i, -1
        elif direction == -1 and u[i] - u[ext] > reverse:
            piv.append(ext)
            ext, direction = i, 1
        elif direction == 0 and abs(u[i] - u[0]) <= reverse:
            ext = i if abs(u[i] - u[0]) > abs(u[ext] - u[0]) else ext
    piv.append(ext if ext != piv[-1] else len(u) - 1)
    if piv[-1] != len(u) - 1:
        piv.append(len(u) - 1)
    return sorted(set(piv))


def find_swings(
    track: Track, stroke: str = "fh", min_sweep: float = 0.9, allow_partial: bool = False
) -> list[Swing]:
    """Find every swing of ``stroke`` in a clip.

    The forward swing is a sweep of the racket hand across the body of at
    least ``min_sweep`` torso lengths in the stroke's direction. Its two
    ends are the backswing and the finish. Contact is where the hand moves
    fastest along the sweep. The preparation starts where the hand left its
    previous turning point on the way back.

    Nothing here depends on frame rate, so slow-motion pro clips and
    real-time phone clips are measured the same way.

    With ``allow_partial`` a swing whose clip starts at the backswing is kept,
    with no preparation phase (``start == backswing``).
    """
    direction = SWEEP_DIRECTION.get(stroke, 1)
    swings: list[Swing] = []
    for a, b in _segments(track):
        u = _sweep_signal(track, a, b) * direction
        piv = _pivots(u, reverse=0.3)
        for k in range(len(piv) - 1):
            bs, fin = piv[k], piv[k + 1]
            amp = u[fin] - u[bs]
            if amp < min_sweep:
                continue
            # Contact: first frame where the hand reaches 75% of its top
            # speed. The hand is still speeding up just after contact, so the
            # top speed itself comes a little late.
            sp = track.speed[a + bs:a + fin + 1]
            peak = int(np.nanargmax(sp))
            contact = bs + int(np.argmax(sp[:peak + 1] >= 0.75 * sp[peak]))
            contact = min(max(contact, bs + 1), fin - 1)
            # Preparation: from the previous turning point, starting once the
            # hand has moved 10% of the way back.
            prev = piv[k - 1] if k > 0 else 0
            take_back = u[prev] - u[bs]
            start = prev
            if take_back > 0:
                while start < bs - 1 and u[prev] - u[start] < 0.1 * take_back:
                    start += 1
            # Cap a long wait at three forward-swing lengths.
            start = max(start, bs - 3 * (fin - bs))
            if bs - start < 2:
                # No clear take-back in view (clip starts mid-swing, or too
                # few frames): keep the swing without a preparation phase.
                if not allow_partial:
                    continue
                start = bs
            if fin - contact < 1 or contact - bs < 1:
                continue
            sw = Swing(a + start, a + bs, a + contact, a + fin, float(amp))
            swings.append(sw)
    return swings


def normalized_curves(track: Track, sw: Swing) -> np.ndarray:
    """Features resampled to PHASE_SAMPLES per phase: (sum(PHASE_SAMPLES), n_features)."""
    feats = track.base
    bounds = [(sw.start, sw.backswing), (sw.backswing, sw.contact), (sw.contact, sw.finish)]
    parts = []
    for (a, b), n in zip(bounds, PHASE_SAMPLES):
        if b <= a:
            parts.append(np.full((n, feats.shape[1]), np.nan))
            continue
        src_t = track.times[a:b + 1]
        dst_t = np.linspace(src_t[0], src_t[-1], n, endpoint=(b == sw.finish))
        cols = []
        for j in range(feats.shape[1]):
            y = feats[a:b + 1, j]
            ok = ~np.isnan(y)
            cols.append(np.interp(dst_t, src_t[ok], y[ok]) if ok.sum() >= 2 else np.full(n, np.nan))
        parts.append(np.stack(cols, axis=1))
    return np.concatenate(parts, axis=0)


def checkpoints(track: Track, sw: Swing) -> dict[str, float]:
    """Key-position measurements for one swing."""
    f = track.base
    prep = slice(sw.start, sw.contact + 1)
    follow = slice(sw.contact, sw.finish + 1)

    def nan_or(x):
        return float(x) if x is not None and not math.isnan(x) else float("nan")

    return {
        "unit_turn": nan_or(np.nanmax(f[sw.start:sw.backswing + 1, FI["shoulder_turn"]])),
        "knee_load": nan_or(np.nanmin(f[prep, FI["knee_flex"]])),
        "separation": nan_or(np.nanmax(f[prep, FI["separation"]])),
        "contact_elbow": nan_or(f[sw.contact, FI["hit_elbow"]]),
        "contact_height": nan_or(f[sw.contact, FI["wrist_height"]]),
        "contact_reach": nan_or(f[sw.contact, FI["wrist_reach"]]),
        "finish_height": nan_or(np.nanmax(f[follow, FI["wrist_height"]])),
    }
