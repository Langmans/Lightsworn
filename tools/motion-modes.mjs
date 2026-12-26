// Draws the choices of what a texture does next to each other, for Seal of Righteousness, in
// media/modules/tracker-modes.webp: nothing, flow, alive, and alive in a fight with a swing every 2.4 seconds. The
// addon's own art, with the speeds and rhythms of Motion.lua and React.lua. Needs ImageMagick 7's `magick` on the
// PATH. From the repository: node tools/motion-modes.mjs
import { execFileSync } from "node:child_process";
import { readFileSync } from "node:fs";
import { ARCS } from "./shapes.mjs";

const read = (name) => readFileSync(`Modules/CombatTracker/${name}.lua`, "utf8");
const number = (code, pattern) => Number(code.match(pattern)[1]);
const motion = read("Motion"), react = read("React");
const FLOW = number(motion, /^local FLOW = ([\d.]+)/m), PACE = number(react, /^local PACE = ([\d.]+)/m);
const [, CALM, SWING] = react.match(/lightning = \{ calm = ([\d.]+), swing = ([\d.]+)/).map(Number);
const LIGHT = number(motion, /righteousness = \{.*seconds = ([\d.]+)/);
const FLICKER = [...readFileSync("Libs/LibComeAlive-1.0/LibComeAlive-1.0.lua", "utf8").match(/^    flicker = \{ (.*) \},$/m)[1].matchAll(/\{ ([\d.]+), ([\d.]+) \}/g)].map((step) => step.slice(1).map(Number));
const COLOR = motion.match(/righteousness = \{.*color = \{ (.*?) \}/)[1].split(", ").map(Number);
const MODES = ["Nothing", "Flow", "Alive", "Alive, in a fight"];
const UNDER_LIGHT = 0.6, FPS = 10, SECONDS = 12, SWINGS = 2.4, FIRST = 2.4, LAST = 7.2; // of the loop, then it calms down
const R = 150, TILE = { w: 170, h: 270 }, SIDE = 512, S = 2, BACK = [27, 29, 38];

const wheel = (name) => execFileSync("magick", [`Art/materials/${name}-wheel-bold.tga`, "-alpha", "off", "-depth", "8", "rgb:-"], { maxBuffer: 1 << 28 });
const painting = wheel("righteousness"), light = wheel("lightning");

function flicker(time) {
    let left = time % FLICKER.reduce((sum, [, seconds]) => sum + seconds, 0), before = FLICKER.at(-1)[0];
    for (const [to, seconds] of FLICKER) {
        if (left < seconds) return before + (to - before) * (0.5 - Math.cos((Math.PI * left) / seconds) / 2);
        left -= seconds;
        before = to;
    }
    return before;
}
function energy(time) {
    let left = 0, at = 0;
    for (let swing = FIRST; swing <= Math.min(time, LAST) + 1e-9; swing += SWINGS) {
        left = Math.min(1, Math.max(0, left - (swing - at) / CALM) + SWING);
        at = swing;
    }
    return Math.max(0, left - (time - at) / CALM);
}

const { fill, band } = ARCS.crescent, spots = [];
for (let y = 0; y < TILE.h; y++) for (let x = 0; x < TILE.w; x++) {
    const hits = [];
    let dark = 0;
    for (let i = 0; i < S * S; i++) {
        const px = (x + ((i % S) + 0.5) / S - 56) / R + 0.45, py = (120 - y - (Math.floor(i / S) + 0.5) / S) / R;
        const inside = (shape) => { const f = shape.find(px, py); return Math.abs(f.along) <= shape.span && f.across >= f.inner && f.across <= f.outer; };
        if (inside(band)) dark++;
        if (inside(fill)) hits.push([Math.atan2(py, px), Math.hypot(px, py)]);
    }
    if (dark) spots.push([x, y, hits, dark / (S * S)]);
}
const at = (angle, far) => {
    const x = Math.floor(((far * Math.cos(angle)) / 1.04 + 1) * (SIDE / 2)), y = Math.floor((1 - (far * Math.sin(angle)) / 1.04) * (SIDE / 2));
    return (Math.min(SIDE - 1, Math.max(0, y)) * SIDE + Math.min(SIDE - 1, Math.max(0, x))) * 3;
};
const turned = (time, seconds) => ((time / seconds) * 2 * Math.PI) / 3;

const width = MODES.length * TILE.w, height = TILE.h, frames = [];
for (let frame = 0; frame < SECONDS * FPS; frame++) {
    const time = frame / FPS, out = Buffer.alloc(width * height * 3);
    for (let i = 0; i < out.length; i++) out[i] = BACK[i % 3];
    MODES.forEach((_, mode) => {
        const glow = mode >= 2 ? flicker(time) : 0, wild = mode === 3 ? energy(time) : 0, bright = mode >= 2 ? UNDER_LIGHT : 1;
        const turn = mode ? turned(time, FLOW) : 0, over = turned(time, LIGHT), fast = turned(time, LIGHT / PACE);
        for (const [x, y, hits, dark] of spots) {
            const pixel = (y * width + mode * TILE.w + x) * 3, sum = [0, 0, 0];
            for (const [angle, far] of hits) {
                const a = at(angle - turn, far), b = at(angle - over, far), c = at(angle - fast, far);
                for (let i = 0; i < 3; i++) sum[i] += Math.min(255, painting[a + i] * bright + (light[b + i] * glow + light[c + i] * wild) * COLOR[i]);
            }
            const bare = 1 - hits.length / (S * S);
            for (let i = 0; i < 3; i++) out[pixel + i] = BACK[i] * (1 - 0.6 * dark) * bare + sum[i] / (S * S);
        }
    });
    frames.push(out);
}
const labels = MODES.flatMap((name, index) => {
    const x = (index + 0.5) * TILE.w - width / 2;
    return ["-annotate", `${x >= 0 ? "+" : "-"}${Math.abs(x)}+${TILE.h - 24}`, name];
});
execFileSync("magick", [
    "-size", `${width}x${height}`, "-depth", "8", "-delay", `1x${FPS}`, "-loop", "0", "rgb:-", "-font", "Verdana", "-pointsize", "13", "-fill", "#ffd100", "-gravity", "North",
    ...labels, "-quality", "60", "media/modules/tracker-modes.webp",
], { input: Buffer.concat(frames), maxBuffer: 1 << 28 });
