"""python spells.py <work>: the sounds that are made of the spells in found/, as WAV files for stereo.py."""
import os
import sys

import numpy as np
import soundfile
from scipy.ndimage import uniform_filter1d
from scipy.signal import butter, resample_poly, sosfiltfilt

BODY = 1.0  # seconds that the loud part of a spell may take: a longer one is played faster
FOUND = os.path.join(os.path.dirname(os.path.abspath(__file__)), "found")
RATE = 48000
# Three tries of one spell: as it is, a little lower and slower, a little higher and faster.
PITCH = [1, 0.92, 1.08]
# Seal -> its three spells, each with its pitch, and the seconds of slow build-up that are left out: a warning has to
# be there at once.
SEALS = {
    "righteousness": ([("electro-hit-02", 1), ("electro-hit-03", 1), ("electro-hit-04", 1)], 0.25),
    "crusader": ([("magic-smite", 1.35 * pitch) for pitch in PITCH], 0.8),
    "command": ([("impact-sfx-ps-012", 1), ("impact-sfx-ps-019", 1), ("impact-sfx-ps-011", 1)], 0.05),
    "fury": ([("magic-smite", pitch) for pitch in PITCH], 0.8),
    "light": ([("healing-spell", pitch) for pitch in PITCH], 0.2),
    "wisdom": ([("magic-spell-positive", pitch) for pitch in PITCH], 0.35),
    "justice": ([("magic-strike", pitch) for pitch in PITCH], 0.25),
}

# A second spell over that of a seal, with its pitch and how loud it is beside the first: a bright blow in the fire.
OVER = {"crusader": ("nice-anime-sword-hit", 0.7, 0.3)}
# Sounds that belong to no seal, for whoever wants another: a name of our own -> its spell, and what is left out.
MORE = {
    "bright-blade": ("nice-anime-sword-hit", 0),
    "daybreak": ("magic-spell-cast", 0.1),
    "doomgong": ("fragsound-gong", 0),
    "fervor": ("magic-sfx-for-games", 0),
    "icefall": ("ice-spell-freeze", 0),
    "mending": ("heal-restore", 0),
    "quake": ("jm-fx-boom-01a", 0),
    "rime": ("ice-magic-arrow", 0.2),
    "thunderhead": ("thunderclap", 0),
    "volley": ("magic-missiles", 0.4),
    "war-drum": ("own-war-drum", 0),
}


def faster(sound, much):
    """Played faster, in the same pitch: pieces of 60 ms closer together, each moved to where it fits the last best."""
    size, seek = int(0.06 * RATE), int(0.01 * RATE)
    step = size // 2
    window = np.hanning(size)
    sound = np.pad(sound, (0, size + 2 * seek))
    whole = np.zeros(int(len(sound) / much) + 2 * size)
    whole[:step] = sound[:step] * window[step:]
    follow, at = sound[:size], 0
    while int(at * much) + size + seek < len(sound):
        near = max(0, int(at * much) - seek)
        place = near + int(np.argmax(np.correlate(sound[near : near + 2 * seek + size], follow, "valid")))
        whole[at : at + size] += sound[place : place + size] * window
        follow = np.resize(sound[place + step : place + step + size], size)
        at += step
    return whole


def body(sound):
    """Seconds until it is, and stays, softer than a third of its loudest."""
    level = uniform_filter1d(sound**2, RATE // 10)
    return np.flatnonzero(level > level.max() / 9)[-1] / RATE


def spell(name, pitch, start):
    sound, rate = soundfile.read(f"{FOUND}/{name}.ogg", always_2d=True)
    sound = resample_poly(sound.mean(1), RATE // 50, round(rate * pitch) // 50)
    sound = sound[int(start * RATE / pitch) :]
    much = min(2, body(sound) / BODY)
    return faster(sound, much) if much > 1.05 else sound


def hit(sound, seconds, loud=1.0, dark=None):
    """One strike, that dies out within `seconds`; `dark` takes away what is above so many Hz."""
    part = sound[: int(seconds * RATE)] * loud
    if dark:
        part = sosfiltfilt(butter(2, dark, "low", fs=RATE, output="sos"), part)
    return part * np.minimum(1, 2 * np.linspace(1, 0, len(part))) ** 1.5


def together(*parts):
    """Strikes over each other: pairs of a second to start at and the strike."""
    whole = np.zeros(max(int(at * RATE) + len(part) for at, part in parts))
    for at, part in parts:
        whole[int(at * RATE) :][: len(part)] += part
    return whole


def gavel():
    """The blow that every Judgement has in it, like a judge's hammer: a boom with a bright strike over it."""
    boom, strike = spell("jm-fx-boom-01a", 1.15, 0), spell("nice-anime-sword-hit", 0.8, 0)
    return together((0, hit(boom / abs(boom).max(), 0.9)), (0, hit(strike / abs(strike).max(), 0.5, 0.35)))


def bell(pitch, ring):
    """A struck note that rings for so many seconds."""
    at = np.arange(int(4 * ring * RATE)) / RATE
    voices = [(1, 1, 1), (2, 0.35, 1.6), (3.01, 0.15, 2.4), (4.2, 0.07, 3.5)]
    return sum(loud * np.exp(-at * sooner / ring) * np.sin(2 * np.pi * pitch * much * at) for much, loud, sooner in voices)


def loudness(sound):
    """That of its loudest tenth of a second."""
    return np.sqrt(uniform_filter1d(sound**2, RATE // 10).max())


# The tune of the copies Unsealed Wrath keeps, the same for all seals: a note more for each, and an end at the third.
# When each note comes, how high it is in Hz and how long it rings; then how loud and how long the seal is under it.
TUNE = {
    1: ([(0, 587.3, 0.12)], 0.8, 0.4),
    2: ([(0, 587.3, 0.12), (0.12, 740, 0.18)], 0.9, 0.55),
    3: ([(0, 587.3, 0.12), (0.12, 740, 0.14), (0.24, 880, 0.18), (0.38, 1174.7, 0.35)], 1.0, 1.0),
}
NO_COPIES = "crusader"


def copy(sound, count):
    """What is heard when so many copies of a seal are kept."""
    notes, loud, seconds = TUNE[count]
    tune = together(*((at, bell(pitch, ring)) for at, pitch, ring in notes))
    under = hit(sound, seconds)
    # By how loud they are to the ear: a spell has short peaks, a note has not.
    return together((0, tune / loudness(tune)), (0, under * loud / loudness(under)))


for seal, (sources, start) in SEALS.items():
    for number, (name, pitch) in enumerate(sources, 1):
        sound = spell(name, pitch, start)
        if seal in OVER:
            second, its_pitch, loud = OVER[seal]
            second = spell(second, its_pitch * PITCH[number - 1], 0)
            sound = together((0, sound / abs(sound).max()), (0, second / abs(second).max() * loud))
        made = {
            "cast": hit(sound, 2.6),
            "soon": together((0, hit(sound, 0.9)), (0.75, hit(sound, 1.4, 0.6, 3500))),
            "gone": hit(sound, 1.5, dark=2500),
            "judge": together((0, gavel() * 0.8), (0.05, hit(sound / abs(sound).max(), 1.2))),
        }
        if seal != NO_COPIES:
            made["copy"] = copy(sound, number)
        for moment, what in made.items():
            what = what / max(1, abs(what).max())
            soundfile.write(f"{sys.argv[1]}/{seal}-{moment}-{number}.wav", what, RATE)
for name, (source, start) in MORE.items():
    soundfile.write(f"{sys.argv[1]}/{name}.wav", hit(spell(source, 1, start), 2.6), RATE)
