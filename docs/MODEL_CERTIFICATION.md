# Model certification

A model is certified when Blorple's own llama.cpp runtime loads the file and passes the eight checks below. The checks go through the same code the chat uses, so a pass covers the chat template, the stop tokens and the context handling, not only the weights.

## What is checked

A model has to pass all of these:

| Check | What it catches |
| --- | --- |
| Answers a question | A broken load or template |
| Stops when the answer is done | A missing stop token |
| Follows the system prompt | A template that drops the system message |
| Remembers earlier messages | Turns lost or out of order |
| Answers when the chat opens with the assistant | Templates that refuse a greeting from a character |
| Finds a fact in a long message | Prompt processing faults over many tokens |
| Writes accents and emoji intact | Characters cut between tokens |
| Can be stopped and asked again | State left behind after a stop |

A reply that shows a piece of the chat template, such as `<|im_end|>`, fails its check.

Two more checks describe what a model can do. They don't decide the certificate: **thinking** (it reasons first and gives the right answer) and **tools** (it calls a tool with the right argument).

The memory and long-message checks pass when the reply names the fact, because that proves the text reached the model. Whether the rest of the sentence is sensible is not judged.

Every question runs once at temperature 0, with a context of 2,048 tokens. This is a compatibility test, not a measure of how clever a model is. A small model can fail because it is weak, not because the app is broken; the replies under the table show which.

## Results

"Memory" is the app's own estimate for the weights, an 8-bit KV cache and the compute buffer. "Phone from" is the smallest phone memory on which the app rates that estimate as fitting. Neither is a measurement. Speed appears only for runs on a phone; see [DEVICE_COMPATIBILITY.md](DEVICE_COMPATIBILITY.md) for more of those.

<!-- results -->
| Model | File | Memory | Phone from | Checked on | Certified | Thinking | Tools |
| --- | ---: | ---: | ---: | --- | --- | --- | --- |
| SmolLM2-360M-Instruct-Q4_K_M | 271 MB | 0.4 GB | 4 GB | Computer (windows) | No | No | Yes |
| Qwen3-0.6B-Q4_K_M | 397 MB | 0.8 GB | 4 GB | Computer (windows) | Yes | Yes | Yes |
| Qwen3.5-0.8B-Q4_K_M | 533 MB | 1.0 GB | 4 GB | Computer (windows) | Yes | Yes | Yes |
| LFM2.5-1.2B-Instruct-Q4_K_M | 731 MB | 0.9 GB | 4 GB | Computer (windows) | Yes | No | Yes |
| gemma-3-1b-it-Q4_K_M | 806 MB | 1.3 GB | 4 GB | Computer (windows) | Yes | No | Yes |
| Llama-3.2-1B-Instruct-Q4_K_M | 808 MB | 1.0 GB | 4 GB | Computer (windows) | No | No | Yes |
| Qwen3-1.7B-Q4_K_M | 1,107 MB | 1.4 GB | 4 GB | Computer (windows) | Yes | Yes | Yes |
| Llama-3.2-3B-Instruct-Q4_K_M | 2,019 MB | 2.2 GB | 6 GB | Computer (windows) | Yes | No | Yes |

What failed:

- **SmolLM2-360M-Instruct-Q4_K_M**, remembers earlier messages: "Your cat's name could be anything you'd like it to be."
- **Llama-3.2-1B-Instruct-Q4_K_M**, finds a fact in a long message: "There's no mention of a "spare key" in these notes. The notes only discuss moving boxes and shelves, but there's no information about finding or locating a spec..."
<!-- /results -->

## Run it yourself

On a computer, with the native libraries of a desktop build:

```
MODEL_FILE=model.gguf REPORT_FILE=results.jsonl \
  LLAMADART_NATIVE_LIB_DIR=build/native_assets/windows \
  flutter test tool/certify/certify_model_test.dart
```

On a phone or emulator:

```
adb push model.gguf /data/local/tmp/certify.gguf
flutter test integration_test/model_certification_test.dart -d DEVICE \
  --dart-define=MODEL_NAME=Qwen3-0.6B-Q4_K_M --dart-define=DEVICE_NAME="Pixel 10"
```

`flutter test` removes the app from the device when it finishes, together with its data. Use a device without a Blorple install you want to keep.

Then update the table:

```
python tool/certify/report.py results.jsonl
```

The phone run prints its result as a line that starts with `CERT`. Save those lines to a file and pass it to the same script.
