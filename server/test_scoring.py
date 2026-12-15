"""Run:  python -m unittest test_scoring

Uses test_data/pro_forehand_pose.json: MediaPipe output for one of the pro
reference forehands (top half of tennis_test2.mp4), so no video is needed.
"""
import copy
import json
import unittest
from pathlib import Path

import numpy as np

from pose import IDX
from scoring import score_clip
from swing_metrics import _pivots, _turn

FIXTURE = Path(__file__).parent / "test_data" / "pro_forehand_pose.json"


def load_fixture():
    data = json.loads(FIXTURE.read_text())
    return data["frames"], data["video"]["width"], data["video"]["height"]


def mirrored(frames):
    """The same swing played by a left-hander: flip x and swap left/right."""
    swap = [IDX[n.replace("left_", "TMP_").replace("right_", "left_").replace("TMP_", "right_")]
            for n in sorted(IDX, key=IDX.get)]
    out = copy.deepcopy(frames)
    for f in out:
        if f["landmarks"]:
            f["landmarks"] = [[1 - f["landmarks"][j][0], *f["landmarks"][j][1:]] for j in swap]
    return out


class ScoreClipTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.frames, cls.w, cls.h = load_fixture()

    def test_pro_forehand_scores_high(self):
        result = score_clip(self.frames, self.w, self.h, "fh")
        self.assertTrue(result["available"])
        self.assertEqual(len(result["swings"]), 1)
        swing = result["swings"][0]
        self.assertGreaterEqual(result["matchPercent"], 85)
        # Contact is right before the ball reaches the racket (about 5.9 s).
        self.assertAlmostEqual(swing["contactMs"], 5800, delta=300)
        self.assertLess(swing["backswingMs"], swing["contactMs"])
        self.assertLess(swing["contactMs"], swing["finishMs"])
        self.assertEqual(set(swing["phaseScores"]), {"preparation", "forward", "follow"})
        for metric in swing["metrics"]:
            self.assertIn(metric["unit"], {"°", "in"})
            self.assertTrue(0 <= metric["score"] <= 100)

    def test_real_time_clip_scores_like_slow_motion(self):
        # Keeping every third frame makes the swing three times faster.
        fast = score_clip(self.frames[::3], self.w, self.h, "fh")
        self.assertGreaterEqual(fast["matchPercent"], 85)

    def test_left_hander_is_mirrored(self):
        result = score_clip(mirrored(self.frames), self.w, self.h, "fh", hand="left")
        self.assertGreaterEqual(result["matchPercent"], 85)

    def test_forehand_is_not_scored_as_backhand(self):
        result = score_clip(self.frames, self.w, self.h, "bh")
        self.assertEqual(result["swings"], [])
        self.assertIn("forehand", result["reason"])

    def test_stroke_without_reference(self):
        result = score_clip(self.frames, self.w, self.h, "serve")
        self.assertFalse(result["available"])

    def test_standing_still_finds_no_swing(self):
        still = [copy.deepcopy(self.frames[0]) | {"tMs": i * 33} for i in range(60)]
        result = score_clip(still, self.w, self.h, "fh")
        self.assertEqual(result["swings"], [])
        self.assertIsNone(result.get("matchPercent"))


class HelperTest(unittest.TestCase):
    def test_pivots_ignore_small_wiggles(self):
        u = np.array([0, 0.1, 0.05, 0.12, -1.0, -1.1, 0.8, 0.7, 0.9])
        self.assertEqual(_pivots(u, reverse=0.3), [0, 5, 8])

    def test_turn_from_foreshortening(self):
        np.testing.assert_allclose(_turn(np.array([0.6, 0.3, 0.0]), 0.6), [0, 60, 90])


if __name__ == "__main__":
    unittest.main()
