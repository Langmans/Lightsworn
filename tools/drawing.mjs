// What the scripts that draw the pages' moving pictures share: the game's icons, and SVG animations that loop.
import { execFileSync } from "node:child_process";

export const LOOP = 30; // seconds
export const STILL = 24; // the second a reader without animation sees

export const n = (value) => +value.toFixed(2);
export const share = (second) => +(second / LOOP).toFixed(4);
export const text = (x, y, content, more = "") => `<text x="${n(x)}" y="${n(y)}" ${more}>${content}</text>`;

/** An icon of `folder` as a data URI, without the edge the game's icons have. */
export function iconImage(folder, name) {
    const args = [`${folder}/${name}.tga`, "-gravity", "center", "-crop", "86%x86%+0+0", "+repage", "-resize", "56x56", "-quality", "85", "webp:-"];
    return `data:image/webp;base64,${execFileSync("magick", args, { maxBuffer: 1e8 }).toString("base64")}`;
}

/** An <animate> that jumps: [second, value], from 0 on. */
export function steps(attribute, points) {
    const kept = points.filter(([second], index) => !points[index + 1] || points[index + 1][0] !== second);
    if (kept[0][0] > 0) kept.unshift([0, kept.at(-1)[1]]);
    if (kept.length === 1) return "";
    return `<animate attributeName="${attribute}" dur="${LOOP}s" repeatCount="indefinite" calcMode="discrete" keyTimes="${kept.map(([s]) => share(s)).join(";")}" values="${kept.map(([, v]) => v).join(";")}"/>`;
}

/** When something shows: [from, to] in seconds. Without animation it shows as it is at STILL. */
export function shown(spans) {
    const points = [[0, 0]];
    for (const [from, to] of spans) {
        points.push([from, 1]);
        if (to < LOOP) points.push([to, 0]);
    }
    const merged = points.filter(([s, v], i) => i === points.findLastIndex(([t]) => t === s) && (i === 0 || v !== points[i - 1][1] || points[i - 1][0] === s));
    const now = spans.some(([from, to]) => from <= STILL && STILL < to) ? 1 : 0;
    return { now, animate: steps("opacity", merged) };
}
