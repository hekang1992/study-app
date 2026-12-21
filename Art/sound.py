"""Render quiet workshop sounds from damped resonances, strings and filtered noise."""

from math import exp, pi, sin, sqrt, tau
from pathlib import Path
import random
import struct
import wave


RATE = 24000
OUTPUT = Path(__file__).resolve().parents[1] / "Island" / "Sounds"


class Sound:
    def __init__(self, length, seed):
        self.samples = [0.0] * round(length * RATE)
        self.rng = random.Random(seed)

    def resonances(self, start, modes, gain=1, attack=0.001):
        """Each mode has its own frequency, relative strength and decay time."""
        offset = round(start * RATE)
        for hz, level, decay in modes:
            phase = self.rng.uniform(-pi, pi)
            for i in range(min(len(self.samples) - offset, round(7 * decay * RATE))):
                t = i / RATE
                envelope = min(1, t / attack) * exp(-t / decay)
                self.samples[offset + i] += gain * level * envelope * sin(tau * hz * t + phase)

    def rustle(self, start, duration, gain, cutoff):
        # Band-limited friction, with the low rumble filtered out.
        offset = round(start * RATE)
        fast = slow = 0.0
        count = round(duration * RATE)
        alpha = 1 - exp(-tau * cutoff / RATE)
        for i in range(min(count, len(self.samples) - offset)):
            fast += (self.rng.uniform(-1, 1) - fast) * alpha
            slow += (fast - slow) * 0.055
            self.samples[offset + i] += gain * (fast - slow) * sin(pi * i / count) ** 1.3

    def knock(self, start, hz, gain=1, decay=0.023):
        self.rustle(start, 0.012, gain * 1.35, 3100)
        self.resonances(start, [(hz, 1, decay), (hz * 1.69, 0.53, decay * 0.74),
                                (hz * 2.73, 0.34, decay * 0.65),
                                (hz * 4.02, 0.21, decay * 0.46)], gain)

    def pluck(self, start, hz, gain):
        # Excite a short string, then feed each trip around it back through a damper.
        size = round(RATE / hz - 0.5)
        string = [self.rng.uniform(-1, 1) for _ in range(size)]
        mean = sum(string) / size
        string = [s - mean for s in string]
        offset = round(start * RATE)
        for i in range(len(self.samples) - offset):
            k = i % size
            string[k] = 0.493 * (string[k] + string[(k + 1) % size])
            self.samples[offset + i] += string[k] * gain * min(1, i / 120)
        self.resonances(start, [(hz, 0.22, 0.18), (hz * 2.005, 0.1, 0.095),
                                (186, 0.09, 0.042)], gain, 0.004)

    def save(self, name, rms=0.022):
        OUTPUT.mkdir(parents=True, exist_ok=True)
        for i in range(400):
            self.samples[-1 - i] *= i / 400
        level = sqrt(sum(s * s for s in self.samples) / len(self.samples))
        scale = 32767 * min(rms / level, 0.19 / max(map(abs, self.samples)))
        pcm = struct.pack(f"<{len(self.samples)}h", *(round(v * scale) for v in self.samples))
        with wave.open(str(OUTPUT / f"{name}.wav"), "wb") as file:
            file.setparams((1, 2, RATE, len(self.samples), "NONE", "not compressed"))
            file.writeframes(pcm)


def touches(suffix, factor):
    tap = Sound(0.105, "felt" + suffix)
    tap.knock(0, 296 * factor, decay=0.016)
    tap.rustle(0, 0.041, 0.46, 1100)
    tap.save("tap" + suffix, 0.018)

    click = Sound(0.082, "peg" + suffix)
    click.knock(0, 760 * factor, 0.64, 0.008)
    click.knock(0.016, 465 * factor, 1, 0.012)
    click.save("click" + suffix, 0.017)

    wood = Sound(0.174, "maple" + suffix)
    wood.knock(0, 341 * factor, 1, 0.032)
    wood.knock(0.037, 239 * factor, 0.31, 0.022)
    wood.rustle(0.009, 0.082, 0.13, 1500)
    wood.save("wood" + suffix)


def workshop():
    for suffix, factor in [("", 1), ("2", 0.938), ("3", 1.047)]:
        touches(suffix, factor)

    rail = Sound(0.427, "tracks")
    rail.rustle(0, 0.39, 0.46, 860)
    for t, gain in [(0.013, 1), (0.066, 0.63), (0.21, 0.76), (0.269, 0.55)]:
        rail.knock(t, 195, gain, 0.026)
        rail.resonances(t, [(751, 0.23, 0.037), (1349, 0.14, 0.033)], gain)
    rail.save("rail", 0.019)

    gear = Sound(0.314, "pawl")
    gear.rustle(0, 0.26, 0.39, 1550)
    for i, t in enumerate([0, 0.026, 0.055, 0.09, 0.13, 0.178, 0.234]):
        gear.knock(t, (486, 518, 629)[i % 3], 0.9 - i * 0.06, 0.011)
    gear.save("gear", 0.018)


def liquids():
    flow = Sound(0.66, "stream")
    flow.rustle(0, 0.62, 0.34, 2400)
    flow.rustle(0, 0.61, 0.58, 730)
    for _ in range(178):
        t = flow.rng.uniform(0.008, 0.56)
        hz = flow.rng.uniform(480, 2660)
        gain = flow.rng.uniform(0.08, 0.44) * sin(pi * t / 0.6)
        flow.resonances(t, [(hz, gain, flow.rng.uniform(0.004, 0.012))])
    flow.save("water", 0.021)

    bubbles = Sound(0.323, "pond")
    bubbles.rustle(0, 0.286, 0.38, 1040)
    for t, hz, gain in [(0.01, 453, 0.7), (0.047, 632, 0.39), (0.149, 361, 1), (0.205, 801, 0.32)]:
        bubbles.rustle(t, 0.016, 0.5 * gain, 1700)
        bubbles.resonances(t, [(hz, 1, 0.017), (hz * 1.121, 0.58, 0.012),
                               (hz * 2.02, 0.31, 0.008)], gain, 0.002)
    bubbles.save("bubble", 0.02)


def music():
    chime = Sound(0.49, "harp")
    chime.pluck(0, 392, 1)
    chime.pluck(0.021, 587.33, 0.52)
    chime.save("chime", 0.021)

    win = Sound(0.85, "strings")
    for t, hz, gain in [(0, 293.66, 0.83), (0.058, 440, 0.68), (0.154, 587.33, 0.59),
                        (0.188, 739.99, 0.35)]:
        win.pluck(t, hz, gain)
    win.save("win", 0.024)


if __name__ == "__main__":
    workshop()
    liquids()
    music()
