"""python encode.py <model> <work>: turns the prompts into what the model reads, in <work>/prompts.pt.

Apart from make.py, as the text model and the sound model do not fit in 8 GB together.
"""
import sys
import types

import torch

sys.modules["fcntl"] = types.ModuleType("fcntl")  # not on Windows, and not needed
from moss_soundeffect_v2.diffsynth.pipelines import wan_audio as w

from prompts import END, PROMPTS, SECONDS

model, work = sys.argv[1:3]
encoder = w.Qwen3TextEncoder(model + "/text_encoder", torch_dtype=torch.bfloat16).to("cuda")
prompter = w.WanPrompter(tokenizer_path=model + "/tokenizer")
prompter.fetch_models(encoder)
ready = {}
with torch.no_grad(), torch.autocast("cuda", dtype=torch.bfloat16):
    for name, text in {**PROMPTS, "": None}.items():
        full = "" if text is None else f"{text}{END} duration: {SECONDS:.1f}s"
        ready[name] = prompter.encode_prompt(full, positive=text is not None, device="cuda").cpu()
torch.save(ready, work + "/prompts.pt")
