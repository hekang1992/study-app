"""Check the sound effects that ship with Island."""

from math import sqrt
from pathlib import Path
import struct
import unittest
import wave


SOUNDS = Path(__file__).resolve().parents[1] / "Island" / "Sounds"
EFFECTS = "tap click wood water rail gear bubble chime win".split()
EFFECTS += [name + suffix for name in ["tap", "click", "wood"] for suffix in ["2", "3"]]


EFFECTS += [f"resident-{i}" for i in range(9)]

class SoundTests(unittest.TestCase):
    def test_frequent_touches_have_distinct_timbres(self):
        for name in ["tap", "click", "wood"]:
            samples = {(SOUNDS / f"{name}{suffix}.wav").read_bytes()
                       for suffix in ["", "2", "3"] if (SOUNDS / f"{name}{suffix}.wav").exists()}
            self.assertEqual(len(samples), 3, name)

    def test_all_effects_are_short_mono_pcm_files(self):
        for name in EFFECTS:
            with self.subTest(effect=name):
                path = SOUNDS / f"{name}.wav"
                self.assertTrue(path.is_file(), f"Missing {path.name}")
                with wave.open(str(path), "rb") as sound:
                    self.assertEqual(sound.getnchannels(), 1)
                    self.assertEqual(sound.getsampwidth(), 2)
                    self.assertEqual(sound.getcomptype(), "NONE")
                    self.assertGreaterEqual(sound.getframerate(), 22050)
                    duration = sound.getnframes() / sound.getframerate()
                    self.assertGreater(duration, 0.05)
                    self.assertLess(duration, 2)

    def test_effects_are_audible_with_headroom_and_silent_edges(self):
        for name in EFFECTS:
            with self.subTest(effect=name):
                path = SOUNDS / f"{name}.wav"
                self.assertTrue(path.is_file(), f"Missing {path.name}")
                with wave.open(str(path), "rb") as sound:
                    count = sound.getnframes()
                    samples = struct.unpack(f"<{count}h", sound.readframes(count))
                rms = sqrt(sum(s * s for s in samples) / count) / 32768
                self.assertGreater(rms, 0.012)
                self.assertLess(rms, 0.036)
                self.assertLess(max(map(abs, samples)), 0.22 * 32768)
                self.assertEqual((samples[0], samples[-1]), (0, 0))


if __name__ == "__main__":
    unittest.main()
