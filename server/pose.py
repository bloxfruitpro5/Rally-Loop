"""Pose estimation on a video file with MediaPipe PoseLandmarker (Tasks API)."""
from __future__ import annotations

import math
from pathlib import Path

import cv2
import mediapipe as mp
from mediapipe.tasks import python as mp_python
from mediapipe.tasks.python import vision

MODEL_PATH = Path(__file__).parent / "models" / "pose_landmarker_full.task"

# MediaPipe's 33 pose landmarks, in index order.
LANDMARK_NAMES = [
    "nose", "left_eye_inner", "left_eye", "left_eye_outer", "right_eye_inner",
    "right_eye", "right_eye_outer", "left_ear", "right_ear", "mouth_left",
    "mouth_right", "left_shoulder", "right_shoulder", "left_elbow",
    "right_elbow", "left_wrist", "right_wrist", "left_pinky", "right_pinky",
    "left_index", "right_index", "left_thumb", "right_thumb", "left_hip",
    "right_hip", "left_knee", "right_knee", "left_ankle", "right_ankle",
    "left_heel", "right_heel", "left_foot_index", "right_foot_index",
]
IDX = {name: i for i, name in enumerate(LANDMARK_NAMES)}

# Mean brightness change (0 to 255) between small grayscale copies of two
# frames that counts as a camera cut rather than motion.
CUT_THRESHOLD = 12.0

# Joint angle = angle at the middle landmark, in degrees.
JOINTS = {
    "left_elbow": ("left_shoulder", "left_elbow", "left_wrist"),
    "right_elbow": ("right_shoulder", "right_elbow", "right_wrist"),
    "left_shoulder": ("left_elbow", "left_shoulder", "left_hip"),
    "right_shoulder": ("right_elbow", "right_shoulder", "right_hip"),
    "left_hip": ("left_shoulder", "left_hip", "left_knee"),
    "right_hip": ("right_shoulder", "right_hip", "right_knee"),
    "left_knee": ("left_hip", "left_knee", "left_ankle"),
    "right_knee": ("right_hip", "right_knee", "right_ankle"),
}


def _angle(a, b, c, width: int, height: int) -> float:
    """Angle ABC in degrees, measured in pixels.

    Landmarks are 0 to 1 on both axes, so they have to be scaled back to the
    frame size first. Otherwise any non-square video gives skewed angles.
    """
    v1 = ((a[0] - b[0]) * width, (a[1] - b[1]) * height)
    v2 = ((c[0] - b[0]) * width, (c[1] - b[1]) * height)
    n1 = math.hypot(*v1)
    n2 = math.hypot(*v2)
    if n1 == 0 or n2 == 0:
        return float("nan")
    cos = (v1[0] * v2[0] + v1[1] * v2[1]) / (n1 * n2)
    return math.degrees(math.acos(max(-1.0, min(1.0, cos))))


def joint_angles(
    landmarks: list[list[float]], width: int, height: int
) -> dict[str, float | None]:
    out: dict[str, float | None] = {}
    for joint, (a, b, c) in JOINTS.items():
        pa, pb, pc = landmarks[IDX[a]], landmarks[IDX[b]], landmarks[IDX[c]]
        # Skip joints MediaPipe can't see well (visibility is index 3).
        if min(pa[3], pb[3], pc[3]) < 0.5:
            out[joint] = None
        else:
            ang = _angle(pa, pb, pc, width, height)
            out[joint] = None if math.isnan(ang) else round(ang, 1)
    return out


def analyze_video(
    path: str,
    target_fps: float = 60.0,
    max_frames: int = 600,
    crop: tuple[float, float, float, float] | None = None,
) -> dict:
    """Run pose estimation on a video and return per-frame landmarks + angles.

    Frames are sampled down to about ``target_fps`` to keep it fast. A forward
    swing lasts about a quarter of a second, so up to 60 fps (when the clip has
    it) gives the scoring enough frames to find contact. ``crop`` (left, top, right, bottom as 0 to 1
    fractions) analyzes part of the frame; it is used for split-screen
    reference clips. Each frame also says whether the camera cut to a new shot
    since the previous frame, so a swing is never pieced together across a cut.
    """
    if not MODEL_PATH.exists():
        raise FileNotFoundError(
            f"Pose model missing at {MODEL_PATH}. Run: python download_model.py"
        )

    cap = cv2.VideoCapture(path)
    if not cap.isOpened():
        raise ValueError("Could not open video file")
    src_fps = cap.get(cv2.CAP_PROP_FPS) or 30.0
    step = max(1, round(src_fps / target_fps))

    options = vision.PoseLandmarkerOptions(
        base_options=mp_python.BaseOptions(model_asset_path=str(MODEL_PATH)),
        running_mode=vision.RunningMode.VIDEO,
        num_poses=1,
    )

    frames = []
    width = height = 0
    index = 0
    prev_thumb = None
    with vision.PoseLandmarker.create_from_options(options) as landmarker:
        while len(frames) < max_frames:
            ok, bgr = cap.read()
            if not ok:
                break
            if index % step:
                index += 1
                continue
            if crop is not None:
                h, w = bgr.shape[:2]
                bgr = bgr[int(crop[1] * h):int(crop[3] * h), int(crop[0] * w):int(crop[2] * w)]
            height, width = bgr.shape[:2]
            thumb = cv2.resize(cv2.cvtColor(bgr, cv2.COLOR_BGR2GRAY), (32, 32)).astype("float32")
            cut = prev_thumb is not None and float(abs(thumb - prev_thumb).mean()) > CUT_THRESHOLD
            prev_thumb = thumb
            rgb = cv2.cvtColor(bgr, cv2.COLOR_BGR2RGB)
            image = mp.Image(image_format=mp.ImageFormat.SRGB, data=rgb)
            t_ms = int(index * 1000 / src_fps)
            result = landmarker.detect_for_video(image, t_ms)

            if result.pose_landmarks:
                lms = [
                    [round(p.x, 4), round(p.y, 4), round(p.z, 4), round(p.visibility or 0.0, 3)]
                    for p in result.pose_landmarks[0]
                ]
                frames.append({
                    "tMs": t_ms,
                    "landmarks": lms,
                    "angles": joint_angles(lms, width, height),
                    "cut": cut,
                })
            else:
                frames.append({"tMs": t_ms, "landmarks": None, "angles": None, "cut": cut})
            index += 1
    cap.release()

    detected = sum(1 for f in frames if f["landmarks"] is not None)
    return {
        "video": {"width": width, "height": height, "fps": round(src_fps, 2)},
        "landmarkNames": LANDMARK_NAMES,
        "frameCount": len(frames),
        "framesWithPose": detected,
        "frames": frames,
    }
