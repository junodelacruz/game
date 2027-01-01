"""Tests for the pass/fail rules in style.py. No Blender needed.
Run: python test_style.py"""
import math, sys, unittest
sys.dont_write_bytecode = True
import style


def judge(check, *values):
    return style.judge({(check, "Parts"): [(i / 2, v) for i, v in enumerate(values)]})


class Rules(unittest.TestCase):
    def passes(self, check, *values):
        self.assertEqual(judge(check, *values), [])

    def fails(self, check, *values):
        failures = judge(check, *values)
        self.assertEqual(len(failures), 1)
        self.assertIn(f"FAIL {check}: frame", failures[0])
        self.assertIn("Parts", failures[0])
        return failures[0]

    def test_arm_whip(self):
        turned = style.whips([(0, (0, -1, 0)), (1, (1, 0, 0))])
        self.assertEqual([(f, round(v)) for f, v in turned], [(1, 90)])
        self.passes("arm whip", 0, 70)
        self.fails("arm whip", 0, 80)

    def test_arm_wander_is_the_path_beyond_the_straight_way(self):
        at = lambda d: (math.cos(math.radians(d)), math.sin(math.radians(d)), 0)
        steady = [(f, at(30 * f)) for f in range(7)]
        there_and_back = [(f, at(d)) for f, d in enumerate((0, 25, 50, 75, 50, 25, 0))]   # under 72 in every frame
        self.assertAlmostEqual(style.wanders(steady)[0][1], 0, places=4)
        self.assertAlmostEqual(style.wanders(there_and_back)[0][1], 150, places=4)
        self.fails("arm wander", 0, 150)

    def test_elbow_wrong_way(self):
        down, forward, back = (0, 0, -1), (0, -1, 0), (0, 1, 0)
        out, up = (1, 0, 0), (0, 0, 1)
        self.assertEqual(style.elbow(down, forward, True), 0)
        self.assertAlmostEqual(style.elbow(down, out, True), 90)
        self.assertAlmostEqual(style.elbow(down, out, False), 0)          # inward for the right arm
        self.assertAlmostEqual(style.elbow(down, back, True), 180)
        self.assertAlmostEqual(style.elbow(out, up, True), 90)            # out to the side, folding up
        self.assertEqual(style.elbow(out, (0, 0, -1), True), 0)          # folding down is turning inward
        self.assertEqual(style.elbow(down, down, True), 0)                # straight: no way to fold
        self.passes("elbow wrong way", 90)
        self.fails("elbow wrong way", 140)

    def test_cut_straight_down(self):
        self.assertEqual(style.straight_down([(0, 0, 4), (0.2, 0.3, 1)]), 0)
        self.assertAlmostEqual(style.straight_down([(0, 0, 4), (-1.0, -2.0, 1)]), 1.4)   # out to the side
        self.assertAlmostEqual(style.straight_down([(0, 0, 4), (0, 0, 3)]), 0.5)         # hardly drops

    def test_edge_leads(self):
        move = ((0, 0, 0), (2, 0, 0))                                # a stud a frame to +x, blade along z
        self.assertAlmostEqual(style.edge_off(*move, (0, 0, 1), (1, 0, 0)), 0)      # the edge first
        self.assertAlmostEqual(style.edge_off(*move, (0, 0, 1), (0, 1, 0)), 90)     # the flat first
        self.assertAlmostEqual(style.edge_off(*move, (0, 0, 1), (-1, 0, 0)), 180)   # the spine first
        self.assertEqual(style.edge_off((0, 0, 0), (0.6, 0, 0), (0, 0, 1), (-1, 0, 0)), 0)   # too slow to cut
        self.assertEqual(style.edge_off(*move, (1, 0, 0), (0, 1, 0)), 0)            # a thrust moves along the blade
        self.assertEqual(judge("edge trails", 15), [])
        self.assertTrue(judge("edge trails", 30)[0].startswith("FAIL edge trails"))

    def test_pose_intent(self):
        self.passes("pose intent", 0)
        self.fails("pose intent", 0.3)

    def test_camera_looks_down_and_past_the_right_shoulder(self):
        right, up = style.on_screen((0, 0, style.FLOOR + style.FOCUS))
        self.assertLess(right, 0)                               # the character is left of the middle
        self.assertGreater(style.on_screen((-3, 0, 2))[0], right)
        self.assertGreater(style.on_screen((0, 0, 3))[1], up)

    def test_concerns(self):
        bones = ["RightUpperArm", "RightHand"]
        self.assertTrue(style.concerns(("gap", "RightUpperArm/UpperTorso"), bones))
        self.assertTrue(style.concerns(("sword clipping", "Sword/Head"), bones))
        self.assertFalse(style.concerns(("hip shift", "LowerTorso"), bones))
        self.assertFalse(style.concerns(("gap", "LeftUpperArm/UpperTorso"), bones))

    def test_sword_cuts_near_the_swap_are_accepted(self):
        near, far = (13 + style.SWAP_FRAMES, 4), (14 + style.SWAP_FRAMES, 5)
        found = {("sword clipping", "Sword/Head"): [near, far],
                 ("sword clipping", "Sword/RightUpperArm"): [near],      # not a part the sheathed sword is inside
                 ("sword below floor", "Sword/floor"): [(13, 0.2)]}
        judged, accepted = style.split_swap(found, 13)
        self.assertEqual(accepted, {("sword clipping", "Sword/Head"): [near]})
        self.assertEqual(judged, {("sword clipping", "Sword/Head"): [far],
                                  ("sword clipping", "Sword/RightUpperArm"): [near],
                                  ("sword below floor", "Sword/floor"): [(13, 0.2)]})

    def test_hand_rotation(self):
        self.passes("hand rotation", 0, 0)
        self.fails("hand rotation", 0, 5)

    def test_hip_shift(self):
        self.passes("hip shift", -0.1, -0.1)           # a constant offset is a pose, not a shift
        self.fails("hip shift", -0.05, 0.05)

    def test_hip_tilt(self):
        self.passes("hip tilt", 2.0, 2.0)
        self.fails("hip tilt", 0, 2.0)

    def test_head_nod(self):
        self.passes("head nod", -46, -43)              # head held 45 degrees down
        self.fails("head nod", -11, 11)

    def test_head_bob(self):
        self.passes("head bob", 2.0, 2.33)
        self.fails("head bob", 2.0, 2.6)

    def test_gap(self):
        self.passes("gap", 0, 0.024)
        self.fails("gap", 0, 0.3)

    def test_slight_clipping_only_warns_and_heavy_fails(self):
        for check, approved, slight, heavy in (("arm in body", 0.19, 0.4, 0.9), ("arm in arm", 0.14, 0.47, 0.8),
                                               ("leg in leg", 0.1, 0.4, 0.8), ("head in torso", 0.09, 0.4, 0.8)):
            with self.subTest(check):
                self.passes(check, 0, approved)
                warned = judge(check, 0, slight)
                self.assertTrue(warned[0].startswith(f"WARN {check}: frame"), warned)
                self.assertEqual(style.failed(warned), [])
                self.fails(check, 0, heavy)

    def test_legs_have_one_limit(self):
        self.passes("leg in torso", 0.72)
        self.fails("leg in torso", 0.8)

    def test_an_arm_turning_while_inside_the_body_is_a_flip(self):
        turns = [(1, 4), (2, 40), (3, 5)]
        shares = [(0.5, 0.0), (1, 0.3), (1.5, 0.3), (2, 0.3), (3, 0.1)]
        self.assertEqual(style.through(shares, turns), [(0.5, 0), (1, 4), (1.5, 40), (2, 40), (3, 0)])
        self.passes("arm through body", 10)          # a guard held still against the chest
        self.fails("arm through body", 19)

    def test_sword_clipping(self):
        self.passes("sword clipping", 0)
        self.fails("sword clipping", 3)

    def test_sword_below_floor(self):
        self.passes("sword below floor")
        self.fails("sword below floor", 0.2)

    def test_message_names_the_worst_frame_and_value(self):
        self.assertEqual(self.fails("gap", 0, 0.2, 0.31),
                         "FAIL gap: frame 1, Parts, 0.310 studs (limit 0.05, over it in 2 samples)")
        self.assertEqual(self.fails("head nod", 0, 10, -10),
                         "FAIL head nod: frames 0.5 and 1, Parts, changes 20.000 deg (limit 8)")

    def test_fall_only_goes_down(self):
        self.assertEqual(style.only_down([(3, 5), (2, 3), (2.1, 3), (0.5, 0.6)]), 0)
        self.assertAlmostEqual(style.only_down([(3, 5), (2, 3), (3, 4), (0.5, 0.6)]), 0.85)  # back up: dancing

    def test_stance_checks_are_not_asked_during_a_fall(self):
        found = style.skip_falls({("head nod", "Head"): [(0, 0), (5, 2), (12, 60)], ("gap", "a/b"): [(12, 1)]}, [(10, 20)])
        self.assertEqual(found, {("head nod", "Head"): [(0, 0), (5, 2)], ("gap", "a/b"): [(12, 1)]})

    def test_body_flip(self):
        turning = [(f, 10 * f) for f in range(12)]                      # 60 degrees in 6 frames: a normal turn
        self.assertEqual(max(v for _, v in style.flips(turning)), 60)
        self.assertEqual(style.flips([(0, -30), (6, 150)]), [(6, 180)])  # back to front


if __name__ == "__main__":
    unittest.main()
