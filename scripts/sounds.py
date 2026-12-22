#!/usr/bin/env python3
"""Builds the synthesized franchise sounds into sounds/<franchise>/<event>.wav, and the music
(scripts/score.py, and scripts/worlds.py for each world's own) into .m4a, since it is long and in
stereo.

Tones and noise are synthesized here and ffmpeg adds the room (echo, filters). The clips from the
games live next to them and are left alone. Only the standard library is needed, plus ffmpeg.

Usage:
    python3 scripts/sounds.py                 # every franchise
    python3 scripts/sounds.py elizabeth   # just one
    python3 scripts/sounds.py --music         # only the music, about a minute
    python3 scripts/sounds.py --music limbo   # just one world's, or "yggdrasil" for the shared theme
    python3 scripts/sounds.py --clips         # finish the game clips listed in CLIPS
    python3 scripts/sounds.py --clips elizabeth   # just one franchise's clips
    python3 scripts/sounds.py --variants      # derive the VARIANTS of the frequent sounds again
    python3 scripts/sounds.py --import ~/Downloads/clip.mp3 elizabeth bought
    python3 scripts/sounds.py --voice ~/Downloads/line.mp3 elizabeth raccoon_city morning
    python3 scripts/sounds.py --typewriter ~/Downloads/type_open.wav ~/Downloads/type_type.wav elizabeth grace
"""

import array
import concurrent.futures
import glob
import math
import os
import random
import shutil
import struct
import subprocess
import sys
import tempfile
import wave

import score
import worlds

RATE = 44100
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "sounds")
# every sound peaks here, quiet enough to never startle anyone mid session
PEAK = 0.45


# ── building blocks ──────────────────────────────────────────────────────────────


def silence(seconds):
    """Returns seconds of nothing."""
    return [0.0] * int(seconds * RATE)


def tone(freq, seconds, shape="sine", glide_to=None):
    """Returns an oscillator, optionally gliding to another frequency.

    Args:
        freq: starting frequency in Hz.
        seconds: length.
        shape: sine, saw, square or triangle.
        glide_to: frequency reached at the end, None keeps it steady.
    """
    count = int(seconds * RATE)
    out, phase = [], 0.0
    for index in range(count):
        current = freq if glide_to is None else freq + (glide_to - freq) * index / count
        phase = (phase + current / RATE) % 1.0
        out.append(_shape(shape, phase))
    return out


def _shape(shape, phase):
    if shape == "saw":
        return 2.0 * phase - 1.0
    if shape == "square":
        return 1.0 if phase < 0.5 else -1.0
    if shape == "triangle":
        return 4.0 * abs(phase - 0.5) - 1.0
    return math.sin(2 * math.pi * phase)


def noise(seconds, seed=7):
    """Returns white noise, seeded so every build sounds the same."""
    rng = random.Random(seed)
    return [rng.uniform(-1.0, 1.0) for _ in range(int(seconds * RATE))]


def envelope(samples, attack=0.01, release=0.2, curve=1.0):
    """Fades a sound in over attack seconds and out over release seconds."""
    count = len(samples)
    rise, fall = max(1, int(attack * RATE)), max(1, int(release * RATE))
    out = []
    for index, value in enumerate(samples):
        gain = min(1.0, index / rise, (count - index) / fall)
        out.append(value * max(0.0, gain) ** curve)
    return out


def decay(samples, seconds):
    """Lets a struck sound ring out, losing most of its energy over seconds."""
    return [value * math.exp(-index / (seconds * RATE)) for index, value in enumerate(samples)]


def lowpass(samples, cutoff):
    """One pole lowpass, cutoff in Hz, or a function of the sample index for sweeps."""
    out, last = [], 0.0
    for index, value in enumerate(samples):
        freq = float(cutoff(index)) if callable(cutoff) else float(cutoff)
        alpha = 1.0 - math.exp(-2 * math.pi * freq / RATE)
        last += alpha * (value - last)
        out.append(last)
    return out


def highpass(samples, cutoff):
    """One pole highpass, the noise left once the lowpass is taken away."""
    low = lowpass(samples, cutoff)
    return [value - smooth for value, smooth in zip(samples, low)]


def mix(*layers):
    """Adds layers together, (samples, gain, offset_seconds) each."""
    length = max(int(offset * RATE) + len(samples) for samples, _, offset in layers)
    out = [0.0] * length
    for samples, gain, offset in layers:
        start = int(offset * RATE)
        for index, value in enumerate(samples):
            out[start + index] += value * gain
    return out


def chord(freqs, seconds, shape="saw", detune=0.004):
    """Stacks detuned voices for every frequency, the way an ensemble sounds wide."""
    voices = []
    for freq in freqs:
        for spread in (-detune, 0.0, detune):
            voices.append((tone(freq * (1 + spread), seconds, shape), 1.0 / (len(freqs) * 3), 0.0))
    return mix(*voices)


def bell(freq, seconds):
    """A struck bell: a few inharmonic partials ringing out at their own pace."""
    partials = [(1.0, 1.0, 1.0), (2.76, 0.5, 0.6), (5.4, 0.25, 0.35), (8.9, 0.12, 0.2)]
    # partials near the top of hearing only add a harsh fizz, so they stay out
    audible = [partial for partial in partials if freq * partial[0] < 15000]
    layers = [(decay(tone(freq * ratio, seconds), seconds * life), gain, 0.0) for ratio, gain, life in audible]
    return envelope(mix(*layers), attack=0.002, release=seconds * 0.3)


def thump(freq, seconds):
    """A low hit with a pitch drop, a heartbeat or a door slamming shut."""
    body = decay(tone(freq * 1.8, seconds, glide_to=freq), seconds * 0.25)
    click = decay(lowpass(noise(seconds, seed=int(freq)), 900), seconds * 0.05)
    return envelope(mix((body, 1.0, 0.0), (click, 0.4, 0.0)), attack=0.002, release=0.05)


# ── recipes ──────────────────────────────────────────────────────────────────────
# Each returns (samples, ffmpeg filter).

# a big hall: three echoes, each further and fainter
HALL = "aecho=0.8:0.8:90|240|520:0.45|0.3|0.18"
ROOM = "aecho=0.8:0.6:40|110:0.35|0.18"


def er_choir_pad(freqs, seconds, brightness):
    """Detuned saws through a slowly opening filter, the closest thing to a choir from scratch."""
    pad = chord(freqs, seconds, "saw", detune=0.006)
    count = len(pad)
    return lowpass(pad, lambda index: 250 + brightness * index / count)


# Elizabeth: the road between nine worlds. Music box notes for her, wind and rings of light for every
# crossing, and a heartbeat for whoever bars the way.
OPEN_SKY = "aecho=0.8:0.7:60|160|340:0.4|0.25|0.12"

# notes by name, so the melodies read like a score
NOTE = {
    "C5": 523.25, "D5": 587.33, "E5": 659.25, "F5": 698.46, "G5": 783.99, "A5": 880.0,
    "B5": 987.77, "C6": 1046.5, "D6": 1174.66, "E6": 1318.51, "G6": 1567.98, "A4": 440.0,
    "E4": 329.63, "C4": 261.63, "G4": 392.0, "A3": 220.0,
}


def music_box(name, seconds=1.2):
    """A music box tine: a bright bell with a quick fade."""
    return decay(bell(NOTE[name], seconds), seconds * 0.35)


def melody(names, gap, seconds=1.2):
    """Plays notes one after another, gap seconds apart."""
    return mix(*[(music_box(name, seconds), 0.6, index * gap) for index, name in enumerate(names)])


def wind(seconds, seed, rising=True):
    """Air moving past: low noise whose brightness rises or falls."""
    span = seconds * RATE

    def cutoff(index):
        into = index / span
        return 180 + 900 * (into if rising else 1 - into)

    return envelope(lowpass(noise(seconds, seed=seed), cutoff), attack=0.15, release=0.3)


# short sounds that follow every keypress: built dry and quiet, loudnorm cannot measure them
UI = {"pad": 0.05, "loudness": None, "gain": -6, "trim": True}
# moments: their echo trimmed so nothing rings longer than the banner it belongs to
MOMENT = {"trim": True}
DRY = "anull"
LITTLE_ROOM = "aecho=0.8:0.5:30:0.18"


def tine(freq, seconds):
    """One music box tine at any pitch, struck and gone."""
    return decay(bell(freq, seconds), seconds * 0.3)


def el_portal():
    # timed to the rings: they close by 0.8 s on a rising hum, hold while the next place is
    # announced, and open with a falling breath at 1.65 s
    closing = mix(
        (envelope(tone(110, 0.85, glide_to=330), attack=0.3, release=0.15), 0.5, 0.0),
        (wind(0.85, 11, rising=True), 0.7, 0.0),
    )
    announce = mix((tine(NOTE["C6"], 0.9), 0.5, 0.0), (tine(NOTE["E6"], 0.9), 0.4, 0.06))
    opening = mix(
        (envelope(tone(330, 0.8, glide_to=130), attack=0.02, release=0.5), 0.4, 0.0),
        (wind(0.9, 13, rising=False), 0.7, 0.0),
    )
    return mix((closing, 1.0, 0.0), (thump(70, 0.3), 0.5, 0.8), (announce, 0.6, 1.05), (opening, 1.0, 1.65)), ROOM, MOMENT


def el_fog():
    # wind through the fog wall, rising and passing
    gust = lowpass(noise(1.5, seed=13), lambda index: 500 + 700 * math.sin(math.pi * index / (1.5 * RATE)))
    return envelope(gust, attack=0.5, release=0.7), ROOM, MOMENT


def el_door():
    # an old door: the latch, the hinge groaning open, and the room beyond it
    latch = mix((decay(highpass(noise(0.05, seed=71), 1200), 0.01), 1.0, 0.0), (thump(120, 0.15), 0.6, 0.02))
    groan = envelope(lowpass(tone(95, 1.1, "saw", glide_to=140), 700), attack=0.25, release=0.4)
    shut = mix((thump(60, 0.4), 1.0, 0.0), (decay(lowpass(noise(0.2, seed=73), 900), 0.05), 0.6, 0.0))
    return mix((latch, 0.6, 0.0), (groan, 0.3, 0.2), (shut, 0.9, 1.7)), ROOM, MOMENT


def el_grace():
    # a waypoint found, and every time Claude finishes: short, bright, never in the way
    return melody(["C5", "E5", "G5", "C6", "E6"], 0.09, 1.1), OPEN_SKY, MOMENT


def el_bought():
    # a trader's scale: a bright ka-ching and the drawer
    ka = decay(highpass(noise(0.04, seed=61), 2500), 0.008)
    ching = mix((tine(2093.0, 0.9), 0.7, 0.0), (tine(2637.0, 0.9), 0.5, 0.02))
    drawer = lowpass(decay(noise(0.12, seed=62), 0.04), 600)
    return mix((ka, 0.6, 0.0), (ching, 1.0, 0.05), (drawer, 0.4, 0.2)), LITTLE_ROOM, MOMENT


def el_welcome():
    # the bell over a trader's door, a little jingle as it swings
    strikes = mix((tine(1318.5, 1.2), 0.7, 0.0), (tine(1046.5, 1.2), 0.6, 0.18))
    jingle = mix(*[(tine(2400.0 + 180 * index, 0.25), 0.18, 0.04 * index) for index in range(6)])
    return mix((strikes, 1.0, 0.0), (jingle, 1.0, 0.02)), OPEN_SKY, MOMENT


def el_merchant():
    # the trader answering: a soft ding dong
    return melody(["E6", "C6"], 0.22, 1.1), OPEN_SKY, MOMENT


def el_weapon():
    # a pass she loved: a blade drawn clean and a bright chord off its edge
    drawn = envelope(highpass(wind(0.35, 29, rising=True), 900), attack=0.05, release=0.15)
    return mix((drawn, 0.5, 0.0), (melody(["G5", "C6", "E6"], 0.05, 1.2), 0.8, 0.2)), OPEN_SKY, MOMENT


def el_expedition():
    # setting out: a low horn over the hills and the wind taking the road
    horn = envelope(lowpass(chord([130.81, 196.0], 1.6, "saw"), 700), attack=0.25, release=0.8)
    return mix((horn, 0.7, 0.0), (wind(1.6, 31, rising=False), 0.35, 0.2)), OPEN_SKY, MOMENT


def el_hud_open():
    # the satchel opening: a quick swish and a bright tine
    swish = wind(0.22, 41, rising=True)
    return mix((swish, 0.7, 0.0), (tine(NOTE["C6"], 0.35), 0.5, 0.14)), LITTLE_ROOM, dict(UI, gain=0)


def el_hud_close():
    swish = wind(0.22, 43, rising=False)
    return mix((swish, 0.7, 0.0), (tine(NOTE["G5"], 0.35), 0.45, 0.1)), LITTLE_ROOM, dict(UI, gain=0)


def el_hud_move():
    # going through the satchel: the softest tick
    tick = decay(highpass(noise(0.02, seed=47), 3000), 0.003)
    glass = tine(2637.0, 0.08)
    return mix((tick, 0.5, 0.0), (glass, 0.25, 0.0)), DRY, dict(UI, gain=-12)


def el_hud_select():
    return tine(NOTE["C6"], 0.4), DRY, dict(UI, gain=-9)


def el_hud_back():
    return mix((tine(NOTE["G5"], 0.35), 0.8, 0.0), (tine(NOTE["E5"], 0.35), 0.5, 0.07)), DRY, dict(UI, gain=-9)


def el_boss():
    layers, at = [], 0.0
    for gap in (0.7, 0.6, 0.5, 0.42, 0.36):
        layers += [(thump(50, 0.35), 0.9, at), (thump(46, 0.3), 0.55, at + 0.16)]
        at += gap
    dread = envelope(lowpass(chord([110.0, 116.54], at + 0.5, "saw"), 500), attack=0.8, release=0.6)
    return mix((dread, 0.5, 0.0), *layers), OPEN_SKY


def el_felled():
    # the last blow lands and the road clears
    return mix((thump(55, 0.5), 0.9, 0.0), (melody(["C5", "G5", "C6"], 0.09, 1.4), 0.7, 0.15)), OPEN_SKY


def el_great():
    # a world saved: the choir opens over a climbing run
    swell = envelope(er_choir_pad([261.63, 329.63, 392.0, 523.25], 3.2, 2600), attack=0.5, release=1.4)
    run = melody(["C5", "E5", "G5", "C6", "E6", "G6"], 0.12, 1.6)
    return mix((thump(50, 0.6), 0.8, 0.0), (swell, 0.7, 0.1), (run, 0.6, 0.25)), OPEN_SKY


def el_died():
    falling = melody(["E5", "C5", "A4", "E4"], 0.32, 1.6)
    return mix((thump(45, 0.7), 1.0, 0.0), (falling, 0.7, 0.35)), OPEN_SKY


def el_cleansed():
    sparkle = melody(["G5", "B5", "D6", "G6"], 0.07, 1.0)
    shimmer = envelope(lowpass(noise(1.0, seed=17), lambda index: 2000 + 3000 * index / RATE), 0.3, 0.5)
    return mix((sparkle, 0.8, 0.0), (highpass(shimmer, 1800), 0.2, 0.1)), OPEN_SKY


def el_region():
    swish = wind(0.6, 21, rising=True)
    return mix((swish, 0.7, 0.0), (melody(["A4", "C5", "E5"], 0.09, 1.4), 0.7, 0.45)), OPEN_SKY


def el_zone():
    return music_box("E6", 1.4), OPEN_SKY


def el_phantom():
    pad = envelope(er_choir_pad([440.0, 554.37, 659.25], 2.0, 1400), attack=1.2, release=0.7)
    return pad, OPEN_SKY


def el_continue():
    return melody(["G5", "C6"], 0.18, 1.4), OPEN_SKY


def el_summon():
    return melody(["C5", "D5", "E5", "G5", "A5", "C6", "D6", "E6"], 0.06, 1.2), OPEN_SKY


def el_comfort():
    return melody(["E5", "C5"], 0.35, 1.6), OPEN_SKY


# ── trophy: a feat unlocked, short and bright so it never steps on a banner ─────────────


def el_trophy():
    # the music box runs up the chord and a bell answers from the tree
    run = melody(["C6", "E6", "G6", "C6"], 0.09, 1.0)
    return mix((run, 0.8, 0.0), (decay(bell(NOTE["C5"], 1.4), 0.5), 0.4, 0.3)), OPEN_SKY


RECIPES = {
    # every one of hers is built here, nothing is a clip
    "elizabeth": {
        "portal": el_portal, "fog": el_fog, "door": el_door, "boss": el_boss,
        "felled": el_felled, "great": el_great, "died": el_died, "grace": el_grace,
        "cleansed": el_cleansed, "region": el_region, "zone": el_zone, "phantom": el_phantom,
        "continue": el_continue, "summon": el_summon, "comfort": el_comfort, "bought": el_bought,
        "welcome": el_welcome, "merchant": el_merchant, "weapon": el_weapon,
        "expedition": el_expedition, "trophy": el_trophy, "hud_open": el_hud_open, "hud_close": el_hud_close,
        "hud_move": el_hud_move, "hud_select": el_hud_select, "hud_back": el_hud_back,
    },
}


# ── music ────────────────────────────────────────────────────────────────────────

# how loud each piece plays, in LUFS: the rest is meant for a nap
MUSIC = {"elizabeth": {"title": -21, "rest": -27}}
# how long the hall rings and how much of it is heard over the orchestra
HALL_SECONDS, HALL_SHARE = 2.8, 0.42
# drums and guitars blur in a stone hall, so Limbo's fight stands closer
CLOSER = {("limbo", "title"): 0.2}
# the theme every world without its own music plays, and the journey before one is chosen
SHARED = "yggdrasil"


def write_stereo(path, left, right):
    """Writes two channels as 16 bit samples, the loudest point near the top."""
    loudest = max(max(map(abs, left)), max(map(abs, right))) or 1.0
    frames = array.array("h", bytes(4 * len(left)))
    frames[0::2] = array.array("h", [int(value / loudest * 29000) for value in left])
    frames[1::2] = array.array("h", [int(value / loudest * 29000) for value in right])
    with wave.open(path, "wb") as out:
        out.setnchannels(2)
        out.setsampwidth(2)
        out.setframerate(RATE)
        out.writeframes(frames.tobytes())


def write_hall(path):
    """Writes the echo of a stone hall: noise that dies away, darker as it goes, apart on each side."""
    count, sides = int(HALL_SECONDS * RATE), []
    for side in (1, 2):
        rng, last, out = random.Random(side), 0.0, []
        for index in range(count):
            time = index / count
            last += (0.45 - 0.38 * time) * (rng.uniform(-1, 1) - last)
            out.append(last * math.exp(-6.2 * time) * min(1.0, index / (0.018 * RATE)))
        sides.append(out)
    write_stereo(path, *sides)


def loudness_of(path):
    """Returns the integrated loudness of a file in LUFS."""
    said = subprocess.run(
        ["ffmpeg", "-hide_banner", "-i", path, "-af", "ebur128", "-f", "null", "-"],
        capture_output=True, text=True, check=True,
    ).stderr
    return float(said.rsplit("I:", 1)[1].split("LUFS")[0])


def ffmpeg_music(args):
    """Runs ffmpeg quietly."""
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", *args], check=True)


def pieces(only=None):
    """Lists the music as (world, event, what plays it), of one world when it is given."""
    scores = {SHARED: score.PIECES, **worlds.PIECES}
    if only and only not in scores:
        sys.exit(f"no music for {only}, choose one of: {', '.join(scores)}")
    return [(world, event, play) for world, events in scores.items() if only in (None, world) for event, play in events.items()]


def music_path(franchise, world, event):
    """Where a piece lives: beside the franchise's sounds, or in its world's own folder."""
    folder = os.path.join(ROOT, franchise) if world == SHARED else os.path.join(ROOT, franchise, "worlds", world)
    os.makedirs(folder, exist_ok=True)
    return os.path.join(folder, event + ".m4a")


def build_music(franchise, only=None):
    """Plays every piece of the score, each on its own core since they take a while."""
    with concurrent.futures.ProcessPoolExecutor() as cores:
        jobs = [cores.submit(build_piece, franchise, *piece) for piece in pieces(only)]
        for job in jobs:
            print(f"{os.path.relpath(job.result(), ROOT)} ok")


def build_piece(franchise, world, event, play):
    """Plays one piece in the hall, leaves it at its loudness and returns its path."""
    target = music_path(franchise, world, event)
    with tempfile.TemporaryDirectory() as scratch:
        dry, hall, wet, room = (os.path.join(scratch, f"{name}.wav") for name in ("dry", "hall", "wet", "room"))
        stage = play()
        write_stereo(dry, stage.left, stage.right)
        write_hall(hall)
        ffmpeg_music(["-i", dry, "-i", hall, "-lavfi", "[0:a][1:a]afir=gtype=none:irnorm=2", "-c:a", "pcm_f32le", wet])
        # both evened out first, so the share of the hall means the same for every piece
        share = CLOSER.get((world, event), HALL_SHARE)
        gain = loudness_of(dry) - loudness_of(wet) + 20 * math.log10(share)
        ffmpeg_music(
            ["-i", dry, "-i", wet, "-lavfi",
             f"[1:a]volume={gain:.2f}dB[w];[0:a][w]amix=inputs=2:normalize=0,highpass=f=28", "-c:a", "pcm_f32le", room]
        )
        lift = MUSIC[franchise][event] - loudness_of(room)
        ffmpeg_music(
            ["-i", room, "-af", f"volume={lift:.2f}dB,alimiter=limit=0.7:level=false", "-c:a", "aac", "-b:a", "160k",
             "-map_metadata", "-1", target]
        )
    return target


# ── clips ────────────────────────────────────────────────────────────────────────
# The events that are clips from the games, finished so each fits its moment: the silence before
# and after is cut, anything longer than max seconds fades out there, and every one is evened out
# to the loudness the built sounds share (HUD clips stay quieter, they follow every keypress).

CLIPS = {}

# the clip finishing everything starts from: trims both ends, evens out to the moments' loudness
CLIP_FINISH = {"max": None, "fade": 0.8, "loudness": -24, "peak": None, "highpass": None}
LEAD = "silenceremove=start_periods=1:start_threshold=-50dB:start_silence=0.02"


def duration_of(path):
    """Returns how long a sound lasts in seconds, read by ffprobe."""
    output = subprocess.run(
        ["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", path],
        check=True, capture_output=True, text=True,
    ).stdout
    return float(output.strip())


def clip_filters(path, finish):
    """The filter chain that finishes a clip: both ends trimmed, a fade when it runs too long, and
    the low end cut under highpass hertz when the game's music hums beneath the sound."""
    steps = [LEAD, TRIM]
    if finish["highpass"]:
        steps.append(f"highpass=f={finish['highpass']}:poles=2")
    if finish["max"] and duration_of(path) > finish["max"] + 0.05:
        start = finish["max"] - finish["fade"]
        steps += [f"atrim=0:{finish['max']}", f"afade=t=out:st={start}:d={finish['fade']}"]
    return steps


def refine(path, finish, scratch):
    """Finishes a clip in place, safe to run again: a trimmed clip has nothing left to trim."""
    finish = {**CLIP_FINISH, **finish}
    staged = os.path.join(scratch, "staged.wav")
    subprocess.run(
        ["ffmpeg", "-y", "-loglevel", "error", "-i", path, "-af", ",".join(clip_filters(path, finish)),
         "-ac", "1", "-ar", str(RATE), staged],
        check=True,
    )
    level(staged, scratch, {"loudness": finish["loudness"], "gain": 0})
    if finish["peak"] is not None:
        tame_peaks(staged, scratch, finish["peak"])
    target = os.path.splitext(path)[0] + ".wav"
    shutil.move(staged, target)
    if target != path:
        os.remove(path)


def tame_peaks(path, scratch, peak_db):
    """Holds a sound's peaks under peak_db without lifting the rest, safe to run again."""
    limit = 10 ** (peak_db / 20)
    tamed = os.path.join(scratch, "tamed.wav")
    subprocess.run(
        ["ffmpeg", "-y", "-loglevel", "error", "-i", path,
         "-af", f"alimiter=limit={limit:.5f}:attack=1:release=30:level=false",
         "-ac", "1", "-ar", str(RATE), tamed],
        check=True,
    )
    shutil.move(tamed, path)


def clip_path(franchise, event):
    """Returns the file an event plays in a franchise, whatever its extension, None when missing."""
    found = sorted(glob.glob(os.path.join(ROOT, franchise, event + ".*")))
    return found[0] if found else None


def refine_clips(scratch, franchises=None):
    """Finishes every clip listed in CLIPS, or only the clips of the franchises given."""
    for franchise, events in CLIPS.items():
        if franchises and franchise not in franchises:
            continue
        for event, finish in events.items():
            path = clip_path(franchise, event)
            if not path:
                print(f"{franchise}/{event} has no clip yet")
                continue
            refine(path, finish, scratch)
            print(f"{franchise}/{event}.wav finished")


def import_clip(source, franchise, event, scratch):
    """Copies a clip into sounds/<franchise>/<event>.wav and finishes it like the rest."""
    target = os.path.join(ROOT, franchise, event + ".wav")
    subprocess.run(
        ["ffmpeg", "-y", "-loglevel", "error", "-i", source, "-ac", "1", "-ar", str(RATE), target],
        check=True,
    )
    refine(target, CLIPS.get(franchise, {}).get(event, {}), scratch)
    print(f"{franchise}/{event}.wav imported")


# ── typewriter ───────────────────────────────────────────────────────────────────
# Saving at the typewriter: the carriage comes out, then a run of keystrokes at an uneven pace,
# each a touch louder or softer, like someone typing their name on the ink ribbon.

# (seconds after the carriage, gain) of every keystroke
TYPEWRITER_KEYS = [
    (0.80, 1.0), (0.95, 0.8), (1.13, 0.95), (1.24, 0.75), (1.44, 1.0), (1.56, 0.85),
    (1.79, 0.9), (1.90, 0.7), (2.06, 1.0),
]


def compose_typewriter(carriage, key, target):
    """Writes the carriage followed by TYPEWRITER_KEYS keystrokes into target."""
    inputs = ["-i", carriage] + ["-i", key] * len(TYPEWRITER_KEYS)
    chains = ["[0:a]aformat=channel_layouts=mono,aresample=%d[c]" % RATE]
    labels = ["[c]"]
    for index, (at, gain) in enumerate(TYPEWRITER_KEYS, start=1):
        delay = int(at * 1000)
        chains.append(
            f"[{index}:a]aformat=channel_layouts=mono,aresample={RATE},volume={gain},adelay={delay}[k{index}]"
        )
        labels.append(f"[k{index}]")
    chains.append("".join(labels) + f"amix=inputs={len(labels)}:normalize=0[out]")
    subprocess.run(
        ["ffmpeg", "-y", "-loglevel", "error", *inputs, "-filter_complex", ";".join(chains),
         "-map", "[out]", "-ac", "1", "-ar", str(RATE), target],
        check=True,
    )


# ── voices ───────────────────────────────────────────────────────────────────────
# The lines a region's character says out loud live in sounds/<franchise>/voices/<region>/, one
# file per take, named <moment>-<fingerprint> from the take's words (clip_name in
# lua/yggdrasil/voice/studio/actions), so a clip only ever plays under the words it says. They play on
# their own channel over the moments, so they sit a little louder than the moments do.

VOICE_LOUDNESS = -21


def import_voice(source, franchise, region, stem, scratch):
    """Brings a spoken line in as sounds/<franchise>/voices/<region>/<stem>.mp3, the silence at both
    ends cut and evened out to VOICE_LOUDNESS so every line lands at the same level."""
    folder = os.path.join(ROOT, franchise, "voices", region)
    os.makedirs(folder, exist_ok=True)
    staged = os.path.join(scratch, "voice.wav")
    subprocess.run(
        ["ffmpeg", "-y", "-loglevel", "error", "-i", source, "-af", ",".join([LEAD, TRIM]),
         "-ac", "1", "-ar", str(RATE), staged],
        check=True,
    )
    level(staged, scratch, {"loudness": VOICE_LOUDNESS, "gain": 0})
    target = os.path.join(folder, stem + ".mp3")
    subprocess.run(
        ["ffmpeg", "-y", "-loglevel", "error", "-i", staged, "-codec:a", "libmp3lame", "-q:a", "4", target],
        check=True,
    )
    print(f"{franchise}/voices/{region}/{stem}.mp3 imported")


# ── variants ─────────────────────────────────────────────────────────────────────
# The sounds heard hundreds of times a day get a few siblings, each a hair higher or lower and a
# touch quicker or slower, so they never repeat exactly. Pitch moves by playing at another rate,
# then the tempo is set back to where it was plus the timing nudge. Variants are files named
# <event>_2.wav and on, which yggdrasil/sound already picks among.

VARIANTS = {
    "hud_move": [(0.97, 1.0), (1.03, 0.98), (1.06, 1.02)],
    "hud_select": [(0.98, 1.0), (1.03, 0.98)],
    "grace": [(0.985, 1.0), (1.015, 1.0)],
}


def variant_filter(pitch, timing):
    """The ffmpeg chain that shifts a sound's pitch by a ratio and stretches its time by another."""
    return f"asetrate={RATE * pitch:.0f},aresample={RATE},atempo={timing / pitch:.4f}"


def derive_variants(franchises):
    """Writes the VARIANTS of every franchise's frequent sounds from their main file."""
    for franchise in franchises:
        for event, shifts in VARIANTS.items():
            source = os.path.join(ROOT, franchise, event + ".wav")
            if not os.path.exists(source):
                continue
            for index, (pitch, timing) in enumerate(shifts, start=2):
                target = os.path.join(ROOT, franchise, f"{event}_{index}.wav")
                subprocess.run(
                    ["ffmpeg", "-y", "-loglevel", "error", "-i", source,
                     "-af", variant_filter(pitch, timing), "-ac", "1", "-ar", str(RATE), target],
                    check=True,
                )
            print(f"{franchise}/{event} has {len(shifts)} variants")


# ── writing ──────────────────────────────────────────────────────────────────────


def write_wav(path, samples):
    """Writes mono 16 bit samples, scaled so the loudest point sits at PEAK."""
    loudest = max((abs(value) for value in samples), default=1.0) or 1.0
    with wave.open(path, "wb") as out:
        out.setnchannels(1)
        out.setsampwidth(2)
        out.setframerate(RATE)
        frames = b"".join(struct.pack("<h", int(value / loudest * PEAK * 32767)) for value in samples)
        out.writeframes(frames)


# how a recipe is finished unless it asks otherwise: the tail left for its echoes, the loudness it
# is evened out to (None keeps it as built, for short sounds loudnorm cannot measure), a gain in dB
# applied after, and whether the silence at its end is cut
FINISH = {"pad": 0.6, "loudness": -24, "gain": 0, "trim": False, "lead": False, "compress": False}

# what every sound of a franchise is finished with: Elizabeth's are all built here, so none rings
# longer than the moment it belongs to
FRANCHISE_FINISH = {"elizabeth": {"trim": True, "lead": True}}

# trims the silence an echo leaves at the end, read backwards so the start stays untouched
TRIM = "areverse,silenceremove=start_periods=1:start_threshold=-50dB:start_silence=0.06,areverse"


def ffmpeg(source, target, chain, finish):
    """Runs a file through an ffmpeg filter chain into a mono wav, leaving a tail for the echoes."""
    steps = [f"apad=pad_dur={finish['pad']}", chain]
    # the silence before the first sound is cut, so it lands on its moment instead of after it
    if finish["lead"]:
        steps.insert(0, LEAD)
    if finish["compress"]:
        steps.append("acompressor=threshold=-42dB:ratio=20:attack=0.5:release=120:makeup=10")
    if finish["trim"]:
        steps.append(TRIM)
    steps.append("alimiter=limit=0.9")
    subprocess.run(
        ["ffmpeg", "-y", "-loglevel", "error", "-i", source,
         "-af", ",".join(steps), "-ac", "1", "-ar", str(RATE), target],
        check=True,
    )


def level(target, scratch, finish):
    """Evens out loudness so a whisper and a fanfare land at the same perceived volume, then
    applies the recipe's gain, quieter for sounds that play on every keypress."""
    filters = []
    if finish["loudness"] is not None:
        filters.append(f"loudnorm=I={finish['loudness']}:TP=-5:LRA=11")
    if finish["gain"]:
        filters.append(f"volume={finish['gain']}dB")
    if not filters:
        return
    leveled = os.path.join(scratch, "leveled.wav")
    subprocess.run(
        ["ffmpeg", "-y", "-loglevel", "error", "-i", target,
         "-af", ",".join(filters), "-ac", "1", "-ar", str(RATE), leveled],
        check=True,
    )
    shutil.move(leveled, target)


def build(franchise, event, recipe, scratch):
    """Builds one event's file. A recipe returns (samples, chain) or (samples, chain, finish)."""
    target = os.path.join(ROOT, franchise, event + ".wav")
    samples, chain, *rest = recipe()
    finish = {**FINISH, **FRANCHISE_FINISH.get(franchise, {}), **(rest[0] if rest else {})}
    dry = os.path.join(scratch, "dry.wav")
    write_wav(dry, samples)
    ffmpeg(dry, target, chain, finish)
    level(target, scratch, finish)


def main():
    """Builds the recipes of the franchises given (all by default), or with --clips finishes the
    clips in CLIPS, with --import SOURCE FRANCHISE EVENT brings a new clip in, or with
    --voice SOURCE FRANCHISE REGION MOMENT brings a character's spoken line in."""
    if not shutil.which("ffmpeg"):
        sys.exit("ffmpeg is needed: brew install ffmpeg")
    args = sys.argv[1:]
    with tempfile.TemporaryDirectory() as scratch:
        if args[:1] == ["--music"]:
            return build_music("elizabeth", args[1] if args[1:] else None)
        if args[:1] == ["--clips"]:
            refine_clips(scratch, args[1:])
            return derive_variants(args[1:] or list(CLIPS))
        if args[:1] == ["--variants"]:
            return derive_variants(args[1:] or list(RECIPES))
        if args[:1] == ["--import"]:
            if len(args) != 4:
                sys.exit("usage: sounds.py --import SOURCE FRANCHISE EVENT")
            return import_clip(args[1], args[2], args[3], scratch)
        if args[:1] == ["--typewriter"]:
            if len(args) != 5:
                sys.exit("usage: sounds.py --typewriter CARRIAGE KEY FRANCHISE EVENT")
            composed = os.path.join(scratch, "typewriter.wav")
            compose_typewriter(args[1], args[2], composed)
            return import_clip(composed, args[3], args[4], scratch)
        if args[:1] == ["--voice"]:
            if len(args) != 5:
                sys.exit("usage: sounds.py --voice SOURCE FRANCHISE REGION MOMENT")
            return import_voice(args[1], args[2], args[3], args[4], scratch)
        for franchise in args or list(RECIPES):
            os.makedirs(os.path.join(ROOT, franchise), exist_ok=True)
            for event, recipe in RECIPES[franchise].items():
                build(franchise, event, recipe, scratch)
                print(f"{franchise}/{event}.wav ok")
            if franchise in MUSIC:
                build_music(franchise)
        derive_variants(args or list(RECIPES))


if __name__ == "__main__":
    main()
