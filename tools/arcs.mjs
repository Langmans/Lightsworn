// Draws the Combat Tracker's plain arcs and rings, white on transparent, as TGAs in Art/;
// Modules/CombatTracker/Draw.lua colours them and cuts out the piece it needs. shapes.mjs has the shapes.
//
//   node tools/arcs.mjs        (needs ImageMagick 7's `magick` on the PATH)

import { execFileSync } from "node:child_process";
import { mkdtempSync, writeFileSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, dirname } from "node:path";
import { fileURLToPath } from "node:url";
import { ARCS, ARC_BOX, RINGS, RING_BOX, ROUND_BOX, pieces } from "./shapes.mjs";

const art = join(dirname(fileURLToPath(import.meta.url)), "..", "Art");
const FADE = 7; // steps in which a faded band goes from nothing at its inner edge to full

/** A shape, or the piece of it between two angles, as an SVG path; `share`: how far out from the inner edge it starts. */
function draw({ inner, outer, span }, from = -span, to = span, share = 0, opacity = 1) {
    const point = (degrees, part) => {
        const radius = inner(degrees) + (outer(degrees) - inner(degrees)) * part, a = (degrees * Math.PI) / 180;
        return `${(radius * Math.cos(a)).toFixed(5)} ${(-radius * Math.sin(a)).toFixed(5)}`;
    };
    const angles = Array.from({ length: 181 }, (_, i) => from + ((to - from) * i) / 180);
    const edges = [...angles.map((a) => point(a, 1)), ...angles.reverse().map((a) => point(a, share))];
    return `<path fill="#fff" fill-opacity="${opacity}" d="M${edges.join(" L")} Z"/>`;
}

/** A shape that is dark at its outer edge and fades away inwards: layers, each from a little further out. */
function faded(shape) {
    const layer = 1 - 0.04 ** (1 / FADE); // all of them together leave 4%
    return Array.from({ length: FADE }, (_, i) => draw(shape, undefined, undefined, (i + 0.5) / FADE * 0.8, layer)).join("");
}

/** One cell of a sheet: a drawing in R, of which `box` fills the cell. */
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
        "-depth", "8", "-type", "TrueColorAlpha", "-compress", "RLE", join(art, name),
    ]);
    rmSync(dir, { recursive: true });
}

const COUNTS = [3, 4, 5]; // the pieces a rim comes in

// The right-hand arc, a column per drawing: the fill, the dark band behind it, the same with room for the
// rim, the rim in 3, 4 and 5 pieces, then both bands faded.
for (const [look, arc] of Object.entries(ARCS)) {
    const drawings = [
        draw(arc.fill), draw(arc.band), draw(arc.wideBand),
        ...COUNTS.map((count) => pieces(count, arc).map(([from, to]) => draw(arc.rim, from, to)).join("")),
        faded(arc.band), faded(arc.wideBand),
    ];
    render(`tracker-arcs-${look}.tga`, 1024, 512, drawings.map((drawing, i) => cell(i, 0, 128, 512, ARC_BOX, drawing)).join(""));
    // The fill of both arcs in one drawing, for what runs out along the circle.
    const both = `${drawings[0]}<g transform="scale(-1 1)">${drawings[0]}</g>`;
    render(`tracker-round-arc-${look}.tga`, 512, 512, cell(0, 0, 512, 512, ROUND_BOX, both));
}

// The ring: the first row has the arc's columns without the rim, then a row for the rim in 3, 4 and 5 pieces,
// a column per piece.
for (const [look, ring] of Object.entries(RINGS)) {
    const whole = { 0: draw(ring.fill), 1: draw(ring.band), 2: draw(ring.wideBand), 6: faded(ring.band), 7: faded(ring.wideBand) };
    let rings = Object.entries(whole).map(([column, drawing]) => cell(column, 0, 128, 128, RING_BOX, drawing)).join("");
    COUNTS.forEach((count, row) => {
        pieces(count, ring).forEach(([from, to], piece) => {
            rings += cell(piece, row + 1, 128, 128, RING_BOX, draw(ring.rim, from, to));
        });
    });
    render(`tracker-rings-${look}.tga`, 1024, 512, rings);
    render(`tracker-round-ring-${look}.tga`, 256, 256, cell(0, 0, 256, 256, ROUND_BOX, whole[0]));
}
