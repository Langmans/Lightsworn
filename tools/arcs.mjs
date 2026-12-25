// Draws the Combat Tracker's arcs and rings, white on transparent, as TGAs in Art/;
// Modules/CombatTracker/Draw.lua colours them and cuts out the piece it needs, so the sizes here must match
// the ones there. Everything is measured in R, the outer edge of an arc or a ring.
//
//   node tools/arcs.mjs        (needs ImageMagick 7's `magick` on the PATH)

import { execFileSync } from "node:child_process";
import { mkdtempSync, writeFileSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, dirname } from "node:path";
import { fileURLToPath } from "node:url";

const art = join(dirname(fileURLToPath(import.meta.url)), "..", "Art");
const SPAN = 48; // degrees an arc reaches above and below the middle
const GAP = 1.5; // degrees left out on either side of a piece of an arc's rim
const RING_GAP = 7; // the same for a ring's, which is much smaller

/** A band from `inner` to `outer` between two angles, counted from the right, upwards, as an SVG path. */
function band(inner, outer, from, to) {
    const at = (radius, degrees) => {
        const angle = (degrees * Math.PI) / 180;
        return `${(radius * Math.cos(angle)).toFixed(5)} ${(-radius * Math.sin(angle)).toFixed(5)}`;
    };
    const large = to - from > 180 ? 1 : 0;
    return `<path fill="#fff" d="M${at(outer, from)} A${outer} ${outer} 0 ${large} 0 ${at(outer, to)}
        L${at(inner, to)} A${inner} ${inner} 0 ${large} 1 ${at(inner, from)} Z"/>`;
}

/** A whole ring. */
function ring(inner, outer) {
    return band(inner, outer, 0, 180) + band(inner, outer, 180, 360);
}

/** One cell of a sheet: a drawing in R, of which `box` ({ x, y, w, h }) fills the cell. */
function cell(column, row, width, height, box, drawing) {
    return `<svg x="${column * width}" y="${row * height}" width="${width}" height="${height}"
        viewBox="${box.x} ${box.y} ${box.w} ${box.h}" preserveAspectRatio="none">${drawing}</svg>`;
}

function render(name, width, height, content) {
    const dir = mkdtempSync(join(tmpdir(), "arcs-"));
    const svg = join(dir, "art.svg");
    writeFileSync(svg, `<svg xmlns="http://www.w3.org/2000/svg" width="${width}" height="${height}">${content}</svg>`);
    // White everywhere, also where it is transparent, or the edges would come out dark.
    execFileSync("magick", [
        "-background", "none", svg, "-channel", "RGB", "-evaluate", "set", "100%", "+channel",
        "-depth", "8", "-type", "TrueColorAlpha", "-compress", "none", join(art, name),
    ]);
    rmSync(dir, { recursive: true });
}

// The right-hand arc, a column per drawing: the fill, the dark band behind it, the same with room for the
// rim, then the rim in 3, 4 and 5 pieces.
const ARC = { x: 0.55, y: -0.9, w: 0.6, h: 1.8 };
const arcs = [
    band(0.87, 1, -SPAN, SPAN),
    band(0.845, 1.025, -SPAN - 1, SPAN + 1),
    band(0.845, 1.125, -SPAN - 1, SPAN + 1),
];
for (const count of [3, 4, 5]) {
    const step = (2 * SPAN) / count;
    let rim = "";
    for (let piece = 0; piece < count; piece++) {
        const from = -SPAN + piece * step;
        rim += band(1.045, 1.1, from + GAP, from + step - GAP);
    }
    arcs.push(rim);
}
render("tracker-arcs.tga", 1024, 512, arcs.map((drawing, i) => cell(i, 0, 128, 512, ARC, drawing)).join(""));

// The ring: the first row as the arc's first three columns, then a row for the rim in 3, 4 and 5 pieces,
// a column per piece, clockwise from the top.
const RING = { x: -1.3, y: -1.3, w: 2.6, h: 2.6 };
let rings = [ring(0.74, 1), ring(0.68, 1.06), ring(0.68, 1.28)]
    .map((drawing, i) => cell(i, 0, 128, 128, RING, drawing))
    .join("");
[3, 4, 5].forEach((count, row) => {
    const step = 360 / count;
    for (let piece = 0; piece < count; piece++) {
        const to = 90 - piece * step;
        rings += cell(piece, row + 1, 128, 128, RING, band(1.1, 1.22, to - step + RING_GAP, to - RING_GAP));
    }
});
render("tracker-rings.tga", 1024, 512, rings);

// The fill as a whole circle, for what runs out along it.
const WHOLE = { x: -1.04, y: -1.04, w: 2.08, h: 2.08 };
render("tracker-round-arc.tga", 512, 512, cell(0, 0, 512, 512, WHOLE, ring(0.87, 1)));
render("tracker-round-ring.tga", 256, 256, cell(0, 0, 256, 256, WHOLE, ring(0.74, 1)));
