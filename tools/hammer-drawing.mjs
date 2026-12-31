// Draws the moving picture of the hammer for its page, media/modules/hammer-of-wrath.webp, out of Art/hammer.tga: it flies
// in, beats twice and flies on. Needs ImageMagick 7's `magick` on the PATH. From the repository: node tools/hammer-drawing.mjs
import { execFileSync } from "node:child_process";

const WIDTH = 480, HEIGHT = 220, SIZE = 130, FPS = 20;
const IN = 0.3, BEAT = 0.9, BEATS = 2, OUT = 0.35, AWAY = 0.6; // seconds, as in Hammer.lua
const FROM = 110, TO = 180; // pixels, less than in the game to stay in the picture

const frames = [];
for (let frame = 0; frame < (IN + BEAT * BEATS + OUT + AWAY) * FPS; frame++) {
    const time = frame / FPS, hanging = time - IN, leaving = hanging - BEAT * BEATS;
    let offset = 0, scale = 1, alpha = 1;
    if (hanging < 0) [offset, alpha] = [FROM * hanging / IN, time / IN];
    else if (leaving < 0) scale = 1 + 0.05 * Math.sin(Math.PI * (hanging % BEAT) / BEAT) ** 2;
    else [offset, alpha] = [TO * Math.min(1, leaving / OUT), Math.max(0, 1 - leaving / OUT)];
    const size = Math.round(SIZE * scale), place = (value) => (value < 0 ? "-" : "+") + Math.abs(Math.round(value));
    frames.push("(", "-size", `${WIDTH}x${HEIGHT}`, "xc:#2b3040",
        "(", "Art/hammer.tga", "-resize", `${size}x${size}`, "-channel", "A", "-evaluate", "multiply", alpha.toFixed(3), "+channel", ")",
        "-gravity", "center", "-geometry", place(offset) + place(-offset), "-composite", ")");
}
execFileSync("magick", ["-delay", String(100 / FPS), "-loop", "0", ...frames, "-quality", "80", "media/modules/hammer-of-wrath.webp"], { stdio: "inherit" });
