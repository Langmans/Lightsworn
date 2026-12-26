// Draws the Combat Tracker's plain arcs and rings, white on transparent, as TGAs in Art/;
// Modules/CombatTracker/Shape.lua colours them and cuts out the piece it needs. shapes.mjs has the shapes.
//
//   node tools/arcs.mjs        (needs ImageMagick 7's `magick` on the PATH)

import { execFileSync } from "node:child_process";
import { mkdtempSync, writeFileSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, dirname } from "node:path";
import { fileURLToPath } from "node:url";
import { ARCS, ARC_BOX, RINGS, RING_BOX, ROUND_BOX, levels, pieces } from "./shapes.mjs";

const art = join(dirname(fileURLToPath(import.meta.url)), "..", "Art");
const FADE = 7; // steps in which a faded band goes from nothing at its inner edge to full

/** A shape, or the piece of it between two angles, as an SVG path; `share`: how far out from the inner edge it starts. */
function draw(shape, from = -shape.span, to = shape.span, share = 0, opacity = 1) {
    const point = (degrees, part) => {
        const [x, y] = shape.at(degrees, part);
        return `${x.toFixed(5)} ${(-y).toFixed(5)}`;
    };
    const angles = Array.from({ length: 181 }, (_, i) => from + ((to - from) * i) / 180);
    const edges = [...angles.map((a) => point(a, 1)), ...angles.reverse().map((a) => point(a, share))];
    return `<path fill="#fff" fill-opacity="${opacity}" d="M${edges.join(" L")} Z"/>`;
}

/** The piece of a shape between two heights. */
function level(shape, low, high) {
    const edge = (share) => {
        const along = (height) => {
            let [from, to] = [-shape.span, shape.span];
            for (let i = 0; i < 40; i++) {
                const middle = (from + to) / 2;
                if (shape.at(middle, share)[1] < height) from = middle;
                else to = middle;
            }
            return from;
        };
        const [from, to] = [along(low), along(high)];
        return Array.from({ length: 91 }, (_, i) => shape.at(from + ((to - from) * i) / 90, share));
    };
    const points = [...edge(1), ...edge(0).reverse()].map(([x, y]) => `${x.toFixed(5)} ${(-y).toFixed(5)}`);
    return `<path fill="#fff" d="M${points.join(" L")} Z"/>`;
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
const EDGE = 0.45; // of the gap between two pieces, what the dark edge round them takes

const arcCell = (column, drawing) => cell(column, 0, 128, 512, ARC_BOX, drawing);

/** The rim in 3, 4 and 5 pieces, a column of an arc's sheet each. */
const arcPieces = (shape, gap) =>
    COUNTS.map((count, index) => arcCell(3 + index, pieces(count, shape, gap).map(([from, to]) => draw(shape, from, to)).join("")));

/** A thick shape in as many pieces, cut level. */
const arcLevels = (shape, arc, gap) =>
    COUNTS.map((count, index) => arcCell(3 + index, levels(count, { cut: arc.cut, gap }).map((part) => level(shape, ...part)).join("")));

/** The same for a ring: a row for each count, a column per piece. */
const ringPieces = (shape, gap) =>
    COUNTS.flatMap((count, row) =>
        pieces(count, shape, gap).map(([from, to], piece) => cell(piece, row + 1, 128, 128, RING_BOX, draw(shape, from, to))));

// The right-hand arc, a column per drawing: the fill, the dark band behind it, the same with room for the
// rim, the rim in 3, 4 and 5 pieces, then both bands faded. The pieces that lie on the fill, their dark
// edge, and the fill itself in pieces have a sheet each with the same columns; that last one starts with the rim whole.
for (const [look, arc] of Object.entries(ARCS)) {
    const fill = draw(arc.fill);
    const whole = [[0, fill], [1, draw(arc.band)], [2, draw(arc.wideBand)], [6, faded(arc.band)], [7, faded(arc.wideBand)]];
    render(`tracker-arcs-${look}.tga`, 1024, 512, [...whole.map((of) => arcCell(...of)), ...arcPieces(arc.rim, arc.gap)].join(""));
    render(`tracker-arcs-over-${look}.tga`, 1024, 512, arcPieces(arc.over, arc.gap).join(""));
    render(`tracker-arcs-back-${look}.tga`, 1024, 512, arcLevels(arc.back, arc, arc.gap * EDGE).join(""));
    render(`tracker-arcs-fill-${look}.tga`, 1024, 512, [arcCell(0, draw(arc.rim)), ...arcLevels(arc.fill, arc, arc.gap)].join(""));
    // The fill of both arcs in one drawing, for what runs out along the circle and as a mask.
    const both = `${fill}<g transform="scale(-1 1)">${fill}</g>`;
    render(`tracker-round-arc-${look}.tga`, 512, 512, cell(0, 0, 512, 512, ROUND_BOX, both));
}

// The ring: the first row has the arc's columns without the rim, then a row for the rim in 3, 4 and 5 pieces,
// a column per piece.
for (const [look, ring] of Object.entries(RINGS)) {
    const fill = draw(ring.fill);
    const whole = [[0, fill], [1, draw(ring.band)], [2, draw(ring.wideBand)], [6, faded(ring.band)], [7, faded(ring.wideBand)]];
    const row = whole.map(([column, drawing]) => cell(column, 0, 128, 128, RING_BOX, drawing));
    render(`tracker-rings-${look}.tga`, 1024, 512, [...row, ...ringPieces(ring.rim, ring.gap)].join(""));
    render(`tracker-rings-over-${look}.tga`, 1024, 512, ringPieces(ring.over, ring.gap).join(""));
    render(`tracker-rings-back-${look}.tga`, 1024, 512, ringPieces(ring.back, ring.gap * EDGE).join(""));
    const rim = cell(0, 0, 128, 128, RING_BOX, draw(ring.rim));
    render(`tracker-rings-fill-${look}.tga`, 1024, 512, [rim, ...ringPieces(ring.fill, ring.gap)].join(""));
    render(`tracker-round-ring-${look}.tga`, 256, 256, cell(0, 0, 256, 256, ROUND_BOX, fill));
}
