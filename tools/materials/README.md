# Materials for the Combat Tracker

A straight painted texture per buff, meant to be bent round the Combat Tracker's arcs and rings. These are the
sources; `tools/bend.mjs` makes what the addon shows from them, in `Art/materials/`.

Each one follows the mood of the buff's own icon: Righteousness is steel and lightning, Crusader is sunfire. The prompts
are in [`../prompts.mjs`](../prompts.mjs), a line per buff plus the text they share.

## Painting them again

They were painted on a computer at home with [Z-Image Turbo](https://huggingface.co/Tongyi-MAI/Z-Image-Turbo) (Apache 2.0)
through [stable-diffusion.cpp](https://github.com/leejet/stable-diffusion.cpp). No art from the game or from another addon went in.

One folder holds:

| Path | From |
|---|---|
| `bin/` | the Windows CUDA zip and the `cudart` zip of a stable-diffusion.cpp release (used: `master-1307-0a45f1e`) |
| `models/z_image_turbo-Q4_K.gguf` | `leejet/Z-Image-Turbo-GGUF` on Hugging Face |
| `models/Qwen3-4B-Q4_K_M.gguf` | `Qwen/Qwen3-4B-GGUF` |
| `models/ae.safetensors` | `Comfy-Org/Z-Image-Turbo`, its VAE |

```
node tools/materials.mjs <that folder>                    all of them
node tools/materials.mjs <that folder> --seed=2 wisdom    another try at one
node tools/bend.mjs                                       bend them all into Art/materials/
node tools/bend.mjs preview.png wisdom crusader           show some of those
node tools/motion-drawing.mjs                             the moving picture in the docs
node tools/texture-drawings.mjs                           the still ones: every texture, and how one is made
node tools/prompts-page.mjs                               the page of the docs with every painting and its prompt
node tools/motion-steps.mjs                               how they come alive, step by step
```


Both scripts need ImageMagick 7's `magick` on the PATH.

## What makes a good one

An arc is only some 20 pixels thick on the screen, so only large shapes and contrast survive.

- The middle 300 of the 512 pixels in height are used, squeezed into the arc: that keeps the darker edges.
- "Bright along the horizontal middle" suits fire and water, but bleaches pale materials into a white bar. Those are
  marked `even` and go without it.
- Too dark disappears against the arc's own dark band.
- The left and right edges match, painted that way (`--circularx`).
