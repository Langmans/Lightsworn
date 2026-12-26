// Draws the textures of the Combat Tracker as they move with a light over them, side by side, in
// media/modules/tracker-motion.webp: the addon's own art, with the speeds of Motion.lua and the rhythms of LibComeAlive. Needs
// ImageMagick 7's `magick` on the PATH. From the repository: node tools/motion-drawing.mjs
import { execFileSync } from "node:child_process";
import { readFileSync } from "node:fs";
import { ARCS } from "./shapes.mjs";

const NAMES = {
    righteousness: "Righteousness", command: "Command", crusader: "Crusader", fury: "Fury", light: "Light", wisdom: "Wisdom", justice: "Justice", divineFavor: "Divine Favor",
    holyShield: "Holy Shield", redoubt: "Redoubt", shieldsworn: "Shieldsworn", ironCreed: "Iron Creed", infusion: "Infusion of Light", defensive: "Divine Shield", vengeance: "Vengeance", reckoning: "Reckoning",
};
const COUNTED = { vengeance: [0.95, 0.2, 0.15], reckoning: [0.36, 0.79, 0.65] };
const FLOW = 24, UNDER_LIGHT = 0.6, FPS = 8, // as in Motion.lua and Slots.lua
     R = 112, TILE = { w: 112, h: 208 }, ACROSS = 8, SIDE = 512, S = 2;
const BACK = [27, 29, 38];

// What Motion.lua says, with each period made to fit the loop.
const lua = readFileSync("Modules/CombatTracker/Motion.lua", "utf8");
const numbers = (code) => [...code.matchAll(/\{ ([\d.]+), ([\d.]+) \}/g)].map((found) => [+found[1], +found[2]]);
const rhythms = Object.fromEntries([...readFileSync("Libs/LibComeAlive-1.0/LibComeAlive-1.0.lua", "utf8").matchAll(/^    ([a-z]+) = \{ (\{.*\}) \},$/gm)].map(([, name, code]) => [name, numbers(code)]));
const lights = Object.fromEntries([...lua.matchAll(/^    (\w+) = \{ art = "(\w+)", color = \{ (.*?) \}, seconds = ([\d.]+)(?:, rhythm = "(\w+)")? \}/gm)].map(
    ([, key, art, color, seconds, steps]) => [key, { art, color: color.split(", ").map(Number), rounds: Math.round(FLOW / seconds), steps: rhythms[steps] }]));

const wheel = (name) => execFileSync("magick", [`Art/materials/${name}-wheel-bold.tga`, "-alpha", "off", "-depth", "8", "rgb:-"], { maxBuffer: 1 << 28 });

function brightness(steps, time) {
    if (!steps) return 1;
    const length = steps.reduce((sum, [, seconds]) => sum + seconds, 0);
    let at = ((time / FLOW) * Math.round(FLOW / length) % 1) * length, before = steps.at(-1)[0];
    for (const [to, seconds] of steps) {
        if (at < seconds) return before + (to - before) * (0.5 - Math.cos((Math.PI * at) / seconds) / 2);
        at -= seconds;
        before = to;
    }
    return before;
}

const width = ACROSS * TILE.w, height = (Object.keys(NAMES).length / ACROSS) * TILE.h, { fill, band } = ARCS.crescent;
const spots = [];
for (let y = 0; y < TILE.h; y++) for (let x = 0; x < TILE.w; x++) {
    const hits = [];
    let dark = 0;
    for (let i = 0; i < S * S; i++) {
        const px = (x + ((i % S) + 0.5) / S - 2) / R + 0.5, py = (92 - y - (Math.floor(i / S) + 0.5) / S) / R;
        const inside = (shape) => { const f = shape.find(px, py); return Math.abs(f.along) <= shape.span && f.across >= f.inner && f.across <= f.outer; };
        if (inside(band)) dark++;
        if (inside(fill)) hits.push([Math.atan2(py, px), Math.hypot(px, py)]);
    }
    if (dark) spots.push([x, y, hits, dark / (S * S)]);
}
const art = Object.fromEntries([...Object.keys(NAMES), ...new Set(Object.values(lights).map((light) => light.art))].map((name) => [name, wheel(name)]));
const at = (angle, far) => {
    const x = Math.floor(((far * Math.cos(angle)) / 1.04 + 1) * (SIDE / 2)), y = Math.floor((1 - (far * Math.sin(angle)) / 1.04) * (SIDE / 2));
    return (Math.min(SIDE - 1, y) * SIDE + Math.min(SIDE - 1, x)) * 3;
};
const frames = [];
for (let frame = 0; frame < FLOW * FPS; frame++) {
    const time = frame / FPS, out = Buffer.alloc(width * height * 3);
    for (let i = 0; i < out.length; i++) out[i] = BACK[i % 3];
    Object.keys(NAMES).forEach((key, index) => {
        const light = lights[key], bright = brightness(light.steps, time), color = COUNTED[key] ?? [1, 1, 1];
        const turn = ((time / FLOW) * 2 * Math.PI) / 3;
        for (const [x, y, hits, dark] of spots) {
            const pixel = ((Math.floor(index / ACROSS) * TILE.h + y) * width + (index % ACROSS) * TILE.w + x) * 3, sum = [0, 0, 0];
            for (const [angle, far] of hits) {
                const from = at(angle - turn, far), over = at(angle - turn * light.rounds, far);
                for (let c = 0; c < 3; c++) sum[c] += Math.min(255, art[key][from + c] * color[c] * UNDER_LIGHT + art[light.art][over + c] * light.color[c] * bright);
            }
            const bare = 1 - hits.length / (S * S);
            for (let c = 0; c < 3; c++) out[pixel + c] = BACK[c] * (1 - 0.6 * dark) * bare + sum[c] / (S * S);
        }
    });
    frames.push(out);
}
const labels = Object.values(NAMES).flatMap((name, index) => ["-annotate", `${(index % ACROSS) * TILE.w - width / 2 + TILE.w / 2 >= 0 ? "+" : "-"}${Math.abs((index % ACROSS) * TILE.w - width / 2 + TILE.w / 2)}+${Math.floor(index / ACROSS) * TILE.h + 184}`, name]);
execFileSync("magick", [
    "-size", `${width}x${height}`, "-depth", "8", "-delay", `1x${FPS}`, "-loop", "0", "rgb:-", "-font", "Verdana", "-pointsize", "11", "-fill", "#ffd100", "-gravity", "North",
    ...labels, "-quality", "30", "media/modules/tracker-motion.webp",
], { input: Buffer.concat(frames), maxBuffer: 1 << 28 });
