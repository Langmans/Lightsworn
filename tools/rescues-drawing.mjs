// Draws the picture of Life savers for its page: the list with four paladins.
// Needs ImageMagick (`magick`) and a folder with the spells' icons as .tga, such as the game's Interface/Icons with an
// icon pack in it. From the repository: node tools/rescues-drawing.mjs <folder of icons>
import { writeFileSync } from "node:fs";
import { iconImage, text } from "./drawing.mjs";

const ICONS = process.argv[2];
if (!ICONS) throw new Error("Which folder has the icons?");
const OUT = "media/modules/life-savers.svg";

const SPELLS = ["Spell_Holy_LayOnHands", "Spell_Nature_TimeStop"].map((icon) => iconImage(ICONS, icon));
// Beside each spell the time left; "" when it is ready, "?" when nobody knows.
const PALADINS = [
    { name: "Aldor", times: ["", ""] },
    { name: "Bryn", times: ["12m", ""] },
    { name: "Cass", times: ["", "48m"] },
    { name: "Dorn", times: ["?", "?"] },
];
const ICON = 26, ROW = 32, CELL = 78, LEFT = 74, TOP = 22, WIDTH = 420, WIDE = 272;
const HEIGHT = 2 * TOP + PALADINS.length * ROW;

const rows = PALADINS.map(({ name, times }, index) => {
    const y = TOP + index * ROW, line = y + ROW / 2 + 5;
    const cells = times.map((time, place) => {
        const x = LEFT + 8 + place * CELL;
        const dim = time ? ' opacity="0.35" filter="url(#grey)"' : "";
        return `<image x="${x}" y="${y + 3}" width="${ICON}" height="${ICON}" href="${SPELLS[place]}"${dim}/>` +
            (time ? text(x + ICON + 6, line, time, 'fill="#ffffff"') : "");
    });
    return cells.join("") + text(LEFT + 8 + 2 * CELL, line, name, 'fill="#f58cba"');
});

writeFileSync(OUT, `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${WIDTH} ${HEIGHT}" width="${WIDTH}" height="${HEIGHT}" font-family="Verdana, Segoe UI, Arial, sans-serif" font-size="13">
<title>A list of four paladins with the icons of Lay on Hands and Divine Intervention: Aldor has both ready, Bryn's Lay on Hands takes 12 more minutes, Cass's Divine Intervention 48, and of Dorn nobody knows</title>
<filter id="grey"><feColorMatrix type="saturate" values="0"/></filter>
<rect width="${WIDTH}" height="${HEIGHT}" rx="10" fill="#2b3040"/>
<rect x="${LEFT + 0.5}" y="${TOP - 6.5}" width="${WIDE}" height="${PALADINS.length * ROW + 12}" fill="#141414" stroke="#000"/>
${rows.join("\n")}
</svg>
`);
