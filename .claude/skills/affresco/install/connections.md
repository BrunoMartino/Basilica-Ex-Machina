# Affresco: connections

One section per `mode` of `.affresco/profile.toon`. `affresco-install` reads a section to set the connection up; `affresco-briefing` reads the same section to generate. Read only the section of the active mode.

Routes and fields were checked against each provider's reference on 2026-12-16. When a call answers 400 or 404, read the provider's current reference before trying again; do not retry blindly.

For every mode:

- The prompt is saved to a file (`prompt.txt`) and the request body is built by a JSON encoder (`jq`, or any language's JSON library). Never by joining strings.
- The key is used through its variable (`$OPENAI_API_KEY`), never printed.
- On an error, show the provider's message (`.error.message` when present) to the user.
- Images are saved under `out_dir`; an existing file is never overwritten, the next one is `name-v2.png`.
- `base64 --decode` and `base64 -w0` are GNU forms; on macOS use `base64 -D` and `base64 -i FILE`.

## openai

**User prepares:** an API key from the OpenAI dashboard, exported as `OPENAI_API_KEY` in the environment the orchestrator's shell runs in. Billing must be active.

**Free check and models:**

```bash
curl -sS -o /dev/null -w '%{http_code}\n' https://api.openai.com/v1/models -H "Authorization: Bearer $OPENAI_API_KEY"
curl -sS https://api.openai.com/v1/models -H "Authorization: Bearer $OPENAI_API_KEY" | jq -r '.data[].id' | grep -i image
```

`200` means the key works; `401` means the variable is empty or wrong. The user chooses among the listed image models.

**Generate:**

```bash
jq -n --arg m "$MODEL" --rawfile p prompt.txt '{model:$m, prompt:$p, size:"1536x1024", n:1}' > body.json
curl -sS https://api.openai.com/v1/images/generations \
  -H "Authorization: Bearer $OPENAI_API_KEY" -H "Content-Type: application/json" \
  -d @body.json -o response.json
jq -r '.data[0].b64_json' response.json | base64 --decode > out.png
```

| Field | Values |
|---|---|
| `size` | `auto`, `1024x1024`, `1536x1024`, `1024x1536`. Some models also take any `WIDTHxHEIGHT` with both sides divisible by 16 and a ratio between 1:3 and 3:1. |
| `quality` | `low`, `medium`, `high`, `auto` |
| `background` | `transparent` (needs `output_format` `png` or `webp`), `opaque`, `auto` |
| `n` | 1 to 10 |

**Edit** (input images as repeated `image[]` parts; the image comes back in the same place):

```bash
curl -sS https://api.openai.com/v1/images/edits \
  -H "Authorization: Bearer $OPENAI_API_KEY" \
  -F "model=$MODEL" -F "image[]=@in1.png" -F "image[]=@in2.png" -F "prompt=<prompt.txt" \
  -o response.json
```

**Abilities:** `prompt_style: prose`; long prompts are accepted (limit 32000 characters); no negative-prompt field, `negative_prompt: no`; `aspect_via: parameter`; `edit: yes`, up to 16 input images; `transparent: native`; `max_per_call: 10`.

## openrouter

**User prepares:** an API key from the OpenRouter dashboard, with credit, exported as `OPENROUTER_API_KEY`.

**Free check and models:**

```bash
curl -sS -o /dev/null -w '%{http_code}\n' https://openrouter.ai/api/v1/key -H "Authorization: Bearer $OPENROUTER_API_KEY"
curl -sS https://openrouter.ai/api/v1/images/models -H "Authorization: Bearer $OPENROUTER_API_KEY" \
  | jq -r '.data[] | "\(.id)\t\(.input_modalities | join(","))"'
```

Each model entry carries `supported_parameters` and `input_modalities`: use them to fill the abilities (a model with `image` among its inputs accepts input images).

**Generate:**

```bash
jq -n --arg m "$MODEL" --rawfile p prompt.txt '{model:$m, prompt:$p, aspect_ratio:"16:9", n:1}' > body.json
curl -sS https://openrouter.ai/api/v1/images \
  -H "Authorization: Bearer $OPENROUTER_API_KEY" -H "Content-Type: application/json" \
  -d @body.json -o response.json
jq -r '.data[0].b64_json' response.json | base64 --decode > out.png
```

| Field | Values |
|---|---|
| `aspect_ratio` | `1:1`, `16:9`, `9:16`, `4:3`, `3:4`, `auto` and others, per model |
| `resolution` | `512`, `768`, `1K`, `1.5K`, `2K`, `4K`, per model |
| `size` | explicit pixels such as `2048x2048`, where the model accepts them |
| `background` | `auto`, `transparent`, `opaque`, per model |
| `seed`, `n`, `quality`, `output_format` | per model |
| `response_format` | `b64_json` (default, read `data[].b64_json`) or `url` (read `data[].url`, valid for 24 hours) |

A field the chosen model does not list in `supported_parameters` is left out.

**Edit** (input images in `input_references`, as URLs or data URLs, at most 16, fewer on some models):

```bash
base64 -w0 in.png > in.b64
jq -n --arg m "$MODEL" --rawfile p prompt.txt --rawfile b in.b64 \
  '{model:$m, prompt:$p, input_references:[{type:"image_url", image_url:{url:("data:image/png;base64,"+$b)}}]}' > body.json
```

Send it to the same route as a generation.

**Abilities:** they belong to the chosen model, not to OpenRouter. Read the model entry; what it does not say takes the cautious value.

## openai-compatible

A hosted or local server that answers the OpenAI images routes under its own address.

**User prepares:** the base address ending in `/v1` (`base_url`), the model name, and a key variable if the server wants one (`key_env`; leave it out for a keyless local server).

**Free check:**

```bash
curl -sS -o /dev/null -w '%{http_code}\n' "$BASE_URL/models"
```

When `key_env` is set, add the `Authorization: Bearer` header with that variable, as in `openai`.

**Generate:** the `openai` commands with `$BASE_URL/images/generations`. Differences to expect:

- The response may carry `data[0].url` instead of `data[0].b64_json`: download the address.
- `size` may accept only the sizes the loaded model was trained for.
- `quality`, `background` and the edits route are often missing. Record `edit: yes` or `transparent: native` only after a test call succeeds.

**Abilities:** those of the loaded model. Start from the cautious values.

## comfyui

**User prepares:**

1. ComfyUI running (default address `http://127.0.0.1:8188`), with a workflow that already produces a good image in its interface.
2. That workflow exported in API format (Workflow menu, "Export (API)") and saved as `.affresco/workflow.json`. A second one for edits, `.affresco/workflow-edit.json`, if the model edits.

**Free check:**

```bash
curl -sS http://127.0.0.1:8188/system_stats | jq '.system'
```

**Slots.** The workflow is a JSON object of nodes, each with a `class_type` and `inputs`. Find the node and input that hold the prompt text, the negative text (if any), the width and height, the seed and the input image; propose them to the user and record them:

```toon
mode: comfyui
base_url: http://127.0.0.1:8188
workflow: .affresco/workflow.json
slots:
  prompt: 6.text
  negative: 7.text
  width: 5.width
  height: 5.height
  seed: 3.seed
  image: 10.image
```

Steps, sampler and guidance stay as the workflow has them: they are the model's settings, not the prompt's.

**Generate:**

```bash
jq --rawfile p prompt.txt --argjson seed "$SEED" \
  '.["6"].inputs.text=$p | .["3"].inputs.seed=$seed | {prompt: ., client_id: "affresco"}' \
  .affresco/workflow.json > body.json
ID=$(curl -sS http://127.0.0.1:8188/prompt -H 'Content-Type: application/json' -d @body.json | jq -r '.prompt_id')
```

A rejected workflow answers with `error` and `node_errors` instead of `prompt_id`: show them.

Poll until the entry has outputs, then download each image:

```bash
curl -sS "http://127.0.0.1:8188/history/$ID" | jq --arg id "$ID" '.[$id].outputs[]?.images[]?'
curl -sS -G http://127.0.0.1:8188/view --data-urlencode "filename=$F" --data-urlencode "subfolder=$S" --data-urlencode "type=$T" -o out.png
```

**Edit:** upload the input, then put the returned `name` in the image slot of the edit workflow:

```bash
curl -sS http://127.0.0.1:8188/upload/image -F "image=@in.png"
```

**Abilities:** those of the model inside the workflow. `aspect_via: parameter` when the width and height slots exist.

## a1111

AUTOMATIC1111 Stable Diffusion WebUI and Forge.

**User prepares:** the WebUI started with the `--api` argument (default address `http://127.0.0.1:7860`) and the wanted checkpoint loaded. The steps, guidance and sampler that work for that checkpoint, as used in the interface.

**Free check and models:**

```bash
curl -sS http://127.0.0.1:7860/sdapi/v1/sd-models | jq -r '.[].title'
```

The full field list of the running version is at `http://127.0.0.1:7860/docs`.

**Generate:**

```bash
jq -n --rawfile p prompt.txt --arg neg "$NEGATIVE" \
  '{prompt:$p, negative_prompt:$neg, width:1216, height:832, steps:8, cfg_scale:1, seed:-1, batch_size:1}' > body.json
curl -sS http://127.0.0.1:7860/sdapi/v1/txt2img -H 'Content-Type: application/json' -d @body.json \
  | jq -r '.images[0]' | base64 --decode > out.png
```

Record `steps`, `cfg_scale` and, if needed, `sampler_name` in the profile, with the values the user gave.

**Image to image:** `POST /sdapi/v1/img2img` with the same fields plus `init_images` (a list of base64 images) and `denoising_strength`. It repaints the whole picture guided by the prompt; it is not an instruction edit. Keep `edit: no` unless the loaded model is an editing model and a test proves it.

**Abilities:** `aspect_via: parameter`; `negative_prompt: yes` only when `cfg_scale` is above 1; the rest from the checkpoint's documentation.

## cli

A program on this machine that takes a prompt and writes an image.

**User prepares:** the command, with these placeholders where the values go: `{prompt_file}`, `{out}`, `{width}`, `{height}`, and `{input}` if it accepts an input image.

```toon
mode: cli
cmd: mytool generate --prompt-file {prompt_file} --width {width} --height {height} --out {out}
cmd_edit: mytool edit --prompt-file {prompt_file} --image {input} --out {out}
```

**Free check:** run the program's help or version flag and confirm it answers.

**Generate:** save the prompt to a file, replace the placeholders, run the command, confirm the output file exists and is an image.

**Abilities:** from the tool's documentation and the user. `edit: yes` only when `cmd_edit` exists.

## host-tool

The orchestrator has an image tool of its own. Nothing to prepare.

**Generate:** call the tool with the prompt. If the tool has a size or ratio argument, record `aspect_via: parameter`; otherwise `prompt`. Edits: pass the input images to the tool if it accepts them and record `edit: yes`.

## prompt-only

No connection. `affresco-briefing` delivers the prompt, the format and the count; the user generates wherever they like and brings the image back for the checks, if they want them.
