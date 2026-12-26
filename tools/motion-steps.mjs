// Draws how a texture comes alive, step by step for Seal of Righteousness, in media/modules/tracker-alive.webp: the
// addon's own art, put together as the game does. Needs ImageMagick 7's `magick` on the PATH.
// From the repository: node tools/motion-steps.mjs
import { execFileSync } from "node:child_process";

const SIZE = 250, BACK = "#1b1d26", UNDER_LIGHT = 60; // percent, as in Modules/CombatTracker/Slots.lua
const art = (name) => ["(", `Art/${name}.tga`, "-resize", `${SIZE}x${SIZE}`, ")"];
const wheel = art("materials/righteousness-wheel-bold"), light = art("materials/lightning-wheel-bold");
const shape = ["(", ...art("tracker-round-arc-crescent"), "-alpha", "extract", ")"];
const tint = ["-channel", "RGB", "-evaluate", "Multiply", `${UNDER_LIGHT / 100}`, "+channel"];
const cut = (layers) => ["(", ...layers, "-alpha", "off", ...shape, "-compose", "CopyOpacity", "-composite", ")"];
const both = ["(", ...wheel, "-background", "black", "-alpha", "remove", ...tint, ")", "(", ...light, "-background", "black", "-alpha", "remove", "-fill", "#a6fff2", "-tint", "100", ")", "-compose", "Plus", "-composite"];
const steps = [
    ["1. The painting, bent into a wheel", wheel],
    ["2. The shape it is cut to", art("tracker-round-arc-crescent")],
    ["3. The wheel turns behind it", cut(["(", ...wheel, "-background", "black", "-alpha", "remove", ")"])],
    ["4. A second wheel with only the light", light],
    ["5. Both: a flash of lightning", cut(both)],
];
const tile = ([title, drawn]) => ["(", "-size", `${SIZE + 20}x${SIZE + 50}`, `xc:${BACK}`, "(", ...drawn, ")", "-gravity", "North", "-geometry", "+0+36", "-compose", "Over", "-composite",
    "-font", "Verdana", "-pointsize", "12", "-fill", "#ffd100", "-annotate", "+0+12", title, ")"];
execFileSync("magick", [...steps.flatMap(tile), "+append", "+repage", "-quality", "85", "media/modules/tracker-alive.webp"], { stdio: "inherit" });
