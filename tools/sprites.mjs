// Draws the hint's animations: every frame an SVG, rendered by ImageMagick and put side by side in one
// transparent TGA in Art/, which Modules/CastKey/Hint.lua shows a frame at a time with SetTexCoord (so FRAMES, FPS
// and KEY_DEPTH must match it there). From the same frames it writes media/hint.svg for the README: the
// hint as the game shows it, playing.
//
//   node tools/sprites.mjs <folder of icons>
//
// Needs ImageMagick 7's `magick` on the PATH, and a folder with the spells' icons as .tga, such as the game's
// Interface/Icons with an icon pack in it.

import { execFileSync } from "node:child_process";
import { mkdtempSync, writeFileSync, rmSync, mkdirSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, dirname } from "node:path";
import { fileURLToPath } from "node:url";
import { iconImage } from "./drawing.mjs";

const ICONS = process.argv[2];
if (!ICONS) throw new Error("Which folder has the icons?");
const SPELLS = { might: "Spell_Holy_FistOfJustice", kings: "Spell_Magic_MageArmor", devotion: "Spell_Holy_DevotionAura" };

const SIZE = 64; // one frame, square
const FRAMES = 8;
const FPS = 16;
const GOLD = "#ffd100";
const root = join(dirname(fileURLToPath(import.meta.url)), "..");

/** How deep the key is pressed in each frame, in pixels: down, held, and back up. */
const KEY_DEPTH = [0, 2, 4, 5, 5, 4, 2, 0];

/** A soft dark outline, so a drawing reads on any background. */
const OUTLINE = `<filter id="o" x="-20%" y="-20%" width="140%" height="140%">
    <feMorphology in="SourceAlpha" operator="dilate" radius="1.5" result="d"/>
    <feGaussianBlur in="d" stdDeviation="1" result="b"/>
    <feFlood flood-color="#000" flood-opacity="0.85"/><feComposite in2="b" operator="in" result="s"/>
    <feMerge><feMergeNode in="s"/><feMergeNode in="SourceGraphic"/></feMerge>
  </filter>`;

// Every drawing has two layers: the base, in its own colours, and the accent on top, drawn in `color`.
// The game gets the accent in white and colours it with SetVertexColor, which multiplies: the class of who
// is blessed, or gold. Dark parts of the accent stay dark in any colour.

/** A mouse seen from above, its wheel turning towards you: the ridges slide down and wrap. */
function wheel(frame, layer, color = "#ffffff") {
    const left = 16, top = 4, width = 32, height = 54;
    // The wheel's slot, in the middle of the split between the two buttons.
    const slot = { x: 28, y: 12, w: 8, h: 18 };
    if (layer === "base") {
        return `
    <rect x="${left}" y="${top}" width="${width}" height="${height}" rx="16" fill="#2a2d38" stroke="#e8e8e8" stroke-width="2"/>
    <line x1="32" y1="${top}" x2="32" y2="${slot.y}" stroke="#e8e8e8" stroke-width="1.5"/>
    <line x1="${left}" y1="34" x2="${left + width}" y2="34" stroke="#e8e8e8" stroke-width="1.5"/>`;
    }
    const spacing = 6;
    const shift = (frame / FRAMES) * spacing;
    let ridges = "";
    for (let i = -1; i < 4; i++) {
        const y = slot.y + 2 + i * spacing + shift;
        if (y < slot.y + 1 || y > slot.y + slot.h - 2) continue;
        ridges += `<rect x="${slot.x + 1.5}" y="${y.toFixed(2)}" width="${slot.w - 3}" height="1.6" fill="#000000" opacity="0.55"/>`;
    }
    // An arrow under the mouse that pulses with the turn.
    const glow = 0.45 + 0.55 * Math.abs(Math.sin((frame / FRAMES) * Math.PI));
    return `
    <rect x="${slot.x}" y="${slot.y}" width="${slot.w}" height="${slot.h}" rx="3" fill="${color}"/>
    ${ridges}
    <path d="M27 42 l5 6 5 -6" fill="none" stroke="${color}" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round" opacity="${glow.toFixed(2)}"/>`;
}

/** A key cap being pressed: its top sinks into the base. The game writes the key's name on it. */
function key(frame, layer, color = "#ffffff") {
    const depth = KEY_DEPTH[frame];
    const x = 6, width = 52, base = 50;
    const topY = 10 + depth;
    if (layer === "base") {
        return `
    <rect x="${x}" y="16" width="${width}" height="${base - 12}" rx="7" fill="#15171f" stroke="#e8e8e8" stroke-width="2"/>
    <rect x="${x + 3}" y="${topY}" width="${width - 6}" height="${base - 16}" rx="6" fill="#3a3e4c"/>
    <rect x="${x + 7}" y="${topY + 3}" width="${width - 14}" height="4" rx="2" fill="#ffffff" opacity="0.12"/>`;
    }
    // The cap's edge, and a glow on it the deeper it is pressed.
    return `
    <rect x="${x + 3}" y="${topY}" width="${width - 6}" height="${base - 16}" rx="6" fill="${color}" fill-opacity="${(depth * 0.05).toFixed(2)}" stroke="${color}" stroke-width="2"/>`;
}

/** One frame on its own, for the TGA. */
function frameSvg(body) {
    return `<svg xmlns="http://www.w3.org/2000/svg" width="${SIZE}" height="${SIZE}" viewBox="0 0 ${SIZE} ${SIZE}">
  <defs>${OUTLINE}</defs><g filter="url(#o)">${body}</g></svg>`;
}

function strip(name, draw) {
    const work = mkdtempSync(join(tmpdir(), "sprites-"));
    try {
        const frames = [];
        for (let i = 0; i < FRAMES; i++) {
            const file = join(work, `${i}.svg`);
            writeFileSync(file, frameSvg(draw(i)));
            frames.push(file);
        }
        mkdirSync(join(root, "Art"), { recursive: true });
        execFileSync("magick", [
            "-background", "none", "-density", "96", ...frames,
            "+append", "-depth", "8", "-compress", "None", join(root, "Art", `${name}.tga`),
        ]);
    } finally {
        rmSync(work, { recursive: true, force: true });
    }
}

/** Every frame of a drawing in turn, each shown for its slice of the loop, as SMIL does in an <img>. */
function playing(draw, extra = () => "") {
    const loop = FRAMES / FPS;
    let out = "";
    for (let i = 0; i < FRAMES; i++) {
        const from = (i / FRAMES).toFixed(3), till = ((i + 1) / FRAMES).toFixed(3);
        const values = i === 0 ? "visible;hidden" : "hidden;visible;hidden";
        const times = i === 0 ? `0;${till}` : `0;${from};${till}`;
        out += `<g visibility="${i === 0 ? "visible" : "hidden"}">
      <animate attributeName="visibility" values="${values}" keyTimes="${times}" calcMode="discrete" dur="${loop}s" repeatCount="indefinite"/>
      <g filter="url(#o)">${draw(i)}</g>${extra(i)}
    </g>`;
    }
    return out;
}

/** The README's picture: the hint three times, as it shows for the wheel, the jump key and your key. */
function readme() {
    // The game shows a frame 32 pixels high; here half as large again as that.
    const scale = 48 / SIZE;
    const font = 1.5; // the game's text sizes times this
    // The game's size for the key's name, made smaller to fit the cap's 40 pixels as Modules/CastKey/Hint.lua does.
    const cap = (i, name) => {
        const size = Math.min(11 * 2, 40 / (name.length * 0.62));
        const y = 32 - (5 - KEY_DEPTH[i]) * 2 + 4;
        return `<text x="32" y="${y}" class="cap" style="font-size:${size.toFixed(1)}px">${name}</text>`;
    };
    // Both layers, the accent in the colour the game gives it.
    const both = (draw, color) => (i) => draw(i, "base") + draw(i, "accent", color);
    const rows = [
        { draw: both(wheel, "#c79c6e"), extra: () => "", line: "Scroll: Blessing of Might", icon: "might",
          who: `<tspan fill="#3fbf3f">55</tspan> <tspan fill="#c79c6e">Ann</tspan>` },
        { draw: both(key, "#ff7d0a"), extra: (i) => cap(i, "SpB"), line: "Jump: Blessing of Kings", icon: "kings",
          who: `<tspan fill="#ffff00">58</tspan> <tspan fill="#ff7d0a">Moss</tspan>` },
        { draw: both(key, GOLD), extra: (i) => cap(i, "F"), line: "F: Devotion Aura", icon: "devotion", who: "" },
    ];
    let body = "";
    rows.forEach((row, n) => {
        const y = 40 + n * 74;
        body += `
  <g transform="translate(24,${y})">
    <g transform="scale(${scale})">${playing(row.draw, row.extra)}</g>
    <use href="#${row.icon}" x="56" y="0"/>
    <text class="line" x="112" y="${row.who ? 22 : 31}" style="font-size:${15 * font}px">${row.line}</text>
    ${row.who ? `<text class="who" x="112" y="44" style="font-size:${13 * font}px">${row.who}</text>` : ""}
  </g>`;
    });
    const icons = Object.entries(SPELLS)
        .map(([id, name]) => `<g id="${id}"><image width="48" height="48" href="${iconImage(ICONS, name)}"/></g>`)
        .join("\n    ");
    return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 560 262" width="560" height="262" font-family="Friz Quadrata TT, Verdana, Segoe UI, Arial, sans-serif">
  <title>The hint under the middle of the screen, three times: a mouse whose wheel turns beside "Scroll: Blessing of Might" for Ann, level 55; the space key being pressed beside "Jump: Blessing of Kings" for Moss outside the group; and the F key beside "F: Devotion Aura" for yourself, with no name</title>
  <defs>
    ${OUTLINE}
    <style>
      .line { fill: #ffffff; }
      .who { fill: #ffffff; }
      .cap { fill: #ffffff; text-anchor: middle; dominant-baseline: middle; }
      .head { fill: #ffd100; font-size: 13px; }
    </style>
    ${icons}
  </defs>
  <rect width="560" height="262" rx="10" fill="#1b1d26"/>
  <text class="head" x="24" y="24">The hint, as the game shows it (Options &gt; Modules &gt; Cast key and hint)</text>${body}
</svg>
`;
}

/** A paperclip, aslant: on the bar's handle with ElvUI, where a click turns ElvUI's mover for it on. */
function paperclip() {
    return `<svg xmlns="http://www.w3.org/2000/svg" width="32" height="32" viewBox="0 0 32 32">
  <defs>${OUTLINE}</defs>
  <g filter="url(#o)"><path transform="rotate(40 16 16)" d="M13 21V10a3 3 0 0 1 6 0v13a5 5 0 0 1-10 0V9a7 7 0 0 1 14 0v11"
    fill="none" stroke="${GOLD}" stroke-width="2.2" stroke-linecap="round"/></g></svg>`;
}

function single(name, svgText) {
    const work = mkdtempSync(join(tmpdir(), "sprites-"));
    try {
        const file = join(work, `${name}.svg`);
        writeFileSync(file, svgText);
        execFileSync("magick", [
            "-background", "none", "-density", "96", file,
            "-depth", "8", "-compress", "None", join(root, "Art", `${name}.tga`),
        ]);
    } finally {
        rmSync(work, { recursive: true, force: true });
    }
}

strip("wheel", (i) => wheel(i, "base"));
strip("wheel-color", (i) => wheel(i, "accent"));
strip("key", (i) => key(i, "base"));
strip("key-color", (i) => key(i, "accent"));
single("paperclip", paperclip());
writeFileSync(join(root, "media", "hint.svg"), readme());
