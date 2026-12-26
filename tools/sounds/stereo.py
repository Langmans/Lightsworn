"""python stereo.py <work> <to>: the WAV files of <work> as Ogg Vorbis in stereo, all as loud as each other."""
import glob
import os
import sys

import numpy as np
import soundfile
from scipy.ndimage import maximum_filter1d, uniform_filter1d
from scipy.signal import butter, sosfilt

from prompts import PATHS

LOUD = 0.3  # the loudest tenth of a second, both sides together
PEAK = 0.9
FADE = 0.25  # seconds in which the end goes to silence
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
    sound = level(stereo(mono, rate, PATHS[name.rsplit("-", 1)[0]]), rate)
    end = min(len(sound), np.flatnonzero(abs(sound).max(1) > 0.01)[-1] + int(FADE * rate))
    sound = sound[:end]
    fade = int(FADE * rate)
    sound[-fade:] *= np.linspace(1, 0, fade)[:, None]
    soundfile.write(f"{to}/{name}.ogg", sound, rate, format="OGG", subtype="VORBIS")
    print(f"{name:22} {end / rate:.2f} s  loud {loudest(sound, rate):.2f}  peak {abs(sound).max():.2f}")
