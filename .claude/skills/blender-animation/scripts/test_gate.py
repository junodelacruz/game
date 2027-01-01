"""Tests for gate.py. No Blender needed.
Run: python test_gate.py"""
import os, sys, tempfile, unittest
sys.dont_write_bytecode = True
import gate


class Gate(unittest.TestCase):
    def setUp(self):
        self.folder = tempfile.TemporaryDirectory()
        self.blend = os.path.join(self.folder.name, "a.blend")
        self.write(b"one")

    def tearDown(self):
        self.folder.cleanup()

    def write(self, data):
        with open(self.blend, "wb") as f: f.write(data)

    def test_unchecked_is_refused(self):
        self.assertIn("has not been checked", gate.why_not(self.blend))
        with self.assertRaises(SystemExit): gate.require(self.blend)

    def test_failed_is_refused_with_its_failures(self):
        gate.stamp(self.blend, ["FAIL gap: frame 1"])
        self.assertIn("FAIL gap: frame 1", gate.why_not(self.blend))

    def test_passed_is_allowed(self):
        gate.stamp(self.blend, [])
        self.assertIsNone(gate.why_not(self.blend))
        gate.require(self.blend)

    def test_changed_after_the_check_is_refused(self):
        gate.stamp(self.blend, [])
        self.write(b"two")
        self.assertIn("changed after", gate.why_not(self.blend))

    def test_frames_of_a_passed_file_are_allowed_until_it_changes(self):
        with self.assertRaises(SystemExit): gate.require_frames(self.folder.name)      # no note of what they show
        gate.mark(self.folder.name, self.blend)
        gate.stamp(self.blend, [])
        gate.require_frames(self.folder.name)
        self.write(b"two")
        gate.stamp(self.blend, [])                                  # rebuilt and passing, but the frames are old
        with self.assertRaises(SystemExit) as stop: gate.require_frames(self.folder.name)
        self.assertIn("older", str(stop.exception))


if __name__ == "__main__":
    unittest.main()
