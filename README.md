![WardenForge: forge your Roblox game with AI, the warden rejects the flaws](docs/banner.jpg)

# WardenForge

**English** · [Bahasa Indonesia](README.id.md)

**Build Roblox games by talking to an AI, and catch the broken parts before they reach Studio.**

WardenForge is an MCP server, a Roblox Studio plugin, and 41 step-by-step skills for AI assistants such as Claude Code. Your game lives as
files, syncs to Studio through Rojo, and passes a quality gate first: z-fighting, gaps, floating parts, sealed rooms, text
that spills off a sign, suspicious scripts in free models, types, and tests.

It works next to the official Roblox Studio MCP. Use the official one to playtest, take screenshots, and create assets. Use this
one to build cleanly and to reject flawed results.

> The skills and code comments are written in Indonesian. AI assistants can follow them and answer in your language.

## What you get

| | |
|---|---|
| **25 tools** | create projects, build and audit maps, import and clean assets, sync, fix parts live in Studio, measure text, report quality |
| **41 skills** | working guides from first idea to trailer, many with tested code you can copy in |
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
| Any genre | `make-game`, `build-map`, `write-code`, `judge`, `make-it-matter`, `multiplayer-server`, `mobile-performance`, `playtest-debug`, `playtest-bot`, `level-puzzle`, `party-lobby`, `robux-shop`, `achievements`, `two-languages`, `safe-upload` |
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

- **Strongest at horror.** There is no dedicated skill for obbies, tycoons, simulators, or RPGs, and no ready code for currency,
  saved data, or inventories.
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
