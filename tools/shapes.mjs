// The shapes of the Combat Tracker's arcs and rings, for arcs.mjs (the plain art) and bend.mjs (the painted).
// Modules/CombatTracker/Shape.lua places and cuts them, so the sizes here must match the ones there. Everything
// is measured in R, the outer edge of the fill; angles in degrees, counted from the right, upwards.

export const SPAN = 48; // how far an arc reaches above and below the middle
const BAR_HALF = Math.sin((SPAN * Math.PI) / 180); // half the height of an upright bar

// What a cell of a sheet shows: from x and y, as wide and high as w and h.
export const ARC_BOX = { x: 0.55, y: -0.9, w: 0.6, h: 1.8 };
export const RING_BOX = { x: -1.3, y: -1.3, w: 2.6, h: 2.6 };
export const ROUND_BOX = { x: -1.04, y: -1.04, w: 2.08, h: 2.08 };

const at = (radius) => () => radius;

/** The circle through the points at `tip` degrees up and down, `reach` from the middle, that is at `middle` between them. */
function through(middle, tip, reach) {
    const angle = (tip * Math.PI) / 180, x = reach * Math.cos(angle), y = reach * Math.sin(angle);
    const depth = middle - x, radius = (y * y + depth * depth) / (2 * depth), center = middle - radius;
    return (degrees) => {
        const a = (degrees * Math.PI) / 180;
        return center * Math.cos(a) + Math.sqrt(radius ** 2 - (center * Math.sin(a)) ** 2);
    };
}

/**
 * A shape goes from -span to span along its length and has an inner and an outer edge. `at`: the point at a place
 * along it, so far from the inner edge to the outer. `find`: the reverse, with where the edges are there.
 */
const round = (inner, outer, span) => ({
    span,
    at(along, share) {
        const radius = inner(along) + (outer(along) - inner(along)) * share, a = (along * Math.PI) / 180;
        return [radius * Math.cos(a), radius * Math.sin(a)];
    },
    find(x, y) {
        const along = (Math.atan2(y, x) * 180) / Math.PI;
        // Past its points a crescent's edges cross.
        const held = Math.max(-span, Math.min(span, along));
        return { along, across: Math.hypot(x, y), inner: inner(held), outer: outer(held) };
    },
});
export const flat = (inner, outer, span) => round(at(inner), at(outer), span);
// `blunt`: how thick its points stay.
const crescent = (inner, outer, tip, reach, blunt = 0) =>
    round(through(inner, tip, reach), through(outer, tip, reach + blunt), tip);
/** An upright bar, as high as an arc. */
const bar = (inner, outer, span) => ({
    span,
    at: (along, share) => [inner + (outer - inner) * share, (along / SPAN) * BAR_HALF],
    find: (x, y) => ({ along: (y / BAR_HALF) * SPAN, across: x, inner, outer }),
});

// By look, which is also what the art's name ends in. Calm and crescent run to a point, but for the rim, whose first
// and last piece would be too thin to see; a band is cut off square,
// a bar is upright. `over`: the pieces for the stacks when they lie on the fill; `back`: the dark edge round those.
export const ARCS = {
    calm: {
        fill: crescent(0.905, 1, SPAN, 1),
        band: crescent(0.89, 1.015, SPAN + 1.5, 1.003),
        wideBand: crescent(0.89, 1.085, SPAN + 1.5, 1.003, 0.06),
        rim: crescent(1.025, 1.07, SPAN + 0.5, 1.018, 0.03),
        over: crescent(0.94, 0.968, SPAN, 1),
        back: crescent(0.93, 0.978, SPAN, 1),
        cut: 0.954,
        gap: 1,
    },
    crescent: {
        fill: crescent(0.84, 1, SPAN, 1),
        band: crescent(0.815, 1.025, SPAN + 4, 1.01),
        wideBand: crescent(0.815, 1.145, SPAN + 4, 1.01, 0.09),
        rim: crescent(1.045, 1.12, SPAN + 1, 1.025, 0.05),
        over: crescent(0.9, 0.945, SPAN, 1),
        back: crescent(0.888, 0.957, SPAN, 1),
        cut: 0.925,
        gap: 1.5,
    },
    band: {
        fill: flat(0.87, 1, SPAN),
        band: flat(0.845, 1.025, SPAN + 1),
        wideBand: flat(0.845, 1.145, SPAN + 1),
        rim: flat(1.045, 1.12, SPAN),
        over: flat(0.915, 0.955, SPAN),
        back: flat(0.903, 0.967, SPAN),
        cut: 0.935,
        gap: 1.5,
    },
    bar: {
        fill: bar(0.905, 1, SPAN),
        band: bar(0.893, 1.012, SPAN + 0.8),
        wideBand: bar(0.893, 1.072, SPAN + 0.8),
        rim: bar(1.025, 1.06, SPAN),
        over: bar(0.938, 0.967, SPAN),
        back: bar(0.928, 0.977, SPAN),
        gap: 1,
    },
};
// Rings are thin for the calm look and the bars, and bold for the others.
export const RINGS = {
    calm: {
        fill: flat(0.82, 1, 180),
        band: flat(0.78, 1.04, 180),
        wideBand: flat(0.78, 1.2, 180),
        rim: flat(1.08, 1.17, 180),
        over: flat(0.88, 0.94, 180),
        back: flat(0.86, 0.96, 180),
        gap: 7,
    },
    bold: {
        fill: flat(0.74, 1, 180),
        band: flat(0.68, 1.06, 180),
        wideBand: flat(0.68, 1.28, 180),
        rim: flat(1.1, 1.22, 180),
        over: flat(0.83, 0.91, 180),
        back: flat(0.805, 0.935, 180),
        gap: 7,
    },
};

/**
 * From where to where each piece of a rim goes: an arc's from its lower end, a ring's clockwise from the top.
 * `gap`: what is left out on either side of a piece.
 */
export function pieces(count, shape, gap) {
    const ring = shape.span === 180, step = (ring ? 360 : 2 * SPAN) / count;
    return Array.from({ length: count }, (_, piece) => {
        const from = ring ? 90 - (piece + 1) * step : -SPAN + piece * step;
        return [from + gap, from + step - gap];
    });
}

/**
 * The same for the thick pieces of an arc, which are cut level: from which height to which each one goes, so that a
 * straight cut takes one out. `cut`: the radius at which the gaps have the angles of the thin ones.
 */
export function levels(count, { cut, gap }) {
    const half = (gap * Math.PI) / 180, step = (2 * SPAN) / count;
    const height = (degrees) => (cut ? cut * Math.sin((degrees * Math.PI) / 180) : (degrees / SPAN) * BAR_HALF);
    return Array.from({ length: count }, (_, piece) => [
        piece === 0 ? -2 : height(-SPAN + piece * step) + half,
        piece === count - 1 ? 2 : height(-SPAN + (piece + 1) * step) - half,
    ]);
}
