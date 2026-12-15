"""Exact silence boundaries in browser output, independent of 10 ms envelope bins."""
import sys
from pathlib import Path
import unittest

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
from check_story_web import check_continuity


class OutputWindows(unittest.TestCase):
    def test_off_grid_at_limit(self):
        for rate in (44100, 48000):
            limit = rate * 120 // 1000
            pcm = np.ones((rate, 2), dtype=np.float32)
            start = rate // 2 + 17
            pcm[start:start+limit, :] = 0.
            self.assertEqual(check_continuity(pcm, rate, .1), [[start/rate, (start+limit)/rate]])
            pcm[start+limit, :] = 0.
            with self.assertRaisesRegex(ValueError, "Web output dropped"):
                check_continuity(pcm, rate, .1)

    def test_real_128ms_window(self):
        pcm = np.ones((48000, 2), dtype=np.float32)
        pcm[34176:40320, :] = 0.
        with self.assertRaisesRegex(ValueError, "Web output dropped"):
            check_continuity(pcm, 48000, .2)

    def test_stereo_edges_and_leading_silence(self):
        pcm = np.zeros((48000, 2), dtype=np.float32)
        pcm[14400:46560, 1] = .2
        self.assertEqual(check_continuity(pcm, 48000, .35), [[.97, 1.]])


if __name__ == "__main__":
    unittest.main()
