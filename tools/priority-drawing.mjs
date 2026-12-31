// Draws the moving pictures of What to press next for its page: a Retribution fight in which you press what it shows,
// and the same fight on an action bar.
// Needs ImageMagick (`magick`) and a folder with the spells' icons as .tga, such as the game's Interface/Icons with an
// icon pack in it. From the repository: node tools/priority-drawing.mjs <folder of icons>
import { writeFileSync } from "node:fs";
import { LOOP, STILL, iconImage, n, share, shown, steps, text } from "./drawing.mjs";

const ICONS = process.argv[2];
if (!ICONS) throw new Error("Which folder has the icons?");
const OUT = "media/modules/what-to-press-next.svg";

// In the order of Retribution, against an undead target. `cooldown` and `gcd` in seconds, as on Forever.
const SPELLS = [
    { name: "Judgement", icon: "Spell_Holy_HealingAura", key: "1", cooldown: 10, gcd: 0 },
    { name: "Hammer of Wrath", icon: "Ability_ThunderClap", key: "4", cooldown: 6, gcd: 1, low: true },
    { name: "Holy Strike", icon: "ClassIcon_Paladin", key: "2", cooldown: 10, gcd: 1.5 },
    { name: "Seal of Command", icon: "Ability_Warrior_InnerRage", key: "S1", cooldown: 0, gcd: 1.5, lasts: 30 },
    { name: "Consecration", icon: "Spell_Holy_InnerFire", key: "3", cooldown: 8, gcd: 1.5 },
    { name: "Exorcism", icon: "Spell_Holy_Excorcism_02", key: "5", cooldown: 15, gcd: 1.5 },
];
const LEAD = 0.5, SEAL_LEAD = 2; // as in Modules/Priority/Priority.lua
const TICK = 0.1, REACTION = 0.4;
const HEALTH = { from: 0.6, low: 0.2 }; // the target's: Hammer of Wrath is for below 20%
const LOW_FROM = LOOP * (1 - HEALTH.low / HEALTH.from);

/** Plays the fight: per spell when it is lit and its casts, and what is first when. */
function play() {
    const readyAt = SPELLS.map(() => 0), lit = SPELLS.map(() => []), front = [], casts = [];
    let free = 0, sealEnds = 0, since = 0, last;
    for (let tick = 0; tick < LOOP / TICK; tick++) {
        const now = +(tick * TICK).toFixed(1);
        const takesPart = SPELLS.map((spell) => (spell.lasts ? sealEnds - now < SEAL_LEAD : !spell.low || now >= LOW_FROM));
        takesPart.forEach((on, index) => {
            const spans = lit[index];
            if (on && spans.at(-1)?.[1] !== now) spans.push([now, now]);
            if (on) spans.at(-1)[1] = +(now + TICK).toFixed(1);
        });
        const first = SPELLS.findIndex((_, index) => takesPart[index] && readyAt[index] - now <= LEAD);
        if (first !== last) {
            front.push([now, first]);
            last = first;
            since = now;
        }
        const spell = SPELLS[first];
        if (spell && now >= free && now >= readyAt[first] && now - since >= REACTION) {
            casts.push({ index: first, at: now });
            readyAt[first] = now + spell.cooldown;
            free = Math.max(free, now + spell.gcd);
            if (spell.lasts) sealEnds = now + spell.lasts;
            last = undefined;
        }
    }
    return { lit, front, casts };
}

const { lit, front, casts } = play();
const frontSpans = (index) => front.flatMap(([from, first], at) => (first === index ? [[from, front[at + 1]?.[0] ?? LOOP]] : []));

const BIG = 76, SMALL = 38, GAP = 6;
const MIDDLE = 200, TOP = 42, TEXT = 372;
const defs = [`<filter id="grey"><feColorMatrix type="saturate" values="0"/></filter>`], body = [];

const box = (id, x, y, size, more = "") =>
    `<use href="#${id}" transform="translate(${n(x)} ${n(y)}) scale(${n(size / 48)})"${more}/>`;
const edge = (x, y, size) => `<rect x="${n(x)}" y="${n(y)}" width="${size}" height="${size}" fill="none" stroke="#000" stroke-width="2"/>`;

// The dark that turns away over an icon as its cooldown runs.
function swipe(index, x, y) {
    const spell = SPELLS[index], own = casts.filter((cast) => cast.index === index);
    if (!spell.cooldown || !own.length) return "";
    const r = SMALL / 2, length = 2 * Math.PI * r, points = [[0, 1]];
    for (const { at } of own) {
        const ends = Math.min(LOOP, at + spell.cooldown);
        points.push([at, 1], [at, 0], [ends, (ends - at) / spell.cooldown]);
    }
    if (points.at(-1)[0] < LOOP) points.push([LOOP, 1]);
    const current = own.findLast(({ at }) => at <= STILL);
    const now = current ? Math.min(1, (STILL - current.at) / spell.cooldown) : 1;
    const values = points.map(([, done]) => n(-done * length)).join(";");
    return `<g clip-path="url(#small-${index})"><circle cx="${n(x + r)}" cy="${n(y + r)}" r="${r}" transform="rotate(-90 ${n(x + r)} ${n(y + r)})" fill="none" stroke="#000" stroke-opacity=".7" stroke-width="${SMALL}" stroke-dasharray="${n(length)} ${n(length)}" stroke-dashoffset="${n(-now * length)}"><animate attributeName="stroke-dashoffset" dur="${LOOP}s" repeatCount="indefinite" keyTimes="${points.map(([s]) => share(s)).join(";")}" values="${values}"/></circle></g>`;
}

const bigX = MIDDLE - BIG / 2;
body.push(`<rect x="${bigX}" y="${TOP}" width="${BIG}" height="${BIG}" fill="#0b0c10" opacity=".5"/>`);
SPELLS.forEach((spell, index) => {
    defs.push(`<image id="spell-${index}" width="48" height="48" href="${iconImage(ICONS, spell.icon)}"/>`);
    const spans = frontSpans(index), big = shown(spans);
    if (spans.length) {
        body.push(
            `<g opacity="${big.now}">${big.animate}${box(`spell-${index}`, bigX, TOP, BIG)}${edge(bigX, TOP, BIG)}`,
            text(bigX + BIG - 4, TOP + 18, spell.key, 'class="k"'),
            text(TEXT, TOP + 34, spell.name, 'class="n"') + "</g>",
        );
    }
    const x = MIDDLE + (index - SPELLS.length / 2) * (SMALL + GAP) + GAP / 2, y = TOP + BIG + GAP;
    defs.push(`<clipPath id="small-${index}"><rect x="${n(x)}" y="${y}" width="${SMALL}" height="${SMALL}"/></clipPath>`);
    const colour = shown(lit[index]);
    body.push(
        box(`spell-${index}`, x, y, SMALL, ' filter="url(#grey)"'),
        `<g opacity="${colour.now}">${colour.animate}${box(`spell-${index}`, x, y, SMALL)}</g>`,
        swipe(index, x, y),
        edge(x, y, SMALL),
    );
});
const nothing = shown(frontSpans(-1));
body.push(`<g opacity="${nothing.now}">${nothing.animate}${text(TEXT, TOP + 34, "nothing is ready, just swing", 'class="s"')}</g>`);
// The press: a frame that lights at each cast.
const pressed = casts.flatMap(({ at }) => [[at, 1], [Math.min(LOOP, at + 0.2), 0]]);
body.push(`<rect x="${bigX - 3}" y="${TOP - 3}" width="${BIG + 6}" height="${BIG + 6}" fill="none" stroke="#ffd100" stroke-width="3" opacity="0">${steps("opacity", [[0, 0], ...pressed])}</rect>`);

// The target's health, for Hammer of Wrath.
const BAR = { x: TEXT, y: TOP + 88, w: 300, h: 12 };
const width = (second) => n(BAR.w * HEALTH.from * (1 - second / LOOP));
const isLow = shown([[LOW_FROM, LOOP]]);
body.push(
    text(TEXT, TOP + 14, "Press next", 'class="s"'),
    text(TEXT, BAR.y - 8, "The target", 'class="s"'),
    `<g opacity="${isLow.now}">${isLow.animate}${text(BAR.x + BAR.w, BAR.y - 8, "low: Hammer of Wrath joins in", 'class="s" text-anchor="end"')}</g>`,
    `<rect x="${BAR.x}" y="${BAR.y}" width="${BAR.w}" height="${BAR.h}" fill="#0b0c10"/>`,
    `<rect x="${BAR.x}" y="${BAR.y}" width="${width(STILL)}" height="${BAR.h}" fill="#a83232"><animate attributeName="width" dur="${LOOP}s" repeatCount="indefinite" values="${width(0)};${width(LOOP)}"/></rect>`,
    `<path d="M${BAR.x + BAR.w * HEALTH.low} ${BAR.y - 3}v${BAR.h + 6}" stroke="#ffd100"/>`,
);

const title = "Thirty seconds of a Retribution fight, as a loop: one large icon with its key shows the next spell, and changes as you press it. Below it the whole list in small, in which the cooldowns turn; Hammer of Wrath is grey until the target is low";
writeFileSync(OUT, `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 720 206" width="720" height="206" font-family="Verdana, Segoe UI, Arial, sans-serif">
<title>${title}</title>
<style>.k{font-size:16px;font-weight:bold;fill:#fff;text-anchor:end;stroke:#000;stroke-width:3px;paint-order:stroke}.n{font-size:18px;fill:#ffd100}.s{font-size:12px;fill:#8a90a2}</style>
<defs>${defs.join("\n")}</defs>
<rect width="720" height="206" rx="10" fill="#1b1d26"/>
${body.join("\n")}
</svg>
`);
// The action bar, in the order of the keys, with the glow of Modules/Priority/BarGlow.lua.
const BUTTON = 52, SPACE = 8, EDGE = 24, LEFT = (720 - SPELLS.length * (BUTTON + SPACE) + SPACE) / 2;
const onBar = SPELLS.map((_, index) => index).sort((a, b) => SPELLS[a].key.localeCompare(SPELLS[b].key));
const bar = onBar.map((index, place) => {
    const x = LEFT + place * (BUTTON + SPACE), glow = shown(frontSpans(index));
    const ring = (outset, more) =>
        `<rect x="${n(x - outset)}" y="${EDGE - outset}" width="${BUTTON + 2 * outset}" height="${BUTTON + 2 * outset}" rx="5" fill="none" stroke="#ffd133" ${more}/>`;
    return box(`spell-${index}`, x, EDGE, BUTTON) + edge(x, EDGE, BUTTON) + text(x + BUTTON - 3, EDGE + 16, SPELLS[index].key, 'class="k"')
        + `<g opacity="${glow.now}">${glow.animate}${ring(3, 'stroke-width="9" stroke-opacity=".35"')}${ring(2, 'stroke-width="3" stroke-dasharray="7 4"')}</g>`;
});
writeFileSync("media/modules/action-bar-glow.svg", `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 720 100" width="720" height="100" font-family="Verdana, Segoe UI, Arial, sans-serif">
<title>An action bar with six buttons, as a loop: the button of the next spell glows gold, and the glow moves to another button as you press it</title>
<style>.k{font-size:13px;font-weight:bold;fill:#fff;text-anchor:end;stroke:#000;stroke-width:3px;paint-order:stroke}</style>
<defs>${defs.filter((def) => def.startsWith("<image")).join("\n")}</defs>
<rect width="720" height="100" rx="10" fill="#1b1d26"/>
${bar.join("\n")}
</svg>
`);
console.log(casts.map(({ index, at }) => `${at} ${SPELLS[index].name}`).join(", "));
