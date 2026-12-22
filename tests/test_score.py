"""Checks the music against the notes it is written in and the moments it plays under."""

import math
import os
import re
import sys
import unittest

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
sys.path.insert(0, os.path.join(ROOT, "scripts"))

import score
import worlds


def strength(samples, freq):
    """Returns how much of a frequency a sound holds."""
    turn = 2 * math.pi * freq / score.RATE
    real = sum(value * math.cos(turn * index) for index, value in enumerate(samples))
    unreal = sum(value * math.sin(turn * index) for index, value in enumerate(samples))
    return math.hypot(real, unreal)


class ScoreTest(unittest.TestCase):
    def test_names_every_note(self):
        self.assertAlmostEqual(score.pitch("A4"), 440.0)
        self.assertAlmostEqual(score.pitch("F#4"), 369.99, places=2)
        self.assertAlmostEqual(score.pitch("Bb3"), 233.08, places=2)

    def test_tunes_the_harp_malenia_plays(self):
        stage = score.Stage(0.6)
        score.harp(stage, "A3", 0, 1)
        heard = stage.left[4000:20000]
        right = strength(heard, 220.0)
        self.assertGreater(right, strength(heard, 220.0 * 2 ** (30 / 1200)))
        self.assertGreater(right, strength(heard, 220.0 * 2 ** (-30 / 1200)))

    def test_places_claire_on_her_side(self):
        stage = score.Stage(0.1)
        stage.play([1.0], 0, 1, side=-1)
        self.assertAlmostEqual(stage.left[0], 1.0)
        self.assertAlmostEqual(stage.right[0], 0.0)

    def test_never_plays_past_the_end(self):
        stage = score.Stage(0.01)
        stage.play([1.0] * score.RATE, 0.005, 1)
        self.assertEqual(len(stage.left), stage.size)

    def test_the_name_rises_on_the_downbeat(self):
        with open(os.path.join(ROOT, "lua/yggdrasil/opening/actions/init.lua"), encoding="utf-8") as source:
            times = source.read().split("M.TIMES = {")[1]
        rises = int(re.search(r"name = { from = (\d+)", times)[1]) / 1000
        self.assertLess(abs(score.NAME_AT - rises), 0.15)

    def test_every_world_opens_and_rests(self):
        for world, pieces in worlds.PIECES.items():
            self.assertEqual(set(pieces), {"title", "rest"}, world)

    def test_the_worlds_land_with_the_name(self):
        self.assertEqual(worlds.SHADOWFELL[0][0], score.NAME_AT)
        self.assertEqual(worlds.LIMGRAVE[0][0], score.NAME_AT)

    def test_the_worlds_end_before_the_opening_leaves(self):
        for bars in (worlds.SHADOWFELL, worlds.LIMGRAVE):
            for (start, long, *_), following in zip(bars, bars[1:]):
                self.assertAlmostEqual(start + long, following[0], places=2)
            self.assertLessEqual(bars[-1][0] + bars[-1][1], worlds.OPENING_SECONDS)
        self.assertLess(score.NAME_AT + len(worlds.LIMBO) * 4 * worlds.BEAT + 1.9, worlds.OPENING_SECONDS)

    def test_inde_sings_every_note_until_the_next(self):
        self.assertEqual(list(worlds.sung((("A4", 0.0), ("F5", 0.5)), 2.0)), [("A4", 0.0, 1.0), ("F5", 1.0, 1.0)])


if __name__ == "__main__":
    unittest.main()
