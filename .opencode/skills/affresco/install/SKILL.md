---
name: affresco-install
description: >-
  Connects the affresco image package to a place where images are generated: a
  remote API (OpenAI key, OpenRouter, any OpenAI-compatible endpoint), a local model
  (ComfyUI, AUTOMATIC1111 or Forge, a local server, a command-line tool), the
  assistant's own image tool, or nowhere (prompts only). Asks where to connect,
  tells the user what to prepare, tests the connection and writes the profile that
  affresco-briefing reads. Use when the user asks to install, set up, connect or
  switch the image generator of affresco.
---

# Affresco: install

Affresco works without this skill, in prompt-only mode. Run it to let `affresco-briefing` generate the images itself. The result is one file, `.affresco/profile.toon`, with the connection and the abilities of the generator. It holds no secret.

## Rules for this skill

- A key is never typed in the chat, read, printed or written to a file. The user puts it in an environment variable; commands use the variable by name.
- Never create or edit `.env`. Add the variable name, with an empty value, to `.env.example`.
- No image is generated without the user's yes: a remote test costs money, a local one takes time.
- An orchestrator without a shell (a chat app) can only use the modes `host-tool` and `prompt-only`. Say so instead of offering the others.

## 1. Detect

With a shell, see what is already there. These commands print names and status codes, never values:

```bash
for v in OPENAI_API_KEY OPENROUTER_API_KEY; do [ -n "${!v}" ] && echo "$v set" || echo "$v missing"; done
curl -s -m 2 -o /dev/null -w 'comfyui %{http_code}\n' http://127.0.0.1:8188/system_stats
curl -s -m 2 -o /dev/null -w 'a1111 %{http_code}\n' http://127.0.0.1:7860/sdapi/v1/sd-models
```

Also note whether you, the orchestrator, have an image tool of your own.

## 2. Ask where to connect

Use the host's question tool (`AskUserQuestion`, `AskQuestion`, `question`; plain chat when there is none). Put first, as recommended, the option detection found ready.

**Question 1: Where should affresco generate images?**

| Option | Means |
|---|---|
| Remote API | A hosted service, paid per image, reached with a key. |
| Local model | A generator running on this machine or network. |
| This assistant's image tool | The orchestrator already makes images; nothing to install. |
| Nowhere, prompts only | Affresco writes the prompt; the user pastes it wherever they like. |

**Question 2**, by branch:

| Branch | Options | `mode` |
|---|---|---|
| Remote API | OpenAI, with an OpenAI API key | `openai` |
| | OpenRouter, one key for many image models | `openrouter` |
| | Another endpoint that speaks the OpenAI images protocol | `openai-compatible` |
| Local model | ComfyUI | `comfyui` |
| | AUTOMATIC1111 or Forge | `a1111` |
| | A local server with the OpenAI images protocol | `openai-compatible` |
| | A command-line tool | `cli` |

The two last options of question 1 are the modes `host-tool` and `prompt-only`.

## 3. Prepare, test, choose the model

Open the section of `.opencode/skills/affresco/install/connections.md` for the chosen mode and follow it in this order:

1. Tell the user what to prepare on their side ("User prepares"), and wait for their confirmation.
2. Run the free check. If it fails, show the status code and the fix from the section; do not go on.
3. List the models or checkpoints and let the user choose one.
4. Ask before one test image. With a yes, generate it with the test prompt of the section and show the result.

## 4. Record what the generator can do

Fill the abilities from, in this order: the provider's model listing, the model's own documentation, the test image, the user's answer. Never guess from the model's name. What stays unknown takes the cautious value.

| Field | Values | Cautious value | How to find out |
|---|---|---|---|
| `prompt_style` | `prose`, `tags` | `prose` | Model documentation. Models with a language-model text encoder read prose; older tag-trained checkpoints want tags. |
| `prompt_words` | a number | `120` | Documentation; halve it if the test ignored the end of the prompt. |
| `negative_prompt` | `yes`, `no` | `no` | Is there a negative field, and does it act? Distilled few-step models (turbo, lightning, schnell) usually run at guidance 1, where a negative prompt has no effect: `no`. |
| `aspect_via` | `parameter`, `prompt` | `prompt` | Does the call accept a size or ratio? |
| `shapes` | list of ratios or sizes | `1:1` | The sizes the call accepts. |
| `input_images` | a number | `0` | How many input images the call accepts. |
| `edit` | `yes`, `no` | `no` | Does it change an input image following an instruction? Plain image-to-image, which repaints everything, is `no`. |
| `image_ref` | a pattern | `Image {n}` | How the model's documentation names input images in a prompt. |
| `transparent` | `native`, `key` | `key` | Is there a transparent-background parameter? |
| `max_per_call` | a number | `1` | Images per request. |

## 5. Write the profile

Create `.affresco/profile.toon` at the project root. Only the fields of the chosen mode; `.opencode/skills/affresco/install/connections.md` lists the extra ones.

```toon
mode: openrouter
base_url: https://openrouter.ai/api/v1
key_env: OPENROUTER_API_KEY
model: provider/model-id
out_dir: assets/generated
prompt_style: prose
prompt_words: 250
negative_prompt: no
aspect_via: parameter
shapes[4]: 1:1,4:5,16:9,9:16
input_images: 4
edit: yes
image_ref: Image {n}
transparent: key
max_per_call: 1
```

For `host-tool` and `prompt-only`, write `mode` and the abilities only.

## 6. Hand over

Tell the user, in a few lines: the mode and the model, where the profile is, that it can be committed (no secret in it), what a generation costs or takes if known, and that running this skill again switches the connection. From here on `affresco-briefing` reads the profile and generates by the section of `.opencode/skills/affresco/install/connections.md` named in `mode`.
