// node tools/weapons.mjs <folder with Item.csv>: writes Modules/CombatTracker/WeaponData.lua, the maces and polearms that
// sound of another material than most of their kind. The game does not tell an addon what an item is made of; for swords
// and axes it makes no difference. Item.csv is the client's table, from wago.tools.
import { readFileSync, writeFileSync } from "node:fs";

const [, , folder] = process.argv;
const [head, ...lines] = readFileSync(`${folder}/Item.csv`, "utf8").trim().split(/\r?\n/).map((line) => line.split(","));
const at = (name) => head.indexOf(name);
const WEAPON = "2", METAL = new Set(["1", "4", "5", "6"]); // the materials that ring, by their flag in Material.csv
const MACE1H = "4", MACE2H = "5", POLEARM = "6";
const odd = lines.filter((item) => {
    const kind = item[at("SubclassID")], metal = METAL.has(item[at("Material")]);
    return item[at("ClassID")] === WEAPON && (kind === POLEARM ? !metal : [MACE1H, MACE2H].includes(kind) && metal);
}).map((item) => Number(item[at("ID")])).sort((a, b) => a - b);

const rows = [];
for (const id of odd) {
    const last = rows.at(-1);
    if (last && `${last} ${id},`.length <= 112) rows[rows.length - 1] += ` ${id},`;
    else rows.push(`${id},`);
}
writeFileSync("Modules/CombatTracker/WeaponData.lua", `local _, ns = ...

-- Written by tools/weapons.mjs. Most maces are of wood and most polearms of metal; these are the other way round.

---@type Addon
local Addon = ns

---@type number[]
Addon.ODD_WEAPONS = {
${rows.map((row) => `    ${row}`).join("\n")}
}
`);
console.log(`${odd.length} weapons`);
