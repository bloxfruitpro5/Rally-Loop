"""Run:  python -m unittest test_pose"""
import unittest

from pose import IDX, LANDMARK_NAMES, joint_angles


def right_arm(shoulder, elbow, wrist):
    """Landmarks with only the right arm visible, given normalized x/y points."""
    lms = [[0.0, 0.0, 0.0, 0.0] for _ in LANDMARK_NAMES]
    for name, (x, y) in {
        "right_shoulder": shoulder, "right_elbow": elbow, "right_wrist": wrist,
    }.items():
        lms[IDX[name]] = [x, y, 0.0, 1.0]
    return lms


class JointAngleTest(unittest.TestCase):
    def test_angle_uses_the_real_frame_shape(self):
        # 100 px up and 100 px diagonally across a 720x1280 frame: 45 degrees.
        arm = right_arm(
            (0.5, 0.5 - 100 / 1280), (0.5, 0.5), (0.5 + 100 / 720, 0.5 - 100 / 1280)
        )
        self.assertEqual(joint_angles(arm, 720, 1280)["right_elbow"], 45.0)

    def test_hidden_joint_has_no_angle(self):
        arm = right_arm((0.5, 0.4), (0.5, 0.5), (0.6, 0.5))
        arm[IDX["right_wrist"]][3] = 0.3
        self.assertIsNone(joint_angles(arm, 720, 1280)["right_elbow"])


if __name__ == "__main__":
    unittest.main()
