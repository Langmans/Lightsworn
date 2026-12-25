// Makes the Combat Tracker's sounds from sine waves, as Ogg Vorbis files in Sounds/. Modules/CombatTracker/Sounds.lua
// lists them.
//
//   node tools/sounds.mjs                 (needs VLC, which does the encoding; its path is in VLC when it is elsewhere)
//   node tools/sounds.mjs preview.mp3     all of them after each other, to listen to

import { execFileSync } from "node:child_process";
import { mkdirSync, mkdtempSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, dirname, resolve } from "node:path";
import { fileURLToPath } from "node:url";

const folder = join(dirname(fileURLToPath(import.meta.url)), "..", "Sounds");
const vlc = process.env.VLC ?? "C:/Program Files/VideoLAN/VLC/vlc.exe";
const RATE = 44100, PEAK = 0.5;

// What sounds along with a note: how high and how loud next to it, and how much sooner it is gone.
const BELL = [[0.5, 0.35, 0.8], [1, 1, 1], [2, 0.45, 1.6], [3.01, 0.22, 2.4], [4.2, 0.1, 3.5]];
const GLASS = [[1, 1, 1], [2.76, 0.18, 2.5], [5.4, 0.05, 4]];
const WARM = [[1, 1, 1], [1.004, 0.6, 1], [2, 0.25, 1.4], [3, 0.08, 2]];

// Per sound its length in seconds, and its notes: when, how high in Hz, how loud, how long it rings, how fast it
// comes in, and its voice.
const SOUNDS = {
    "holy-chime": { length: 1.6, notes: [[0, 659.3, 0.7, 0.5, 0.004, BELL], [0.13, 987.8, 0.8, 0.6, 0.004, BELL]] },
    shimmer: {
        length: 1.5,
        notes: [[0, 784, 0.5, 0.35, 0.004, GLASS], [0.07, 987.8, 0.5, 0.35, 0.004, GLASS], [0.14, 1174.7, 0.5, 0.4, 0.004, GLASS], [0.21, 1568, 0.45, 0.5, 0.004, GLASS]],
    },
    "soft-tick": { length: 0.5, notes: [[0, 1318.5, 0.8, 0.09, 0.002, GLASS]] },
    "fading-light": { length: 1.8, notes: [[0, 587.3, 0.8, 0.4, 0.015, WARM], [0.2, 392, 0.9, 0.6, 0.02, WARM]] },
    "low-bell": { length: 2.2, notes: [[0, 196, 1, 0.8, 0.005, BELL]] },
};

/** The samples of a sound, from -1 to 1. */
function synthesize({ length, notes }) {
    const dry = new Float64Array(Math.round(length * RATE));
    for (const [start, pitch, volume, ring, attack, voice] of notes) {
        for (let i = Math.round(start * RATE); i < dry.length; i++) {
            const t = i / RATE - start, rise = Math.min(1, t / attack);
            for (const [ratio, loud, sooner] of voice) {
                dry[i] += volume * loud * rise * Math.exp((-t * sooner) / ring) * Math.sin(2 * Math.PI * pitch * ratio * t);
            }
        }
    }
    // A little room: echoes at uneven times, each fainter.
    const wet = Float64Array.from(dry);
    for (const [delay, loud] of [[0.031, 0.22], [0.047, 0.18], [0.071, 0.14], [0.109, 0.1], [0.163, 0.07]]) {
        for (let i = Math.round(delay * RATE); i < wet.length; i++) wet[i] += loud * dry[i - Math.round(delay * RATE)];
    }
    const peak = wet.reduce((most, value) => Math.max(most, Math.abs(value)), 0);
    const fade = 0.08 * RATE; // to silence at the end
    return wet.map((value, i) => (PEAK * value * Math.min(1, (wet.length - i) / fade)) / peak);
}

/** A 16-bit mono WAV. */
function wav(samples) {
    const file = Buffer.alloc(44 + samples.length * 2);
    file.write("RIFF", 0);
    file.writeUInt32LE(36 + samples.length * 2, 4);
    file.write("WAVEfmt ", 8);
    file.writeUInt32LE(16, 16);
    file.writeUInt16LE(1, 20);
    file.writeUInt16LE(1, 22);
    file.writeUInt32LE(RATE, 24);
    file.writeUInt32LE(RATE * 2, 28);
    file.writeUInt16LE(2, 32);
    file.writeUInt16LE(16, 34);
    file.write("data", 36);
    file.writeUInt32LE(samples.length * 2, 40);
    samples.forEach((value, i) => file.writeInt16LE(Math.round(value * 32767), 44 + i * 2));
    return file;
}

function encode(samples, to, codec, mux) {
    const dir = mkdtempSync(join(tmpdir(), "sounds-")), from = join(dir, "sound.wav");
    writeFileSync(from, wav(samples));
    const chain = `#transcode{acodec=${codec},ab=128,channels=1,samplerate=${RATE}}:std{access=file,mux=${mux},dst='${to}'}`;
    execFileSync(vlc, ["-I", "dummy", "--dummy-quiet", "--no-sout-video", from, "--sout", chain, "vlc://quit"], { timeout: 20000 });
    rmSync(dir, { recursive: true });
}

const [preview] = process.argv.slice(2);
if (preview) {
    const pause = new Float64Array(0.5 * RATE);
    const all = Object.values(SOUNDS).flatMap((sound) => [...synthesize(sound), ...pause]);
    encode(Float64Array.from(all), resolve(preview), "mp3", "raw");
} else {
    mkdirSync(folder, { recursive: true });
    for (const [name, sound] of Object.entries(SOUNDS)) encode(synthesize(sound), join(folder, `${name}.ogg`), "vorb", "ogg");
}
