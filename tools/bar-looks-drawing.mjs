// Draws the three looks of the bar for its page, in the sizes of UI/BarSlim.lua, BarPally.lua and BarComplete.lua.
// Needs ImageMagick (`magick`) and a folder with the icons as .tga, such as the game's Interface/Icons with an
// icon pack in it. From the repository: node tools/bar-looks-drawing.mjs <folder of icons>
import { writeFileSync } from "node:fs";
import { iconImage } from "./drawing.mjs";

const ICONS = process.argv[2];
if (!ICONS) throw new Error("Which folder has the icons?");
const OUT = "media/bar-looks.svg";
const files = {
    might: "Spell_Holy_FistOfJustice", wisdom: "Spell_Holy_SealOfWisdom", kings: "Spell_Magic_MageArmor",
    aura: "SPELL_HOLY_DEVOTIONAURA", fury: "Spell_Holy_SealOfFury", symbols: "INV_Misc_SymbolofKings_01", crusader: "Spell_Holy_HolySmite",
    warrior: "ClassIcon_Warrior", rogue: "ClassIcon_Rogue", mage: "ClassIcon_Mage", priest: "ClassIcon_Priest",
    druid: "ClassIcon_Druid", hunter: "ClassIcon_Hunter", warlock: "ClassIcon_Warlock",
};
const colors = {
    warrior: "#c79c6e", rogue: "#fff569", mage: "#69ccf0", priest: "#ffffff", paladin: "#f58cba",
    druid: "#ff7d0a", hunter: "#abd473", warlock: "#9482c9",
};
const states = { missing: "#d8342a", some: "#e0b020", good: "#35b045", far: "#777" };
const GOLD = "#ffd100", GREY = "#aab0c4";

const defs = Object.entries(files).map(([key, file]) =>
    `<image id="${key}" width="32" height="32" href="${iconImage(ICONS, file)}"/>`).join("") +
    `<clipPath id="round"><circle cx="16" cy="16" r="15"/></clipPath>` +
    `<filter id="glow" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="4"/></filter>` +
    `<linearGradient id="gold" x2="1"><stop stop-color="#b8860b"/><stop offset="1" stop-color="#ffe27a"/></linearGradient>`;
const text = (x, y, content, color = "#fff", size = 12, more = "") => `<text x="${x}" y="${y}" fill="${color}" font-size="${size}" ${more}>${content}</text>`;
const middle = `text-anchor="middle"`, end = `text-anchor="end"`, bold = `font-weight="bold"`;
const icon = (key, x, y, size, more = "") => `<use href="#${key}" transform="translate(${x},${y}) scale(${size / 32})" ${more}/>`;
const round = (key, x, y, size) => `<g transform="translate(${x},${y}) scale(${size / 32})"><circle cx="16" cy="16" r="17" fill="#000"/><g clip-path="url(#round)"><use href="#${key}"/></g></g>`;
const panel = (x, y, w, h, fill = "#0f0f0f") => `<rect x="${x + .5}" y="${y + .5}" width="${w - 1}" height="${h - 1}" fill="${fill}" stroke="#000"/>`;
const title = (x, y, name, note) => text(x, y, name, GOLD, 16, bold) + text(x, y + 19, note, GREY);

// The slim look's large button: who is next with what, and how far the group is.
function next(x, y, width, { key, name, color = "#fff", note = "", done, all, calm }) {
    return (calm ? "" : `<rect x="${x + 2}" y="${y + 2}" width="38" height="38" fill="#ffe680" filter="url(#glow)" opacity=".8"/>`) +
        panel(x, y, width, 42, calm ? "#0c4a12" : "#0f0f0f") + icon(key, x + 4, y + 4, 34) + text(x + 44, y + 19, name, color, 13, bold) + text(x + 44, y + 34, note, GOLD, 11) +
        text(x + width - 6, y + 25, `${done}/${all}`, "#fff", 12, end) +
        `<rect x="${x + 1}" y="${y + 39}" width="${(width - 2) * done / all}" height="2" fill="${GOLD}"/>`;
}

// One square below it: a player in a party, a class in a raid.
function tile(x, y, { key, state, label, color, group }) {
    return `<rect x="${x}" y="${y}" width="28" height="28" fill="#000"/>` + icon(key, x + 1, y + 1, 26) +
        (state ? `<rect x="${x + 1}" y="${y + 1}" width="26" height="26" fill="${states[state]}" fill-opacity=".45"/>` : "") +
        (group ? icon(group, x - 3, y - 3, 14) : "") + text(x + 14, y + 39, label, color, 9, middle);
}
// What is yours, below those: aura, Righteous Fury, the Judgement for the boss and the Symbols of Kings.
const yours = [{ key: "aura", state: "good" }, { key: "fury", state: "some", label: "24m" }, { key: "crusader" }, { key: "symbols", label: "45" }]
    .map((entry) => ({ label: "", color: "#fff", ...entry }));
const strip = (x, y, step, tiles) => tiles.map((entry, index) => tile(x + index * step, y, entry)).join("");

const party = [
    { key: "might", state: "missing", label: "Bram", color: colors.warrior }, { key: "might", state: "missing", label: "Sly", color: colors.rogue },
    { key: "wisdom", state: "good", label: "Wren", color: colors.mage }, { key: "wisdom", state: "good", label: "Ivy", color: colors.priest },
    { key: "might", state: "good", label: "You", color: colors.paladin },
];
const raid = [
    ["warrior", "might", "some", "3/8"], ["rogue", "might", "missing", "0/4"], ["priest", "wisdom", "good", "6/6"], ["druid", "wisdom", "some", "1/3"],
    ["hunter", "might", "good", "4/4"], ["mage", "wisdom", "good", "4/4"], ["warlock", "wisdom", "good", "3/3"],
].map(([group, key, state, label]) => ({ group, key, state, label, color: "#fff" }));

// PallyPower's buttons: class, blessing, how many are missing, and the time left, on the colour of how it does.
function pally(x, y, { left, right, count = "", time = "", state, name, color }) {
    const fill = { missing: "#7a1a14", some: "#7d6414", good: "#1a5c22" }[state];
    return panel(x, y, 100, 30, fill) + icon(left, x + 4, y + 4, 22) + (right ? icon(right, x + 28, y + 4, 22) : "") +
        (name ? text(x + 30, y + 24, name, color, 10) : "") +
        text(x + 96, y + 12, time, "#fff", 10, end) + text(x + 96, y + 25, count, GOLD, 10, end);
}
const classic = [
    { left: "fury", time: "24m", state: "good" }, { left: "aura", state: "good" },
    { left: "warrior", right: "might", count: "5", time: "41m", state: "some" }, { left: "rogue", right: "might", count: "4", state: "missing" },
    { left: "priest", right: "wisdom", time: "52m", state: "good" }, { left: "druid", right: "wisdom", count: "2", time: "12m", state: "some" },
    { left: "hunter", right: "might", time: "41m", state: "good" },
];
const warriors = [["Bram", "missing", ""], ["Garn", "good", "41m"], ["Holt", "good", "41m"]].map(([name, state, time]) =>
    ({ left: "might", name, color: colors.warrior, state, time }));

function matrix(x, y) {
    const step = 33, fill = { missing: "#cc261a", some: "#d9a61a", good: "#26a633" };
    const square = (key, left, top, state, mine) => `<rect x="${left}" y="${top}" width="30" height="30" fill="#000"/>` +
        icon(key, left + 1, top + 1, 28, mine ? "" : `opacity=".4"`) + `<rect x="${left + 1}" y="${top + 1}" width="28" height="28" fill="${fill[state]}" fill-opacity=".45"/>` +
        `<rect x="${left + .5}" y="${top + .5}" width="29" height="29" fill="none" stroke="${mine ? GOLD : "#000"}"/>`;
    const rows = [["warrior", "might", "some", "3/8"], ["rogue", "might", "missing", "0/4"], ["priest", "wisdom", "good", "6/6"], ["druid", "wisdom", "some", "1/3"], ["hunter", "might", "good", "4/4"], ["mage", "wisdom", "good", "4/4"]];
    return panel(x, y, 146, 8 + 7 * step - 3) + square("aura", x + 4, y + 4, "good", true) + square("fury", x + 4 + step, y + 4, "good", true) + text(x + 74, y + 24, "24m") +
        rows.map(([group, key, state, label], index) => {
            const top = y + 4 + (index + 1) * step;
            return round(group, x + 4, top, 30) + square(key, x + 4 + step, top, state, true) + square("kings", x + 4 + 2 * step, top, "good", false) + text(x + 108, top + 20, label);
        }).join("");
}

const W = 760, H = 608;
const top = 340;
writeFileSync(OUT, `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${W} ${H}" width="${W}" height="${H}" font-family="Verdana, Segoe UI, Arial, sans-serif">
<title>The three looks of the bar. Slim: one large button for who is next, below it a square per player in a party or per class in a raid, and then a row with your aura, Righteous Fury, Judgement for the boss and Symbols of Kings. PallyPower: a wide button per class, with the players of one folded out beside it. Complete: the matrix as small squares</title>
<defs>${defs}</defs>
<rect width="${W}" height="${H}" rx="10" fill="#2b3040"/>
${title(30, 38, "Slim", "Who is next, with how the group does below it")}
${text(30, 88, "In a party", "#fff", 13)}
${next(30, 102, 170, { key: "might", name: "Bram", color: colors.warrior, note: "Might", done: 3, all: 5 })}
${strip(30, 148, 34, party)}
${strip(30, 192, 34, yours)}
${text(270, 88, "In a raid", "#fff", 13)}
${next(270, 102, 232, { key: "might", name: "Sly", color: colors.rogue, note: "Might", done: 21, all: 32 })}
${strip(270, 148, 34, raid)}
${strip(270, 192, 34, yours)}
${text(560, 88, "Nothing to do", "#fff", 13)}
${next(560, 102, 170, { key: "aura", name: "Done", done: 5, all: 5, calm: true })}
${text(560, 162, "It fades out until", GREY, 11)}${text(560, 177, "something is needed", GREY, 11)}
<path d="M30 258H730" stroke="#4a5068"/>
${title(30, 292, "PallyPower", "A button per class; its players fold out")}
${classic.map((entry, index) => pally(30, top + index * 32, entry)).join("")}
${warriors.map((entry, index) => pally(132, top + (2 + index) * 32, entry)).join("")}
<path d="M400 278V588" stroke="#4a5068"/>
${title(440, 292, "Complete", "Also what the other paladins give")}
${matrix(440, top)}
</svg>
`);
