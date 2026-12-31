// Draws the slides of the gallery on CurseForge and in the README: a heading, a few lines and a picture each.
// node media/gallery/draw.mjs, from anywhere; needs Microsoft Edge and ImageMagick (magick).
import { execFile } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";
import { promisify } from "node:util";

const EDGE = "C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe";
const run = promisify(execFile);
const HELD_AT = 12; // seconds into the moving drawings: every arc is there then
const here = fileURLToPath(new URL(".", import.meta.url));
const media = resolve(here, "..");
const work = mkdtempSync(join(tmpdir(), "gallery-"));
const file = (path) => pathToFileURL(resolve(media, path)).href;
const image = (src, style = "") => `<img src="${src}" style="${style}">`;

// A moving drawing, held still.
const still = (path) =>
  `<div class="still">${readFileSync(resolve(media, path), "utf8")}</div><script>for (const s of document.querySelectorAll(".still svg")) { s.pauseAnimations(); s.setCurrentTime(${HELD_AT}) }
for (const a of document.getAnimations()) { a.pause(); a.currentTime = ${HELD_AT} * 1000 }</script>`;

const SLIDES = [
  {
    name: "lightwork",
    title: "Lightwork",
    big: true,
    text: "For paladins, in three parts: blessings in a group, your seal and procs in a fight, and a check of the raid. Each part on or off.",
    picture: still("tracker/retribution.svg"),
  },
  {
    name: "blessings",
    wide: true,
    title: "Who gives what",
    text: "A row per class, a column per blessing. See who gives it, who still misses it, and how long it lasts. PallyPower users see the same plan.",
    picture: image(file("coverage.svg")),
  },
  {
    name: "one-key",
    title: "One key",
    text: "Your key casts the blessing that is needed most. A hint shows whom it is for, before you press it.",
    picture: image(file("hint.svg")),
  },
  {
    name: "combat-tracker",
    title: "Combat Tracker",
    text: "Your seal, Judgement and procs run down in arcs around your character. Your talents decide what is there. For WoW: Forever.",
    picture: `<div class="photo">${image(file("gallery/combat-tracker-shot.jpg"))}</div>`,
  },
  {
    name: "looks",
    title: "Your look",
    text: "Pick the shape of the arcs, what fills them and how they move. Straight bars are there too.",
    picture: still("tracker/looks.svg"),
  },
  {
    name: "dispels",
    title: "Take it off",
    text: "Dispels gives a square per player with a debuff you can take off. What to press next shows the first spell that is ready, with its key.",
    picture: `<div class="pair">${image(file("modules/dispels.svg"))}${image(file("modules/what-to-press-next.svg"))}</div>`,
  },
  {
    name: "group-check",
    wide: true,
    title: "Ready to pull?",
    text: "See who has no flask, food, boss mod or whole gear. For every class, not only paladins.",
    picture: image(file("supplies.svg")),
  },
  {
    name: "options",
    wide: true,
    title: "Only what you use",
    text: "Every module has a switch and a page of its own. It takes the look of ElvUI or EllesmereUI when you use one of them.",
    picture: image(file("options-modules.svg")),
  },
];

const CSS = `
* { box-sizing: border-box; margin: 0 }
body { width: 1600px; height: 900px; overflow: hidden; color: #ece6f5; font-family: "Segoe UI", sans-serif;
  background: radial-gradient(circle at 68% 48%, #4a3a63 0, #221c36 48%, #0e0c18 100%) }
.arc { position: absolute; width: 1500px; height: 1500px; border-radius: 50%; top: -300px; opacity: .5 }
.gold { left: -1330px; border-right: 14px solid #f7c331; box-shadow: 0 0 60px #f7a80055 }
.blue { right: -1330px; border-left: 14px solid #5bb4f5; box-shadow: 0 0 60px #2b6fe055 }
header { position: absolute; left: 230px; top: 52px; display: flex; align-items: center; gap: 18px; font-size: 27px; color: #cfc4e2 }
header img { width: 62px; border-radius: 12px }
.words { position: absolute; left: 230px; top: 0; width: 400px; height: 900px; display: flex; flex-direction: column; justify-content: center; gap: 26px }
h1 { font: 700 58px/1.08 "Palatino Linotype", Georgia, serif; color: #ffe08a }
.big h1 { font-size: 78px }
p { font-size: 28px; line-height: 1.42 }
.picture { position: absolute; left: 680px; top: 60px; width: 740px; height: 780px; display: flex; align-items: center; justify-content: center }
.picture > img { width: 100%; max-height: 100%; object-fit: contain; filter: drop-shadow(0 18px 40px #0009) }
.photo { width: 740px; height: 640px; border-radius: 18px; overflow: hidden; border: 2px solid #ffd65a66; box-shadow: 0 18px 50px #000a }
.photo img { width: 100%; height: 100%; object-fit: cover; display: block }
.wide .words { width: 1140px; height: auto; top: 140px; gap: 14px }
.wide .picture { left: 230px; top: 330px; width: 1140px; height: 510px }
.wide .picture > img { height: 100% }
.still { width: 100%; filter: drop-shadow(0 18px 40px #0009) } .still svg { display: block; width: 100%; height: auto; max-height: 780px }
.pair { width: 100%; display: flex; flex-direction: column; gap: 50px }
.pair img { width: 100%; filter: drop-shadow(0 18px 40px #0009) }
`;

/** Draws one slide, with a browser profile of its own so that several can run at once. */
async function draw(slide, index) {
  const name = `${String(index + 1).padStart(2, "0")}-${slide.name}`;
  const page = join(work, `${name}.html`);
  const picture = join(work, `${name}.png`);
  const header = slide.big ? "" : `<header>${image(file("logo.png"))}Lightwork</header>`;
  const logo = slide.big ? image(file("logo.png"), "width:190px;border-radius:32px") : "";
  writeFileSync(
    page,
    `<!doctype html><meta charset="utf-8"><style>${CSS}</style><body class="${slide.big ? "big" : slide.wide ? "wide" : ""}">
<div class="arc gold"></div><div class="arc blue"></div>${header}
<div class="words">${logo}<h1>${slide.title}</h1><p>${slide.text}</p></div>
<div class="picture">${slide.picture}</div>`,
  );
  await run(
    EDGE,
    [
      "--headless=new",
      "--disable-gpu",
      "--hide-scrollbars",
      "--allow-file-access-from-files",
      `--user-data-dir=${join(work, name)}`,
      "--window-size=1600,900",
      "--virtual-time-budget=3000",
      `--screenshot=${picture}`,
      pathToFileURL(page).href,
    ],
    { windowsHide: true, timeout: 50000 },
  );
  await run("magick", [picture, "-sampling-factor", "4:4:4", "-quality", "92", join(here, `${name}.jpg`)], {
    windowsHide: true,
  });
  return name;
}

// Four at a time.
const queue = SLIDES.map((slide, index) => () => draw(slide, index));
await Promise.all(
  Array.from({ length: 4 }, async () => {
    while (queue.length) console.log(await queue.shift()());
  }),
);
rmSync(work, { recursive: true, force: true, maxRetries: 5, retryDelay: 200 });
