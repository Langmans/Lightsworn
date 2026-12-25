// The shapes of the Combat Tracker's arcs and rings, for arcs.mjs (the plain art) and bend.mjs (the painted).
// Modules/CombatTracker/Draw.lua places and cuts them, so the sizes here must match the ones there. Everything
// is measured in R, the outer edge of the fill; angles in degrees, counted from the right, upwards.

export const SPAN = 48; // how far an arc reaches above and below the middle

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

const flat = (inner, outer, span) => ({ inner: at(inner), outer: at(outer), span });
const crescent = (inner, outer, tip, reach) => ({
    inner: through(inner, tip, reach), outer: through(outer, tip, reach), span: tip,
});

// By look, which is also what the art's name ends in. Calm and crescent run to a point, a band is cut off square.
export const ARCS = {
    calm: {
        fill: crescent(0.905, 1, SPAN, 1),
        band: crescent(0.89, 1.015, SPAN + 1.5, 1.003),
        wideBand: crescent(0.89, 1.07, SPAN + 1.5, 1.003),
        rim: crescent(1.025, 1.057, SPAN + 0.5, 1.003),
        gap: 1,
    },
    crescent: {
        fill: crescent(0.84, 1, SPAN, 1),
        band: crescent(0.815, 1.025, SPAN + 4, 1.01),
        wideBand: crescent(0.815, 1.145, SPAN + 4, 1.01),
        rim: crescent(1.045, 1.12, SPAN + 1, 1.01),
        gap: 1.5,
    },
    band: {
        fill: flat(0.87, 1, SPAN),
        band: flat(0.845, 1.025, SPAN + 1),
        wideBand: flat(0.845, 1.145, SPAN + 1),
        rim: flat(1.045, 1.12, SPAN),
        gap: 1.5,
    },
};
// Rings are thin for the calm look and bold for the others.
export const RINGS = {
    calm: {
        fill: flat(0.82, 1, 180),
        band: flat(0.78, 1.04, 180),
        wideBand: flat(0.78, 1.2, 180),
        rim: flat(1.08, 1.17, 180),
        gap: 7,
    },
    bold: {
        fill: flat(0.74, 1, 180),
        band: flat(0.68, 1.06, 180),
        wideBand: flat(0.68, 1.28, 180),
        rim: flat(1.1, 1.22, 180),
        gap: 7,
    },
};

/**
 * From where to where each piece of a rim goes: an arc's from its lower end, a ring's clockwise from the top.
 * `gap`: what is left out on either side of a piece.
 */
export function pieces(count, { rim, gap }) {
    const ring = rim.span === 180, step = (ring ? 360 : 2 * SPAN) / count;
    return Array.from({ length: count }, (_, piece) => {
        const from = ring ? 90 - (piece + 1) * step : -SPAN + piece * step;
        return [from + gap, from + step - gap];
    });
}
