// Draws the moving picture of Cooldowns for its page: a Retribution fight in which every icon jumps onto the line as it
// is cast and slides back to the left.
// Needs ImageMagick (`magick`) and a folder with the spells' icons as .tga, such as the game's Interface/Icons with an
// icon pack in it. From the repository: node tools/cooldowns-drawing.mjs <folder of icons>
import { readFileSync, writeFileSync } from "node:fs";
import { LOOP, STILL, iconImage, n, share, shown, text } from "./drawing.mjs";

const ICONS = process.argv[2];
if (!ICONS) throw new Error("Which folder has the icons?");
const OUT = "media/modules/cooldowns.svg";

// When each is cast in the loop; a cooldown that is longer began before it.
const SPELLS = [
    { icon: "Spell_Holy_HealingAura", cooldown: 10, casts: [1, 11.5, 22] },
    { icon: "ClassIcon_Paladin", cooldown: 10, casts: [2.5, 13, 23.5] },
    { icon: "Spell_Holy_InnerFire", cooldown: 8, casts: [4, 14.5, 25] },
    { icon: "Spell_Holy_Excorcism_02", cooldown: 15, casts: [5.5, 21] },
    { icon: "Spell_Holy_SealOfMight", cooldown: 60, casts: [8] },
    { icon: "Spell_Holy_DivineIntervention", cooldown: 300, casts: [17] },
];
// The places on the line as the addon has them.
const lua = readFileSync("Modules/Cooldowns/Cooldowns.lua", "utf8");
const PLACES = [...lua.match(/^local PLACES = \{ (.*) \}$/m)[1].matchAll(/\{ ([\d.]+), ([\d.]+) \}/g)].map((found) => [+found[1], +found[2]]);
const place = (left) => {
    const next = PLACES.findIndex(([seconds]) => seconds > left);
    const [from, start] = PLACES[next - 1], [to, end] = PLACES[next];
    return start + (end - start) * (left - from) / (to - from);
};

const WIDTH = 640, HEIGHT = 170, LEFT = 70, LONG = 500, ROW = 52, LINE = 112, ICON = 38, TRACK = 9;
const defs = [], row = [], riders = [];
SPELLS.forEach(({ icon, cooldown, casts }, index) => {
    defs.push(`<g id="cd-${index}"><image x="${-ICON / 2}" y="${-ICON / 2}" width="${ICON}" height="${ICON}" href="${iconImage(ICONS, icon)}"/><rect x="${-ICON / 2}" y="${-ICON / 2}" width="${ICON}" height="${ICON}" fill="none" stroke="#000" stroke-width="2"/></g>`);
    // Each cast until it is ready; what is not when the loop ends goes on at its start.
    const runs = casts.map((at) => [at, Math.min(LOOP, at + cooldown), cooldown]);
    const ready = [];
    let free = 0;
    for (const [from, to] of runs) {
        if (from > free) ready.push([free, from]);
        free = to;
    }
    if (free < LOOP) ready.push([free, LOOP]);
    const lit = shown(ready), away = shown(runs.map(([from, to]) => [from, to]));
    const x = WIDTH / 2 + (index - (SPELLS.length - 1) / 2) * (ICON + 5);
    row.push(`<g opacity="${lit.now}">${lit.animate}<use href="#cd-${index}" x="${n(x)}" y="${ROW}"/></g>`);
    const points = [[0, place(cooldown)]];
    for (const [from, to] of runs) {
        points.push([from, points.at(-1)[1]], [from, place(cooldown)]);
        for (let at = from + 1; at < to; at++) points.push([at, place(cooldown - (at - from))]);
        points.push([to, place(cooldown - (to - from))]);
    }
    points.push([LOOP, points.at(-1)[1]]);
    const now = runs.findLast(([from]) => from <= STILL);
    const still = place(Math.max(0, now[2] - (STILL - now[0])));
    const at = (share) => `${n(LEFT + share * LONG)} ${LINE}`;
    riders.push(`<g opacity="${away.now}">${away.animate}<g transform="translate(${at(still)})"><animateTransform attributeName="transform" type="translate" dur="${LOOP}s" repeatCount="indefinite" keyTimes="${points.map(([s]) => share(s)).join(";")}" values="${points.map(([, p]) => at(p)).join(";")}"/><use href="#cd-${index}"/></g></g>`);
});
const marks = [[10, "10s"], [30, "30s"], [60, "1m"], [300, "5m"]].map(([seconds, label]) => {
    const x = n(LEFT + place(seconds) * LONG);
    return `<path d="M${x} ${LINE - TRACK / 2}v${TRACK}" stroke="#fff" stroke-opacity=".5"/>` + text(x, LINE + 36, label, 'fill="#ffffff" text-anchor="middle"');
});

writeFileSync(OUT, `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${WIDTH} ${HEIGHT}" width="${WIDTH}" height="${HEIGHT}" font-family="Verdana, Segoe UI, Arial, sans-serif" font-size="13">
<title>Thirty seconds of a Retribution fight, as a loop: each spell leaves the row of what is ready as it is cast, jumps onto the line and slides to the left; Judgement and Consecration are back soon, Divine Shield stays near the end at five minutes</title>
<defs>${defs.join("\n")}</defs>
<rect width="${WIDTH}" height="${HEIGHT}" rx="10" fill="#2b3040"/>
${row.join("\n")}
<rect x="${LEFT}" y="${LINE - TRACK / 2}" width="${LONG}" height="${TRACK}" fill="#1f1f1f" stroke="#000"/>
${marks.join("\n")}
${riders.join("\n")}
</svg>
`);
