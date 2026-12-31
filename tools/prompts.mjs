// What Z-Image Turbo is asked for: a line per material and the text they share. tools/materials.mjs paints them,
// tools/prompts-page.mjs puts them in the docs.

// `even`: not brightest along the middle, which for these left a white bar.
const LINES = {
    righteousness: "polished silver steel with crackling teal lightning and faint violet glow",
    crusader: "blazing white-gold sunfire with orange rays streaking sideways",
    command: "deep crimson and black feather-like shapes with fierce yellow-orange flame behind them",
    fury: { even: true, paint: "molten copper-red and orange lava swirling in dark, burnt rust-brown whirls" },
    light: { even: true, paint: "rich honey-gold and deep amber ripples of light in broad waves, thin creamy highlights" },
    wisdom: "bright azure blue energy flowing like water, with white crests and deep navy between them",
    justice: { even: true, paint: "hammered bright gold metal plates with thick crimson red gaps between them, large simple shapes" },
    holyShield: "golden-yellow holy fire around a dark ember-red core, hot white edges",
    vengeance: { even: true, paint: "dark slate-blue marble in large broken shapes, with wide cracks full of glowing icy teal light between them" },
    paleMarble: { seed: 3, paint: "pale white-grey marble with large cracks full of bright icy teal light, glowing cyan between large white shapes" }, // to pick, lighter
    redoubt: { even: true, seed: 3, paint: "overlapping dark charcoal and gunmetal steel armour plates with broad worn silver-grey edges, slanting dents and scratches, warm bronze trim, only a thin glint of pale blue in the gaps" },
    paleIron: { even: true, seed: 3, paint: "battered light grey iron plates with large pale highlights and dark dents, a soft cool blue glow shining out of the cracks between them, a few small bronze rivets" }, // to pick, lighter
    shieldsworn: "pale ice-blue crystal with sharp light rays over deep royal blue",
    ironCreed: { even: true, paint: "glowing turquoise light behind a few very wide see-through glass plates of uneven width, some clear and bright aqua, some smoky deep teal that dim the light, slanted straight edges with a thin pale glint, soft streaks of light running through" },
    infusion: { even: true, paint: "interwoven ribbons of pale gold light and dark chocolate brown shadow, twisting around each other" },
    vigil: { even: true, seed: 2, paint: "wide hard-edged rays of lemon yellow and warm gold light, slanting from the top edge to the bottom edge, with black and dark brown gaps between them, like sunbeams through shutters" },
    reckoning: { even: true, paint: "dark violet and bright magenta diagonal slashes of energy, alternating light and dark" },
    divineFavor: "radiant amber-gold aura like slow glowing smoke, deep black gaps",
    defensive: { even: true, paint: "large translucent facets of rose pink, coral and peach crystal with deep raspberry shadows" },
    bulwark: { even: true, seed: 3, paint: "a row of tall curved shield plates of royal blue enamel overlapping sideways like scales, each from the top edge to the bottom edge, with thick polished gold rims, deep navy shadow under each rim and a soft sky blue shine on each plate" },
    forbearance: { even: true, seed: 3, paint: "slanted stripes like a barber pole from the top edge to the bottom edge: broad bright shining gold bands, as wide as the stripes of rich violet cloth and burnt orange-red parchment between them" },
    freedom: { even: true, seed: 3, paint: "black scorched stone carved with large bold runes that glow bright tangerine orange, wide smooth carved lines, small sparks of pale yellow" },
    embers: { even: true, seed: 2, paint: "a smooth broad blade of glowing tangerine orange metal with soft pale yellow edges, over dark scorched red-brown, a few large calm shapes" }, // to pick, calmer
};

/** Per material what is painted, whether it is even, and the seed of the try that was kept. */
export const MATERIALS = Object.fromEntries(Object.entries(LINES).map(([name, line]) =>
    [name, { seed: 1, even: false, ...(typeof line === "string" ? { paint: line } : line) }]));

/** The prompt. Turbo has no negative prompt, so it says only what should be there. */
export const prompt = ({ paint, even }) =>
    `Abstract full-frame painted material texture: ${paint}. The material fills the whole image from edge to edge ` +
    "and flows horizontally from left to right, like energy running through a channel. Hand-painted fantasy game art, " +
    "a few large bold brush shapes, strong contrast between light and dark, rich saturated colour, evenly lit from " +
    `left to right, ${even ? "" : "bright along the horizontal middle. "}Flat, abstract, a pure surface pattern.`;

// The hammer of Modules/Hammer, on black, which tools/hammer.mjs cuts away.
export const HAMMER = {
    seed: 4,
    prompt: "A single ornate paladin war hammer flying through the air toward the upper right, seen from the side, tilted diagonally, the massive square golden head with engraved glowing runes in front, a short leather-wrapped handle behind it with a gold pommel, two small feathered golden wings on the head, a trail of holy golden light and a few sparks streaming off behind the handle to the lower left. Hand painted fantasy game art, bold shapes, thick clear outlines, rich gold and warm white with royal blue accents. The whole hammer is in the picture with space around it, centered on a plain pure black background.",
};
