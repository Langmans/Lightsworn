// Cuts the painted hammer out of its black background into Art/hammer.tga, see-through where it glows. Needs
// ImageMagick 7's `magick` on the PATH. From the repository: node tools/hammer.mjs
// With --paint=<folder of the skill paint-images> it paints tools/hammer.webp again first.
import { execFileSync } from "node:child_process";
import { HAMMER } from "./prompts.mjs";

const SOURCE = "tools/hammer.webp", OUT = "Art/hammer.tga", SIZE = 768, SMALL = 256;
const RIM = 210; // this bright or more is the light around the hammer, and what it closes in is solid
const BLACK = 14; // what the paint's black is at most
const skill = process.argv.find((word) => word.startsWith("--paint="))?.slice(8);
const magick = (args, input) => execFileSync("magick", args, { input, maxBuffer: 1 << 28 });

if (skill) {
    execFileSync("node", [`${skill}/scripts/paint.mjs`, "hammer.png", HAMMER.prompt, `--seed=${HAMMER.seed}`, `--size=${SIZE}x${SIZE}`], { stdio: "inherit" });
    magick(["hammer.png", "-quality", "90", SOURCE]);
}

const rgb = magick([SOURCE, "-resize", `${SIZE}x${SIZE}!`, "-depth", "8", "rgb:-"]);
const bright = (at) => Math.max(rgb[at * 3], rgb[at * 3 + 1], rgb[at * 3 + 2]);

// What can be reached from the edge without crossing that light lies outside.
const outside = new Uint8Array(SIZE * SIZE), queue = [0];
outside[0] = 1;
while (queue.length) {
    const at = queue.pop(), x = at % SIZE, y = (at - x) / SIZE;
    for (const [nextX, nextY] of [[x - 1, y], [x + 1, y], [x, y - 1], [x, y + 1]]) {
        const next = nextY * SIZE + nextX;
        if (nextX < 0 || nextY < 0 || nextX >= SIZE || nextY >= SIZE || outside[next] || bright(next) >= RIM) continue;
        outside[next] = 1;
        queue.push(next);
    }
}

// Outside, how bright it is says how much there is of it; the colour is then what it would be at full strength.
const rgba = Buffer.alloc(SIZE * SIZE * 4);
for (let at = 0; at < SIZE * SIZE; at++) {
    const light = bright(at), alpha = outside[at] ? Math.max(0, light - BLACK) * 255 / (255 - BLACK) : 255;
    for (let part = 0; part < 3; part++) rgba[at * 4 + part] = outside[at] ? rgb[at * 3 + part] * 255 / Math.max(light, 1) : rgb[at * 3 + part];
    rgba[at * 4 + 3] = alpha;
}
magick(["-size", `${SIZE}x${SIZE}`, "-depth", "8", "rgba:-", "-trim", "+repage", "-gravity", "center", "-background", "none", "-resize", `${SMALL}x${SMALL}`, "-extent", `${SMALL}x${SMALL}`, "-compress", "none", OUT], rgba);
