"""Tests for compare_sheet.py. No Blender needed, only Pillow.
Run: python test_compare_sheet.py"""
import os, sys, tempfile, unittest
sys.dont_write_bytecode = True
from PIL import Image
import compare_sheet


class Sheet(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory(); self.addCleanup(temp.cleanup)
        self.dir = temp.name

    def folder(self, name, frames, views=("game",)):
        path = os.path.join(self.dir, name); os.makedirs(path)
        for view in views:
            for f in frames: Image.new("RGB", (8, 8)).save(os.path.join(path, f"{view}_{f:03d}.png"))
        return path

    def test_only_shared_frames_are_shown(self):
        a, b = self.folder("a", (0, 6, 9)), self.folder("b", (0, 9, 12))
        self.assertEqual(compare_sheet.common_frames([a, b], ["game"]), [0, 9])

    def test_nothing_shared_stops(self):
        with self.assertRaises(SystemExit):
            compare_sheet.common_frames([self.folder("a", (0,)), self.folder("b", (1,))], ["game"])

    def test_one_row_for_each_variant_and_view_one_column_for_each_frame(self):
        views = ("game", "side")
        a, b, c = (self.folder(n, (0, 6), views) for n in "abc")
        out = os.path.join(self.dir, "out.png")
        compare_sheet.main([out, "--views", "game,side", f"A={a}", f"B={b}", f"C={c}"])
        self.assertEqual(Image.open(out).size, (compare_sheet.LABEL + 2 * compare_sheet.CELL,
                                                compare_sheet.HEADER + 6 * compare_sheet.CELL))

    def test_a_gif_of_unchecked_frames_is_refused(self):
        a = self.folder("a", (0, 1))
        out = os.path.join(self.dir, "out.gif")
        with self.assertRaises(SystemExit): compare_sheet.main([out, f"A={a}"])
        self.assertFalse(os.path.exists(out))
        compare_sheet.main([out, "--approved", "A", f"A={a}"])
        self.assertTrue(os.path.exists(out))


if __name__ == "__main__":
    unittest.main()
