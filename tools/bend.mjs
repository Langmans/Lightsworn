// Bends the paintings in tools/materials/ into what the Combat Tracker shows, as TGAs in Art/materials/: per
// material a pair of arcs and a ring for each look; for what stacks, the same for the pieces
// of the rim, and for a ring's fill in pieces: an arc's is cut out of the whole. shapes.mjs has the shapes.
//
// To move, each also has a wheel per width of the arcs: the painting all the way round, which the addon turns
// behind the shape of an arc, and a strip that slides behind an upright bar. The effects over them have the same,
// and a ring. Rings turn as they are.
//
//   node tools/bend.mjs                       (needs ImageMagick 7's `magick` on the PATH)
//   node tools/bend.mjs preview.png name ...  only shows some, as they are now in Art/materials/

import { execFileSync, spawn } from "node:child_process";
import { availableParallelism } from "node:os";
import { mkdirSync, readdirSync, writeFileSync } from "node:fs";
import { join, dirname } from "node:path";
import { fileURLToPath } from "node:url";
import { ARCS, ARC_BOX, RINGS, RING_BOX, ROUND_BOX, SPAN, flat, pieces } from "./shapes.mjs";

const tools = dirname(fileURLToPath(import.meta.url));
const paintings = join(tools, "materials"), art = join(tools, "..", "Art", "materials");
const STRIP = { width: 1024, height: 86, crop: 300 }; // crop: of the painting's height, squeezed into the arc
const SAMPLES = 4; // per pixel, across and down
// How often a buff stacks; the seals are there for their Echo. As `max` in Buffs.lua.
const STACKS = {
    righteousness: 3, command: 3, fury: 3, light: 3, wisdom: 3, justice: 3,
    holyShield: 4, reckoning: 4, vengeance: 5, redoubt: 5, paleIron: 5, paleMarble: 5,
};
const STEP = 8; // between two shades of a colour: finer cannot be seen on an arc, and doubles the download
// The lights that Modules/CombatTracker/Motion.lua lays over them: what is bright in a painting, or drawn here.
// Where each spark is, and its size: spread out, but not evenly.
const SPARKS = Array.from({ length: 22 }, (_, i) => [(i * 46.5 + ((i * 37) % 29)) % 1024, 14 + ((i * 53) % 59), 6 + ((i * 7) % 8)]);
const EFFECTS = {
    lightning: { from: "righteousness", bright: (r, g) => (g - r) * 2.6 - 40 }, // the teal bolts, not the steel
    flare: { from: "crusader", bright: (r, g, b) => (g + b - 230) * 0.95 },
    glint: { from: "wisdom", bright: (r, g) => (r + g - 270) * 1.25 },
    sheen: { drawn: (x, y) => 235 * Math.exp(-(((x - 512 - (43 - y) * 1.1) / 50) ** 2)) }, // a gleam aslant
    sparks: { drawn: (x, y) => Math.min(255, SPARKS.reduce((sum, [sx, sy, size]) => {
        const across = Math.abs(((x - sx + 1536) % 1024) - 512), down = Math.abs(y - sy);
        return across > 60 || down > 60 ? sum : sum + 255 * Math.exp(-(across * down) / (size * 3) - Math.hypot(across, down) / size);
    }, 0)) },
};
const WHEELS = { calm: 0.905, bold: 0.84 }; // where the painting ends inwards; the shape cuts it
const BLEED = 0.03; // how far it goes on past its edges
const CELLS = 8; // in the sheet of a ring's rim, a piece in each

const magick = (args, options) => execFileSync("magick", args, { maxBuffer: 1 << 28, ...options });

/** The middle of a painting as raw RGB; for the thin rim lighter. */
function strip(name, light) {
    return magick([
        join(paintings, `${name}.webp`), "-gravity", "center", "-crop", `${STRIP.width}x${STRIP.crop}+0+0`, "+repage",
        "-resize", `${STRIP.width}x${STRIP.height}!`, ...(light ? ["+level", "22%,100%"] : []),
        "-type", "TrueColor", "-depth", "8", "rgb:-",
    ]);
}

/** Only the light in a painting, white on black, fading out at its edges: laid over another it adds that. */
function effect({ from, bright, drawn }) {
    const pixels = from ? Buffer.from(strip(from)) : Buffer.alloc(STRIP.width * STRIP.height * 3);
    for (let i = 0; i < pixels.length; i += 3) {
        const row = Math.floor(i / 3 / STRIP.width), edge = Math.min(1, Math.min(row, STRIP.height - 1 - row) / 12);
        const value = drawn ? drawn((i / 3) % STRIP.width, row) : bright(pixels[i], pixels[i + 1], pixels[i + 2]);
        pixels.fill(edge * Math.max(0, Math.min(255, value)), i, i + 3);
    }
    return pixels;
}

/** A strip lying down, smaller, as BGRA from the bottom row up. */
function straight(pixels, width, height) {
    const out = Buffer.alloc(width * height * 4, 255), step = STRIP.width / width;
    for (let y = 0; y < height; y++) for (let x = 0; x < width; x++) {
        const from = Math.floor(((height - 1 - y) / height) * STRIP.height), to = Math.floor(((height - y) / height) * STRIP.height);
        for (let c = 0; c < 3; c++) {
            let sum = 0;
            for (let row = from; row < to; row++) for (let i = 0; i < step; i++) sum += pixels[(row * STRIP.width + x * step + i) * 3 + 2 - c];
            out[(y * width + x) * 4 + c] = Math.min(255, Math.round(sum / step / (to - from) / STEP) * STEP);
        }
    }
    return out;
}

/** A strip standing up, as BGRA from the bottom row up: its left to right goes up, its top is at the right. */
function upright(pixels, width, height) {
    const out = Buffer.alloc(width * height * 4, 255);
    for (let y = 0; y < height; y++) for (let x = 0; x < width; x++) {
        const row = Math.floor((1 - (x + 0.5) / width) * STRIP.height), step = STRIP.width / height;
        for (let c = 0; c < 3; c++) {
            let sum = 0;
            for (let i = 0; i < step; i++) sum += pixels[(row * STRIP.width + y * step + i) * 3 + 2 - c];
            out[(y * width + x) * 4 + c] = Math.min(255, Math.round(sum / step / STEP) * STEP);
        }
    }
    return out;
}

/**
 * The strip round the circle, as BGRA from the bottom row up. `parts`: from where to where it shows, all in one
 * drawing or, with `cells`, each in its own. `rounds`: how often a ring goes round the painting, whole times for no
 * seam. `bleed`: how far it goes on past its edges.
 */
function bend(pixels, { width, height, box, shape, parts = [[-shape.span, shape.span]], cells = 1, rounds = 2, bleed = 0 }) {
    const out = Buffer.alloc(width * height * 4);
    const wide = width / cells, ring = shape.span === 180;
    const margin = bleed + (1.5 * box.h) / height; // the colour goes on this far past the edge, or the edge would come out dark
    const within = (angle, [from, to]) => (((angle - from) % 360) + 360) % 360 <= to - from;
    for (let y = 0; y < height; y++) for (let x = 0; x < width; x++) {
        const own = cells > 1 ? parts.slice(Math.floor(x / wide), Math.floor(x / wide) + 1) : parts;
        const sum = [0, 0, 0];
        let near = 0, inside = 0;
        for (let i = 0; own.length && i < SAMPLES * SAMPLES; i++) {
            const px = box.x + (((x % wide) + ((i % SAMPLES) + 0.5) / SAMPLES) / wide) * box.w;
            const py = box.y + ((y + (Math.floor(i / SAMPLES) + 0.5) / SAMPLES) / height) * box.h;
            const { along: angle, across, outer, ...edge } = shape.find(ring ? px : Math.abs(px), py);
            const inner = Math.min(edge.inner, outer - 1e-6);
            if (Math.abs(angle) > shape.span + 3 || across < inner - margin || across > outer + margin) continue;
            const along = ring ? (((angle + 180) / 360) * rounds) % 1 : (angle + SPAN) / (2 * SPAN);
            const column = Math.min(STRIP.width - 1, Math.max(0, Math.floor(along * STRIP.width)));
            const row = Math.min(STRIP.height - 1, Math.max(0, Math.floor(((outer - across) / (outer - inner)) * STRIP.height)));
            for (let c = 0; c < 3; c++) sum[c] += pixels[(row * STRIP.width + column) * 3 + c];
            near++;
            if (across >= inner - bleed && across <= outer + bleed && own.some((part) => within(angle, part))) inside++;
        }
        const at = (y * width + x) * 4;
        for (let c = 0; c < 3; c++) out[at + c] = near ? Math.min(255, Math.round(sum[2 - c] / near / STEP) * STEP) : 0;
        out[at + 3] = (255 * inside) / (SAMPLES * SAMPLES);
    }
    return out;
}

/** A run-length encoded 32-bit TGA, bottom row first. */
function tga(pixels, width, height) {
    const header = Buffer.alloc(18);
    header[2] = 10;
    header.writeUInt16LE(width, 12);
    header.writeUInt16LE(height, 14);
    header[16] = 32;
    header[17] = 8;
    const parts = [header];
    const pixel = (i) => pixels.readUInt32LE(i * 4);
    for (let row = 0; row < height; row++) {
        const end = (row + 1) * width;
        for (let i = row * width; i < end;) {
            let run = 1;
            while (i + run < end && run < 128 && pixel(i + run) === pixel(i)) run++;
            if (run > 1) {
                parts.push(Buffer.from([127 + run]), pixels.subarray(i * 4, i * 4 + 4));
            } else {
                while (i + run < end && run < 128 && (i + run + 1 >= end || pixel(i + run) !== pixel(i + run + 1))) run++;
                parts.push(Buffer.from([run - 1]), pixels.subarray(i * 4, (i + run) * 4));
            }
            i += run;
        }
    }
    return Buffer.concat(parts);
}

const [preview, ...names] = process.argv.slice(2);
const all = [...readdirSync(paintings).filter((name) => name.endsWith(".webp")).map((name) => name.replace(".webp", "")), ...Object.keys(EFFECTS)];
if (!preview) {
    // A process for each, some at a time.
    const waiting = [...all];
    const next = () => {
        const name = waiting.shift();
        if (name) spawn(process.execPath, [process.argv[1], "--only", name], { stdio: "inherit" }).on("exit", (code) => {
            process.exitCode ||= code;
            next();
        });
    };
    mkdirSync(art, { recursive: true });
    for (let i = 0; i < Math.max(1, availableParallelism() / 2); i++) next();
} else if (preview !== "--only") {
    const rows = names.map((name) => [
        "(", join(paintings, `${name}.webp`), "-resize", "512x256", ")",
        ...Object.keys(ARCS).map((look) => `arc-${look}`).flatMap((kind) => ["(", join(art, `${name}-${kind}.tga`), "-resize", "312x312", ")"]),
        join(art, `${name}-ring-calm.tga`), join(art, `${name}-ring-bold.tga`),
    ]);
    magick(["-background", "#181919", "-gravity", "center", ...rows.flatMap((row) => ["(", ...row, "+append", ")"]), "-append", "+repage", "-alpha", "remove", preview]);
} else {
    const save = (name, pixels, how) => writeFileSync(join(art, `${name}.tga`), tga(bend(pixels, how), how.width, how.height));
    const move = (name, pixels) => {
        for (const [width, inner] of Object.entries(WHEELS)) {
            const shape = flat(inner, 1, 180);
            save(`${name}-wheel-${width}`, pixels, { width: 512, height: 512, box: ROUND_BOX, shape, rounds: 3, bleed: BLEED });
        }
        writeFileSync(join(art, `${name}-strip.tga`), tga(upright(pixels, 32, 512), 32, 512));
    };
    for (const name of names.filter((name) => EFFECTS[name])) {
        const pixels = effect(EFFECTS[name]);
        move(name, pixels);
        for (const [look, ring] of Object.entries(RINGS)) {
            save(`${name}-ring-${look}`, pixels, { width: 128, height: 128, box: ROUND_BOX, shape: ring.fill });
        }
    }
    for (const name of names.filter((name) => !EFFECTS[name])) {
        const pixels = strip(name);
        move(name, pixels);
        // As it is, for the lists of LibSharedMedia.
        writeFileSync(join(art, `${name}-bar.tga`), tga(straight(pixels, 256, 32), 256, 32));
        const count = STACKS[name], light = count && strip(name, true);
        for (const [look, arc] of Object.entries(ARCS)) {
            save(`${name}-arc-${look}`, pixels, { width: 512, height: 512, box: ROUND_BOX, shape: arc.fill });
            if (!count) continue;
            save(`${name}-arcrim-${look}`, light, { width: 128, height: 512, box: ARC_BOX, shape: arc.rim, parts: pieces(count, arc.rim, arc.gap) });
        }
        for (const [look, ring] of Object.entries(RINGS)) {
            save(`${name}-ring-${look}`, pixels, { width: 128, height: 128, box: ROUND_BOX, shape: ring.fill });
            if (!count) continue;
            save(`${name}-ringrim-${look}`, light, {
                width: 128 * CELLS, height: 128, box: RING_BOX, shape: ring.rim, parts: pieces(count, ring.rim, ring.gap), cells: CELLS,
            });
            save(`${name}-ringfill-${look}`, pixels, {
                width: 128 * CELLS, height: 128, box: RING_BOX, shape: ring.fill, parts: pieces(count, ring.fill, ring.gap), cells: CELLS,
            });
        }
    }
}
