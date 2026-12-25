# CPU, GPU and NPU: what Blorple uses and why

Decision of 2026-12-23 for [issue #374](https://github.com/blorpleapp/blorple/issues/374).

## Decision

| | Decision |
| --- | --- |
| GGUF models (llama.cpp) | CPU by default. GPU through Vulkan if you choose it |
| LiteRT-LM models (`.litertlm`) | GPU first, CPU if the GPU cannot run the model. CPU on phones with a PowerVR GPU. NPU if you choose it and the file was made for your chip |
| Our own NPU kernels (Qualcomm QNN or Hexagon) | No |
| Any GPU or NPU that fails | The model loads on the CPU in the same step |

You choose the processor in the context sheet of a chat. Everything runs on the phone, so Strict Offline changes nothing here.

## Why not our own NPU code

**The gain is small and costs battery.** [A 2026 study](https://arxiv.org/html/2605.27435) ran llama.cpp on the Hexagon NPU of a Snapdragon 8 Gen 3. Whole replies were written 1.05 to 1.20 times as fast as on the CPU. Reading the prompt was slower: the main operation took 1.27 to 1.62 times as long. With everything on the NPU, a 3B model used 22% to 51% more battery.

**It covers few phones.** llama.cpp's [Snapdragon backend](https://github.com/ggml-org/llama.cpp/tree/master/docs/backend/snapdragon) builds a separate library for each Hexagon generation and calls itself experimental in its own log. It does nothing for Tensor, Exynos, Dimensity or older Snapdragon chips.

**LiteRT-LM already covers the useful part.** Google's runtime has GPU and NPU support for Android, and Blorple ships it. [Google's figures](https://developers.google.com/edge/litert-lm/overview) for Gemma 4 E2B on a Galaxy S26 Ultra show where a GPU helps:

| Processor | Reads the prompt | Writes the reply | First word |
| --- | ---: | ---: | ---: |
| CPU | 557 tokens/s | 47 tokens/s | 1.8 s |
| GPU | 3,808 tokens/s | 52 tokens/s | 0.3 s |

The reply is written about as fast. The wait before it gets much shorter, which matters most with documents and long chats.

## Why GGUF stays on the CPU by default

llamadart, the runtime package Blorple uses, calls Vulkan on Android experimental and keeps its automatic choice on the CPU. On some phones the driver crashes, and on others the model runs fast and writes nonsense. A crash while loading is remembered, and the next load uses the CPU.

**PowerVR phones never use the GPU.** On a Pixel 10 (Tensor G5, Android 17) Gemma 3 1B loaded on the GPU, but the driver hung during the comparison. The screen froze, and the phone had to be restarted. No error reached the app, so there was nothing to fall back from. On phones with this driver the GPU choice is hidden, Auto and a saved GPU choice mean the CPU, and the comparison leaves the GPU out. This includes LiteRT-LM models: they were not tried on this GPU, because a wrong guess costs a restart.

## Compare them on your phone

**Settings > System, Benchmark & Updates > Inference Benchmark > Compare CPU and GPU** runs one model on each processor:

1. It loads the model and asks for the capital of France. A wrong answer is shown next to the speed.
2. It reads about 250 tokens and writes up to 128, three times. The result is the median; the report also has the slowest round, which shows a phone slowing down from heat.
3. It notes the wait for the first word, the most memory the app held, the battery temperature before and after, and Android's heat level.

Your chat model and settings are restored afterwards. **Copy compatibility report** puts the table on the clipboard. Nothing is sent. To add your phone here, paste it into the [device report form](https://github.com/blorpleapp/blorple/issues/new/choose).

Memory that a GPU driver keeps for itself is not part of the app's memory, so the GPU number can look too low.

## Results

| Phone | Model | Processor | Tokens/s | Slowest | First word | Battery temperature |
| --- | --- | --- | ---: | ---: | ---: | --- |
| Pixel 10 (Tensor G5, 12 GB) | SmolLM2 360M Q4_K_M | CPU | 27.6 | 26.8 | 0.1 s | 23.4 to 23.1 C |
| Pixel 10 | Qwen3 0.6B Q4_K_M | CPU | 18.8 | 1.8 | 0.7 s | 22.8 to 24.0 C |
| Pixel 10 | Gemma 3 1B Q4_K_M | CPU | 18.3 | 9.5 | 0.2 s | 24.0 to 26.1 C |
| Pixel 10 | Llama 3.2 1B Q4_K_M | CPU | 19.4 | 19.1 | 0.1 s | 26.1 to 26.1 C |
| Pixel 10 | Qwen3 1.7B Q4_K_M | CPU | 14.9 | 14.7 | 0.8 s | 27.9 to 25.6 C |

These rows are the CPU baseline from November 2026, made with four short prompts ([method and notes](DEVICE_COMPATIBILITY.md)). Android reported no heat limit in any of them. This phone does not use its GPU for models (see above). A phone with a Snapdragon or Mali GPU is still missing.

## When we would look again

- An NPU path for GGUF that is no longer marked experimental and beats the CPU for a whole reply, prompt included, without using more battery.
- Vulkan results from several phone families in the table above, all with correct answers. Then GGUF could use the GPU by default on those phones.
