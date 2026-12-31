# The paintings and their prompts

The textures of the [Combat Tracker](modules/combat-tracker.md) were painted by an AI model on an ordinary computer at home:
[Z-Image Turbo](https://huggingface.co/Tongyi-MAI/Z-Image-Turbo), through
[stable-diffusion.cpp](https://github.com/leejet/stable-diffusion.cpp). Each is asked for in words only, after the mood of the
spell's icon. No art from the game or from another addon went in. A script then
[bends them to arcs and rings](modules/combat-tracker.md#how-the-textures-were-made).

## The text they share

> Abstract full-frame painted material texture: **…**. The material fills the whole image from edge to edge and flows horizontally from left to right, like energy running through a channel. Hand-painted fantasy game art, a few large bold brush shapes, strong contrast between light and dark, rich saturated colour, evenly lit from left to right, bright along the horizontal middle. Flat, abstract, a pure surface pattern.

On the dots goes the line of the painting, from the table below. *Bright along the horizontal middle* is left out for most:
it suits fire and water, but bleaches pale materials into a white bar.

## The paintings

| Painting | Its line | Bright middle | Seed |
|---|---|---|---|
| ![Righteousness (Lightning)](../media/paintings/righteousness.webp) | **Righteousness (Lightning)**<br>polished silver steel with crackling teal lightning and faint violet glow | yes | 1 |
| ![Crusader (Sunfire)](../media/paintings/crusader.webp) | **Crusader (Sunfire)**<br>blazing white-gold sunfire with orange rays streaking sideways | yes | 1 |
| ![Command (Flame)](../media/paintings/command.webp) | **Command (Flame)**<br>deep crimson and black feather-like shapes with fierce yellow-orange flame behind them | yes | 1 |
| ![Fury (Lava)](../media/paintings/fury.webp) | **Fury (Lava)**<br>molten copper-red and orange lava swirling in dark, burnt rust-brown whirls |  | 1 |
| ![Light (Honey)](../media/paintings/light.webp) | **Light (Honey)**<br>rich honey-gold and deep amber ripples of light in broad waves, thin creamy highlights |  | 1 |
| ![Wisdom (Water)](../media/paintings/wisdom.webp) | **Wisdom (Water)**<br>bright azure blue energy flowing like water, with white crests and deep navy between them | yes | 1 |
| ![Justice (Gold plates)](../media/paintings/justice.webp) | **Justice (Gold plates)**<br>hammered bright gold metal plates with thick crimson red gaps between them, large simple shapes |  | 1 |
| ![Holy Shield (Holy fire)](../media/paintings/holyShield.webp) | **Holy Shield (Holy fire)**<br>golden-yellow holy fire around a dark ember-red core, hot white edges | yes | 1 |
| ![Vengeance (Dark marble)](../media/paintings/vengeance.webp) | **Vengeance (Dark marble)**<br>dark slate-blue marble in large broken shapes, with wide cracks full of glowing icy teal light between them |  | 1 |
| ![Vengeance (Pale marble)](../media/paintings/paleMarble.webp) | **Vengeance (Pale marble)**<br>pale white-grey marble with large cracks full of bright icy teal light, glowing cyan between large white shapes | yes | 3 |
| ![Redoubt (Dark iron)](../media/paintings/redoubt.webp) | **Redoubt (Dark iron)**<br>overlapping dark charcoal and gunmetal steel armour plates with broad worn silver-grey edges, slanting dents and scratches, warm bronze trim, only a thin glint of pale blue in the gaps |  | 3 |
| ![Redoubt (Pale iron)](../media/paintings/paleIron.webp) | **Redoubt (Pale iron)**<br>battered light grey iron plates with large pale highlights and dark dents, a soft cool blue glow shining out of the cracks between them, a few small bronze rivets |  | 3 |
| ![Shieldsworn (Ice crystal)](../media/paintings/shieldsworn.webp) | **Shieldsworn (Ice crystal)**<br>pale ice-blue crystal with sharp light rays over deep royal blue | yes | 1 |
| ![Iron Creed (Glass plates)](../media/paintings/ironCreed.webp) | **Iron Creed (Glass plates)**<br>glowing turquoise light behind a few very wide see-through glass plates of uneven width, some clear and bright aqua, some smoky deep teal that dim the light, slanted straight edges with a thin pale glint, soft streaks of light running through |  | 1 |
| ![Infusion of Light (Ribbons)](../media/paintings/infusion.webp) | **Infusion of Light (Ribbons)**<br>interwoven ribbons of pale gold light and dark chocolate brown shadow, twisting around each other |  | 1 |
| ![Light's Vigil (Sunbeams)](../media/paintings/vigil.webp) | **Light's Vigil (Sunbeams)**<br>wide hard-edged rays of lemon yellow and warm gold light, slanting from the top edge to the bottom edge, with black and dark brown gaps between them, like sunbeams through shutters |  | 2 |
| ![Reckoning (Slashes)](../media/paintings/reckoning.webp) | **Reckoning (Slashes)**<br>dark violet and bright magenta diagonal slashes of energy, alternating light and dark |  | 1 |
| ![Divine Favor (Golden smoke)](../media/paintings/divineFavor.webp) | **Divine Favor (Golden smoke)**<br>radiant amber-gold aura like slow glowing smoke, deep black gaps | yes | 1 |
| ![Divine Shield (Rose crystal)](../media/paintings/defensive.webp) | **Divine Shield (Rose crystal)**<br>large translucent facets of rose pink, coral and peach crystal with deep raspberry shadows |  | 1 |
| ![Templar's Bulwark (Enamel shields)](../media/paintings/bulwark.webp) | **Templar's Bulwark (Enamel shields)**<br>a row of tall curved shield plates of royal blue enamel overlapping sideways like scales, each from the top edge to the bottom edge, with thick polished gold rims, deep navy shadow under each rim and a soft sky blue shine on each plate |  | 3 |
| ![Forbearance (Stripes)](../media/paintings/forbearance.webp) | **Forbearance (Stripes)**<br>slanted stripes like a barber pole from the top edge to the bottom edge: broad bright shining gold bands, as wide as the stripes of rich violet cloth and burnt orange-red parchment between them |  | 3 |
| ![Blessing of Freedom (Runes)](../media/paintings/freedom.webp) | **Blessing of Freedom (Runes)**<br>black scorched stone carved with large bold runes that glow bright tangerine orange, wide smooth carved lines, small sparks of pale yellow |  | 3 |
| ![Blessing of Freedom (Embers)](../media/paintings/embers.webp) | **Blessing of Freedom (Embers)**<br>a smooth broad blade of glowing tangerine orange metal with soft pale yellow edges, over dark scorched red-brown, a few large calm shapes |  | 2 |

Same prompt, same seed, same painting: 1024 by 512 pixels in 8 steps, about 15 seconds each on a graphics card. A seed other
than 1 is that of the try that came out best. How to set it up is in
[`tools/materials/`](../tools/materials/README.md).

This page is made by [`tools/prompts-page.mjs`](../tools/prompts-page.mjs) from the list the paintings are made with,
[`tools/prompts.mjs`](../tools/prompts.mjs).
