![WardenForge: forge your Roblox game with AI, the warden rejects the flaws](docs/banner.jpg)

# WardenForge

**English** · [Bahasa Indonesia](README.id.md)

**Build Roblox games by talking to an AI, and catch the broken parts before they reach Studio.**

WardenForge is an MCP server, a Roblox Studio plugin, and 44 step-by-step skills for AI assistants such as Claude Code. Your game lives as
files, syncs to Studio through Rojo, and passes a quality gate first: z-fighting, gaps, floating parts, sealed rooms, text
that spills off a sign, suspicious scripts in free models, types, and tests.

It works next to the official Roblox Studio MCP. Use the official one to playtest, take screenshots, and create assets. Use this
one to build cleanly and to reject flawed results.

> The skills and code comments are written in Indonesian. AI assistants can follow them and answer in your language.

## Showcase

The same hospital, from the first version to the newest one. Recorded in Roblox Studio.

[![WardenForge showcase](docs/showcase/youtube.jpg)](https://youtu.be/Ub0CIa5nevs)

**[Watch the full showcase on YouTube (7:48)](https://youtu.be/Ub0CIa5nevs)**

[![Then vs now](docs/showcase/then-vs-now.webp)](https://github.com/ricotriwahyu/wardenforge/releases/download/v0.1.2/then-vs-now-desktop.mp4)

| Video | Computer (16:9) | Phone (9:16) |
|---|---|---|
| Then vs now, 31 seconds | [watch](https://github.com/ricotriwahyu/wardenforge/releases/download/v0.1.2/then-vs-now-desktop.mp4) | [watch](https://github.com/ricotriwahyu/wardenforge/releases/download/v0.1.2/then-vs-now-phone.mp4) |
| Full showcase, about 8 minutes: every version, the ghosts, and ten AI models | [watch](https://github.com/ricotriwahyu/wardenforge/releases/download/v0.1.2/wardenforge-showcase-desktop.mp4) | [watch](https://github.com/ricotriwahyu/wardenforge/releases/download/v0.1.2/wardenforge-showcase-phone.mp4) |

Videos are downloads from the [v0.1.2 release](https://github.com/ricotriwahyu/wardenforge/releases/tag/v0.1.2).


## What you get

| | |
|---|---|
| **26 tools** | create projects, build and audit maps, import and clean assets, sync, fix parts live in Studio, measure text, report quality |
| **44 skills** | working guides from first idea to trailer, many with tested code you can copy in |
| **4 template folders** | `kosong` (empty, any genre), `horor` (a full sample game), `lorong` (one corridor with every horror system), `_common` (shared settings) |
| **Blender pipeline** | models written as Python, textures baked, previewed in Studio without uploading |
| **Safety rules** | nothing is uploaded to Roblox unless the owner has seen and approved each asset |

## Before and after

All pictures are real Roblox Studio screenshots of the same horror school game.

### 1. First version, then with the skills in this repo

| Before | After |
|---|---|
| ![classroom-before](docs/before-after/classroom-before.jpg) | ![classroom-after](docs/before-after/classroom-after.jpg) |
| ![corridor-before](docs/before-after/corridor-before.jpg) | ![corridor-after](docs/before-after/corridor-after.jpg) |
| ![yard-before](docs/before-after/yard-before.jpg) | ![yard-after](docs/before-after/yard-after.jpg) |

Skills used, mainly: `blender`, `set-dressing`, `weather-fog`, `lights-and-radio`, `old-camera`, `held-objects-ui`.
This is progress over many rounds with human feedback, not a controlled test, and the camera angles differ.

### 2. The `blender` skill: same room, same camera

| Roblox parts | Blender models |
|---|---|
| ![desks-parts](docs/before-after/desks-parts.jpg) | ![desks-blender](docs/before-after/desks-blender.jpg) |
| ![locker-parts](docs/before-after/locker-parts.jpg) | ![locker-blender](docs/before-after/locker-blender.jpg) |

### 3. A/B test: does a skill really help?

Two AI agents got the same task and the same starting point. One had a skill, the other did not.

| Without skill | With skill |
|---|---|
| ![ab-classroom-without](docs/before-after/ab-classroom-without.jpg) | ![ab-classroom-with](docs/before-after/ab-classroom-with.jpg) |
| ![ab-corridor-without](docs/before-after/ab-corridor-without.jpg) | ![ab-corridor-with](docs/before-after/ab-corridor-with.jpg) |

| | Without skill | With skill |
|---|---|---|
| Score from two blind judges (out of 20) | 10 and 12 | **14 and 14** |
| Placement errors found by the audit | 6 | **0** |
| Frame time in the corridor | 16.7 ms | 16.7 ms |
| Parts while playing | 1,947 | 2,294 |

Read this with care:
- The skill tested here is [`make-it-matter`](skills/make-it-matter/SKILL.md), included in this repo. It is MIT-licensed and adapts several
  open-source guides, credited in [`SUMBER.md`](skills/make-it-matter/SUMBER.md).
- One run per version, so small differences can be luck. Both judges were AI models that did not know which version was which.
- The gain was in room detail and readable text. Materials and shapes were a tie, and both judges said neither version was at the
  level of a released game yet.

## Ten AI models, same prompt

Every model got the same prompt: build an abandoned hospital with these rooms. Then it did the job again with the skills in this repo. The pictures show each map as the model left it.

Numbers are objects placed in the map. More objects is not automatically better, so look at the pictures too.

| Model | v0.0.1, no skill | Skill v0.1.0 | Skill v0.1.0 + Blender | Skill v0.1.2 |
|---|---|---|---|---|
| Opus 5.6 | 299 | 326 | 326 | 372 |
| Fable 5.2 | 347 | 382 | 362 | – |
| Sonnet 5.6 | 305 | 269 | 299 | 381 |
| Haiku 5.5 | 190 | 221 | 207 | – |
| GPT-6.3 Astra | 302 | 357\* | 270\* | – |
| GPT-6.2 Sol | 226 | 263\* | 205\* | – |
| Gemini 4 Hydrogen | 249 | 279 | 243 | 255 |
| Gemini Helium | 262 | 298 | 276 | – |
| DeepSeek v4.1 Flash | 405 | 421 | 313 | – |
| GLM 5.3 Flash | 185† | 242† | 292† | – |

\* Unfinished: the model ran out of quota, the picture shows how far it got.  
† Did not pass the map checks.  
– No finished run.

### Time and tokens

Each cell shows the working time, then **tokens written / tokens read**. Taken from the session logs of the test.

#### Hospital map

| Model | v0.0.1, no skill | Skill v0.1.0 | Skill v0.1.0 + Blender | Skill v0.1.2 |
|---|---|---|---|---|
| Opus 5.6 | 13 min<br>84k / 2.3M | 56 min<br>141k / 7.0M | 45 min<br>115k / 3.5M | 55 min<br>137k / 8.9M |
| Fable 5.2 | 44 min<br>191k / 11.6M | 57 min<br>139k / 5.8M | 46 min<br>165k / 15.3M | – |
| Sonnet 5.6 | 16 min<br>118k / 7.1M | 1 h 01 min<br>214k / 13.0M | 42 min<br>201k / 13.4M | 1 h 37 min<br>219k / 16.1M |
| Haiku 5.5 | 17 min<br>146k / 7.0M | 12 min<br>85k / 3.6M | 21 min<br>165k / 13.0M | – |
| GPT-6.3 Astra | 31 min<br>44k / 10.9M | 4 h 36 min\*<br>57k / 63.5M | 5 h 36 min\*<br>62k / 85.5M | – |
| GPT-6.2 Sol | 25 min<br>37k / 5.9M | 4 h 38 min\*<br>78k / 104.9M | 4 h 56 min\*<br>90k / 137.7M | – |
| Gemini 4 Hydrogen | 29 min<br>124k / 14.9M | 44 min<br>219k / 10.0M | 34 min<br>127k / 9.6M | 34 min<br>83k / 5.7M |
| Gemini Helium | 11 min<br>56k / 3.7M | 24 min<br>107k / 7.7M | 15 min<br>75k / 4.5M | – |
| DeepSeek v4.1 Flash | 1 h 08 min<br>380k / 51.4M | 1 h 17 min<br>313k / 45.1M | 1 h 01 min<br>235k / 25.8M | – |
| GLM 5.3 Flash | 1 h 10 min†<br>204k / 952k | 1 h 24 min†<br>257k / 1.5M | 1 h 03 min†<br>158k / 1.1M | – |

\* Unfinished: the quota ran out and the session was resumed many times, which inflates both time and tokens. Do not compare these directly.  
† Did not pass the map checks.  
– No finished run.

#### Three ghosts

| Model | No skill | Remade with skill v0.1.0 | From scratch, skill v0.1.0 | From scratch, skill v0.1.2 |
|---|---|---|---|---|
| Opus 5.6 | 29 min<br>125k / 2.2M | 56 min<br>166k / 6.8M | 36 min<br>125k / 2.7M | – |
| Fable 5.2 | 34 min<br>144k / 4.4M | 1 h 02 min<br>183k / 10.7M | 51 min<br>197k / 6.8M | – |
| Sonnet 5.6 | 22 min<br>124k / 2.9M | 27 min<br>100k / 3.3M | 35 min<br>137k / 3.9M | – |
| Haiku 5.5 | 14 min<br>126k / 3.4M | 17 min<br>135k / 3.9M | 13 min<br>96k / 1.9M | – |
| GPT-6.3 Astra | 16 min<br>24k / 1.7M | 21 min<br>21k / 4.2M | 10 min<br>16k / 1.3M | – |
| GPT-6.2 Sol | 16 min<br>31k / 1.6M | 14 min<br>18k / 2.4M | 17 min<br>25k / 3.1M | – |
| Gemini 4 Hydrogen | 12 min<br>108k / 2.1M | 25 min<br>111k / 4.0M | 12 min<br>74k / 1.0M | 31 min<br>86k / 2.7M |
| Gemini Helium | 11 min<br>101k / 1.9M | 24 min<br>113k / 3.8M | 12 min<br>76k / 1.1M | – |
| DeepSeek v4.1 Flash | 45 min<br>251k / 19.9M | 51 min<br>195k / 12.7M | 35 min<br>149k / 3.3M | – |

How to read this:
- Tokens read include the conversation, which is read again at every step, so that number is much larger.
- Providers may count tokens differently.
- Time also depends on server speed and on the laptop, because several models ran at once.
- With skill v0.1.0 and v0.1.2 the model started from its own no-skill map and improved it. The Blender column was built from scratch.
- There was no time limit: each model stopped when it decided it was done.

### Photos of every map

Each sheet shows three rooms, one row per room.

<details open>
<summary><b>Opus 5.6</b></summary>

![Opus 5.6](docs/showcase/map-opus-5.6.jpg)

</details>

<details open>
<summary><b>Fable 5.2</b></summary>

![Fable 5.2](docs/showcase/map-fable-5.2.jpg)

</details>

<details>
<summary><b>Sonnet 5.6</b></summary>

![Sonnet 5.6](docs/showcase/map-sonnet-5.6.jpg)

</details>

<details>
<summary><b>Haiku 5.5</b></summary>

![Haiku 5.5](docs/showcase/map-haiku-5.5.jpg)

</details>

<details>
<summary><b>GPT-6.3 Astra</b></summary>

![GPT-6.3 Astra](docs/showcase/map-gpt-6.3-astra.jpg)

</details>

<details>
<summary><b>GPT-6.2 Sol</b></summary>

![GPT-6.2 Sol](docs/showcase/map-gpt-6.2-sol.jpg)

</details>

<details>
<summary><b>Gemini 4 Hydrogen</b></summary>

![Gemini 4 Hydrogen](docs/showcase/map-gemini-4-hydrogen.jpg)

</details>

<details>
<summary><b>Gemini Helium</b></summary>

![Gemini Helium](docs/showcase/map-gemini-helium.jpg)

</details>

<details>
<summary><b>DeepSeek v4.1 Flash</b></summary>

![DeepSeek v4.1 Flash](docs/showcase/map-deepseek-v4.1-flash.jpg)

</details>

<details>
<summary><b>GLM 5.3 Flash</b></summary>

![GLM 5.3 Flash](docs/showcase/map-glm-5.3-flash.jpg)

</details>

### Ghosts by nine models

A nurse, a patient, and a tall doctor, modelled in Blender by each AI. GLM 5.3 Flash was left out of this round.

<details open>
<summary><b>Opus 5.6</b></summary>

![Opus 5.6](docs/showcase/ghost-opus-5.6.jpg)

</details>

<details>
<summary><b>Fable 5.2</b></summary>

![Fable 5.2](docs/showcase/ghost-fable-5.2.jpg)

</details>

<details>
<summary><b>Sonnet 5.6</b></summary>

![Sonnet 5.6](docs/showcase/ghost-sonnet-5.6.jpg)

</details>

<details>
<summary><b>Haiku 5.5</b></summary>

![Haiku 5.5](docs/showcase/ghost-haiku-5.5.jpg)

</details>

<details open>
<summary><b>GPT-6.3 Astra</b></summary>

![GPT-6.3 Astra](docs/showcase/ghost-gpt-6.3-astra.jpg)

</details>

<details>
<summary><b>GPT-6.2 Sol</b></summary>

![GPT-6.2 Sol](docs/showcase/ghost-gpt-6.2-sol.jpg)

</details>

<details>
<summary><b>Gemini 4 Hydrogen</b></summary>

![Gemini 4 Hydrogen](docs/showcase/ghost-gemini-4-hydrogen.jpg)

</details>

<details>
<summary><b>Gemini Helium</b></summary>

![Gemini Helium](docs/showcase/ghost-gemini-helium.jpg)

</details>

<details>
<summary><b>DeepSeek v4.1 Flash</b></summary>

![DeepSeek v4.1 Flash](docs/showcase/ghost-deepseek-v4.1-flash.jpg)

</details>

### The very first test: The Last Station

An earlier round with an early version of the skills. Top: no skill. Bottom: early skill.

![The Last Station](docs/showcase/first-test-station.jpg)

Read this with care:
- One run per version, so small differences can be luck.
- Skill v0.1.2 was developed on a hospital map too, so a hospital suits it better than another theme might.
- The newest hospital in the video (v0.1.2 + Blender) is our own sample map, built by Claude Opus 5.6 over many rounds. It was not a single blind run.
- These photos are local renders. The video is from Roblox Studio.

## Example assets

The hospital from the video is included, free of uploaded images and without any blood.

![Example assets](docs/showcase/example-assets.jpg)

| What | Where |
|---|---|
| Map layout, model scripts, weather code, tests | [`projects/rumah-sakit-contoh`](projects/rumah-sakit-contoh) |
| 19 Blender models as `.glb`, with preview pictures | [`hospital-example-models.zip`](https://github.com/ricotriwahyu/wardenforge/releases/download/v0.1.2/hospital-example-models.zip) |
| The place with all models, to open in Studio | [`rumah-sakit-contoh.rbxl`](https://github.com/ricotriwahyu/wardenforge/releases/download/v0.1.2/rumah-sakit-contoh.rbxl) |

The `.rbxl` shows the models through a local preview, so it is for playtests in Studio only. To publish a game, upload the models you have checked yourself and use their own asset IDs.

## Versions

| Version | What is in it |
|---|---|
| [v0.1.2](https://github.com/ricotriwahyu/wardenforge/releases/tag/v0.1.2) | 25 new horror pieces (cracks, leaks, soot, broken glass, chains), ready-made rain, fog and lightning, better ghosts and cloth, many fixes |
| [v0.1.0](https://github.com/ricotriwahyu/wardenforge/releases/tag/v0.1.0) | room-by-room advice, map photos, 76 piece types, 44 skills. Used by all AI models in the test above |

Details are in [`CHANGELOG.md`](CHANGELOG.md) (Indonesian).

## Install

You need Windows, Node.js 24 or newer, and Roblox Studio.

```powershell
powershell -ExecutionPolicy Bypass -File .\setup.ps1
```

Setup asks two questions: whether to install **Blender** (about 400 MB, for better models), and whether to connect **Blender MCP**.
You can say no to both. To skip the questions, add `-Blender tidak -BlenderMcp tidak` (`ya` means yes, `tidak` means no).

Open this folder in Claude Code. The server is already registered in `.mcp.json`. To use it from another folder:

```powershell
claude mcp add roblox-mcp -- node <this-folder>\server\src\index.ts
```

Inside your tools the server and plugin are called `roblox-mcp`. That is the technical ID of WardenForge.

Then ask: *"install the Studio plugin"*, and restart Studio.

## Use

Just say what you want:

- *"Make a horror game in an abandoned hospital. Follow the make-game guide."*
- *"Start an empty project for a tycoon. Write a one-page design first."*
- *"Audit the place that is open in Studio and fix the z-fighting."*

AI agents should start with [`AGENTS.md`](AGENTS.md). People new to this can read
[`MULAI-DI-SINI.md`](MULAI-DI-SINI.md) (Indonesian), which has example prompts for several genres.

### Skills

| Area | Skills |
|---|---|
| Any genre | `make-game`, `build-map`, `write-code`, `judge`, `make-it-matter`, `multiplayer-server`, `mobile-performance`, `playtest-debug`, `playtest-bot`, `level-puzzle`, `party-lobby`, `robux-shop`, `achievements`, `two-languages`, `save-data`, `security`, `safe-upload`, `publish-check` |
| Look and sound | `blender`, `set-dressing`, `weather-fog`, `sfx-vfx`, `held-objects-ui`, `graphics-settings` |
| Horror | `horror`, `horror-ai`, `scare-director`, `jumpscare`, `ghost-animation`, `hide-and-breath`, `memory-puzzle`, `old-camera` |
| Trailers | `cinematic-trailer`, `blender-film`, `trailer-fx`, `voice-dubbing` |

## Folders

```
server/     MCP server (TypeScript, run directly by Node)
engine/     geometry, map builder, script scanner (Luau; same code in the CLI and in Studio)
plugin/     Studio plugin
blender/    model builder and texture baker
skills/     guides for the AI, some with ready code
templates/  starting points for a new game
projects/   your games, plus code excerpts that the guides point to
```

## Known limits

- **Strongest at horror.** There is no dedicated skill for obbies, tycoons, simulators, or RPGs, and no ready code for currency or inventories.
- `map_build` checks walking, not jumping, and rejects floating platforms. The workaround for obbies is in `AGENTS.md`.
- **Be careful with blood.** Blood images can get a Roblox account moderated. The sample ghosts in `templates/lorong` have blood
  on their textures: preview them locally, do not upload them.
- Meshes and unions cannot be audited; they are reported as "not checked".
- The script scanner recognises common patterns. It is not a guarantee, so imports remove all scripts by default.
- Fun, fear, and sound still need a human to judge.
- The Studio bridge only listens on this computer (port 34910) and refuses requests from web pages, but other programs on the
  same computer can use it.

## Development

```powershell
npm run typecheck
npm test                                # server, through the real MCP protocol
.tools\bin\lune run engine/tests/run    # geometry and map engine
npm run test:live                       # needs Studio with a throwaway place open
```

## License

[MIT](LICENSE). The `make-it-matter` skill keeps its own [license](skills/make-it-matter/LICENSE) and the licenses of the guides it adapts, credited in [`SUMBER.md`](skills/make-it-matter/SUMBER.md).
