"""python stereo.py <work> <to>: the WAV files of <work> as Ogg Vorbis in stereo, all as loud as each other."""
import glob
import os
import sys

import numpy as np
import soundfile
from scipy.ndimage import maximum_filter1d, uniform_filter1d
from scipy.signal import butter, fftconvolve, find_peaks, sosfilt, sosfiltfilt

LOUD = 0.3  # the loudest tenth of a second, both sides together
PEAK = 0.9
SOFTEN = 0.35  # what is left of everything over 4000 Hz: the game's own sounds have next to nothing there
SWELL = 0.12  # seconds in which a sound comes up, in place of a click
HALL = (1.1, 0.45)  # a hall around it: seconds until it is silent, and how loud
LOWEST = 40  # Hz: what is below it nobody hears, but it would count as loud
DEEP = 0.8  # more of it than this under 250 Hz is lost on small speakers
EMPTY = 0.03  # softer than this the model made next to nothing
LONGEST = {"cast": 1.9, "soon": 2.0, "gone": 1.3, "judge": 1.4, "copy": 1.3,
           "hands": 2.8, "shield": 2.4,
           "hallowed": 2.8, "vespers": 2.8, "reverence": 2.8, "sanctuary": 2.4, "bulwark": 2.4, "rampart": 2.4}  # seconds, with the hall: the next thing happens soon in a fight
BRIGHT = {"righteousness": 1.0}  # keeps its highs: lightning has to crack
DEPTH = {"righteousness": 0.5, "command": 0.4, "fury": 0.5, "justice": 0.35}  # a low thump under every beat, and how loud
SOFTER = {"copy-1": 0.3, "copy-2": 0.55}  # these are only to be noticed: how loud beside the rest
# Where a sound moves: seconds and place, -1 left to 1 right. What is not here stays in the middle, as a cast is yours.
PATHS = {
    "righteousness-soon": [(0, -0.7), (0.75, -0.7), (1, 0.7)],  # jumps over
    "righteousness-gone": [(0, -0.8), (0.9, 0.8)],
    "crusader-cast": [(0, -0.6), (0.7, 0.6)],  # quick, past you
    "crusader-soon": [(0, -0.8), (0.6, 0.8), (0.8, 0.8), (1.5, -0.8)],  # to and fro
    "crusader-gone": [(0, -0.9), (0.6, 0.9)],
    "wisdom-soon": [(0, 0.6), (2, -0.6)],  # flows by
    "justice-soon": [(0, -0.5), (1.5, 0.5)],
}
FADE = 0.5  # seconds in which the end goes to silence
WIDE = ((9, 0.4), (17, -0.3), (27, 0.2))  # echoes in ms, and how loud: what left has more of, right has less of


def loudest(sound, rate):
    size = rate // 10
    return max(np.sqrt((sound[i : i + size] ** 2).sum(1).mean()) for i in range(0, len(sound) - size + 1, size))


def stereo(mono, rate, path):
    # The lows stay in the middle. Both sides together are the mono sound again.
    high = sosfilt(butter(2, 250, "high", fs=rate, output="sos"), mono)
    side = np.zeros(len(mono))
    for ms, much in WIDE:
        delay = rate * ms // 1000
        side[delay:] += much * high[:-delay]
    place = np.interp(np.arange(len(mono)) / rate, [at for at, _ in path], [to for _, to in path])
    side *= 1 - 0.6 * abs(place)
    angle = (place + 1) * np.pi / 4
    return np.stack([(mono + side) * np.cos(angle), (mono - side) * np.sin(angle)], 1)


def overtones(mono, rate):
    """A deep sound with overtones of its own, a third of it, so that small speakers have something to play."""
    highs = butter(6, 250, "high", fs=rate, output="sos")
    if (sosfiltfilt(highs, mono) ** 2).sum() > (1 - DEEP) * (mono**2).sum():
        return mono
    rough = sosfiltfilt(highs, np.tanh(6 * mono / abs(mono).max()))
    return mono + rough * np.sqrt((mono**2).sum() / (rough**2).sum() / 2)


def beats(mono, rate):
    """Where the beats of a sound are, and how loud each is."""
    size = rate // 50
    beat = np.sqrt(np.maximum(0, uniform_filter1d(mono**2, 4 * size)[::size]))
    tops, _ = find_peaks(np.concatenate([[0], beat, [0]]), height=0.35 * beat.max(), distance=20)
    return [(max(0, int((top - 4) * size)), beat[top]) for top in tops - 1]


def thump(mono, rate, much):
    """A low blow under every beat: a tone that falls from 110 to 45 Hz, with overtones for small speakers."""
    if not much:
        return mono
    at = np.arange(int(0.6 * rate)) / rate
    blow = np.sin(2 * np.pi * np.cumsum(45 + 65 * np.exp(-at / 0.06)) / rate)
    blow = np.tanh(2 * blow) * np.exp(-at / 0.18) * np.minimum(at / 0.012, 1)
    under = np.zeros(len(mono) + len(blow))
    for start, loud in beats(mono, rate):
        under[start : start + len(blow)] += blow * loud * 1.4 * much
    return mono + under[: len(mono)]


def enchant(mono, rate, bright):
    """Less of a recording, more of a spell: a soft start, no sharp highs, and a hall that is dark and different left
    and right. Gives the sound itself, and the hall in stereo."""
    low = sosfiltfilt(butter(2, 4000, "low", fs=rate, output="sos"), mono)
    mono = low + bright * (mono - low)
    rise = int(SWELL * rate)
    mono[:rise] *= np.linspace(0, 1, rise) ** 0.5
    seconds, much = HALL
    long = int(seconds * rate)
    mono = np.concatenate([mono, np.zeros(long)])
    echo = np.random.default_rng(1).standard_normal((long, 2)) * np.exp(-np.linspace(0, 6.9, long))[:, None]
    echo = sosfiltfilt(butter(2, [200, 3500], "band", fs=rate, output="sos"), echo, axis=0)
    hall = np.stack([fftconvolve(mono, echo[:, side])[: len(mono)] for side in (0, 1)], 1)
    return mono, hall * much * np.sqrt((mono**2).sum() / (hall**2).mean(1).sum())


def level(sound, rate):
    """As loud as LOUD; a peak that would go over PEAK is turned down for a moment, not cut off."""
    size = rate // 200
    for _ in range(4):
        sound = sound * LOUD / loudest(sound, rate)
        over = maximum_filter1d(np.maximum(abs(sound).max(1) / PEAK, 1), 2 * size + 1)
        sound = sound / uniform_filter1d(over, size)[:, None]
    return sound


work, to = sys.argv[1:3]
for file in sorted(glob.glob(work + "/*.wav")):
    name = os.path.basename(file)[: -len(".wav")]
    mono, rate = soundfile.read(file)
    mono = sosfiltfilt(butter(2, LOWEST, "high", fs=rate, output="sos"), mono)
    if loudest(mono[:, None], rate) < EMPTY:
        print(f"{name} is next to nothing: give it another number in REDO")
    seal = name.split("-")[0]
    mono = thump(overtones(mono, rate), rate, None if "-copy-" in name else DEPTH.get(seal))
    mono, hall = enchant(mono, rate, BRIGHT.get(seal, SOFTEN))
    sound = level(stereo(mono, rate, PATHS.get(name.rsplit("-", 1)[0], [(0, 0)])) + hall, rate)
    end = min(int(LONGEST.get(name.split("-")[-2] if name[-1].isdigit() else name, 1.9) * rate), len(sound), np.flatnonzero(abs(sound).max(1) > 0.01)[-1] + int(FADE * rate))
    sound = sound[:end]
    fade = int(FADE * rate)
    sound[-fade:] *= np.linspace(1, 0, fade)[:, None] ** 1.5
    sound *= SOFTER.get(name.partition("-")[2], 1)
    soundfile.write(f"{to}/{name}.ogg", sound, rate, format="OGG", subtype="VORBIS")
    print(f"{name:22} {end / rate:.2f} s  loud {loudest(sound, rate):.2f}  peak {abs(sound).max():.2f}")
