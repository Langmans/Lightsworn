"""python make.py <model> <work>: makes the sounds that <work> does not have yet, as mono WAV; about a minute each."""
import json
import os
import sys
import types

import soundfile
import torch
from safetensors import safe_open

sys.modules["fcntl"] = types.ModuleType("fcntl")  # not on Windows, and not needed
from moss_soundeffect_v2.diffsynth.pipelines import wan_audio as w

from prompts import PROMPTS, SECONDS, SEEDS

RATE = 48000
model, work = sys.argv[1:3]
with open(model + "/transformer/config.json") as file:
    config = json.load(file)
with open(model + "/scheduler/scheduler_config.json") as file:
    shift = json.load(file).get("shift", 5.0)

# Straight to the graphics card in half precision: whole, the model does not fit in memory.
state = {}
with safe_open(model + "/transformer/diffusion_pytorch_model.safetensors", "pt") as weights:
    for key in weights.keys():
        state[key] = weights.get_tensor(key).to("cuda", torch.bfloat16)
sizes = "in_dim out_dim text_dim freq_dim eps has_image_input dim ffn_dim num_heads num_layers".split()
dit = w.WanAudioModel(
    patch_size=tuple(config["patch_size"]), vae_type=config.get("vae_type", "dac"), **{key: config[key] for key in sizes}
)
freqs = dit.freqs  # complex numbers, which half precision would spoil
dit.to(torch.bfloat16)
for index, freq in enumerate(freqs):
    setattr(dit, f"freqs_cis_{index}", freq)
dit.load_state_dict(w._convert_hf_dit_state_dict(state), assign=True)

vae = w.DAC.load(model + "/vae/vae_128d_48k.pth")
pipe = w.WanAudioPipeline(device="cuda", torch_dtype=torch.bfloat16, flow_shift=shift)
pipe.vae, pipe.dit = vae, dit
pipe.audio_latent_dim, pipe.num_samples_division_factor = config["in_dim"], vae.hop_length
pipe.to("cuda")

ready = torch.load(work + "/prompts.pt")


class Prompter:
    def encode_prompt(self, prompt, positive=True, device="cuda"):
        return ready[prompt].to(device)


pipe.prompter = Prompter()
# The model always makes 30 seconds. Only the start is kept, so only that is decoded, for the memory.
decode, kept = vae.decode, int(RATE * (SECONDS + 1)) // vae.hop_length


def decode_start(latents):
    torch.cuda.empty_cache()
    return decode(latents[..., :kept])


vae.decode = decode_start

with torch.no_grad(), torch.autocast("cuda", dtype=torch.bfloat16):
    for seed in SEEDS:
        for name in PROMPTS:
            to = f"{work}/{name}-{seed}.wav"
            if os.path.exists(to):
                continue
            torch.cuda.empty_cache()
            audio = pipe(
                prompt=name,
                negative_prompt="",
                seed=seed,
                cfg_scale=4.0,
                sigma_shift=5.0,
                num_inference_steps=100,
                num_samples=RATE * 30,
                num_channels=1,
                progress_bar_cmd=lambda steps: steps,
            )
            soundfile.write(to, audio[0, 0, : int(RATE * SECONDS)].float().cpu().numpy(), RATE)
            print(to, flush=True)
