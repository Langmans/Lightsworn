// Bends the paintings in tools/materials/ into what the Combat Tracker shows, as TGAs in Art/materials/: per
// material a pair of arcs and a ring for each look; for what stacks, the same for the pieces
// of the rim, and for a ring's fill in pieces: an arc's is cut out of the whole. shapes.mjs has the shapes.
//
//   node tools/bend.mjs                       (needs ImageMagick 7's `magick` on the PATH)
//   node tools/bend.mjs preview.png name ...  only shows some, as they are now in Art/materials/

import { execFileSync } from "node:child_process";
import { mkdirSync, readdirSync, writeFileSync } from "node:fs";
import { join, dirname } from "node:path";
import { fileURLToPath } from "node:url";
import { ARCS, ARC_BOX, RINGS, RING_BOX, ROUND_BOX, SPAN, pieces } from "./shapes.mjs";

const tools = dirname(fileURLToPath(import.meta.url));
const paintings = join(tools, "materials"), art = join(tools, "..", "Art", "materials");
const STRIP = { width: 1024, height: 86, crop: 300 }; // crop: of the painting's height, squeezed into the arc
const SAMPLES = 4; // per pixel, across and down
// The addon lays a colour per count over these, so they are greys, as light as they go.
const GREY = ["vengeance", "reckoning"];
// How often a buff stacks; the seals are there for their Echo. As `max` in Buffs.lua.
const STACKS = {
    righteousness: 3, command: 3, fury: 3, light: 3, wisdom: 3, justice: 3,
    holyShield: 4, reckoning: 4, vengeance: 5, redoubt: 5,
};
const STEP = 8; // between two shades of a colour: finer cannot be seen on an arc, and doubles the download
const CELLS = 8; // in the sheet of a ring's rim, a piece in each

const magick = (args, options) => execFileSync("magick", args, { maxBuffer: 1 << 28, ...options });

/** The middle of a painting as raw RGB; for the thin rim lighter. */
function strip(name, light) {
    const grey = GREY.includes(name) ? ["-colorspace", "Gray", "-normalize", "+level", "25%,100%", "-colorspace", "sRGB"] : [];
    return magick([
        join(paintings, `${name}.webp`), "-gravity", "center", "-crop", `${STRIP.width}x${STRIP.crop}+0+0`, "+repage",
        "-resize", `${STRIP.width}x${STRIP.height}!`, ...grey, ...(light ? ["+level", "22%,100%"] : []),
        "-type", "TrueColor", "-depth", "8", "rgb:-",
    ]);
}

/**
 * The strip round the circle, as BGRA from the bottom row up. `parts`: from where to where it shows, all in one
 * drawing or, with `cells`, each in its own.
 */
function bend(pixels, { width, height, box, shape, parts = [[-shape.span, shape.span]], cells = 1 }) {
    const out = Buffer.alloc(width * height * 4);
    const wide = width / cells, ring = shape.span === 180;
    const margin = (1.5 * box.h) / height; // the colour goes on this far past the edge, or the edge would come out dark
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
            // A ring goes round the painting twice, which has no seam.
            const along = ring ? ((angle + 180) / 180) % 1 : (angle + SPAN) / (2 * SPAN);
            const column = Math.min(STRIP.width - 1, Math.max(0, Math.floor(along * STRIP.width)));
            const row = Math.min(STRIP.height - 1, Math.max(0, Math.floor(((outer - across) / (outer - inner)) * STRIP.height)));
            for (let c = 0; c < 3; c++) sum[c] += pixels[(row * STRIP.width + column) * 3 + c];
            near++;
            if (across >= inner && across <= outer && own.some((part) => within(angle, part))) inside++;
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
if (preview) {
    const rows = names.map((name) => [
        "(", join(paintings, `${name}.webp`), "-resize", "512x256", ")",
        ...Object.keys(ARCS).map((look) => `arc-${look}`).flatMap((kind) => ["(", join(art, `${name}-${kind}.tga`), "-resize", "312x312", ")"]),
        join(art, `${name}-ring-calm.tga`), join(art, `${name}-ring-bold.tga`),
    ]);
    magick(["-background", "#181919", "-gravity", "center", ...rows.flatMap((row) => ["(", ...row, "+append", ")"]), "-append", "+repage", "-alpha", "remove", preview]);
} else {
    mkdirSync(art, { recursive: true });
    const save = (name, pixels, how) => writeFileSync(join(art, `${name}.tga`), tga(bend(pixels, how), how.width, how.height));
    for (const file of readdirSync(paintings).filter((name) => name.endsWith(".webp"))) {
        const name = file.replace(".webp", ""), pixels = strip(name);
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
