// Paints the Combat Tracker's materials with Z-Image Turbo on this computer, through stable-diffusion.cpp:
// a straight texture per buff in tools/materials/, which tools/arcs.mjs can bend into an arc.
//
//   node tools/materials.mjs <folder of sd-cli and its models> [--seed=1] [--out=folder] [name ...]
//
// The folder holds bin/sd-cli.exe and in models/ the three files named below; tools/materials/README.md says where they come from.
// Needs ImageMagick 7's `magick` on the PATH.

import { execFileSync } from "node:child_process";
import { mkdirSync, mkdtempSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, dirname } from "node:path";
import { fileURLToPath } from "node:url";

// `even`: not brightest along the middle, which for these left a white bar.
const MATERIALS = {
    righteousness: "polished silver steel with crackling teal lightning and faint violet glow",
    crusader: "blazing white-gold sunfire with orange rays streaking sideways",
    command: "deep crimson and black feather-like shapes with fierce yellow-orange flame behind them",
    fury: { even: true, paint: "molten copper-red and orange lava swirling in dark, burnt rust-brown whirls" },
    light: { even: true, paint: "rich honey-gold and deep amber ripples of light in broad waves, thin creamy highlights" },
    wisdom: "bright azure blue energy flowing like water, with white crests and deep navy between them",
    justice: { even: true, paint: "hammered bright gold metal plates with thick crimson red gaps between them, large simple shapes" },
    holyShield: "golden-yellow holy fire around a dark ember-red core, hot white edges",
    vengeance: { even: true, paint: "dark slate-blue marble in large broken shapes, with wide cracks full of glowing icy teal light between them" },
    redoubt: { even: true, seed: 3, paint: "overlapping dark charcoal and gunmetal steel armour plates with broad worn silver-grey edges, slanting dents and scratches, warm bronze trim, only a thin glint of pale blue in the gaps" },
    shieldsworn: "pale ice-blue crystal with sharp light rays over deep royal blue",
    ironCreed: "luminous turquoise energy in thick, clean, even bands, like a force field",
    infusion: { even: true, paint: "interwoven ribbons of pale gold light and dark chocolate brown shadow, twisting around each other" },
    reckoning: { even: true, paint: "dark violet and bright magenta diagonal slashes of energy, alternating light and dark" },
    divineFavor: "radiant amber-gold aura like slow glowing smoke, deep black gaps",
    defensive: { even: true, paint: "large translucent facets of rose pink, coral and peach crystal with deep raspberry shadows" },
    forbearance: { even: true, seed: 3, paint: "slanted stripes like a barber pole from the top edge to the bottom edge: broad bright shining gold bands, as wide as the stripes of rich violet cloth and burnt orange-red parchment between them" },
    // Lighter ones for Redoubt and Vengeance, for a player to pick.
    paleIron: { even: true, seed: 3, paint: "battered light grey iron plates with large pale highlights and dark dents, a soft cool blue glow shining out of the cracks between them, a few small bronze rivets" },
    paleMarble: { seed: 3, paint: "pale white-grey marble with large cracks full of bright icy teal light, glowing cyan between large white shapes" },
};

/** The prompt. Turbo has no negative prompt, so it says only what should be there. */
const prompt = ({ paint, even }) =>
    `Abstract full-frame painted material texture: ${paint}. The material fills the whole image from edge to edge ` +
    "and flows horizontally from left to right, like energy running through a channel. Hand-painted fantasy game art, " +
    "a few large bold brush shapes, strong contrast between light and dark, rich saturated colour, evenly lit from " +
    `left to right, ${even ? "" : "bright along the horizontal middle. "}Flat, abstract, a pure surface pattern.`;

const args = process.argv.slice(2);
const option = (name, fallback) => args.find((a) => a.startsWith(`--${name}=`))?.split("=")[1] ?? fallback;
const [home, ...names] = args.filter((a) => !a.startsWith("--"));
if (!home) throw new Error("give the folder of sd-cli and its models");
const out = option("out", join(dirname(fileURLToPath(import.meta.url)), "materials"));
mkdirSync(out, { recursive: true });

const tmp = mkdtempSync(join(tmpdir(), "materials-"));
const painting = join(tmp, "painting.png");
for (const name of names.length ? names : Object.keys(MATERIALS)) {
    if (!MATERIALS[name]) throw new Error(`no material ${name}`);
    const material = MATERIALS[name];
    const started = Date.now();
    execFileSync(join(home, "bin", "sd-cli.exe"), [
        "--diffusion-model", join(home, "models", "z_image_turbo-Q4_K.gguf"),
        "--llm", join(home, "models", "Qwen3-4B-Q4_K_M.gguf"),
        "--vae", join(home, "models", "ae.safetensors"),
        "--cfg-scale", "1", "--steps", "8", "-W", "1024", "-H", "512",
        "--diffusion-fa", "--offload-to-cpu", "--circularx", "--seed", option("seed", String(material.seed ?? 1)),
        "-p", prompt(typeof material === "string" ? { paint: material } : material), "-o", painting,
    ], { stdio: ["ignore", "ignore", "inherit"] });
    execFileSync("magick", [painting, "-strip", "-quality", "92", join(out, `${name}.webp`)]);
    console.log(`${name}: ${((Date.now() - started) / 1000).toFixed(0)} s`);
}
rmSync(tmp, { recursive: true });
