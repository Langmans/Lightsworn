// Draws the hint's animations as sprite strips: every frame an SVG, rendered by ImageMagick and put side
// by side in one transparent TGA in Art/. UI/Hint.lua shows one frame at a time with SetTexCoord, so the
// number of frames and their size here must match FRAMES there.
//
//   node tools/sprites.mjs        (needs ImageMagick 7's `magick` on the PATH)

import { execFileSync } from "node:child_process";
import { mkdtempSync, writeFileSync, rmSync, mkdirSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, dirname } from "node:path";
import { fileURLToPath } from "node:url";

const SIZE = 64; // one frame, square
const FRAMES = 8;
const GOLD = "#ffd100";
const art = join(dirname(fileURLToPath(import.meta.url)), "..", "Art");

/** An SVG of one frame, with a soft dark outline so it reads on any background. */
function svg(body) {
    return `<svg xmlns="http://www.w3.org/2000/svg" width="${SIZE}" height="${SIZE}" viewBox="0 0 ${SIZE} ${SIZE}">
  <defs><filter id="o" x="-20%" y="-20%" width="140%" height="140%">
    <feMorphology in="SourceAlpha" operator="dilate" radius="1.5" result="d"/>
    <feGaussianBlur in="d" stdDeviation="1" result="b"/>
    <feFlood flood-color="#000" flood-opacity="0.85"/><feComposite in2="b" operator="in" result="s"/>
    <feMerge><feMergeNode in="s"/><feMergeNode in="SourceGraphic"/></feMerge>
  </filter></defs>
  <g filter="url(#o)">${body}</g>
</svg>`;
}

/** A mouse seen from above, its wheel turning towards you: the ridges slide down and wrap. */
function wheel(frame) {
    const left = 16, top = 4, width = 32, height = 54;
    // The wheel's slot, in the middle of the split between the two buttons.
    const slot = { x: 28, y: 12, w: 8, h: 18 };
    const spacing = 6;
    const shift = (frame / FRAMES) * spacing;
    let ridges = "";
    for (let i = -1; i < 4; i++) {
        const y = slot.y + 2 + i * spacing + shift;
        if (y < slot.y + 1 || y > slot.y + slot.h - 2) continue;
        ridges += `<rect x="${slot.x + 1.5}" y="${y.toFixed(2)}" width="${slot.w - 3}" height="1.6" fill="#7a5a00"/>`;
    }
    // An arrow under the mouse that pulses with the turn.
    const glow = 0.45 + 0.55 * Math.abs(Math.sin((frame / FRAMES) * Math.PI));
    return svg(`
    <rect x="${left}" y="${top}" width="${width}" height="${height}" rx="16" fill="#2a2d38" stroke="#e8e8e8" stroke-width="2"/>
    <line x1="32" y1="${top}" x2="32" y2="${slot.y}" stroke="#e8e8e8" stroke-width="1.5"/>
    <line x1="${left}" y1="34" x2="${left + width}" y2="34" stroke="#e8e8e8" stroke-width="1.5"/>
    <rect x="${slot.x}" y="${slot.y}" width="${slot.w}" height="${slot.h}" rx="3" fill="${GOLD}"/>
    ${ridges}
    <path d="M27 42 l5 6 5 -6" fill="none" stroke="${GOLD}" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round" opacity="${glow.toFixed(2)}"/>`);
}

/** How deep the key is pressed in each frame, in pixels: down, held, and back up. */
export const KEY_DEPTH = [0, 2, 4, 5, 5, 4, 2, 0];

/** A key cap being pressed: its top sinks into the base. The game writes the key's name on it. */
function key(frame) {
    const depth = KEY_DEPTH[frame];
    const x = 6, width = 52, base = 50;
    const topY = 10 + depth;
    return svg(`
    <rect x="${x}" y="16" width="${width}" height="${base - 12}" rx="7" fill="#15171f" stroke="#e8e8e8" stroke-width="2"/>
    <rect x="${x + 3}" y="${topY}" width="${width - 6}" height="${base - 16}" rx="6" fill="#3a3e4c" stroke="${depth > 3 ? GOLD : "#e8e8e8"}" stroke-width="2"/>
    <rect x="${x + 7}" y="${topY + 3}" width="${width - 14}" height="4" rx="2" fill="#ffffff" opacity="0.12"/>`);
}

function strip(name, draw) {
    const work = mkdtempSync(join(tmpdir(), "sprites-"));
    try {
        const frames = [];
        for (let i = 0; i < FRAMES; i++) {
            const file = join(work, `${i}.svg`);
            writeFileSync(file, draw(i));
            frames.push(file);
        }
        mkdirSync(art, { recursive: true });
        execFileSync("magick", [
            "-background", "none", "-density", "96", ...frames,
            "+append", "-depth", "8", "-compress", "None", join(art, `${name}.tga`),
        ]);
    } finally {
        rmSync(work, { recursive: true, force: true });
    }
}

strip("wheel", wheel);
strip("key", key);
