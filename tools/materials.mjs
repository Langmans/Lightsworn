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
import { MATERIALS, prompt } from "./prompts.mjs";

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
        "--diffusion-fa", "--offload-to-cpu", "--circularx", "--seed", option("seed", String(material.seed)),
        "-p", prompt(material), "-o", painting,
    ], { stdio: ["ignore", "ignore", "inherit"] });
    execFileSync("magick", [painting, "-strip", "-quality", "92", join(out, `${name}.webp`)]);
    console.log(`${name}: ${((Date.now() - started) / 1000).toFixed(0)} s`);
}
rmSync(tmp, { recursive: true });
