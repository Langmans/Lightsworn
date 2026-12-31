// Writes docs/07-paintings.md, every painting of the Combat Tracker with its prompt, and the small pictures on it.
// From the repository: node tools/prompts-page.mjs. Needs ImageMagick 7's `magick` on the PATH.

import { execFileSync } from "node:child_process";
import { mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { MATERIALS, prompt } from "./prompts.mjs";

const PICTURES = "media/paintings";
mkdirSync(PICTURES, { recursive: true });

// As the settings call them.
const lua = readFileSync("Modules/CombatTracker/Materials.lua", "utf8");
const names = Object.fromEntries([...lua.matchAll(/^    (\w+) = "(.+)",$/gm)].map(([, key, name]) => [key, name]));

const rows = Object.entries(MATERIALS).map(([key, { paint, even, seed }]) => {
    if (!names[key]) throw new Error(`no name for ${key}`);
    execFileSync("magick", [`tools/materials/${key}.webp`, "-resize", "400x200", "-quality", "85", `${PICTURES}/${key}.webp`]);
    return `| ![${names[key]}](../media/paintings/${key}.webp) | **${names[key]}**<br>${paint} | ${even ? "" : "yes"} | ${seed} |`;
});

writeFileSync("docs/07-paintings.md", `# The paintings and their prompts

The textures of the [Combat Tracker](modules/combat-tracker.md) were painted by an AI model on an ordinary computer at home:
[Z-Image Turbo](https://huggingface.co/Tongyi-MAI/Z-Image-Turbo), through
[stable-diffusion.cpp](https://github.com/leejet/stable-diffusion.cpp). Each is asked for in words only, after the mood of the
spell's icon. No art from the game or from another addon went in. A script then
[bends them to arcs and rings](modules/combat-tracker.md#how-the-textures-were-made).

## The text they share

> ${prompt({ paint: "**…**", even: false })}

On the dots goes the line of the painting, from the table below. *Bright along the horizontal middle* is left out for most:
it suits fire and water, but bleaches pale materials into a white bar.

## The paintings

| Painting | Its line | Bright middle | Seed |
|---|---|---|---|
${rows.join("\n")}

Same prompt, same seed, same painting: 1024 by 512 pixels in 8 steps, about 15 seconds each on a graphics card. A seed other
than 1 is that of the try that came out best. How to set it up is in
[\`tools/materials/\`](../tools/materials/README.md).

This page is made by [\`tools/prompts-page.mjs\`](../tools/prompts-page.mjs) from the list the paintings are made with,
[\`tools/prompts.mjs\`](../tools/prompts.mjs).
`);
