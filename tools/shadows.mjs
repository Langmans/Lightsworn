// Draws the soft shadow behind the Combat Tracker's icons, in white: a round one and a square one, in Art/. Skin.Shadow
// in UI/Skin.lua lays one behind an icon, in the colour and as wide as the player has shadows elsewhere.
//
//   node tools/shadows.mjs
import { writeFileSync } from "node:fs";

const SIZE = 64;
const SOLID = 0.62; // of half the size: from there it fades to nothing at the edge

/** How far a place is from the middle: 1 at the edge. The square one has soft corners. */
const SHAPES = {
    round: (x, y) => Math.hypot(x, y),
    square: (x, y) => {
        const corner = 0.6, dx = Math.max(0, Math.abs(x) - corner), dy = Math.max(0, Math.abs(y) - corner);
        return dx && dy ? corner + Math.hypot(dx, dy) : Math.max(Math.abs(x), Math.abs(y));
    },
};

for (const [name, far] of Object.entries(SHAPES)) {
    const header = Buffer.alloc(18);
    header[2] = 2; // plain colours
    header.writeUInt16LE(SIZE, 12);
    header.writeUInt16LE(SIZE, 14);
    header[16] = 32;
    header[17] = 8;
    const pixels = Buffer.alloc(SIZE * SIZE * 4, 255);
    for (let row = 0; row < SIZE; row++) {
        for (let column = 0; column < SIZE; column++) {
            const at = far(...[column, row].map((place) => ((place + 0.5) / SIZE) * 2 - 1));
            const left = Math.min(1, Math.max(0, (1 - at) / (1 - SOLID)));
            pixels[(row * SIZE + column) * 4 + 3] = Math.round(255 * left * left * (3 - 2 * left));
        }
    }
    writeFileSync(`Art/shadow-${name}.tga`, Buffer.concat([header, pixels]));
}
