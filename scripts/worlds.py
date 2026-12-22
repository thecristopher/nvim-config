"""The music of each world: its own opening and its own rest, original pieces in the manner of its game.

Shadowfell is a lament for a lute, a lone voice and low strings. Limgrave is a choir and brass over
open fifths, and a fiddle by the fire. Limbo is guitars, drums and a blade, and embers over a slow
synthesizer. Every opening lands its theme on NAME_AT, when the name rises. The orchestra is the one
in scripts/score.py, and the instruments only one world needs live here.
"""

import math
import random

from score import (
    NAME_AT, RATE, STRINGS, Stage, ah, air, celesta, choir, harp, horn, low, pitch, sing, strings, timpani, wave_of,
)

OPENING_SECONDS = 11.4

SAW = wave_of([1 / n for n in range(1, 25)])
PAD = wave_of([1.0, 0.5, 0.28, 0.12, 0.05])


# ── the instruments of one world ─────────────────────────────────────────────────


def lute(stage, name, at, gain, side=0.0):
    """A course of two strings, the second one a hair late."""
    harp(stage, name, at, gain, side, seconds=2.2, soft=0.3)
    harp(stage, name, at + 0.012, gain * 0.45, side + 0.1, seconds=1.8, soft=0.55)


def voice(stage, name, at, seconds, gain, side=0.1):
    """One singer alone, close and unhurried."""
    stage.play(sing(ah(pitch(name)), pitch(name), seconds, 0.16, 0.45, 0.007), at, gain, side)


def fiddle(stage, name, at, seconds, gain, side=-0.15):
    """One bow on one string, leaning into the note."""
    stage.play(sing(STRINGS, pitch(name), seconds, 0.14, 0.4, 0.006), at, gain, side)


def struck(seconds, start, end, fall, body, skin):
    """Returns a drum: a tone that drops from one pitch to another under a burst of skin."""
    rng, soft, turn, out = random.Random(11), 0.0, 0.0, []
    for index in range(int(seconds * RATE)):
        time = index / RATE
        turn += 2 * math.pi * (end + (start - end) * math.exp(-time * fall)) / RATE
        soft += 0.3 * (rng.uniform(-1, 1) - soft)
        out.append((math.sin(turn) * math.exp(-time * body) + soft * math.exp(-time * skin)) * min(1.0, index / 40))
    return out


def frame_drum(stage, at, gain):
    """A hand on a wide skin."""
    stage.play(struck(1.4, 120, 68, 30, 4.5, 38), at, gain)


def kick(stage, at, gain):
    """The floor of the battle."""
    stage.play(struck(0.5, 170, 48, 38, 9, 90), at, gain)


def snare(stage, at, gain):
    """The crack over it, bright and short."""
    rng, last, out = random.Random(17), 0.0, []
    for index in range(int(0.35 * RATE)):
        time, now = index / RATE, rng.uniform(-1, 1)
        tone = 0.5 * math.sin(2 * math.pi * 190 * time) * math.exp(-time * 24)
        out.append((tone + 0.6 * (now - 0.6 * last) * math.exp(-time * 16)) * min(1.0, index / 20))
        last = now
    stage.play(out, at, gain, 0.08)


def crash(stage, at, gain, seconds=2.8):
    """A cymbal, apart on each side."""
    for side in (-0.8, 0.8):
        rng, last, out = random.Random(23 + int(side * 10)), 0.0, []
        for index in range(int(seconds * RATE)):
            now = rng.uniform(-1, 1)
            out.append((now - last) * math.exp(-index / RATE * 2.1) * min(1.0, index / 60))
            last = now
        stage.play(out, at, gain, side)


def blade(stage, at, gain, base=523.0, seconds=3.2):
    """Steel struck once: tones that belong to no chord, ringing away."""
    parts = ((1.0, 1.0, 1.1), (2.76, 0.6, 0.8), (5.4, 0.4, 0.5), (8.93, 0.22, 0.3), (11.3, 0.12, 0.16))
    count = int(seconds * RATE)
    out = [0.0] * count
    for ratio, level, life in parts:
        turn = 2 * math.pi * base * ratio / RATE
        for index in range(count):
            out[index] += level * math.sin(turn * index) * math.exp(-index / RATE / life)
    fade = int(0.4 * RATE)
    stage.play([v * min(1.0, i / 30, (count - i) / fade) for i, v in enumerate(out)], at, gain, 0.25)


def guitar(stage, root, at, seconds, gain, muted=False, release=0.02):
    """A power chord through a hot amplifier, played twice and thrown to both sides."""
    base, count = pitch(root), int(seconds * RATE)
    for side, detune in ((-0.75, 0.9985), (0.75, 1.0018)):
        steps = [base * ratio * detune * len(SAW) / RATE for ratio in (1.0, 1.4983, 2.0)]
        first, second, out = 0.0, 0.0, []
        for index in range(count):
            raw = sum(SAW[int(step * index) % len(SAW)] for step in steps)
            hold = math.exp(-index / RATE * (11 if muted else 0.7))
            hot = math.tanh(raw * 5 * hold)
            # the cabinet: nothing bright leaves it
            first += 0.34 * (hot - first)
            second += 0.34 * (first - second)
            out.append(second * min(1.0, index / 60, (count - index) / (release * RATE)))
        stage.play(out, at, gain, side)


def lead(stage, name, at, seconds, gain):
    """The hero's line, two bright oscillators a hair apart."""
    for side, detune in ((-0.3, 0.997), (0.3, 1.003)):
        stage.play(sing(SAW, pitch(name) * detune, seconds, 0.02, 0.18, 0.005), at, gain / 2, side)


def pad(stage, names, at, seconds, gain, attack=1.8, release=2.4):
    """A slow synthesizer that breathes under everything."""
    for index, name in enumerate(names):
        for side, detune in ((-0.6, 0.996), (0.6, 1.004)):
            stage.play(sing(PAD, pitch(name) * detune, seconds, attack, release, 0.002), at + index * 0.05, gain / len(names), side)


def embers(stage, seconds, gain, seed=31):
    """Small cracks of a fire, never in time."""
    rng, at = random.Random(seed), 0.5
    while at < seconds - 3:
        crack = [rng.uniform(-1, 1) * math.exp(-i / RATE * 420) for i in range(int(0.02 * RATE))]
        stage.play(crack, at, gain * rng.uniform(0.2, 1.0), rng.uniform(-0.8, 0.8))
        at += rng.expovariate(2.2)


# ── shared pieces ────────────────────────────────────────────────────────────────


def sung(notes, long):
    """Yields each note of a bar as (name, start, seconds). Notes are (name, share of the bar)."""
    for index, (name, share) in enumerate(notes):
        until = notes[index + 1][1] if index + 1 < len(notes) else 1.0
        yield name, share * long, (until - share) * long


def by_the_fire(bars, long, play_bar, tail=5.5):
    """Plays a rest bar by bar. play_bar takes (stage, bar, start, how long its chord rings)."""
    stage = Stage(len(bars) * long + tail)
    for index, bar in enumerate(bars):
        ring = long + (3.2 if index == len(bars) - 1 else 1.4)
        play_bar(stage, index, bar, 0.3 + index * long, ring)
    return stage


# ── Shadowfell ───────────────────────────────────────────────────────────────────

# start, length, root, low strings, voices behind and the melody
SHADOWFELL = (
    (NAME_AT, 1.5, "D2", ["D3", "A3", "D4"], ["D4", "F4", "A4"], (("A4", 0.0), ("F5", 0.5))),
    (5.92, 1.25, "Bb1", ["Bb2", "F3", "D4"], ["D4", "F4", "Bb4"], (("E5", 0.0), ("D5", 0.4))),
    (7.17, 1.25, "A1", ["A2", "E3", "C#4"], ["C#4", "E4", "A4"], (("G4", 0.0), ("C#5", 0.5))),
    (8.42, 2.8, "D2", ["D3", "A3", "F4"], ["D4", "F4", "A4"], (("D5", 0.0),)),
)


def shadowfell_opening():
    """A lute alone in the dark, a bass that walks down while the moon is covered, and one voice."""
    stage = Stage(OPENING_SECONDS)
    air(stage, 0.0, 6.0, 0.6, 2.4, 2.0, color=0.03)
    for name, at in (("D3", 0.2), ("C3", 1.3), ("Bb2", 2.4), ("A2", 3.4)):
        strings(stage, [name], at, 1.5, 0.34, attack=0.5, release=0.6)
        low(stage, name[:-1] + str(int(name[-1]) - 1), at, 1.5, 0.12, attack=0.5, release=0.6)
    lines = ("D4", "A3", "F4", "A3", "E4", "A3", "D4", "G3", "F4", "G3", "E4", "A3", "C#4", "E4", "A4")
    for index, name in enumerate(lines):
        lute(stage, name, 0.45 + index * 0.262, 0.16 + index * 0.008, side=-0.35 + 0.1 * (index % 4))
    voice(stage, "A4", 2.5, 1.0, 0.07)
    voice(stage, "G4", 3.4, 0.95, 0.09)
    for at, gain in ((2.95, 0.12), (3.45, 0.18), (3.95, 0.26)):
        frame_drum(stage, at, gain)
    for bar, (at, long, root, bowed, behind, tune) in enumerate(SHADOWFELL):
        last = bar == len(SHADOWFELL) - 1
        release = 2.0 if last else 0.5
        held = long + (0 if last else 0.35)
        low(stage, root, at, held, 0.26, attack=0.06, release=release)
        strings(stage, bowed, at, held, 0.8, attack=0.14, release=release)
        choir(stage, behind, at, held, 0.38, attack=0.3, release=release)
        frame_drum(stage, at, 0.5 if bar in (0, 3) else 0.3)
        frame_drum(stage, at + long * 0.66, 0.18)
        for name, start, seconds in sung(tune, long):
            voice(stage, name, at + start, seconds + (0.15 if not last else -0.5), 0.36)
        for index, name in enumerate((*bowed, behind[1], bowed[2], bowed[1])):
            lute(stage, name, at + index * long / 6 if not last else at + index * 0.22, 0.17, side=-0.4 + index * 0.12)
    celesta(stage, "D6", 9.3, 0.1)
    return stage


SHADOWFELL_REST = (
    ("D2", ("D3", "A3", "D4", "F4"), ()),
    ("D2", ("D3", "A3", "D4", "E4"), ()),
    ("D2", ("D3", "A3", "D4", "F4"), (("A4", 0.0), ("F4", 0.67))),
    ("C2", ("C3", "G3", "C4", "E4"), (("G4", 0.0), ("E4", 0.5))),
    ("Bb1", ("Bb2", "F3", "Bb3", "D4"), (("F4", 0.0), ("G4", 0.33), ("A4", 0.67))),
    ("A1", ("A2", "E3", "A3", "D4"), (("E4", 0.0),)),
    ("G1", ("G2", "D3", "G3", "Bb3"), (("Bb4", 0.0), ("A4", 0.5))),
    ("D2", ("D3", "A3", "D4", "F4"), (("F4", 0.0), ("D4", 0.67))),
    ("A1", ("A2", "E3", "A3", "C#4"), (("E4", 0.0), ("C#5", 0.5))),
    ("D2", ("D3", "A3", "D4", "F4"), (("D5", 0.0),)),
    ("Bb1", ("Bb2", "F3", "Bb3", "D4"), (("D5", 0.0), ("F5", 0.5))),
    ("F1", ("F2", "C3", "A3", "C4"), (("C5", 0.0), ("A4", 0.67))),
    ("G1", ("G2", "D3", "G3", "Bb3"), (("Bb4", 0.0), ("G4", 0.5))),
    ("A1", ("A2", "E3", "A3", "C#4"), (("A4", 0.0), ("G4", 0.5), ("E4", 0.83))),
    ("D2", ("D3", "A3", "D4", "F4"), (("F4", 0.0),)),
    ("G1", ("G2", "D3", "Bb3", "D4"), (("Bb4", 0.0), ("A4", 0.67))),
    ("D2", ("D3", "A3", "D4", "F4"), (("D4", 0.0),)),
)


def shadowfell_rest():
    """The camp at night: a lute that turns in six, a voice that hums from far, two bells of moonlight."""
    rng, long = random.Random(4), 4.5

    def play_bar(stage, index, bar, at, ring):
        root, chord, tune = bar
        low(stage, root, at, ring, 0.08, attack=1.0, release=2.0)
        strings(stage, chord[1:3], at, ring, 0.17, attack=1.6, release=2.2)
        for step, note in enumerate((0, 1, 2, 3, 2, 1)):
            gain = (0.2 if step == 0 else 0.13) * rng.uniform(0.85, 1.1)
            lute(stage, chord[note], at + step * long / 6 + rng.uniform(0, 0.03), gain, side=-0.4 + note * 0.2)
        for name, start, seconds in sung(tune, long):
            # the first half is a low string, the voice only comes once the fire is low
            play = voice if index >= 8 else fiddle
            play(stage, name, at + start, seconds + 0.35, 0.13)
        if index % 4 == 1:
            celesta(stage, "A5", at + long * 0.5, 0.08, seconds=3.2)
            celesta(stage, "D6", at + long * 0.67, 0.07, seconds=3.2)

    stage = by_the_fire(SHADOWFELL_REST, long, play_bar)
    air(stage, 0.0, stage.size / RATE - 1, 0.3, 5.0, 6.0, color=0.03)
    return stage


# ── Limgrave ─────────────────────────────────────────────────────────────────────

LIMGRAVE = (
    (NAME_AT, 1.5, "E2", ["E3", "B3", "E4", "G4"], ["E4", "B4", "E5"], (("B4", 0.0), ("E5", 0.4))),
    (5.92, 1.25, "C2", ["C3", "G3", "C4", "E4"], ["E4", "G4", "C5"], (("G5", 0.0), ("F#5", 0.6))),
    (7.17, 1.25, "A1", ["A2", "E3", "A3", "C4"], ["C4", "E4", "A4"], (("E5", 0.0), ("C5", 0.6))),
    (8.42, 2.8, "E2", ["E3", "B3", "E4", "G#4"], ["E4", "G#4", "B4"], (("B4", 0.0),)),
)


def limgrave_opening():
    """Basses that circle under a murmuring choir, drums that call, and the whole host at the tree."""
    stage = Stage(OPENING_SECONDS)
    air(stage, 0.0, 5.0, 0.9, 2.6, 1.0)
    low(stage, "E2", 0.1, 4.6, 0.16, attack=1.6, release=0.4)
    low(stage, "B1", 1.2, 3.4, 0.1, attack=1.4, release=0.4)
    choir(stage, ["E3", "B3"], 0.5, 2.2, 0.16, attack=1.2, release=0.7)
    choir(stage, ["E3", "C4"], 2.2, 1.2, 0.24, attack=0.5, release=0.5)
    choir(stage, ["F#3", "B3", "D#4"], 3.2, 1.35, 0.36, attack=0.4, release=0.3)
    # three notes over and over, closer to a march each time
    turning = ("E3", "G3", "F#3", "E3", "B3", "A3", "G3", "F#3", "E3", "G3", "C4", "B3", "F#3", "A3", "D#4")
    for index, name in enumerate(turning):
        strings(stage, [name], 1.0 + index * 0.225, 0.26, 0.14 + index * 0.02, attack=0.03, release=0.12)
    for index in range(9):
        timpani(stage, "E2" if index % 3 else "B2", 3.1 + index * 0.145, 0.06 + index * 0.03, seconds=1.2)
    for bar, (at, long, root, bowed, host, tune) in enumerate(LIMGRAVE):
        last = bar == len(LIMGRAVE) - 1
        release = 2.2 if last else 0.4
        held = long + (0 if last else 0.3)
        low(stage, root, at, held, 0.3, attack=0.04, release=release)
        strings(stage, bowed, at, held, 0.9, attack=0.08, release=release)
        choir(stage, host, at, held, 0.95, attack=0.16, release=release)
        timpani(stage, root.replace("1", "2"), at, 0.55)
        for beat in () if last else (0.5, 0.67, 0.83):
            timpani(stage, root.replace("1", "2"), at + beat * long, 0.2, seconds=1.2)
        for name, start, seconds in sung(tune, long):
            length = seconds + (0.1 if not last else -0.5)
            horn(stage, name, at + start, length, 0.5)
            horn(stage, name[:-1] + str(int(name[-1]) - 1), at + start, length, 0.34, side=0.3)
    # the ray of grace, the only gentle thing in it
    for index, name in enumerate(("E5", "G#5", "B5", "E6")):
        celesta(stage, name, 8.9 + index * 0.24, 0.11)
    return stage


LIMGRAVE_REST = (
    ("E2", ("E3", "B3"), ()),
    ("E2", ("E3", "B3"), (("B4", 0.25),)),
    ("C2", ("G3", "E4"), (("E5", 0.0), ("D5", 0.5), ("B4", 0.75))),
    ("D2", ("A3", "D4"), (("A4", 0.0),)),
    ("E2", ("G3", "B3"), (("G4", 0.0), ("A4", 0.5), ("B4", 0.75))),
    ("E2", ("E3", "B3"), ()),
    ("A1", ("E3", "C4"), (("C5", 0.0), ("B4", 0.5), ("A4", 0.75))),
    ("E2", ("E3", "B3"), (("B4", 0.0), ("G4", 0.6))),
    ("C2", ("G3", "C4"), (("E4", 0.0), ("G4", 0.5))),
    ("B1", ("F#3", "B3"), (("F#4", 0.0),)),
    ("C2", ("G3", "E4"), (("G5", 0.0), ("F#5", 0.5), ("E5", 0.75))),
    ("G1", ("D3", "B3"), (("D5", 0.0), ("B4", 0.5))),
    ("A1", ("E3", "C4"), (("A4", 0.0), ("C5", 0.5), ("E5", 0.75))),
    ("B1", ("F#3", "B3"), (("D5", 0.0), ("B4", 0.6))),
    ("E2", ("E3", "B3"), (("E5", 0.0),)),
    ("E2", ("E3", "G#3"), (("B4", 0.0),)),
)


def limgrave_rest():
    """A merchant's fiddle at a ruined church: open fifths, wind in the grass and a lot of silence."""
    rng, long = random.Random(6), 5.0

    def play_bar(stage, index, bar, at, ring):
        root, fifth, tune = bar
        low(stage, root, at, ring, 0.09, attack=1.6, release=2.4)
        strings(stage, fifth, at, ring, 0.16, attack=2.0, release=2.4)
        if index >= 8:
            choir(stage, fifth, at, ring, 0.08, attack=2.0, release=2.4)
        for name, start, seconds in sung(tune, long):
            fiddle(stage, name, at + start + rng.uniform(0, 0.05), seconds + 0.25, 0.15)
        for name, beat in ((root[:-1] + "3", 0.0), (fifth[0], 0.375), (fifth[1], 0.625)):
            harp(stage, name, at + beat * long + rng.uniform(0, 0.04), 0.12, side=0.35, soft=0.75)

    stage = by_the_fire(LIMGRAVE_REST, long, play_bar)
    air(stage, 0.0, stage.size / RATE - 1, 0.75, 4.0, 6.0)
    embers(stage, stage.size / RATE, 0.05)
    return stage


# ── Limbo ────────────────────────────────────────────────────────────────────────

BEAT = 0.4
# four bars of four beats would not fit under the name, so the last one is only its first chord
LIMBO = (
    ("E2", ["E3", "B3"], (("B4", 0.0), ("E5", 0.25), ("F5", 0.75))),
    ("C2", ["E3", "C4"], (("G5", 0.0), ("E5", 0.5), ("D5", 0.75))),
    ("F2", ["F3", "C4"], (("F5", 0.0), ("A5", 0.375), ("G5", 0.75))),
)
GALLOP = (0.0, 0.5, 0.75, 1.0, 1.5, 1.75, 2.0, 2.5, 2.75, 3.0, 3.5)


def limbo_bar(stage, at, bar):
    """One bar of the fight: the riff, the drums, the low voices and the hero over them."""
    root, voices, tune = bar
    guitar(stage, root, at, BEAT * 1.4, 0.5)
    for beat in GALLOP[3:]:
        guitar(stage, root, at + beat * BEAT, 0.17, 0.42, muted=True)
    for beat in range(4):
        kick(stage, at + beat * BEAT, 0.75)
        if beat % 2:
            snare(stage, at + beat * BEAT, 0.42)
    choir(stage, voices, at, BEAT * 4.2, 0.4, attack=0.1, release=0.3)
    low(stage, root, at, BEAT * 4, 0.22, attack=0.02, release=0.15)
    for name, start, seconds in sung(tune, BEAT * 4):
        lead(stage, name, at + start, seconds + 0.05, 0.3)


def limbo_opening():
    """A pulse under burning rock, a disc that tears open, and the Soulsword on the downbeat."""
    stage = Stage(OPENING_SECONDS)
    air(stage, 0.0, NAME_AT, 1.1, 4.0, 0.08, color=0.12)
    low(stage, "E2", 0.1, 4.2, 0.18, attack=1.2, release=0.1)
    pad(stage, ["E3", "F3"], 0.3, 4.0, 0.2, attack=1.8, release=0.2)
    pulses = int((NAME_AT - 1.2) / (BEAT / 2))
    for index in range(pulses):
        at = NAME_AT - (pulses - index) * BEAT / 2
        root = "F2" if index % 8 in (6, 7) else "E2"
        guitar(stage, root, at, 0.17, 0.1 + 0.3 * index / pulses, muted=True)
        if index % 2 == 0:
            kick(stage, at, 0.25 + 0.4 * index / pulses)
    for index in range(8):
        snare(stage, NAME_AT - (8 - index) * BEAT / 4, 0.08 + index * 0.035)
    blade(stage, 2.95, 0.05, base=784.0, seconds=1.6)
    blade(stage, NAME_AT, 0.2)
    crash(stage, NAME_AT, 0.16)
    for index, bar in enumerate(LIMBO):
        limbo_bar(stage, NAME_AT + index * BEAT * 4, bar)
    end = NAME_AT + len(LIMBO) * BEAT * 4
    guitar(stage, "E2", end, 1.9, 0.55, release=1.5)
    kick(stage, end, 0.85)
    crash(stage, end, 0.16, seconds=1.9)
    low(stage, "E2", end, 1.9, 0.26, attack=0.02, release=1.2)
    choir(stage, ["E3", "B3", "E4"], end, 1.9, 0.5, attack=0.1, release=1.2)
    lead(stage, "E5", end, 1.2, 0.3)
    blade(stage, end, 0.08, base=659.0, seconds=1.9)
    return stage


LIMBO_REST = (
    ("E2", ("E3", "B3", "F4"), ()),
    ("E2", ("E3", "B3", "E4"), (("B4", 0.0), ("E5", 0.5))),
    ("C2", ("C3", "G3", "E4"), (("G5", 0.0),)),
    ("F2", ("F3", "C4", "E4"), (("F5", 0.0), ("E5", 0.5))),
    ("E2", ("E3", "B3", "G4"), (("B4", 0.0),)),
    ("A1", ("A2", "E3", "C4"), (("C5", 0.0), ("E5", 0.5))),
    ("F2", ("F3", "C4", "A4"), (("A5", 0.0), ("G5", 0.5))),
    ("E2", ("E3", "B3", "G4"), (("E5", 0.0),)),
    ("C2", ("C3", "G3", "D4"), (("D5", 0.0), ("G5", 0.5))),
    ("D2", ("D3", "A3", "F4"), (("F5", 0.0), ("D5", 0.5))),
    ("A1", ("A2", "E3", "B3"), (("C5", 0.0), ("B4", 0.5))),
    ("F2", ("F3", "C4", "A4"), (("A4", 0.0), ("C5", 0.5))),
    ("E2", ("E3", "B3", "F4"), (("B4", 0.0), ("F5", 0.5))),
    ("E2", ("E3", "B3", "E4"), (("E5", 0.0),)),
)


def limbo_rest():
    """Limbo when nobody attacks: a slow machine, embers, and the hero's theme on small bells."""
    long = 5.6

    def play_bar(stage, index, bar, at, ring):
        root, chord, tune = bar
        low(stage, root, at, ring, 0.12, attack=1.4, release=2.4)
        pad(stage, chord, at, ring, 0.3, attack=2.0, release=2.6)
        # a heart, far below
        kick(stage, at, 0.13)
        kick(stage, at + 0.42, 0.08)
        if index >= 7:
            choir(stage, chord[:2], at, ring, 0.09, attack=2.0, release=2.4)
        for name, start, _ in sung(tune, long):
            celesta(stage, name, at + start, 0.17, seconds=3.6)
            celesta(stage, name, at + start + long / 8, 0.05, side=-0.5, seconds=3.0)

    stage = by_the_fire(LIMBO_REST, long, play_bar)
    embers(stage, stage.size / RATE, 0.12)
    air(stage, 0.0, stage.size / RATE - 1, 0.35, 5.0, 6.0, color=0.025)
    return stage


PIECES = {
    "shadowfell": {"title": shadowfell_opening, "rest": shadowfell_rest},
    "limgrave": {"title": limgrave_opening, "rest": limgrave_rest},
    "limbo": {"title": limbo_opening, "rest": limbo_rest},
}
