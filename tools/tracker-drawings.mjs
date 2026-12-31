// Draws the moving pictures of the Combat Tracker for its page, one per build and look, one with the four looks and one with ways a buff comes in, in media/tracker/. Needs LibAnimate and LibComeAlive in Libs/, ImageMagick
// (`magick`), to cut the crescents out of Art/materials/, and a folder with the spells' icons as .tga, such as the game's
// Interface/Icons with an icon pack in it. From the repository: node tools/tracker-drawings.mjs <folder of icons>
import { execFileSync } from "node:child_process";
import { mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { LOOP, STILL, iconImage, n, share, shown, text } from "./drawing.mjs";
import { ARC_BOX as BOX, ARCS, RINGS, ROUND_BOX } from "./shapes.mjs";

const ICONS = process.argv[2];
if (!ICONS) throw new Error("Which folder has the icons?");
const OUT = "media/tracker/";
const CENTER = { x: 360, y: 158 };
const OUTER = 150, INNER = 110;
const RING = 24;
// As LOOKS in Modules/CombatTracker/Shape.lua. `tip`: how far out the icon is.
const LOOKS = {
    calm: { rings: "calm", icon: 18, time: 11, reach: 0.752, tip: 0.67, title: "Calm", note: "thin, small icons" },
    crescent: { rings: "bold", icon: 24, time: 12, reach: 0.763, tip: 0.67, title: "Crescents", note: "bold, to a point" },
    band: { rings: "bold", icon: 24, time: 12, reach: 0.833, tip: 0.63, title: "Bands", note: "bold, even, square ends" },
    bar: { rings: "calm", icon: 18, time: 11, reach: 0.744, tip: 0.95, title: "Bars", note: "upright, all as high", bar: true },
};
const SHOWN = "crescent"; // the look a page shows first; its drawing of a build has the plain name
const WHOLE = 24 * ROUND_BOX.w; // a whole ring; its pieces have a wider box, for they lie round it
const FILL = { w: ROUND_BOX.w / 4, h: ROUND_BOX.h }; // the box of that arc, from the left of ROUND_BOX
const CELL = { w: 128, h: 512 }; // of a painted fill: its left arc; the rim is drawn for the right

/**
 * The painted fill of a buff as a data URI, or its rim.
 * A ring's piece of a count is a cell of its own; the pieces of an arc are cut out of one painting.
 */
function painted(key, look, ring, piece) {
    const part = piece ? "rim" : "";
    const file = `Art/materials/${key}-${ring ? `ring${part}-${LOOKS[look].rings}` : `arc${part}-${look}`}.tga`;
    // Three quarters of the size is sharp on a screen with twice the pixels, at half the bytes.
    const cell = ["-crop", `128x128+${(piece - 1) * 128}+0`, "+repage"];
    const crop = ring ? (piece ? cell : []) : ["-crop", `${CELL.w}x${CELL.h}+0+0`, "+repage", "-resize", "75%"];
    const image = execFileSync("magick", [file, ...crop, "-quality", "80", "webp:-"], { maxBuffer: 1e8 });
    return `data:image/webp;base64,${image.toString("base64")}`;
}

/** The painting all the way round, which turns behind the shape of an arc. */
function wheel(key, look) {
    const file = `Art/materials/${key}-wheel-${LOOKS[look].rings}.tga`;
    const image = execFileSync("magick", [file, "-resize", "75%", "-quality", "70", "webp:-"], { maxBuffer: 1e8 });
    return `data:image/webp;base64,${image.toString("base64")}`;
}

// What moves, from the addon and its library themselves.
const FLOW = 24; // as in Modules/CombatTracker/Motion.lua
const numbers = (list) => list.split(",").map(Number);
const LIGHTS = Object.fromEntries([...readFileSync("Modules/CombatTracker/Motion.lua", "utf8")
    .matchAll(/(\w+) = \{ art = "(\w+)", color = \{([^}]*)\}, seconds = (\d+)(?:, rhythm = "(\w+)")? \}/g)]
    .map(([, key, art, color, seconds, rhythm]) => [key, { art, color: numbers(color), seconds: +seconds, rhythm }]));
const RHYTHMS = Object.fromEntries([...readFileSync("Libs/LibComeAlive-1.0/LibComeAlive-1.0.lua", "utf8")
    .matchAll(/^ {4}(\w+) = \{ (\{.*\}) \},$/gm)]
    .map(([, name, steps]) => [name, [...steps.matchAll(/\{([^}]*)\}/g)].map(([, step]) => numbers(step))]));
const UNDER_LIGHT = 0.6; // as in Modules/CombatTracker/Slots.lua
const MOTIONS = ["flow", "alive", "still"];

const turning = (degrees) => (seconds) => `<animateTransform attributeName="transform" type="rotate" from="0" to="${-degrees}" dur="${seconds}s" repeatCount="indefinite"/>`;
const sliding = (x, y) => (seconds) => `<animateTransform attributeName="transform" type="translate" from="0 0" to="${n(x)} ${n(y)}" dur="${seconds}s" repeatCount="indefinite"/>`;

/** A light gets brighter and dimmer in its rhythm. */
function beating(rhythm) {
    const steps = RHYTHMS[rhythm];
    if (!steps) return "";
    const total = steps.reduce((sum, [, seconds]) => sum + seconds, 0);
    let at = 0;
    const times = steps.map(([, seconds]) => ((at += seconds) / total).toFixed(3));
    return `<animate attributeName="opacity" dur="${n(total)}s" repeatCount="indefinite" keyTimes="0;${times.join(";")}" values="${steps.at(-1)[0]};${steps.map(([level]) => level).join(";")}"/>`;
}

/** The painting of a straight bar; `lies`: what runs up in it runs to the right. In the colour of a light, if it is one. */
function moving(file, color, lies) {
    // A light is white on black: as bright as it is, so much of its colour.
    const source = `Art/materials/${file}.tga`;
    const read = color ? ["(", source, "-alpha", "extract", ")", "(", source, "-alpha", "off", "-colorspace", "Gray", ")", "-compose", "multiply", "-composite", "-background", `rgb(${color.map((c) => Math.round(c * 255)).join(",")})`, "-alpha", "shape"] : [source];
    const size = file.includes("-strip") ? [] : ["-resize", "50%"];
    const image = execFileSync("magick", [...read, ...size, ...(lies ? ["-rotate", "90", "-flip"] : []), "-quality", "65", "webp:-"], { maxBuffer: 1e8 });
    return `data:image/webp;base64,${image.toString("base64")}`;
}

// As BEAM in Modules/CombatTracker/Shape.lua, with y down.
const BEAM = { w: 120, y: 152, fill: 7, band: [-8, 8], wideBand: [-8, 13], rim: [9, 12], gap: 1, icon: 18 };
const BAR = { inner: 0.905, outer: 1, reach: Math.sin((48 * Math.PI) / 180) }; // the fill of an upright one, in R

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
    vigil: "Ability_Paladin_JudgementofthePure",
    reckoning: "Spell_Holy_BlessingOfStrength",
};

const PLACES = {
    leftOuter: { side: -1, radius: OUTER },
    leftInner: { side: -1, radius: INNER },
    rightOuter: { side: 1, radius: OUTER },
    rightInner: { side: 1, radius: INNER },
};

// A buff: how long it lasts, unless it stays until it is used, and when in the loop it is cast again, each time with its count. It `ends` early when
// it is used up, and `bursts` then, as Release.lua has it. The next one in the same place is there `again`.
const BUILDS = {
    retribution: {
        title: "Retribution in a fight, as a loop: the seal of Command runs down on the left, outside, and Judgement inside it. On the right the Echo gains three stacks along its rim, and Vengeance five inside it. Then the seal changes to Righteousness, and with the next hit the Echo bursts",
        buffs: [
            { place: "leftOuter", art: "command", icon: "command", name: "Your seal", note: "Command, then Righteousness", lasts: 30, casts: [[0]], ends: 22 },
            { place: "leftOuter", art: "righteousness", icon: "righteousness", again: true, lasts: 30, casts: [[22]] },
            { place: "leftInner", art: "light", icon: "judgement", name: "Judgement", note: "on the target", lasts: 20, casts: [[1], [11], [21]] },
            { place: "rightOuter", art: "command", icon: "command", name: "Echo", note: "3 stacks, along the rim", lasts: 30, max: 3, casts: [[2, 1], [9, 2], [16, 3]], ends: 24, bursts: true },
            { place: "rightInner", art: "vengeance", icon: "vengeance", name: "Vengeance", note: "5 stacks, along the rim", lasts: 30, max: 5, casts: [[3, 1], [7, 2], [12, 3], [17, 4], [22, 5]] },
        ],
    },
    protection: {
        title: "Protection in a fight, as a loop: the seal of Righteousness and Holy Strike on the left; on the right Holy Shield loses its four charges and Redoubt its five as you block, and Reckoning gathers four stacks in a ring below",
        buffs: [
            { place: "leftOuter", art: "righteousness", icon: "righteousness", name: "Your seal", note: "here Righteousness", lasts: 30, casts: [[0]] },
            { place: "leftInner", art: "shieldsworn", icon: "strike", name: "Holy Strike", note: "what it leaves on you", lasts: 10, casts: [[2], [12], [22]] },
            { place: "rightOuter", art: "holyShield", icon: "shield", name: "Holy Shield", note: "4 charges, a block takes one", lasts: 10, max: 4, casts: [[1, 4], [3, 3, 1], [6, 2, 1], [8, 1, 1], [11, 4], [14, 3, 11], [17, 2, 11], [21, 4], [23, 3, 21], [26, 2, 21]] },
            { place: "rightInner", art: "redoubt", icon: "redoubt", name: "Redoubt", note: "5 blocks after a critical hit", lasts: 10, max: 5, casts: [[4, 5], [6, 4, 4], [8, 3, 4], [11, 2, 4], [18, 5], [20, 4, 18], [23, 3, 18], [26, 2, 18]] },
            { place: "below", art: "reckoning", icon: "reckoning", name: "Reckoning", note: "4 extra swings", max: 4, casts: [[5, 1], [7, 2], [11, 3], [15, 4]], ends: 19 },
        ],
    },
    holy: {
        title: "Holy in a fight, as a loop: the seal of Wisdom and the Judgement on the left, Infusion of Light on the right each time a heal crits, until the next heal uses it, Light's Vigil beside it until Holy Shock uses that, and Divine Favor in a ring below",
        buffs: [
            { place: "leftOuter", art: "wisdom", icon: "wisdom", name: "Your seal", note: "here Wisdom", lasts: 30, casts: [[0]] },
            { place: "leftInner", art: "light", icon: "judgement", name: "Judgement", note: "on the target", lasts: 20, casts: [[1], [19]] },
            { place: "rightOuter", art: "infusion", icon: "infusion", name: "Infusion of Light", note: "until your next heal", lasts: 15, casts: [[4, 0, 4, 9], [14, 0, 14, 17], [21, 0, 21, 28]] },
            { place: "rightInner", art: "vigil", icon: "vigil", name: "Light's Vigil", note: "on your target, until Holy Shock", lasts: 30, casts: [[5, 0, 5, 13], [20]] },
            { place: "below", art: "divineFavor", icon: "favor", name: "Divine Favor", note: "until your next heal", casts: [[7]], ends: 14 },
        ],
    },
    shockadin: {
        title: "A Shockadin in a fight, as a loop: the seal of Righteousness and Infusion of Light on the left; on the right Vengeance, which gains five stacks along its rim, and the Judgement inside it; Divine Favor in a ring below",
        buffs: [
            { place: "leftOuter", art: "righteousness", icon: "righteousness", name: "Your seal", note: "here Righteousness", lasts: 30, casts: [[0]] },
            { place: "leftInner", art: "infusion", icon: "infusion", name: "Infusion of Light", note: "until your next heal", lasts: 15, casts: [[5, 0, 5, 11], [16, 0, 16, 23]] },
            { place: "rightOuter", art: "vengeance", icon: "vengeance", name: "Vengeance", note: "5 stacks, along the rim", lasts: 30, max: 5, casts: [[2, 1], [6, 2], [11, 3], [17, 4], [22, 5]] },
            { place: "rightInner", art: "light", icon: "judgement", name: "Judgement", note: "on the target", lasts: 20, casts: [[1], [11], [21]] },
            { place: "below", art: "divineFavor", icon: "favor", name: "Divine Favor", note: "until your next heal", casts: [[8]], ends: 15 },
        ],
    },
};

const APPEAR = { name: "zoomIn", seconds: 0.4 }; // as `appear` and `appearTime` in Modules/CombatTracker/CombatTracker.lua
const FARTHEST = 60; // as in LibComeAlive
const SMOOTH = { none: "0 0 1 1", in: ".42 0 1 1", out: "0 0 .58 1", inOut: ".42 0 .58 1" };
const animations = readFileSync("Libs/LibAnimate/Animations.lua", "utf8");

/** The steps of one of LibAnimate's animations, as LibComeAlive reads them: what a step leaves out is as usual. */
function keyframes(name) {
    const source = animations.split(`RegisterAnimation("${name}", {`)[1]?.split("\n})")[0];
    if (!source) throw new Error(`LibAnimate has no ${name}`);
    const distance = Math.min(+source.match(/defaultDistance = ([\d.]+)/)[1], FARTHEST);
    return [...source.matchAll(/\{ progress = .*\}/g)].map(([line]) => {
        const read = (key, usual) => +(line.match(new RegExp(`\\b${key} = (-?[\\d.]+)`))?.[1] ?? usual);
        const curve = line.match(/easing = \{([^}]*)\}/)?.[1].split(",").map(Number);
        const named = line.match(/easing = "ease(InOut|In|Out)/)?.[1];
        const easing = curve ? (curve[1] > curve[0] ? "out" : "in") : named ? named[0].toLowerCase() + named.slice(1) : "none";
        return { at: read("progress"), opacity: read("alpha", 1), scale: read("scale", 1), move: `${n(read("translateX", 0) * distance)} ${n(-read("translateY", 0) * distance)}`, easing };
    });
}

/** All that a buff draws, coming in at each of these seconds, from the middle it grows from. */
function comingIn(drawn, starts, { name, seconds }, x, y) {
    const frames = keyframes(name);
    const track = (key, usual, attributes) => {
        if (frames.every((frame) => frame[key] === usual)) return "";
        // Until it comes again it stays as it was.
        const points = starts.flatMap((start) => [[start, usual, SMOOTH.none], ...frames.map((frame) => [start + frame.at * seconds, frame[key], SMOOTH[frame.easing]])]);
        if (points[0][0] > 0) points.unshift([0, usual, SMOOTH.none]);
        points.push([LOOP, usual]);
        return `<${attributes} dur="${LOOP}s" repeatCount="indefinite" calcMode="spline" keyTimes="${points.map(([s]) => share(s)).join(";")}" values="${points.map(([, value]) => value).join(";")}" keySplines="${points.slice(0, -1).map(([, , spline]) => spline).join(";")}"/>`;
    };
    const transform = (type) => `animateTransform attributeName="transform" type="${type}"`;
    return `<g>${track("opacity", 1, 'animate attributeName="opacity"')}${track("move", "0 0", transform("translate"))}<g transform="translate(${x} ${y})"><g>${track("scale", 1, transform("scale"))}<g transform="translate(${-x} ${-y})">${drawn}</g></g></g></g>`;
}

const BURST = { seconds: 0.7, grown: 1.25 }; // as in Modules/CombatTracker/Release.lua

/** The whole fill of a buff that goes off at a second: it grows from a point, bright, and fades. */
function bursting(fill, second, x, y) {
    const end = second + BURST.seconds;
    const times = [0, second, second, end, LOOP].map(share).join(";");
    const track = (values) => `dur="${LOOP}s" repeatCount="indefinite" keyTimes="${times}" values="${values.join(";")}"/>`;
    return `<g opacity="0"><animate attributeName="opacity" ${track([0, 0, 1, 0, 0])}<g transform="translate(${x} ${y})"><g><animateTransform attributeName="transform" type="scale" ${track([1, 1, 1, BURST.grown, BURST.grown])}<g transform="translate(${-x} ${-y})" style="filter:brightness(1.8)">${fill}</g></g></g></g>`;
}

const GLIDE = 0.5; // seconds, about what the game takes to glide

/** What a buff does over the loop: pieces from one second to another, each with its count and the time left. */
function pieces(buff) {
    const list = buff.casts.map(([from, count = 0, start = from, used], index) => {
        const next = buff.casts[index + 1];
        const runsOut = start + (buff.lasts ?? LOOP);
        return { from, count, start, to: Math.min(next ? next[0] : LOOP, runsOut, used ?? LOOP, buff.ends ?? LOOP) };
    });
    return list.filter((piece) => piece.to > piece.from);
}

// The light over the piece of a new or a lost stack, but for the first, which comes with the buff.
function flash(shape, list, piece) {
    const points = [];
    list.forEach(({ from, count }, index) => {
        const had = list[index - 1]?.to === from && list[index - 1].count >= piece;
        // Over a lost one too, while it runs empty.
        if (piece > 1 && (count >= piece ? !had : had)) points.push([from, 0], [from, 0.9], [from + GLIDE, 0]);
    });
    if (!points.length) return "";
    if (points[0][0] > 0) points.unshift([0, 0]);
    points.push([LOOP, 0]);
    return `${shape} opacity="0"><animate attributeName="opacity" dur="${LOOP}s" repeatCount="indefinite" keyTimes="${points.map(([s]) => share(s)).join(";")}" values="${points.map(([, v]) => v).join(";")}"/></path>`;
}

/** The outline of one of a look's shapes, or of the piece between two places along it. */
function outline(shape, center, radius, side, from = -shape.span, to = shape.span) {
    const POINTS = 14, edges = [[], []];
    for (let i = 0; i <= POINTS; i++) {
        edges.forEach((edge, share) => {
            const [x, y] = shape.at(from + ((to - from) * i) / POINTS, share);
            edge.push(`${n(center + side * radius * x)} ${n(CENTER.y - radius * y)}`);
        });
    }
    return `M${[...edges[0], ...edges[1].reverse()].join("L")}z`;
}

/** The middle and the width of a ring's shape, as a line. */
const stroke = (shape) => [RING, -RING].map((r, i) => (shape.at(0, 1)[0] * RING + shape.at(0, 0)[0] * r) / (i ? 1 : 2));
const circle = (shape, x, y) => {
    const [r, width] = stroke(shape);
    return `<circle cx="${x}" cy="${y}" r="${n(r)}" fill="none" stroke="#0b0c10" stroke-width="${n(width)}"/>`;
};

/** A build's buffs in a look, with what they are beside them if `labels`. They come in in each of these ways, of which the picture shows one. */
function scene(name, build, key, labels, ways = [APPEAR]) {
    const defs = [`<clipPath id="${name}-disc"><circle cx="24" cy="24" r="23"/></clipPath>`], body = [], images = new Set();
    const motions = ways.length > 1; // then a picture has all of MOTIONS too
    const look = LOOKS[key], arcs = ARCS[key], rings = RINGS[look.rings];
    const image = (art, ring, piece) => {
        const id = `${name}-${art}` + (ring ? "-ring" : "") + (piece ? `-rim${ring ? piece : ""}` : "");
        if (!images.has(id)) {
            images.add(id);
            const box = piece ? BOX : FILL;
            const size = ring ? `width="${piece ? 62.4 : WHOLE}" height="${piece ? 62.4 : WHOLE}"` : `width="${box.w}" height="${box.h}" preserveAspectRatio="none"`;
            defs.push(`<image id="${id}" ${size} href="${painted(art, key, ring, piece)}"/>`);
        }
        return id;
    };
    build.buffs.forEach((buff, index) => {
        const place = PLACES[buff.place];
        const list = pieces(buff);
        const spans = list.map(({ from, to }) => [from, to]);
        const { now, animate } = shown(spans);
        const current = list.find(({ from, to }) => from <= STILL && STILL < to);
        const left = (piece, second) => !buff.lasts ? 1 : Math.max(0, 1 - (second - piece.start) / buff.lasts);
        const id = `${name}-${index}`;
        const ring = !place;
        const lies = ring && look.bar; // below the character, as the look has it
        // Upright bars are all as high as the outer arcs, the inner ones further in.
        const radius = ring ? RING : look.bar ? OUTER : place.radius;
        const x = CENTER.x + (look.bar && !ring ? place.side * (place.radius - OUTER) : 0), y = lies ? CENTER.y + BEAM.y : ring ? 312 : CENTER.y;
        const reach = ring ? 31.2 : radius * look.reach; // half the height that drains

        // The time: a rectangle over the fill that sinks.
        const times = [], values = [];
        const top = (piece, second) => n(y + reach - 2 * reach * left(piece, second));
        list.forEach((piece, at) => {
            // Renewed, it glides back to full.
            const glides = list[at - 1]?.to === piece.from && top(list[at - 1], piece.from) !== top(piece, piece.from);
            const from = glides ? piece.from + GLIDE : piece.from;
            times.push(share(from), share(piece.to));
            values.push(top(piece, from), top(piece, piece.to));
        });
        if (times[0] > 0) times.unshift(0), values.unshift(values[0]);
        if (times.at(-1) < 1) times.push(1), values.push(values.at(-1));
        const still = current ? n(y + reach - 2 * reach * left(current, STILL)) : y + reach;
        defs.push(`<clipPath id="${id}"><rect x="${x - 170}" width="340" height="${n(2 * reach)}" y="${still}"><animate attributeName="y" dur="${LOOP}s" repeatCount="indefinite" keyTimes="${times.join(";")}" values="${values.join(";")}"/></rect></clipPath>`);

        const drawn = (art) => ring
            ? `<use href="#${art}" x="${x - 31.2}" y="${y - 31.2}"/>`
            : `<use href="#${art}" transform="translate(${x} ${y}) scale(${-place.side * radius} ${radius}) translate(${ROUND_BOX.x} ${ROUND_BOX.y})"/>`;
        /** The picture of a painting that moves, or of a light, once. */
        const picture = (art, kind, box, color) => {
            const pictureId = `${name}-${art}-${kind}${color ? "-" + color.map((c) => Math.round(c * 9)).join("") : ""}${lies ? "-lies" : ""}`;
            if (!images.has(pictureId)) {
                images.add(pictureId);
                const href = !color && kind === "wheel" ? wheel(art, key) : moving(`${art}-${kind}` + (kind === "strip" ? "" : "-" + look.rings), color, lies);
                defs.push(`<image id="${pictureId}" ${box} preserveAspectRatio="none" href="${href}"/>`);
            }
            return pictureId;
        };
        /** The fill, still, on the move and with its light, of which the style shows what is asked for. */
        const layers = (kind, box, move, copies = [""]) => {
            const put = (id) => copies.map((copy) => `<use href="#${id}"${copy}/>`).join("");
            const main = put(picture(buff.art, kind, box));
            const moves = `<g>${move(FLOW)}${main}</g>`;
            if (!motions) return moves;
            const light = LIGHTS[buff.art];
            const over = put(picture(light.art, kind, box, light.color));
            return `<g class="still">${main}</g><g class="moves">${moves}</g><g class="light"><g>${beating(light.rhythm)}<g>${move(light.seconds)}${over}</g></g></g>`;
        };
        let fill;
        if (lies) {
            const left = x - BEAM.w / 2, top = y - BEAM.fill, high = 2 * BEAM.fill;
            defs.push(`<clipPath id="${id}-shape"><rect x="${left}" y="${top}" width="${BEAM.w}" height="${high}"/></clipPath>`);
            const box = `x="${left}" y="${top}" width="${BEAM.w}" height="${high}"`;
            fill = `<g clip-path="url(#${id}-shape)">${layers("strip", box, sliding(BEAM.w, 0), ["", ` x="${-BEAM.w}"`])}</g>`;
        } else if (ring) {
            const box = `x="${-WHOLE / 2}" y="${-WHOLE / 2}" width="${WHOLE}" height="${WHOLE}"`;
            fill = `<g transform="translate(${x} ${y}) scale(-1 1)">${layers("ring", box, turning(180))}</g>`;
        } else if (look.bar) {
            const wide = (BAR.outer - BAR.inner) * OUTER, high = 2 * BAR.reach * OUTER;
            const box = `x="${n(BAR.inner * OUTER)}" y="${n(-high / 2)}" width="${n(wide)}" height="${n(high)}"`;
            defs.push(`<clipPath id="${id}-shape"><rect ${box}/></clipPath>`);
            fill = `<g transform="translate(${x} ${y}) scale(${place.side} 1)"><g clip-path="url(#${id}-shape)">${layers("strip", box, sliding(0, -high), ["", ` y="${n(high)}"`])}</g></g>`;
        } else {
            const box = `x="${ROUND_BOX.x}" y="${ROUND_BOX.y}" width="${ROUND_BOX.w}" height="${ROUND_BOX.h}"`;
            defs.push(`<clipPath id="${id}-shape"><path d="${outline(arcs.fill, x, radius, place.side)}"/></clipPath>`);
            fill = `<g clip-path="url(#${id}-shape)"><g transform="translate(${x} ${y}) scale(${place.side * radius} ${radius})">${layers("wheel", box, turning(120))}</g></g>`;
        }
        // The dark band, which always shows.
        const [bandTop, bandBottom] = buff.max ? BEAM.wideBand : BEAM.band;
        if (!buff.again) body.push(lies
            ? `<rect x="${x - BEAM.w / 2 - 1}" y="${y + bandTop}" width="${BEAM.w + 2}" height="${bandBottom - bandTop}" fill="#0b0c10" opacity=".6"/>`
            : ring
            ? circle(buff.max ? rings.wideBand : rings.band, x, y)
            : `<path d="${outline(buff.max ? arcs.wideBand : arcs.band, x, radius, place.side)}" fill="#0b0c10" opacity=".6"/>`);

        let on = `<g clip-path="url(#${id})">${fill}</g>`;
        for (let piece = 1; piece <= (buff.max ?? 0); piece++) {
            // Lost while the buff stays, it is there until it has run empty.
            const goes = ({ count, to }, at) => count >= piece && list[at + 1]?.from === to && list[at + 1].count < piece;
            const lit = shown(list.flatMap((part, at) => part.count >= piece ? [[part.from, part.to + (goes(part, at) ? GLIDE : 0)]] : []));
            const level = [[0, 1]];
            list.forEach((part, at) => {
                const before = list[at - 1]?.to === part.from && list[at - 1].count >= piece, now = part.count >= piece;
                if (before && !now) level.push([part.from, 1], [part.from + GLIDE, 0]);
                if (!before && now) level.push(...(list[at - 1]?.to === part.from ? [[part.from, 0], [part.from + GLIDE, 1]] : [[part.from, 1]]));
            });
            level.push([LOOP, level.at(-1)[1]]);
            let shape, span = [y - 31.2, y + 31.2];
            if (lies) {
                const size = BEAM.w / buff.max, from = (piece - 1) * size + (piece > 1 ? BEAM.gap : 0), to = piece * size - (piece < buff.max ? BEAM.gap : 0);
                span = BEAM.rim.map((edge) => y + edge);
                shape = (color) => `<path d="M${n(x - BEAM.w / 2 + from)} ${span[0]}H${n(x - BEAM.w / 2 + to)}V${span[1]}H${n(x - BEAM.w / 2 + from)}z" fill="${color}"`;
            } else if (ring) {
                const gap = rings.gap, size = 360 / buff.max, [r, width] = stroke(rings.rim);
                const at = (degrees) => `${n(x + r * Math.sin((degrees * Math.PI) / 180))} ${n(y - r * Math.cos((degrees * Math.PI) / 180))}`;
                shape = (color) => `<path d="M${at((piece - 1) * size + gap)}A${r} ${r} 0 0 1 ${at(piece * size - gap)}" fill="none" stroke-width="${n(width)}" stroke="${color}"`;
            } else {
                const size = (2 * arcs.rim.span) / buff.max, from = -arcs.rim.span + (piece - 1) * size;
                const heights = [from, from + size].flatMap((at) => [0, 1].map((edge) => y - radius * arcs.rim.at(at, edge)[1]));
                span = [Math.min(...heights), Math.max(...heights)];
                shape = (color) => `<path d="${outline(arcs.rim, x, radius, place.side, from + arcs.gap, from + size - arcs.gap)}" fill="${color}"`;
            }
            body.push(shape("#4a4d58") + "/>");
            let rim;
            if (lies) {
                // The painting, pressed flat along the border.
                const flat = picture(buff.art, "strip");
                defs.push(`<clipPath id="${id}-rim${piece}">${shape("#fff")}/></clipPath>`);
                rim = `<g clip-path="url(#${id}-rim${piece})"><use href="#${flat}" y="${BEAM.rim[0] - 1}"/></g>`;
            } else if (ring) {
                rim = drawn(image(buff.art, ring, piece));
            } else {
                const cell = image(buff.art, ring, piece);
                rim = `<use href="#${cell}" transform="translate(${x} ${y}) scale(${place.side * radius} ${radius}) translate(${BOX.x} ${BOX.y})"/>`;
                defs.push(`<clipPath id="${id}-rim${piece}">${shape("#fff")}/></clipPath>`);
                rim = `<g clip-path="url(#${id}-rim${piece})">${rim}</g>`;
            }
            defs.push(`<clipPath id="${id}-level${piece}"><rect x="${x - 170}" width="340" y="${n(span[0])}" height="${n(span[1] - span[0])}"><animate attributeName="y" dur="${LOOP}s" repeatCount="indefinite" keyTimes="${level.map(([s]) => share(s)).join(";")}" values="${level.map(([, full]) => n(span[1] - full * (span[1] - span[0]))).join(";")}"/></rect></clipPath>`);
            on += `<g clip-path="url(#${id}-level${piece})"><g opacity="${lit.now}">${rim}${lit.animate}</g></g>` + flash(shape("#fff"), list, piece);
        }

        const iconId = `${name}-icon-${buff.icon}`;
        if (!images.has(iconId)) {
            images.add(iconId);
            defs.push(`<image id="${iconId}" width="48" height="48" href="${iconImage(ICONS, ICON[buff.icon])}"/>`);
        }
        // The icon at the lower end with the time under it. The number is a column that moves one line a second.
        const tipX = lies ? x - BEAM.w / 2 - 4 - BEAM.icon / 2 : ring ? x : x + place.side * radius * look.tip, tipY = ring ? y : y + radius * look.reach;
        const size = lies ? BEAM.icon / 48 : ring ? 0.6 : look.icon / 48;
        on += `<g transform="translate(${n(tipX - 24 * size)} ${n(tipY - (ring ? 24 * size : 4))}) scale(${size})">${look.bar && (lies || !ring) ? `<use href="#${iconId}"/><rect width="48" height="48" fill="none" stroke="#000" stroke-width="3"/>` : `<use href="#${iconId}" clip-path="url(#${name}-disc)"/><circle cx="24" cy="24" r="23" fill="none" stroke="#000" stroke-width="3"/>`}</g>`;
        const lineY = ring ? y + 46 : tipY + look.icon + 10;
        const numbers = new Map();
        for (const piece of list) {
            for (let second = piece.from; buff.lasts && second < piece.to; second++) {
                const value = buff.lasts - (second - piece.start);
                numbers.set(value, [...(numbers.get(value) ?? []), [second, second + 1]]);
            }
        }
        for (const [value, seconds] of [...numbers].sort(([a], [b]) => b - a)) {
            const number = shown(seconds);
            on += `<text class="t" x="${n(tipX)}" y="${n(lineY)}" opacity="${number.now}">${value}${number.animate}</text>`;
        }
        // Cast again while it is there, it stays as it is.
        const starts = list.filter(({ from }, at) => list[at - 1]?.to !== from).map(({ from }) => from);
        let drawnOnce = on;
        if (ways.length > 1) {
            defs.push(`<g id="${id}-on">${on}</g>`);
            drawnOnce = `<use href="#${id}-on"/>`;
        }
        const coming = ways.map((way) => `<g class="in ${way.name}">${comingIn(drawnOnce, starts, way, CENTER.x, ring ? y : CENTER.y)}</g>`);
        body.push(`<g opacity="${now}">${coming.join("")}${animate}</g>`);
        if (buff.bursts) body.push(bursting(fill, buff.ends, CENTER.x, ring ? y : CENTER.y));

        if (!labels || buff.again) return;
        // What it is, beside it.
        const side = place?.side ?? 1;
        const labelX = ring ? 540 : CENTER.x + side * 180, labelY = ring ? 332 : place.radius === OUTER ? 100 : 190;
        const anchor = side < 0 ? ' text-anchor="end"' : "";
        body.push(text(labelX, labelY, buff.name, `class="n"${anchor}`), text(labelX, labelY + 17, buff.note, `class="s"${anchor}`));
        const lineTo = lies ? x + BEAM.w / 2 + 6 : ring ? x + 40 : look.bar ? x + side * (radius + 14) : x + side * (radius * Math.cos(Math.asin((y - labelY + 4) / radius)) + 14);
        body.push(`<path d="M${n(labelX - side * 6)} ${labelY - 4}H${n(lineTo)}" stroke="#5a6074"/>`);
    });
    return { defs, body };
}

const svg = (height, title, defs, body) => `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 720 ${height}" width="720" height="${height}" font-family="Verdana, Segoe UI, Arial, sans-serif">
<title>${title}</title>
<style>.t{font-size:12px;font-weight:bold;fill:#fff;text-anchor:middle;stroke:#000;stroke-width:2.5px;paint-order:stroke}.n{font-size:13px;fill:#ffd100}.s{font-size:11px;fill:#8a90a2}</style>
<defs>${defs.join("\n")}</defs>
<rect width="720" height="${height}" rx="10" fill="#1b1d26"/>
${body.join("\n")}
</svg>
`;

const PERSON = `<g fill="#3a3f4d"><circle cx="360" cy="110" r="17"/><path d="M334 138q26-14 52 0l8 58h-14l-4 62h-14l-2-50-2 50h-14l-4-62h-14z"/></g>`;

// For the looks: arcs, a ring and stacks, of which the outer one on the right stays full enough to see its end.
const SAMPLE = {
    buffs: [
        { place: "leftOuter", art: "righteousness", icon: "righteousness", lasts: 30, casts: [[0]] },
        { place: "leftInner", art: "light", icon: "judgement", lasts: 20, casts: [[0], [10], [20]] },
        { place: "rightOuter", art: "vengeance", icon: "vengeance", lasts: 30, max: 5, casts: [[0, 1], [4, 2], [8, 3], [12, 4], [16, 5], [22, 5], [27, 5]] },
        { place: "rightInner", art: "holyShield", icon: "shield", lasts: 10, max: 4, casts: [[0, 4], [3, 3, 0], [6, 2, 0], [10, 4], [13, 3, 10], [17, 2, 10], [20, 4], [23, 3, 20], [26, 2, 20]] },
        { place: "below", art: "reckoning", icon: "reckoning", max: 4, casts: [[5, 1], [9, 2], [14, 3], [19, 4]], ends: 28 },
    ],
};
const PANEL = { w: 360, h: 392 };
const LENS = { r: 58, zoom: 2.7, along: 37 }; // the end of the outer arc on the right, large, in the character's place

/** The four looks side by side, each with the end of an arc enlarged. */
function drawLooks() {
    const defs = [`<clipPath id="lens"><circle cx="${CENTER.x}" cy="${CENTER.y}" r="${LENS.r}"/></clipPath>`], body = [];
    Object.entries(LOOKS).forEach(([key, look], index) => {
        const drawn = scene(key, SAMPLE, key);
        defs.push(...drawn.defs);
        const [atX, atY] = ARCS[key].wideBand.at(LENS.along, 0.5);
        const x = CENTER.x + OUTER * atX, y = CENTER.y - OUTER * atY, spot = LENS.r / LENS.zoom;
        const angle = Math.atan2(y - CENTER.y, x - CENTER.x), dx = Math.cos(angle), dy = Math.sin(angle);
        body.push(
            `<g transform="translate(${(index % 2) * PANEL.w - PANEL.w / 2} ${Math.floor(index / 2) * PANEL.h + 32})">`,
            `<g id="look-${key}">${drawn.body.join("\n")}</g>`,
            `<g fill="none" stroke="#ffd100" stroke-opacity=".7"><circle cx="${n(x)}" cy="${n(y)}" r="${n(spot)}"/>`,
            `<path d="M${n(CENTER.x + LENS.r * dx)} ${n(CENTER.y + LENS.r * dy)}L${n(x - spot * dx)} ${n(y - spot * dy)}"/></g>`,
            `<circle cx="${CENTER.x}" cy="${CENTER.y}" r="${LENS.r}" fill="#262936"/>`,
            `<g clip-path="url(#lens)"><use href="#look-${key}" transform="translate(${CENTER.x} ${CENTER.y}) scale(${LENS.zoom}) translate(${n(-x)} ${n(-y)})"/></g>`,
            `<circle cx="${CENTER.x}" cy="${CENTER.y}" r="${LENS.r}" fill="none" stroke="#ffd100" stroke-width="1.5"/>`,
            text(CENTER.x, 0, `${look.title}<tspan class="s" dx="8">${look.note}</tspan>`, 'class="n" text-anchor="middle"'),
            "</g>",
        );
    });
    return svg(2 * PANEL.h + 16, "The four looks with the same buffs, each with the end of an arc enlarged: calm is thin with small icons, crescents are bold and run to a point, bands are bold and end square, bars stand upright and are all as high", defs, body);
}

// A buff on each side that comes again every three seconds.
const AGAIN = Array.from({ length: LOOP / 3 }, (_, index) => [3 * index, 0, 3 * index, 3 * index + 2.4]);
const COMES = {
    buffs: [
        { place: "leftOuter", art: "righteousness", icon: "righteousness", lasts: 10, casts: AGAIN },
        { place: "rightOuter", art: "infusion", icon: "infusion", lasts: 10, casts: AGAIN },
    ],
};
const ENTRANCES = { zoomIn: "Zoom in", fadeIn: "Fade in", bounceIn: "Bounce in", slideInLeft: "Slide in left", fadeInUp: "Fade in up", heartBeat: "Heart beat" };
const TILE = { w: 240, h: 226, scale: 0.58 };

/** Six of the ways a buff can come in, side by side and slower than at first, to see them. */
function drawEntrances() {
    const defs = [], body = [];
    Object.entries(ENTRANCES).forEach(([name, title], index) => {
        const drawn = scene(name, COMES, "crescent", false, [{ name, seconds: 0.8 }]);
        defs.push(...drawn.defs);
        const note = name === APPEAR.name ? '<tspan class="s" dx="8">at first</tspan>' : "";
        body.push(
            `<g transform="translate(${(index % 3) * TILE.w + TILE.w / 2} ${Math.floor(index / 3) * TILE.h + 26})">`,
            text(0, 0, title + note, 'class="n" text-anchor="middle"'),
            `<g transform="translate(0 100) scale(${TILE.scale}) translate(${-CENTER.x} ${-CENTER.y})">${PERSON}${drawn.body.join("\n")}</g></g>`,
        );
    });
    return svg(2 * TILE.h + 6, "Six ways a buff can come in, over and over: zooming in from the character as it does at first, fading in, bouncing in, sliding in from the left, fading in from below, and beating like a heart", defs, body);
}

function write(name, picture) {
    writeFileSync(`${OUT}${name}.svg`, picture);
    console.log(name, Math.round(picture.length / 1024) + " KB");
}

/**
 * A build in a look, with every one of ENTRANCES and MOTIONS in it: the end of its address says which, as in
 * retribution.svg#fadeIn, retribution.svg#alive or retribution.svg#fadeIn-alive.
 */
function drawBuild(name, build, key) {
    const ways = Object.keys(ENTRANCES);
    const { defs, body } = scene(name, build, key, true, ways.map((way) => ({ ...APPEAR, name: way })));
    // What is in a <use> only gets a style by what it inherits.
    const chosen = ways.filter((way) => way !== APPEAR.name).map((way) => `:is(#${way},[id^=${way}-]):target~.scene .in{display:none}:is(#${way},[id^=${way}-]):target~.scene .${way}{display:inline}`).join("");
    const motion = `.scene{--still:none;--moves:inline;--light:none;--under:1}[id$=still]:target~.scene{--still:inline;--moves:none}[id$=alive]:target~.scene{--light:inline;--under:${UNDER_LIGHT}}.still{display:var(--still)}.moves{display:var(--moves);opacity:var(--under)}.light{display:var(--light);mix-blend-mode:plus-lighter}`;
    const ids = [...ways, ...MOTIONS, ...ways.flatMap((way) => MOTIONS.map((one) => `${way}-${one}`))];
    const css = `<style>.in{display:none}.${APPEAR.name}{display:inline}${chosen}${motion}</style>`;
    return svg(370, build.title, [css, ...defs], [...ids.map((id) => `<g id="${id}"/>`), '<g class="scene">', PERSON, ...body, "</g>"]);
}

mkdirSync(OUT, { recursive: true });
for (const [name, build] of Object.entries(BUILDS)) {
    for (const key of Object.keys(LOOKS)) {
        write(name + (key === SHOWN ? "" : `-${key}`), drawBuild(name, build, key));
    }
}
write("looks", drawLooks());
write("entrances", drawEntrances());
