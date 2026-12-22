"""The music of Yggdrasil: one theme, played by a small orchestra synthesized from scratch.

The opening plays it whole, timed to the World Tree growing (M.TIMES in yggdrasil/opening/actions).
The rest plays the same theme slowly, by a harp and a celesta over strings. Every piece returns its
two channels dry, and scripts/sounds.py adds the hall. Only the standard library is needed.
"""

import math
import random

RATE = 44100
TABLE = 2048

STEPS = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def pitch(name):
    """Returns the frequency of a note like D4, F#4 or Bb3."""
    step = STEPS[name[0]] + name.count("#") - name[1:].count("b")
    return 440.0 * 2 ** ((step + 12 * (int(name[-1]) - 4) - 9) / 12)


class Stage:
    """Two channels to place instruments on, each at its moment, loudness and side."""

    def __init__(self, seconds):
        self.size = int(seconds * RATE)
        self.left = [0.0] * self.size
        self.right = [0.0] * self.size

    def play(self, samples, at, gain, side=0.0):
        """Adds samples at a second. Side goes from -1, the left, to 1, the right."""
        angle = (side + 1) * math.pi / 4
        left, right = math.cos(angle) * gain, math.sin(angle) * gain
        start = int(at * RATE)
        for index, value in enumerate(samples[: max(0, self.size - start)], start):
            self.left[index] += value * left
            self.right[index] += value * right


def wave_of(harmonics):
    """Returns one cycle of a wave from the loudness of each harmonic."""
    total = sum(harmonics) or 1.0
    return [
        sum(level * math.sin(2 * math.pi * (n + 1) * i / TABLE) for n, level in enumerate(harmonics)) / total
        for i in range(TABLE)
    ]


def swell(count, attack, release):
    """Returns a gain per sample that rises and falls without corners."""
    rise, fall = max(1, int(attack * RATE)), max(1, int(release * RATE))
    out = []
    for index in range(count):
        level = min(1.0, index / rise, (count - index) / fall)
        out.append(level * level * (3 - 2 * level))
    return out


def sing(wave, freq, seconds, attack, release, vibrato=0.0, phase=0.0):
    """Plays a wave steadily. Vibrato is a share of the pitch and arrives after the attack."""
    count = int(seconds * RATE)
    gains = swell(count, attack, release)
    base, at, out = freq * TABLE / RATE, phase * TABLE, []
    late = max(1, int((attack + 0.4) * RATE))
    turn = 2 * math.pi * 4.8 / RATE
    for index in range(count):
        at += base * (1 + vibrato * min(1.0, index / late) * math.sin(turn * index)) if vibrato else base
        out.append(wave[int(at) % TABLE] * gains[index])
    return out


# ── the orchestra ────────────────────────────────────────────────────────────────

STRINGS = wave_of([1 / n**1.55 for n in range(1, 15)])
HORN = wave_of([1.0, 0.72, 0.5, 0.3, 0.17, 0.09, 0.05, 0.02])
LOW = wave_of([1.0, 0.45, 0.2, 0.08])


def strings(stage, names, at, seconds, gain, attack=0.6, release=1.2):
    """A section: every note bowed by three players, a hair apart in pitch and place."""
    for index, name in enumerate(names):
        for player, (detune, side) in enumerate(((-0.0022, -0.7), (0.0, 0.05), (0.0026, 0.7))):
            sound = sing(STRINGS, pitch(name) * (1 + detune), seconds, attack, release, 0.0016, (index * 3 + player) * 0.29)
            stage.play(sound, at, gain / (len(names) * 1.7), side)


def ah(freq):
    """Returns a voice singing "ah" at a pitch: the harmonics near the mouth's own tones ring."""
    tones = ((700, 130, 1.0), (1150, 160, 0.55), (2600, 260, 0.14))
    levels = []
    for n in range(1, 20):
        ring = sum(loud * math.exp(-(((n * freq - center) / (wide * 2)) ** 2)) for center, wide, loud in tones)
        levels.append((0.12 + ring) / n**0.55)
    return wave_of(levels)


def choir(stage, names, at, seconds, gain, attack=0.7, release=1.4):
    """Voices on every note, four of them, none quite together."""
    for index, name in enumerate(names):
        voice = ah(pitch(name))
        for singer, side in enumerate((-0.85, -0.3, 0.3, 0.85)):
            detune = (singer - 1.5) * 0.0021
            sound = sing(voice, pitch(name) * (1 + detune), seconds, attack + singer * 0.05, release, 0.005, (index + singer) * 0.37)
            stage.play(sound, at + singer * 0.02, gain / (len(names) * 2), side)


def horn(stage, name, at, seconds, gain, side=-0.15):
    """The lead: two horns in unison."""
    for detune in (-0.0012, 0.0015):
        stage.play(sing(HORN, pitch(name) * (1 + detune), seconds, 0.09, 0.35, 0.003), at, gain / 2, side)


def low(stage, name, at, seconds, gain, attack=0.8, release=1.5):
    """The ground: basses under everything."""
    stage.play(sing(LOW, pitch(name), seconds, attack, release), at, gain)


def harp(stage, name, at, gain, side=0.0, seconds=3.2, soft=0.5):
    """A plucked string (Karplus and Strong). Soft darkens the finger, from 0 to 1."""
    freq = pitch(name)
    period = RATE / freq - 0.5
    size = int(period)
    share = period - size
    tune = (1 - share) / (1 + share)
    rng = random.Random(int(freq * 100))
    line, last = [], 0.0
    for _ in range(size):
        last += (1 - soft * 0.85) * (rng.uniform(-1, 1) - last)
        line.append(last)
    middle = sum(line) / size
    line = [value - middle for value in line]
    loss = 0.001 ** (1 / (freq * seconds * 1.4))
    count, out = int(seconds * RATE), []
    before, held, passed = 0.0, 0.0, 0.0
    spot = 0
    for _ in range(count):
        value = line[spot]
        smooth = 0.5 * (value + before) * loss
        before = value
        passed = tune * (smooth - passed) + held
        held = smooth
        line[spot] = passed
        out.append(value)
        spot = spot + 1 if spot + 1 < size else 0
    loudest = max(map(abs, out)) or 1.0
    fade = int(0.4 * RATE)
    stage.play([v / loudest * min(1.0, (count - i) / fade) for i, v in enumerate(out)], at, gain, side)


def celesta(stage, name, at, gain, side=0.2, seconds=2.6):
    """Her music box, softened: a round tone with two bars ringing over it."""
    freq, count = pitch(name), int(seconds * RATE)
    parts = ((1.0, 1.0, 0.9), (4.0, 0.16, 0.22), (10.1, 0.05, 0.06))
    out = [0.0] * count
    for ratio, level, life in parts:
        if freq * ratio > 14000:
            continue
        turn, ease = 2 * math.pi * freq * ratio / RATE, math.exp(-1 / (life * RATE))
        for index in range(count):
            out[index] += level * math.sin(turn * index)
            level *= ease
    rise = int(0.004 * RATE)
    fade = int(0.3 * RATE)
    stage.play([v * min(1.0, i / rise, (count - i) / fade) for i, v in enumerate(out)], at, gain, side)


def timpani(stage, name, at, gain, seconds=2.4):
    """A drum tuned to a note, the skin a little sharp when it is struck."""
    freq, count = pitch(name), int(seconds * RATE)
    rng, soft, turn, out = random.Random(5), 0.0, 0.0, []
    for index in range(count):
        time = index / RATE
        turn += 2 * math.pi * freq * (1 + 0.22 * math.exp(-time * 22)) / RATE
        soft += 0.09 * (rng.uniform(-1, 1) - soft)
        body = math.sin(turn) * math.exp(-time * 2.6) + 0.4 * math.sin(turn * 1.5) * math.exp(-time * 5)
        out.append((body + 1.6 * soft * math.exp(-time * 26)) * min(1.0, index / 60))
    stage.play(out, at, gain)


def air(stage, at, seconds, gain, attack, release, color=0.05, seed=3):
    """Wind over water, apart on each side."""
    count = int(seconds * RATE)
    gains = swell(count, attack, release)
    for side in (-1.0, 1.0):
        rng, first, second, out = random.Random(seed + int(side)), 0.0, 0.0, []
        for index in range(count):
            wave = 1 + 0.5 * math.sin(2 * math.pi * index / RATE * 0.13 + side)
            first += color * wave * (rng.uniform(-1, 1) - first)
            second += color * (first - second)
            out.append(second * gains[index])
        stage.play(out, at, gain, side)


# ── the pieces ───────────────────────────────────────────────────────────────────

# the theme: a leap for the road, a step back for home, and the climb to the next world
THEME = ((("F4", 0.0), ("D5", 0.45)), (("C5", 0.0), ("A4", 0.5)), (("G4", 0.0), ("C5", 0.33), ("E5", 0.66)), (("D5", 0.0),))
# the downbeat, when the name starts to rise in the opening
NAME_AT = 4.42


def opening():
    """The opening, 11 seconds: the ground, the leaves, the climb to the world and the name."""
    stage = Stage(11.4)
    # the seed breaks the ground
    air(stage, 0.0, 5.0, 0.8, 2.6, 1.2)
    low(stage, "D2", 0.1, 4.5, 0.11, attack=1.8, release=0.6)
    low(stage, "A2", 0.8, 3.8, 0.07, attack=1.8, release=0.6)
    strings(stage, ["D3", "A3"], 0.6, 2.6, 0.14, attack=1.6, release=0.8)
    strings(stage, ["D3", "F3", "A3", "E4"], 2.4, 2.2, 0.24, attack=1.7, release=0.5)
    # the leaves open, quicker and quicker
    leaves = ["D3", "A3", "D4", "F4", "A3", "D4", "F4", "A4", "D4", "F4", "A4", "C5"]
    moment = 1.4
    for index, name in enumerate(leaves):
        harp(stage, name, moment, 0.1 + index * 0.006, side=-0.5 + index / len(leaves), soft=0.7)
        moment += 0.17 - index * 0.005
    # the thread climbs, a note for each of the nine worlds
    for index, name in enumerate(["D4", "F4", "A4", "C5", "D5", "F5", "A5", "C6", "D6"]):
        at = 2.95 + index * 0.158
        harp(stage, name, at, 0.2 + index * 0.012, side=0.5 - index / 9, soft=0.35)
        celesta(stage, name, at, 0.03 + index * 0.008)
    timpani(stage, "D2", 3.75, 0.08)
    timpani(stage, "D2", 4.1, 0.14)
    # the worlds wake and the name rises: the theme, whole
    bars = (
        (NAME_AT, 1.45, "Bb1", ["Bb2", "F3", "Bb3", "D4"], ["D4", "F4", "Bb4"]),
        (5.87, 1.2, "F1", ["F2", "C3", "A3", "C4"], ["C4", "F4", "A4"]),
        (7.07, 1.2, "C2", ["C3", "G3", "C4", "E4"], ["C4", "E4", "G4"]),
        (8.27, 3.0, "D2", ["D3", "A3", "D4", "F#4"], ["D4", "F#4", "A4"]),
    )
    for bar, (at, long, root, bowed, sung) in enumerate(bars):
        last = bar == 3
        release = 2.3 if last else 0.5
        attack = 0.1 if bar == 0 else 0.22
        low(stage, root, at, long + (0 if last else 0.35), 0.26, attack=0.06, release=release)
        strings(stage, bowed, at, long + (0 if last else 0.4), 0.95, attack, release)
        choir(stage, sung, at, long + (0 if last else 0.4), 0.66, attack + 0.15, release)
        timpani(stage, root.replace("1", "2"), at, 0.4 if bar in (0, 3) else 0.18)
        notes = THEME[bar]
        for index, (name, share) in enumerate(notes):
            until = notes[index + 1][1] if index + 1 < len(notes) else 1.0
            held = (until - share) * long + (0.12 if not last else -0.6)
            horn(stage, name, at + share * long, held, 0.5)
            celesta(stage, name[:-1] + str(int(name[-1]) + 1), at + share * long, 0.07)
    for index, name in enumerate(["D4", "F#4", "A4", "D5", "F#5", "A5", "D6"]):
        harp(stage, name, 8.35 + index * 0.13, 0.17, side=-0.6 + index * 0.2, soft=0.4)
    return stage


REST_BAR = 4.4
# root, the broken chord under it and the melody over it, as (note, beat out of 8)
REST = (
    ("D2", ["D3", "A3", "D4", "F4"], ()),
    ("D2", ["D3", "A3", "E4", "F4"], ()),
    ("Bb1", ["Bb2", "F3", "Bb3", "D4"], (("F4", 0), ("D5", 3))),
    ("F2", ["F2", "C3", "A3", "C4"], (("C5", 0), ("A4", 4))),
    ("C2", ["C3", "G3", "C4", "E4"], (("G4", 0), ("C5", 2), ("E5", 4))),
    ("D2", ["D3", "A3", "D4", "F4"], (("D5", 0),)),
    ("Bb1", ["Bb2", "F3", "A3", "D4"], (("F4", 0), ("D5", 3), ("F5", 6))),
    ("F2", ["F2", "C3", "G3", "A3"], (("E5", 0), ("C5", 3), ("A4", 5))),
    ("C2", ["C3", "G3", "D4", "E4"], (("G4", 0), ("C5", 2), ("G5", 4))),
    ("D2", ["D3", "A3", "D4", "F4"], (("F5", 0), ("E5", 3), ("D5", 4))),
    ("G2", ["G2", "D3", "Bb3", "D4"], (("Bb4", 0), ("D5", 4))),
    ("D2", ["D3", "A3", "D4", "F4"], (("A4", 0), ("F4", 4))),
    ("Bb1", ["Bb2", "F3", "Bb3", "D4"], (("D5", 0), ("C5", 3), ("Bb4", 5))),
    ("A1", ["A2", "E3", "A3", "D4"], (("A4", 0), ("E5", 4))),
    ("Bb1", ["Bb2", "F3", "Bb3", "D4"], (("F4", 0), ("D5", 3))),
    ("C2", ["C3", "G3", "C4", "E4"], (("G4", 0), ("C5", 2), ("E5", 4))),
    ("D2", ["D3", "A3", "D4", "F#4"], (("D5", 0), ("A5", 4))),
)


def rest():
    """The rest, about 80 seconds: the theme by the fire, a harp and a celesta over slow strings."""
    stage = Stage(len(REST) * REST_BAR + 5.5)
    rng = random.Random(9)
    beat = REST_BAR / 8
    air(stage, 0.0, len(REST) * REST_BAR + 4, 0.4, 5.0, 6.0, color=0.035)
    for bar, (root, chord, tune) in enumerate(REST):
        at = 0.3 + bar * REST_BAR
        last = bar == len(REST) - 1
        long = REST_BAR + (3.5 if last else 1.5)
        low(stage, root, at, long, 0.09, attack=1.2, release=2.2)
        strings(stage, chord[1:], at, long, 0.24, attack=1.6, release=2.4)
        # the voices only come for the middle and the way home
        if bar >= 10:
            choir(stage, chord[2:], at, long, 0.13, attack=1.8, release=2.4)
        for index, step in enumerate((0, 1, 2, 3, 2, 1, 2, 1) if not last else (0, 1, 2, 3)):
            late = rng.uniform(0, 0.025)
            gain = (0.2 if index == 0 else 0.13) * rng.uniform(0.85, 1.1)
            harp(stage, chord[step], at + index * beat + late, gain, side=-0.45 + step * 0.25, soft=0.8)
        for name, when in tune:
            late = rng.uniform(0.01, 0.035)
            celesta(stage, name, at + when * beat + late, 0.2, seconds=3.2)
    return stage


PIECES = {"title": opening, "rest": rest}
