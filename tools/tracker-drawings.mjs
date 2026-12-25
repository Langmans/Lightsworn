// Draws the moving pictures of the Combat Tracker for its page, one per build, in media/tracker/. Needs ImageMagick
// (`magick`), to cut the crescents out of Art/materials/, and a folder with the spells' icons as .tga, such as the game's
// Interface/Icons with an icon pack in it. From the repository: node tools/tracker-drawings.mjs <folder of icons>
import { execFileSync } from "node:child_process";
import { mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { ARC_BOX as BOX, ARCS } from "./shapes.mjs";

const ICONS = process.argv[2];
if (!ICONS) throw new Error("Which folder has the icons?");
const OUT = "media/tracker/";
const LOOP = 30; // seconds
const CENTER = { x: 360, y: 158 };
const OUTER = 150, INNER = 110;
const LOOK = ARCS.crescent;
const CELL = { w: 128, h: 512 }; // of a painted sheet, which is drawn for the left side

/** The painted fill of a buff as a data URI. */
function painted(key, ring) {
    const file = `Art/materials/${key}-${ring ? "ring-bold" : "arc-crescent"}.tga`;
    // Three quarters of the size is sharp on a screen with twice the pixels, at half the bytes.
    const crop = ring ? [] : ["-crop", `${CELL.w}x${CELL.h}+0+0`, "+repage", "-resize", "75%"];
    const image = execFileSync("magick", [file, ...crop, "-quality", "80", "webp:-"], { maxBuffer: 1e8 });
    return `data:image/webp;base64,${image.toString("base64")}`;
}

// The spells' icons, by the names in BUILDS.
const ICON = {
    righteousness: "Ability_ThunderBolt",
    command: "Ability_Warrior_InnerRage",
    wisdom: "Spell_Holy_RighteousnessAura",
    judgement: "Spell_Holy_HealingAura",
    vengeance: "Ability_Racial_Avatar",
    shield: "Spell_Holy_BlessingOfProtection",
    redoubt: "Ability_Defend",
    strike: "Spell_Holy_GreaterBlessingofSanctuary",
    infusion: "Ability_Paladin_InfusionofLight",
    favor: "Spell_Holy_Heal",
    reckoning: "Spell_Holy_BlessingOfStrength",
};

/** An icon as a data URI, without the edge the game's icons have. */
function iconImage(name) {
    const args = [`${ICONS}/${ICON[name]}.tga`, "-gravity", "center", "-crop", "86%x86%+0+0", "+repage", "-resize", "56x56", "-quality", "85", "webp:-"];
    return `data:image/webp;base64,${execFileSync("magick", args, { maxBuffer: 1e8 }).toString("base64")}`;
}

const VENGEANCE = [[1, 0.95, 0.55], [1, 0.75, 0.15], [1, 0.5, 0.1], [0.95, 0.2, 0.15], [0.85, 0.2, 0.95]];
const RECKONING = [[0.52, 0.72, 0.92], [0.36, 0.79, 0.65], [0.94, 0.62, 0.15], [0.89, 0.29, 0.29]];
const PLACES = {
    leftOuter: { side: -1, radius: OUTER },
    leftInner: { side: -1, radius: INNER },
    rightOuter: { side: 1, radius: OUTER },
    rightInner: { side: 1, radius: INNER },
};

// A buff: how long it lasts, unless it stays until it is used, and when in the loop it is cast again, each time with its count. It `ends` early when
// it is used up.
const BUILDS = {
    retribution: {
        title: "Retribution in a fight, as a loop: the seal of Command runs down on the left, outside, and Judgement inside it. On the right the Echo gains three stacks along its rim, and Vengeance goes from yellow to purple in five",
        buffs: [
            { place: "leftOuter", art: "command", icon: "command", name: "Your seal", note: "here Command", lasts: 30, casts: [[0]] },
            { place: "leftInner", art: "light", icon: "judgement", name: "Judgement", note: "on the target", lasts: 20, casts: [[1], [11], [21]] },
            { place: "rightOuter", art: "righteousness", icon: "righteousness", name: "Echo", note: "3 stacks, along the rim", lasts: 30, max: 3, casts: [[2, 1], [9, 2], [16, 3]] },
            { place: "rightInner", art: "vengeance", icon: "vengeance", name: "Vengeance", note: "a colour per stack", lasts: 30, max: 5, colors: VENGEANCE, casts: [[3, 1], [7, 2], [12, 3], [17, 4], [22, 5]] },
        ],
    },
    protection: {
        title: "Protection in a fight, as a loop: the seal of Righteousness and Holy Strike on the left; on the right Holy Shield loses its four charges and Redoubt its five as you block, and Reckoning gathers four stacks in a ring below",
        buffs: [
            { place: "leftOuter", art: "righteousness", icon: "righteousness", name: "Your seal", note: "here Righteousness", lasts: 30, casts: [[0]] },
            { place: "leftInner", art: "shieldsworn", icon: "strike", name: "Holy Strike", note: "what it leaves on you", lasts: 10, casts: [[2], [12], [22]] },
            { place: "rightOuter", art: "holyShield", icon: "shield", name: "Holy Shield", note: "4 charges, a block takes one", lasts: 10, max: 4, casts: [[1, 4], [3, 3, 1], [6, 2, 1], [8, 1, 1], [11, 4], [14, 3, 11], [17, 2, 11], [21, 4], [23, 3, 21], [26, 2, 21]] },
            { place: "rightInner", art: "redoubt", icon: "redoubt", name: "Redoubt", note: "5 blocks after a critical hit", lasts: 10, max: 5, casts: [[4, 5], [6, 4, 4], [8, 3, 4], [11, 2, 4], [18, 5], [20, 4, 18], [23, 3, 18], [26, 2, 18]] },
            { place: "below", art: "reckoning", icon: "reckoning", name: "Reckoning", note: "4 extra swings", max: 4, colors: RECKONING, casts: [[5, 1], [7, 2], [11, 3], [15, 4]], ends: 19 },
        ],
    },
    holy: {
        title: "Holy in a fight, as a loop: the seal of Wisdom and the Judgement on the left, Infusion of Light on the right each time a heal crits, until the next heal uses it, and Divine Favor in a ring below",
        buffs: [
            { place: "leftOuter", art: "wisdom", icon: "wisdom", name: "Your seal", note: "here Wisdom", lasts: 30, casts: [[0]] },
            { place: "leftInner", art: "light", icon: "judgement", name: "Judgement", note: "on the target", lasts: 20, casts: [[1], [19]] },
            { place: "rightOuter", art: "infusion", icon: "infusion", name: "Infusion of Light", note: "until your next heal", lasts: 15, casts: [[4, 0, 4, 9], [14, 0, 14, 17], [21, 0, 21, 28]] },
            { place: "below", art: "divineFavor", icon: "favor", name: "Divine Favor", note: "until your next heal", casts: [[7]], ends: 14 },
        ],
    },
    shockadin: {
        title: "A Shockadin in a fight, as a loop: the seal of Righteousness and Infusion of Light on the left; on the right Vengeance, which changes colour with each of its five stacks, and the Judgement inside it; Divine Favor in a ring below",
        buffs: [
            { place: "leftOuter", art: "righteousness", icon: "righteousness", name: "Your seal", note: "here Righteousness", lasts: 30, casts: [[0]] },
            { place: "leftInner", art: "infusion", icon: "infusion", name: "Infusion of Light", note: "until your next heal", lasts: 15, casts: [[5, 0, 5, 11], [16, 0, 16, 23]] },
            { place: "rightOuter", art: "vengeance", icon: "vengeance", name: "Vengeance", note: "a colour per stack", lasts: 30, max: 5, colors: VENGEANCE, casts: [[2, 1], [6, 2], [11, 3], [17, 4], [22, 5]] },
            { place: "rightInner", art: "light", icon: "judgement", name: "Judgement", note: "on the target", lasts: 20, casts: [[1], [11], [21]] },
            { place: "below", art: "divineFavor", icon: "favor", name: "Divine Favor", note: "until your next heal", casts: [[8]], ends: 15 },
        ],
    },
};

const n = (value) => +value.toFixed(2);
const share = (second) => +(second / LOOP).toFixed(4);

/** What a buff does over the loop: pieces from one second to another, each with its count and the time left. */
function pieces(buff) {
    const list = buff.casts.map(([from, count = 0, start = from, used], index) => {
        const next = buff.casts[index + 1];
        const runsOut = start + (buff.lasts ?? LOOP);
        return { from, count, start, to: Math.min(next ? next[0] : LOOP, runsOut, used ?? LOOP, buff.ends ?? LOOP) };
    });
    return list.filter((piece) => piece.to > piece.from);
}

/** An <animate> that jumps: [second, value], from 0 on. */
function steps(attribute, points) {
    const kept = points.filter(([second], index) => !points[index + 1] || points[index + 1][0] !== second);
    if (kept[0][0] > 0) kept.unshift([0, kept.at(-1)[1]]);
    if (kept.length === 1) return "";
    return `<animate attributeName="${attribute}" dur="${LOOP}s" repeatCount="indefinite" calcMode="discrete" keyTimes="${kept.map(([s]) => share(s)).join(";")}" values="${kept.map(([, v]) => v).join(";")}"/>`;
}

/** When something shows: [from, to] in seconds. Without animation it shows as it is at `still`. */
function shown(spans, still) {
    const points = [[0, 0]];
    for (const [from, to] of spans) {
        points.push([from, 1]);
        if (to < LOOP) points.push([to, 0]);
    }
    const merged = points.filter(([s, v], i) => i === points.findLastIndex(([t]) => t === s) && (i === 0 || v !== points[i - 1][1] || points[i - 1][0] === s));
    const now = spans.some(([from, to]) => from <= still && still < to) ? 1 : 0;
    return { now, animate: steps("opacity", merged) };
}

const STILL = 24; // the second a reader without animation sees

/** The outline of one of the look's shapes, or of the piece between two places along it. */
function outline(shape, radius, side, from = -shape.span, to = shape.span) {
    const POINTS = 14, edges = [[], []];
    for (let i = 0; i <= POINTS; i++) {
        edges.forEach((edge, share) => {
            const [x, y] = shape.at(from + ((to - from) * i) / POINTS, share);
            edge.push(`${n(CENTER.x + side * radius * x)} ${n(CENTER.y - radius * y)}`);
        });
    }
    return `M${[...edges[0], ...edges[1].reverse()].join("L")}z`;
}

const text = (x, y, content, more = "") => `<text x="${n(x)}" y="${n(y)}" ${more}>${content}</text>`;

function draw(name, build) {
    const defs = [], body = [], images = new Set();
    const image = (art, ring) => {
        const id = art + (ring ? "-ring" : "");
        if (!images.has(id)) {
            images.add(id);
            const size = ring ? 'width="62.4" height="62.4"' : `width="${BOX.w}" height="${BOX.h}" preserveAspectRatio="none"`;
            defs.push(`<image id="${id}" ${size} href="${painted(art, ring)}"/>`);
        }
        return id;
    };
    build.buffs.forEach((buff, index) => {
        const place = PLACES[buff.place];
        const list = pieces(buff);
        const spans = list.map(({ from, to }) => [from, to]);
        const { now, animate } = shown(spans, STILL);
        const current = list.find(({ from, to }) => from <= STILL && STILL < to);
        const left = (piece, second) => !buff.lasts ? 1 : Math.max(0, 1 - (second - piece.start) / buff.lasts);
        const id = `${name}-${index}`;
        const ring = !place;
        const radius = ring ? 24 : place.radius;
        const x = CENTER.x, y = ring ? 312 : CENTER.y;
        const reach = ring ? 31.2 : radius * 0.763; // half the height that drains

        // The time: a rectangle over the fill that sinks.
        const times = [], values = [];
        for (const piece of list) {
            times.push(share(piece.from), share(piece.to));
            values.push(n(y + reach - 2 * reach * left(piece, piece.from)), n(y + reach - 2 * reach * left(piece, piece.to)));
        }
        if (times[0] > 0) times.unshift(0), values.unshift(values[0]);
        if (times.at(-1) < 1) times.push(1), values.push(values.at(-1));
        const still = current ? n(y + reach - 2 * reach * left(current, STILL)) : y + reach;
        defs.push(`<clipPath id="${id}"><rect x="${x - 170}" width="340" height="${n(2 * reach)}" y="${still}"><animate attributeName="y" dur="${LOOP}s" repeatCount="indefinite" keyTimes="${times.join(";")}" values="${values.join(";")}"/></rect></clipPath>`);

        const art = image(buff.art, ring);
        const fill = ring
            ? `<use href="#${art}" x="${x - 31.2}" y="${y - 31.2}"/>`
            : `<use href="#${art}" transform="translate(${x} ${y}) scale(${-place.side * radius} ${radius}) translate(${-BOX.x - BOX.w} ${BOX.y})"/>`;
        // The dark band, which always shows.
        body.push(ring
            ? `<circle cx="${x}" cy="${y}" r="21" fill="none" stroke="#0b0c10" stroke-width="12"/>`
            : `<path d="${outline(buff.max ? LOOK.wideBand : LOOK.band, radius, place.side)}" fill="#0b0c10" opacity=".6"/>`);

        let fills = `<g clip-path="url(#${id})">${fill}</g>`;
        if (buff.colors) {
            // Its art is grey: a layer per count, in that count's colour.
            fills = `<g clip-path="url(#${id})">` + buff.colors.map((color, count) => {
                const layer = shown(list.filter((piece) => piece.count === count + 1).map(({ from, to }) => [from, to]), STILL);
                defs.push(`<filter id="${id}-${count + 1}" color-interpolation-filters="sRGB"><feColorMatrix values="${color[0]} 0 0 0 0 0 ${color[1]} 0 0 0 0 0 ${color[2]} 0 0 0 0 0 1 0"/></filter>`);
                return `<g opacity="${layer.now}" filter="url(#${id}-${count + 1})">${fill}${layer.animate}</g>`;
            }).join("") + "</g>";
        }
        let on = fills;
        for (let piece = 1; piece <= (buff.max ?? 0); piece++) {
            const lit = shown(list.filter(({ count }) => count >= piece).map(({ from, to }) => [from, to]), STILL);
            const color = buff.colors ? `rgb(${buff.colors[piece - 1].map((c) => Math.round(c * 255)).join()})` : "#fff4c8";
            let shape;
            if (ring) {
                const gap = 8, size = 360 / buff.max, r = 30;
                const at = (degrees) => `${n(x + r * Math.sin((degrees * Math.PI) / 180))} ${n(y - r * Math.cos((degrees * Math.PI) / 180))}`;
                shape = (stroke) => `<path d="M${at((piece - 1) * size + gap)}A${r} ${r} 0 0 1 ${at(piece * size - gap)}" fill="none" stroke-width="4" stroke="${stroke}"`;
            } else {
                const size = (2 * LOOK.rim.span) / buff.max, from = -LOOK.rim.span + (piece - 1) * size;
                shape = (stroke) => `<path d="${outline(LOOK.rim, radius, place.side, from + 1, from + size - 1)}" fill="${stroke}"`;
            }
            body.push(shape("#4a4d58") + "/>");
            on += `${shape(color)} opacity="${lit.now}">${lit.animate}</path>`;
        }

        const iconId = `icon-${buff.icon}`;
        if (!images.has(iconId)) {
            images.add(iconId);
            defs.push(`<image id="${iconId}" width="48" height="48" href="${iconImage(buff.icon)}"/>`);
        }
        // The icon at the lower end with the time under it. The number is a column that moves one line a second.
        const tipX = ring ? x : x + place.side * radius * 0.67, tipY = ring ? y : y + radius * 0.763;
        const size = ring ? 0.6 : 0.5;
        on += `<g transform="translate(${n(tipX - 24 * size)} ${n(tipY - (ring ? 24 * size : 4))}) scale(${size})"><use href="#${iconId}"/><rect width="48" height="48" fill="none" stroke="#000" stroke-width="3"/></g>`;
        const lineY = ring ? y + 46 : tipY + 34;
        const numbers = new Map();
        for (const piece of list) {
            for (let second = piece.from; buff.lasts && second < piece.to; second++) {
                const value = buff.lasts - (second - piece.start);
                numbers.set(value, [...(numbers.get(value) ?? []), [second, second + 1]]);
            }
        }
        for (const [value, seconds] of [...numbers].sort(([a], [b]) => b - a)) {
            const number = shown(seconds, STILL);
            on += `<text class="t" x="${n(tipX)}" y="${n(lineY)}" opacity="${number.now}">${value}${number.animate}</text>`;
        }
        body.push(`<g opacity="${now}">${on}${animate}</g>`);

        // What it is, beside it.
        const side = place?.side ?? 1;
        const labelX = ring ? 540 : CENTER.x + side * 180, labelY = ring ? 332 : radius === OUTER ? 100 : 190;
        const anchor = side < 0 ? ' text-anchor="end"' : "";
        body.push(text(labelX, labelY, buff.name, `class="n"${anchor}`), text(labelX, labelY + 17, buff.note, `class="s"${anchor}`));
        const lineTo = ring ? x + 40 : x + side * (radius * Math.cos(Math.asin((y - labelY + 4) / radius)) + 14);
        body.push(`<path d="M${n(labelX - side * 6)} ${labelY - 4}H${n(lineTo)}" stroke="#5a6074"/>`);
    });
    return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 720 370" width="720" height="370" font-family="Verdana, Segoe UI, Arial, sans-serif">
<title>${build.title}</title>
<style>.t{font-size:12px;font-weight:bold;fill:#fff;text-anchor:middle;stroke:#000;stroke-width:2.5px;paint-order:stroke}.n{font-size:13px;fill:#ffd100}.s{font-size:11px;fill:#8a90a2}</style>
<defs>${defs.join("\n")}</defs>
<rect width="720" height="370" rx="10" fill="#1b1d26"/>
<g fill="#3a3f4d"><circle cx="360" cy="110" r="17"/><path d="M334 138q26-14 52 0l8 58h-14l-4 62h-14l-2-50-2 50h-14l-4-62h-14z"/></g>
${body.join("\n")}
</svg>
`;
}

mkdirSync(OUT, { recursive: true });
for (const [name, build] of Object.entries(BUILDS)) {
    const svg = draw(name, build);
    writeFileSync(`${OUT}${name}.svg`, svg);
    console.log(name, Math.round(readFileSync(`${OUT}${name}.svg`).length / 1024) + " KB");
}
