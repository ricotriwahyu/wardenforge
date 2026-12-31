# roblox-mcp

**English** · [Bahasa Indonesia](README.id.md)

**Build Roblox games by talking to an AI, and catch the broken parts before they reach Studio.**

An MCP server, a Roblox Studio plugin, and 40 step-by-step skills for AI assistants such as Claude Code. Your game lives as
files, syncs to Studio through Rojo, and passes a quality gate first: z-fighting, gaps, floating parts, sealed rooms, text
that spills off a sign, suspicious scripts in free models, types, and tests.

It works next to the official Roblox Studio MCP. Use the official one to playtest, take screenshots, and create assets. Use this
one to build cleanly and to reject flawed results.

> The skills and code comments are written in Indonesian. AI assistants can follow them and answer in your language.

## What you get

| | |
|---|---|
| **25 tools** | create projects, build and audit maps, import and clean assets, sync, fix parts live in Studio, measure text, report quality |
| **40 skills** | working guides from first idea to trailer, many with tested code you can copy in |
| **4 template folders** | `kosong` (empty, any genre), `horor` (a full sample game), `lorong` (one corridor with every horror system), `_common` (shared settings) |
| **Blender pipeline** | models written as Python, textures baked, previewed in Studio without uploading |
| **Safety rules** | nothing is uploaded to Roblox unless the owner has seen and approved each asset |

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
| Any genre | `make-game`, `build-map`, `write-code`, `judge`, `multiplayer-server`, `mobile-performance`, `playtest-debug`, `playtest-bot`, `level-puzzle`, `party-lobby`, `robux-shop`, `achievements`, `two-languages`, `safe-upload` |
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
