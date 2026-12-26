# Sounds for a seal

Twelve sounds for the Combat Tracker, in `Sounds/`: a seal that is about to run out and one that has, for Righteousness
and Command, three tries of each. The plain five come from [`../sounds.mjs`](../sounds.mjs).

Made on a computer at home with MOSS-SoundEffect 2.0 (Apache 2.0) of [OpenMOSS](https://github.com/OpenMOSS/MOSS-TTS), about
a minute each on an RTX 3070 with 8 GB. No sound from the game or from another addon went in.

| File | Does |
|---|---|
| `prompts.py` | what each sound is asked for, and where it moves |
| `encode.py <model> <work>` | turns the prompts into what the model reads |
| `make.py <model> <work>` | makes the sounds that `<work>` does not have yet, as mono WAV |
| `stereo.py <work> <to>` | makes them stereo, moves them, evens out how loud they are, and writes Ogg Vorbis |

```
set PYTHONPATH=<the model's code>
set TORCHDYNAMO_DISABLE=1
set PYTHONUTF8=1
python tools/sounds/encode.py <model> <work>
python tools/sounds/make.py <model> <work>
python tools/sounds/stereo.py <work> Sounds
```

A new sound also needs its name in `Modules/CombatTracker/Sounds.lua`. The game only knows it after a full restart.

## What makes a good one

- Say what makes the sound, how often, and how it ends: "pulses twice and weakens".
- "One single short sound, clean and dry, starts at once, no music, no voice" keeps it usable in a fight.
- It is mono: the direction is in `prompts.py`, and stays the same wherever the player puts the bar.
