# The sounds

A hundred and twenty-five sounds, in `Sounds/`: a seal that is cast, one that is judged, one that is about to run out and one that
has, three tries of each, for all seven seals, three tries for Lay on Hands and three
for Divine Shield, and seventeen that belong to no spell. The
copies of Unsealed Wrath have three more for each seal but the Crusader: beats of the war drum with the seal under them. The plain five come from
[`../sounds.mjs`](../sounds.mjs).

They are made of the spells in `found/`: those of Freesound, all CC0, are the site's preview files, and
`own-war-drum.ogg` comes from MOSS-SoundEffect. [`Sounds/CREDITS.md`](../../Sounds/CREDITS.md) says who made which.

| File | Does |
|---|---|
| `spells.py <work>` | cuts the spells into the moments of a seal, and lays them over each other for the abilities, as mono WAV |
| `stereo.py <work> <to>` | gives them their echo, makes them stereo, moves them, evens out how loud and how long they are, and writes Ogg Vorbis |

```
python tools/sounds/spells.py <work>
python tools/sounds/stereo.py <work> Sounds
```

Needs numpy, scipy and soundfile. A new sound also needs its name in `Modules/Sounds.lua`, which knows the
seals' by themselves, and its maker in the credits. The game only knows it after a full restart.
