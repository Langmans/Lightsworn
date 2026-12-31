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

# Two abilities that save a life, so larger than a seal: of several spells over each other (see layered). A choir that
# chants over a boom, and a magic shield that closes with a church bell, to which a choir answers. Low and dark: what is
# between 1000 and 3000 Hz is shrill when it is loud.
ABILITIES = {
    "lay-on-hands": [
        ("jm-fx-boom-01a", 1.6, 0, 0, 1.2, 0.5, None),
        ("orthodox-choir", 1, 4.85, 0, 3.2, 1, 2500),
    ],
    "divine-shield": [
        ("magic-shield", 0.85, 0, 0, 2, 0.9, 2000),
        ("old-church-bell", 0.7, 0, 0, 1.2, 0.5, None),
        ("choir-single-chord", 0.75, 0.4, 0.1, 2.6, 0.8, 1500),
    ],
}
# What could have been those, for whoever likes one of them better: one try each.
OTHERS = {
    "hallowed": [
        ("jm-fx-boom-01a", 1.6, 0, 0, 1.2, 0.6, None),
        ("short-choir", 0.84, 0.1, 0, 3, 1, 1500),
    ],
    "vespers": [
        ("jm-fx-boom-01a", 1.6, 0, 0, 1.2, 0.6, None),
        ("choir-single-chord", 0.75, 0.4, 0, 3.2, 1, 1500),
    ],
    "reverence": [
        ("jm-fx-boom-01a", 1.6, 0, 0, 1.2, 0.9, None),
        ("heal-restore", 0.6, 0, 0, 2.2, 0.9, 900),
        ("healing-spell", 0.5, 0.2, 0.25, 2.6, 0.7, 1100),
    ],
    "sanctuary": [
        ("jm-fx-boom-01a", 1.8, 0, 0, 1.2, 0.5, None),
        ("old-church-bell", 0.8, 0, 0, 1.2, 0.8, None),
        ("holy-light-spell", 0.9, 0.4, 0.05, 3, 0.9, 2500),
    ],
    "bulwark": [
        ("magic-shield", 0.9, 0, 0, 2, 1, 2500),
        ("old-church-bell", 0.7, 0, 0, 1.2, 0.7, None),
    ],
    "rampart": [
        ("jm-fx-boom-01a", 1.8, 0, 0, 0.9, 0.8, None),
        ("fragsound-gong", 1.3, 0, 0, 1.8, 1, 2000),
        ("magic-spell-cast", 0.5, 0.1, 0.05, 1.8, 0.5, 1100),
        ("healing-spell", 0.6, 0.2, 0.3, 1.6, 0.35, 1000),
    ],
}
# Voices and bells, which are never played faster.
WHOLE = {"orthodox-choir", "short-choir", "choir-single-chord", "holy-light-spell", "magic-shield", "old-church-bell"}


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
    much = 1 if name in WHOLE else min(2, body(sound) / BODY)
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


def layered(layers, pitch):
    """Spells over each other, each as its name, pitch, the start that is left out, when it comes in, how long it may
    take, how loud beside the others, and above how many Hz it goes away."""
    parts = []
    for name, own, start, at, seconds, loud, dark in layers:
        sound = spell(name, own * pitch, start)[: int(seconds * RATE)]
        parts.append((at, hit(sound / loudness(sound), seconds, loud, dark)))
    return together(*parts)


def loudness(sound):
    """That of its loudest tenth of a second."""
    return np.sqrt(uniform_filter1d(sound**2, RATE // 10).max())


NO_COPIES = "crusader"


def copy(sound, count):
    """What is heard when Unsealed Wrath keeps so many copies of a seal: a beat of the drum for each, and at the third
    a strike of the sword with the seal's spell on the last beat. No notes, or it sounds like a toy."""
    drum = spell("own-war-drum", 1.25, 0)
    drum = drum[np.argmax(abs(drum) > 0.2 * abs(drum).max()) :]
    drum, sound = drum / loudness(drum), sound / loudness(sound)
    beat = hit(drum, 0.3)
    if count == 1:
        return together((0, beat), (0, hit(sound, 0.25, 0.4, 2500)))
    if count == 2:
        return together((0, beat * 0.8), (0.17, beat), (0.17, hit(sound, 0.35, 0.5, 3000)))
    strike = spell("nice-anime-sword-hit", 0.85, 0)
    last = together((0, hit(drum, 0.6, 1.2)), (0, hit(strike / loudness(strike), 0.7, 0.9)), (0, hit(sound, 1.1, 1.1)))
    return together((0, beat * 0.5), (0.13, beat * 0.7), (0.26, last))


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
for name, layers in ABILITIES.items():
    for number, pitch in enumerate(PITCH, 1):
        what = layered(layers, pitch)
        soundfile.write(f"{sys.argv[1]}/{name}-{number}.wav", what / abs(what).max(), RATE)
for name, layers in OTHERS.items():
    what = layered(layers, 1)
    soundfile.write(f"{sys.argv[1]}/{name}.wav", what / abs(what).max(), RATE)
for name, (source, start) in MORE.items():
    soundfile.write(f"{sys.argv[1]}/{name}.wav", hit(spell(source, 1, start), 2.6), RATE)
