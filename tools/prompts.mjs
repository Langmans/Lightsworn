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
    redoubt: { even: true, seed: 3, paint: "overlapping dark charcoal and gunmetal steel armour plates with broad worn silver-grey edges, slanting dents and scratches, warm bronze trim, only a thin glint of pale blue in the gaps" },
    shieldsworn: "pale ice-blue crystal with sharp light rays over deep royal blue",
    ironCreed: "luminous turquoise energy in thick, clean, even bands, like a force field",
    infusion: { even: true, paint: "interwoven ribbons of pale gold light and dark chocolate brown shadow, twisting around each other" },
    reckoning: { even: true, paint: "dark violet and bright magenta diagonal slashes of energy, alternating light and dark" },
    divineFavor: "radiant amber-gold aura like slow glowing smoke, deep black gaps",
    defensive: { even: true, paint: "large translucent facets of rose pink, coral and peach crystal with deep raspberry shadows" },
    forbearance: { even: true, seed: 3, paint: "slanted stripes like a barber pole from the top edge to the bottom edge: broad bright shining gold bands, as wide as the stripes of rich violet cloth and burnt orange-red parchment between them" },
    freedom: { even: true, seed: 3, paint: "black scorched stone carved with large bold runes that glow bright tangerine orange, wide smooth carved lines, small sparks of pale yellow" },
    // For a player to pick: a calmer one for Blessing of Freedom, and lighter ones for Redoubt and Vengeance.
    embers: { even: true, seed: 2, paint: "a smooth broad blade of glowing tangerine orange metal with soft pale yellow edges, over dark scorched red-brown, a few large calm shapes" },
    paleIron: { even: true, seed: 3, paint: "battered light grey iron plates with large pale highlights and dark dents, a soft cool blue glow shining out of the cracks between them, a few small bronze rivets" },
    paleMarble: { seed: 3, paint: "pale white-grey marble with large cracks full of bright icy teal light, glowing cyan between large white shapes" },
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
