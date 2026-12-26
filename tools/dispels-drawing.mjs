// Draws the picture of Dispels for its page: a party of five, two of them with a debuff.
// Needs ImageMagick (`magick`) and a folder with the spells' icons as .tga, such as the game's Interface/Icons with an
// icon pack in it. From the repository: node tools/dispels-drawing.mjs <folder of icons>
import { writeFileSync } from "node:fs";
import { iconImage, text } from "./drawing.mjs";

const ICONS = process.argv[2];
if (!ICONS) throw new Error("Which folder has the icons?");
const OUT = "media/modules/dispels.svg";

// The colours of the classes and of the types of debuff are the game's.
const PLAYERS = [
    { name: "Aldor", color: "#f58cba" },
    { name: "Moss", color: "#ff7d0a", icon: "Spell_Nature_CorrosiveBreath", border: "#009900" },
    { name: "Wren", color: "#69ccf0", icon: "Spell_Shadow_ShadowWordPain", border: "#3399ff" },
    { name: "Bram", color: "#c79c6e" },
    { name: "Ivy", color: "#abd473" },
];
const SIZE = 56, GAP = 10, BORDER = 4, WIDTH = 420, TOP = 24;
const LEFT = (WIDTH - PLAYERS.length * (SIZE + GAP) + GAP) / 2;

const squares = PLAYERS.map(({ name, color, icon, border }, index) => {
    const x = LEFT + index * (SIZE + GAP), inner = SIZE - 2 * BORDER;
    const debuff = icon
        ? `<rect x="${x}" y="${TOP}" width="${SIZE}" height="${SIZE}" fill="${border}"/>` +
          `<image x="${x + BORDER}" y="${TOP + BORDER}" width="${inner}" height="${inner}" href="${iconImage(ICONS, icon)}"/>`
        : "";
    return `<rect x="${x + 0.5}" y="${TOP + 0.5}" width="${SIZE - 1}" height="${SIZE - 1}" fill="#1f1f1f" stroke="#000"/>${debuff}` +
        text(x + SIZE / 2, TOP + SIZE + 17, name, `text-anchor="middle" fill="${color}"`);
});

writeFileSync(OUT, `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${WIDTH} 116" width="${WIDTH}" height="116" font-family="Verdana, Segoe UI, Arial, sans-serif" font-size="13">
<title>Five squares with a name below each: Moss has a poison in a green border, Wren a magic debuff in a blue one, the other three squares are empty</title>
<rect width="${WIDTH}" height="116" rx="10" fill="#2b3040"/>
${squares.join("\n")}
</svg>
`);
