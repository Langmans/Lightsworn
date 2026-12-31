// Draws two pictures for docs/modules/combat-tracker.md out of the addon's own art: media/modules/tracker-textures.webp,
// every texture as a crescent, and tracker-making.webp, how a painting becomes an arc and a ring. Needs ImageMagick 7's
// `magick` on the PATH. From the repository: node tools/texture-drawings.mjs
import { execFileSync } from "node:child_process";

const NAMES = {
    righteousness: "Righteousness", crusader: "Crusader", command: "Command", fury: "Fury", light: "Light", wisdom: "Wisdom", justice: "Justice", holyShield: "Holy Shield",
    redoubt: "Redoubt", shieldsworn: "Shieldsworn", ironCreed: "Iron Creed", infusion: "Infusion of\nLight", divineFavor: "Divine Favor", defensive: "Divine Shield", forbearance: "Forbearance", vengeance: "Vengeance", reckoning: "Reckoning", freedom: "Blessing of\nFreedom",
    embers: "Freedom\n(Embers)", paleIron: "Redoubt\n(Pale iron)", paleMarble: "Vengeance\n(Pale marble)",
};
const BACK = "#1b1d26", TEXT = "#c4c8d4", HEAD = "#b9bfd6";
const CROP = 300; // as STRIP.crop in bend.mjs

const draw = (width, height, name, parts) => execFileSync("magick", [
    "-size", `${width}x${height}`, `xc:${BACK}`, "-font", "Verdana", ...parts.flat(), "-quality", "85", `media/modules/${name}.webp`,
], { stdio: "inherit" });
// An arc's file has the left one and the right one; the left is enough.
const art = (name, kind, x, y, height) => ["(", `Art/materials/${name}-${kind}.tga`, ...(kind.startsWith("arc") ? ["-gravity", "West", "-crop", "50%x100%+0+0", "+repage"] : []), "-trim", "+repage", "-resize", `x${height}`, ")", "-gravity", "NorthWest", "-geometry", `+${x}+${y}`, "-composite"];
const text = (words, x, y, size, color = TEXT) => ["-gravity", "NorthWest", "-pointsize", String(size), "-fill", color, "-annotate", `+${x}+${y}`, words];
const under = (words, center, y, width) => ["-gravity", "North", "-pointsize", "19", "-fill", TEXT, "-annotate", `${center < width / 2 ? "-" : "+"}${Math.abs(center - width / 2)}+${y}`, words];

const ACROSS = 7, STEP = 199, ROW = 436, WIDTH = 1440;
draw(WIDTH, 1330, "tracker-textures", Object.entries(NAMES).map(([key, name], index) => {
    const x = 85 + (index % ACROSS) * STEP, y = 38 + Math.floor(index / ACROSS) * ROW;
    return [...art(key, "arc-crescent", x, y, 346), ...under(name, x + 38, y + 360, WIDTH)];
}));

const painting = (name, y) => {
    const [width, height] = [600, 300];
    const high = +execFileSync("magick", ["identify", "-format", "%h", `tools/materials/${name}.webp`]);
    const part = (CROP / high) * height, top = y + (height - part) / 2;
    return ["(", `tools/materials/${name}.webp`, "-resize", `${width}x${height}!`, ")", "-gravity", "NorthWest", "-geometry", `+44+${y}`, "-composite",
        "-fill", "none", "-stroke", "white", "-strokewidth", "3", "-draw", `stroke-dasharray 8 6 rectangle 46,${top} 642,${top + part}`, "-stroke", "none"];
};
const looks = (name, y) => [["calm", 728], ["crescent", 846], ["band", 961], ["bar", 1075]].flatMap(([look, x]) => art(name, `arc-${look}`, x, y, 300)).concat(art(name, "ring-bold", 1188, y + 54, 192));
draw(WIDTH, 890, "tracker-making", [
    text("1. A straight painting", 44, 38, 27, HEAD), painting("righteousness", 87), text("The part in the dashes goes into the arc", 44, 402, 23),
    text("2. Bent into every look, and a ring", 724, 38, 27, HEAD), looks("righteousness", 87),
    [["calm", 768], ["crescent", 886], ["band", 1002], ["bar", 1116], ["ring", 1284]].flatMap(([look, x]) => under(look, x, 402, WIDTH)),
    text("Redoubt: steel plates with bronze edges", 44, 490, 27, HEAD), painting("redoubt", 538), looks("redoubt", 538),
]);
