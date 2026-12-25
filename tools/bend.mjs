// Shows the Combat Tracker's materials bent: per material the painting, its arc at real size and twice that, its
// ring at real size and three times that. The shapes are those of tools/arcs.mjs.
//
//   node tools/bend.mjs <out.png> name ...        (needs ImageMagick 7's `magick` on the PATH)

import { execFileSync } from "node:child_process";
import { mkdtempSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, dirname } from "node:path";
import { fileURLToPath } from "node:url";

const [out, ...names] = process.argv.slice(2);
const dir = join(dirname(fileURLToPath(import.meta.url)), "materials");
const tmp = mkdtempSync(join(tmpdir(), "bend-"));
const magick = (args, opt = {}) => execFileSync("magick", args, { maxBuffer: 1 << 28, ...opt });
const CROP = 300; // of the painting's height, squeezed into the arc
const W = 1024, H = 86, SPAN = (48 * Math.PI) / 180, SS = 3;

function bent(strip, R, scale, ringShape) {
    const inner = ringShape ? 0.74 : 0.87, r = R * scale;
    const w = Math.ceil(ringShape ? 2.7 * r : 0.62 * r), h = Math.ceil(ringShape ? 2.7 * r : 1.7 * r);
    const cx = ringShape ? w / 2 : -0.5 * r, cy = h / 2;
    const px = Buffer.alloc(w * h * 3);
    for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
        const sum = [0, 0, 0];
        for (let i = 0; i < SS * SS; i++) {
            const dx = x + ((i % SS) + 0.5) / SS - cx, dy = y + (Math.floor(i / SS) + 0.5) / SS - cy;
            const d = Math.hypot(dx, dy) / r, a = Math.atan2(-dy, dx);
            let c = [60, 64, 60]; // the world behind it
            const span = ringShape ? Math.PI : SPAN;
            const lo = ringShape ? 0.68 : 0.845, hi = ringShape ? 1.06 : 1.025;
            if (d >= lo && d <= hi && Math.abs(a) <= span + 0.017) c = [24, 25, 25];
            if (d >= inner && d <= 1 && Math.abs(a) <= span) {
                let u = (a + span) / (2 * span);
                if (ringShape) u = u < 0.5 ? u * 2 : 2 - u * 2; // mirrored, so there is no seam
                const sx = Math.min(W - 1, Math.floor(u * W)), sy = Math.min(H - 1, Math.floor(((1 - d) / (1 - inner)) * H));
                const o = (sy * W + sx) * 3;
                c = [strip[o], strip[o + 1], strip[o + 2]];
            }
            for (let k = 0; k < 3; k++) sum[k] += c[k];
        }
        for (let k = 0; k < 3; k++) px[(y * w + x) * 3 + k] = sum[k] / (SS * SS);
    }
    const file = join(tmp, `${Math.random()}.png`);
    magick(["-size", `${w}x${h}`, "-depth", "8", "rgb:-", file], { input: px });
    return file;
}

const rows = names.map((name) => {
    const src = join(dir, `${name}.webp`);
    // The strip is averaged down from the middle.
    const strip = magick([src, "-gravity", "center", "-crop", `1024x${CROP}+0+0`, "+repage", "-resize", `${W}x${H}!`, "-depth", "8", "rgb:-"]);
    const row = join(tmp, `${name}.png`);
    magick(["-background", "#3c403c", "-gravity", "center",
        "(", src, "-resize", "560x280", ")",
        bent(strip, 150, 1, false), bent(strip, 150, 2, false), bent(strip, 24, 1, true), bent(strip, 24, 3, true),
        "-bordercolor", "#3c403c", "-border", "14", "+append",
        "-fill", "white", "-pointsize", "20", "-gravity", "northwest", "-annotate", "+16+4", name, row]);
    return row;
});
magick([...rows, "-background", "#3c403c", "-append", out]);
rmSync(tmp, { recursive: true });
