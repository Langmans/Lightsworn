// Bends the paintings in tools/materials/ into what the Combat Tracker shows: per material a pair of arcs, the
// same as crescents, and a ring, as TGAs in Art/materials/. The shapes are those of tools/arcs.mjs' round art: everything in R, the outer
// edge, in a square of 2 * BOX. The left arc is the right one mirrored.
//
//   node tools/bend.mjs                       (needs ImageMagick 7's `magick` on the PATH)
//   node tools/bend.mjs preview.png name ...  only shows some, as they are now in Art/materials/

import { execFileSync } from "node:child_process";
import { mkdirSync, readdirSync, writeFileSync } from "node:fs";
import { join, dirname } from "node:path";
import { fileURLToPath } from "node:url";

const tools = dirname(fileURLToPath(import.meta.url));
const paintings = join(tools, "materials"), art = join(tools, "..", "Art", "materials");
const BOX = 1.04, SPAN = 48; // as in arcs.mjs
const STRIP = { width: 1024, height: 86, crop: 300 }; // crop: of the painting's height, squeezed into the arc
const SAMPLES = 4; // per pixel, across and down
const THICK = 0.16; // a crescent's, in the middle
const SHAPES = {
    arc: { size: 512, inner: () => 0.87, span: SPAN },
    "arc-pointed": { size: 512, inner: crescent, span: SPAN },
    ring: { size: 128, inner: () => 0.74, span: 180 },
};
// The addon lays a colour per count over these, so they are greys, as light as they go.
const GREY = ["vengeance", "reckoning"];

const magick = (args, options) => execFileSync("magick", args, { maxBuffer: 1 << 28, ...options });

/** The inner edge of a crescent at an angle: on a circle through its points and its middle. */
function crescent(degrees) {
    const tip = (SPAN * Math.PI) / 180, angle = (degrees * Math.PI) / 180;
    const depth = 1 - THICK - Math.cos(tip);
    const radius = (Math.sin(tip) ** 2 + depth ** 2) / (2 * depth), center = 1 - THICK - radius;
    return center * Math.cos(angle) + Math.sqrt(radius ** 2 - (center * Math.sin(angle)) ** 2);
}

/** The middle of a painting as raw RGB. */
function strip(name) {
    const grey = GREY.includes(name) ? ["-colorspace", "Gray", "-normalize", "+level", "25%,100%", "-colorspace", "sRGB"] : [];
    return magick([
        join(paintings, `${name}.webp`), "-gravity", "center", "-crop", `${STRIP.width}x${STRIP.crop}+0+0`, "+repage",
        "-resize", `${STRIP.width}x${STRIP.height}!`, ...grey, "-type", "TrueColor", "-depth", "8", "rgb:-",
    ]);
}

/** The strip round the circle, as BGRA from the bottom row up. */
function bend(pixels, { size, inner, span }) {
    const out = Buffer.alloc(size * size * 4);
    const margin = (3 * 2 * BOX) / size; // the colour goes on this far past the edge, or the edge would come out dark
    for (let y = 0; y < size; y++) for (let x = 0; x < size; x++) {
        const sum = [0, 0, 0];
        let near = 0, inside = 0;
        for (let i = 0; i < SAMPLES * SAMPLES; i++) {
            const px = ((x + ((i % SAMPLES) + 0.5) / SAMPLES) / size * 2 - 1) * BOX;
            const py = ((y + (Math.floor(i / SAMPLES) + 0.5) / SAMPLES) / size * 2 - 1) * BOX;
            const radius = Math.hypot(px, py);
            const angle = (Math.atan2(py, span < 180 ? Math.abs(px) : px) * 180) / Math.PI;
            const edge = Math.min(inner(angle), 1 - 1e-6);
            if (radius < edge - margin || radius > 1 + margin || Math.abs(angle) > span + 3) continue;
            // A ring goes round the painting twice, which has no seam.
            const along = span < 180 ? (angle + span) / (2 * span) : (angle + 180) / 180 % 1;
            const column = Math.min(STRIP.width - 1, Math.max(0, Math.floor(along * STRIP.width)));
            const row = Math.min(STRIP.height - 1, Math.max(0, Math.floor(((1 - radius) / (1 - edge)) * STRIP.height)));
            for (let c = 0; c < 3; c++) sum[c] += pixels[(row * STRIP.width + column) * 3 + c];
            near++;
            if (radius >= edge && radius <= 1 && Math.abs(angle) <= span) inside++;
        }
        const at = (y * size + x) * 4;
        for (let c = 0; c < 3; c++) out[at + c] = near ? sum[2 - c] / near : 0;
        out[at + 3] = (255 * inside) / (SAMPLES * SAMPLES);
    }
    return out;
}

/** A run-length encoded 32-bit TGA, bottom row first. */
function tga(pixels, size) {
    const header = Buffer.alloc(18);
    header[2] = 10;
    header.writeUInt16LE(size, 12);
    header.writeUInt16LE(size, 14);
    header[16] = 32;
    header[17] = 8;
    const parts = [header];
    const pixel = (i) => pixels.readUInt32LE(i * 4);
    for (let row = 0; row < size; row++) {
        const end = (row + 1) * size;
        for (let i = row * size; i < end;) {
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
        ...["arc", "arc-pointed"].flatMap((kind) => ["(", join(art, `${name}-${kind}.tga`), "-resize", "312x312", ")"]), join(art, `${name}-ring.tga`),
        "(", join(art, `${name}-ring.tga`), "-resize", "50x50", ")",
    ]);
    magick(["-background", "#181919", "-gravity", "center", ...rows.flatMap((row) => ["(", ...row, "+append", ")"]), "-append", "+repage", "-alpha", "remove", preview]);
} else {
    mkdirSync(art, { recursive: true });
    for (const file of readdirSync(paintings).filter((name) => name.endsWith(".webp"))) {
        const name = file.replace(".webp", ""), pixels = strip(name);
        for (const [kind, shape] of Object.entries(SHAPES)) {
            writeFileSync(join(art, `${name}-${kind}.tga`), tga(bend(pixels, shape), shape.size));
        }
    }
}
