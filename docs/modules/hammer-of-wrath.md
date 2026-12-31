# Hammer of Wrath

For paladins on Forever, off until you switch it on.

![A golden hammer flies in from the lower left, hangs there glowing, and flies on to the upper right](../../media/modules/hammer-of-wrath.webp)

- **It flies in** when you can cast Hammer of Wrath on your target: it has 20% of its health or less, you have the mana,
  and the spell is not on cooldown.
- **It flies on** as you cast it, and is back after 6 seconds if the target still stands. It fades when the target is gone
  or healed.
- **Sound:** none at first. Pick one from the list, each has a speaker to hear it.
- **Let it fly:** off, it is just there, and then gone.
- **The preview** lets it come and go while you set its place and size.

The [Cooldowns](cooldowns.md) show the 6 seconds, and [What to press next](what-to-press-next.md) can light up the button
itself.

## How it was made

The hammer was painted by the same model as [the textures of the Combat Tracker](../07-paintings.md), in words only. A script
cut away its black background: what is inside the light around it is solid, and the light itself is as see-through as it is
dim. The prompt is in [`tools/prompts.mjs`](../../tools/prompts.mjs), the script is
[`tools/hammer.mjs`](../../tools/hammer.mjs).

The idea of an alert for this spell is that of [HammerAlert](https://www.curseforge.com/wow/addons/hammeralert).

![The options of Lightwork: Hammer of Wrath](../../media/options/hammer-of-wrath.svg)
