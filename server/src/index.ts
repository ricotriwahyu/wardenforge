import { readFile, stat } from "node:fs/promises";
import { basename, extname, isAbsolute, join } from "node:path";
import { McpServer } from "@modelcontextprotocol/sdk/server/mcp.js";
import { StdioServerTransport } from "@modelcontextprotocol/sdk/server/stdio.js";
import type { CallToolResult } from "@modelcontextprotocol/sdk/types.js";
import { z } from "zod";
import { Bridge } from "./bridge.ts";
import { engine, list, mapResult, type Finding, type PreviewShape, type ScriptReport } from "./engine.ts";
import { loadGuides } from "./guides.ts";
import { addKit, listKits } from "./kit.ts";
import { findBlender, buildModel, modelPayload, writePreviews, modelSizes } from "./model.ts";
import { ROOT, tool } from "./paths.ts";
import { photograph, photoNote, photoTodo } from "./photo.ts";
import { renderPlan } from "./preview.ts";
import {
  buildMap, buildPlace, checkProject, createProject, formatProject, inside, listProjects, listTemplates, openProject, toolchain,
} from "./project.ts";
import { plain, run } from "./run.ts";
import { startSync, stopSync, syncStatus } from "./sync.ts";

const guides = await loadGuides();
const bridge = new Bridge();

const server = new McpServer(
  { name: "roblox-mcp", version: "1.0.0" },
  {
    instructions: [
      "Builds Roblox games as files synced to Studio with Rojo, with geometry and code checked before anything reaches Studio.",
      "Making a game, map or feature from a prompt: call guide with topic \"make-game\" first and follow it.",
      "Maps: write a layout JSON and call map_build. Never place many parts by hand with other tools; they are not audited.",
      "A map is finished when map_build answers ready: true. Until then work through its problems, then its advice, then map_photo; look at every picture and fix what you see.",
      "Outside models (.rbxm/.rbxl): asset_import repairs geometry and removes scripts. Do not insert them directly.",
      "Work is finished when project_check passes and quality_report has no blocker, not before.",
      "This server does not run playtests, take screenshots or edit scripts in Studio; use the Roblox Studio MCP for those.",
    ].join("\n"),
  },
);

type Content = CallToolResult["content"];
const json = (value: unknown): CallToolResult => ({ content: [{ type: "text", text: JSON.stringify(value, null, 1) }] });

/** Turns exceptions into tool errors the model can read and act on. */
function guard<A>(body: (args: A) => Promise<CallToolResult>): (args: A) => Promise<CallToolResult> {
  return async (args) => {
    try {
      return await body(args);
    } catch (error) {
      return { isError: true, content: [{ type: "text", text: (error as Error).message }] };
    }
  };
}

const project = z.string().describe("Project name under projects/, or absolute path to a folder with roblox-mcp.json");
const studio = z.string().optional().describe("Place name or id from studio_status; only needed when several Studio windows are open");
const path = z.string().describe('Dot path in the game, e.g. "Workspace.Map"');
const READ = { readOnlyHint: true, openWorldHint: false } as const;
const WRITE = { readOnlyHint: false, destructiveHint: false, openWorldHint: false } as const;

/**
 * Some models fill every optional field and send "" for "not given". Treat that as the field's default,
 * for every tool, instead of looking for a map, part or window named "".
 */
const register = server.registerTool.bind(server) as (name: string, config: unknown, handler: unknown) => unknown;
server.registerTool = ((name: string, config: { inputSchema?: Record<string, z.ZodType> }, handler: (args: Record<string, unknown>, extra: unknown) => unknown) => {
  const fields = config.inputSchema;
  if (!fields) return register(name, config, handler);
  return register(name, config, (args: Record<string, unknown>, extra: unknown) => {
    const given = { ...args };
    for (const [key, value] of Object.entries(given)) {
      const missing = value === "" ? fields[key]?.safeParse(undefined) : undefined;
      if (missing?.success) given[key] = missing.data;
    }
    return handler(given, extra);
  });
}) as typeof server.registerTool;

// ─── Guides ───────────────────────────────────────────────────────────────────

server.registerTool(
  "guide",
  {
    title: "Read a working guide",
    description: `Step-by-step instructions for one kind of work. Topics: ${guides.map((g) => `"${g.name}" (${g.description})`).join("; ")}`,
    inputSchema: {
      topic: z.enum(guides.map((g) => g.name) as [string, ...string[]]),
      part: z.string().optional().describe("One reference inside the guide; the guide lists its parts at the end"),
    },
    annotations: READ,
  },
  guard(async ({ topic, part }) => {
    const found = guides.find((g) => g.name === topic)!;
    // Some models fill every optional field, with "" or a made-up name. Refusing them would leave them without the guide.
    const named = part ? found.parts.get(part) : undefined;
    const note = part && named === undefined ? `(There is no part "${part}"; parts: ${[...found.parts.keys()].join(", ") || "none"}. This is the whole guide.)\n\n` : "";
    return { content: [{ type: "text", text: note + (named ?? found.text) }] };
  }),
);
for (const guide of guides) {
  server.registerPrompt(
    guide.name,
    { description: guide.description, argsSchema: { request: z.string().optional().describe("What you want made or checked") } },
    ({ request }) => ({
      messages: [{ role: "user", content: { type: "text", text: request ? `${guide.text}\n\n---\nRequest: ${request}` : guide.text } }],
    }),
  );
}

// ─── Project ──────────────────────────────────────────────────────────────────

server.registerTool(
  "project_create",
  {
    title: "Create a project",
    description: `Creates projects/<name> with a Rojo project, map layout, source folders and tests. Templates: ${(await listTemplates()).join(", ")}. Never overwrites.`,
    inputSchema: { name: z.string().describe("lowercase-with-dashes"), template: z.string().default("kosong") },
    annotations: WRITE,
  },
  guard(async ({ name, template }) => {
    const created = await createProject(name, template);
    return json({ created: created.dir, map: created.map, next: "edit the layout and src/, then project_check, then sync_start" });
  }),
);

server.registerTool(
  "kit_add",
  {
    title: "Add a skill's tested code to a project",
    description: `Copies the code and tests of one or more skills into src/ and tests/, with the skills they depend on. Files the project already has are kept and reported, never replaced. Skills with code: ${(await listKits()).join(", ")}. Read each skill's guide first: it lists the tags, remotes and settings the code expects. Template "lorong" shows all of them wired together.`,
    inputSchema: { project, skills: z.array(z.string()).min(1) },
    annotations: WRITE,
  },
  guard(async (args) => {
    const result = await addKit(await openProject(args.project), args.skills);
    return json({ ...result, next: "wire the modules in Main.server/Main.client as the guides show, then project_check" });
  }),
);

server.registerTool(
  "project_status",
  {
    title: "Status of tools, projects, sync and Studio",
    description: "Lists projects, toolchain versions, the running Rojo sync and connected Studio windows. Call this first when something does not work.",
    annotations: READ,
  },
  guard(async () => {
    const [tools, projects, studios] = await Promise.all([toolchain(), listProjects(), bridge.studios().catch((e: Error) => e.message)]);
    return json({ projects, sync: syncStatus(), studios, toolchain: tools, blender: (await findBlender()) ?? "not installed (optional): setup.ps1 -Blender ya" });
  }),
);

server.registerTool(
  "project_check",
  {
    title: "Run the full gate",
    description:
      "Runs map audit, format, lint, type check and tests, and reports every failure at once. `review` lists code that deserves a look (unchecked client input, data store calls without pcall); it does not fail the gate.",
    inputSchema: { project, format: z.boolean().default(false).describe("Reformat src/ and tests/ first") },
    annotations: WRITE,
  },
  guard(async (args) => {
    const target = await openProject(args.project);
    if (args.format) await formatProject(target);
    const result = await checkProject(target);
    return { ...json(result), isError: !result.ok };
  }),
);

server.registerTool(
  "project_build",
  {
    title: "Build the place file",
    description:
      "Runs the gate, then writes build/<name>.rbxl. Refuses when the gate fails. With preview_models it writes build/<name>-pratinjau.rbxl instead, which carries the built Blender models as raw data so a Studio playtest shows them before anything is uploaded; never publish that file.",
    inputSchema: { project, preview_models: z.boolean().default(false) },
    annotations: WRITE,
  },
  guard(async (args) => {
    const target = await openProject(args.project);
    const check = await checkProject(target);
    if (!check.ok) return { ...json({ built: false, failed: check.steps.filter((s) => !s.ok) }), isError: true };
    if (!args.preview_models) return json({ built: true, file: await buildPlace(target) });
    const previews = await writePreviews(target);
    return json({ built: true, file: await buildPlace(target, previews.folder), models: previews.models, note: "for Studio playtests only: do not publish this file" });
  }),
);

// ─── Sync ─────────────────────────────────────────────────────────────────────

server.registerTool(
  "sync_start",
  {
    title: "Start live sync to Studio",
    description:
      "Starts Rojo for a project and rebuilds the map on every layout change. A layout that fails its audit is held back, so Studio keeps the last good map. Then connect with the Rojo plugin in Studio. Replaces a running sync.",
    inputSchema: { project, port: z.number().int().min(1024).max(65535).optional() },
    annotations: WRITE,
  },
  guard(async (args) => json({ ...(await startSync(await openProject(args.project), args.port)), next: "in Studio: Plugins > Rojo > Connect" })),
);

server.registerTool(
  "sync_stop",
  { title: "Stop live sync", description: "Stops the Rojo server started by sync_start.", annotations: WRITE },
  guard(async () => json({ stopped: stopSync() })),
);

server.registerTool(
  "plugin_install",
  {
    title: "Install the Studio plugins",
    description: "Installs the roblox-mcp plugin (used by all studio_* tools) and the Rojo plugin into the local Studio plugins folder. Studio must be restarted to load them the first time.",
    annotations: { ...WRITE, idempotentHint: true },
  },
  guard(async () => {
    const mine = await run(tool("rojo"), ["build", join(ROOT, "plugin", "plugin.project.json"), "--plugin", "RobloxMcp.rbxm"], { cwd: ROOT });
    if (mine.code !== 0) throw new Error(plain(mine.stderr));
    const rojo = await run(tool("rojo"), ["plugin", "install"], { cwd: ROOT });
    if (rojo.code !== 0) throw new Error(plain(rojo.stderr));
    return json({ installed: ["RobloxMcp", "Rojo"], next: "restart Studio, open a place, allow the request to localhost" });
  }),
);

// ─── Map ──────────────────────────────────────────────────────────────────────

server.registerTool(
  "map_schema",
  {
    title: "Map layout format",
    description: "The layout JSON format: ground, roads, buildings from floor plans, ready-made pieces, free parts, and the rules the audit enforces. Read before writing a layout.",
    annotations: READ,
  },
  guard(async () => {
    const schema = await engine("map.schema");
    const text = guides.find((g) => g.name === "build-map")!.text;
    return { content: [{ type: "text", text: `${text}\n\n## Pieces\n${JSON.stringify(schema.pieces, null, 1)}\n\n## Materials\n${list<string>(schema.materials).join(", ")}` }] };
  }),
);

const summarise = (findings: Finding[], limit = 40) => ({
  total: findings.length,
  shown: findings.slice(0, limit),
});

server.registerTool(
  "map_build",
  {
    title: "Build and audit a map",
    description:
      "Turns a layout into parts and audits it: z-fighting, hairline gaps, duplicates, floating parts, rooms that cannot be reached, holes in the perimeter. Output is written only when everything passes; otherwise the previous map stays. `advice` lists what still makes a valid map look empty, dark or unfinished, with the place and what to add. `ready` is true only when nothing is wrong, no advice is left and the current map has been photographed; without Blender `note` says to look in Studio instead.",
    inputSchema: { project, map: z.string().optional().describe("Layout path inside the project; default is the one in roblox-mcp.json"), dryRun: z.boolean().default(false) },
    annotations: WRITE,
  },
  guard(async (args) => {
    const target = await openProject(args.project);
    const result = await buildMap(target, { map: args.map, write: !args.dryRun });
    const { findings, advice, ...rest } = result;
    if (!result.valid) return { ...json({ ready: false, ...rest, findings: summarise(findings), advice }), isError: true };
    const todo = args.dryRun ? ["build without dryRun"] : advice.length ? ["work through the advice, then map_photo"] : await photoTodo(target);
    const note = todo.length ? undefined : await photoNote();
    return json({ ready: todo.length === 0, ...rest, findings: summarise(findings), advice, todo, ...(note && { note }) });
  }),
);

server.registerTool(
  "map_preview",
  {
    title: "See the map from above",
    description: "Renders the layout as a plan image without Studio. North (-Z) is up, lines are 10 studs apart, brighter lines are x=0 and z=0, green is spawn, magenta marks places players must reach. Roofs hide what is under them; ceilings of floor-plan buildings are left out.",
    inputSchema: { project, map: z.string().optional() },
    annotations: READ,
  },
  guard(async (args) => {
    const target = await openProject(args.project);
    const map = args.map ?? target.map;
    if (!map) throw new Error("the project has no map; pass map");
    const raw = await engine("map.preview", { path: inside(target, map), models: await modelSizes(target) });
    const result = mapResult(raw);
    if (result.errors.length > 0) return { ...json({ errors: result.errors }), isError: true };
    const layout = JSON.parse(await readFile(inside(target, map), "utf8")) as { spawn: [number, number] };
    const marks = [
      ...list<{ x: number; z: number }>(raw.targets),
      { x: layout.spawn[0], z: layout.spawn[1], spawn: true },
    ];
    const plan = renderPlan(list<PreviewShape>(raw.shapes), marks);
    const content: Content = [
      { type: "image", data: plan.png.toString("base64"), mimeType: "image/png" },
      { type: "text", text: JSON.stringify({ bounds: plan.bounds, studsPerPixel: Number(plan.studsPerPixel.toFixed(3)), parts: result.parts, valid: result.valid }) },
    ];
    return { content };
  }),
);

server.registerTool(
  "map_photo",
  {
    title: "Photograph the map at player height",
    description:
      "Returns pictures of the map taken from inside every room, in front of the building and from the spawn, with its lights and the writing on its signs. No Studio needed. Each picture comes with measured brightness and a verdict. Look at every picture before saying a map is done: is the light readable, are walls bare, does something block the view, can signs be read, does the story show? Lights and text that scripts create while playing are not in the pictures. Takes 10 to 40 seconds; needs Blender.",
    inputSchema: {
      project,
      map: z.string().optional(),
      views: z.array(z.string()).optional().describe("Names of views to take again, e.g. after fixing one room. Default: rooms first, then outside, at most 8"),
      camera: z.object({ from: z.array(z.number()).length(3), to: z.array(z.number()).length(3) }).optional().describe("Your own camera position and target, in studs"),
      time: z.enum(["night", "dusk"]).default("night"),
    },
    annotations: WRITE,
  },
  guard(async (args) => {
    const { project: name, ...options } = args;
    const result = await photograph(await openProject(name), { ...options, width: 960 });
    const content: Content = [];
    for (const photo of result.photos) {
      const data = await readFile(photo.file);
      content.push(
        { type: "text", text: `${photo.name}: brightness ${photo.brightness}/255, ${photo.black}% black. ${photo.verdict}` },
        { type: "image", data: data.toString("base64"), mimeType: "image/jpeg" },
      );
    }
    content.push({ type: "text", text: JSON.stringify({ lights: result.lights, texts: result.texts, otherViews: result.otherViews, ...(result.importedMeshes && { importedMeshesShownAsBoxes: result.importedMeshes }) }) });
    return { content };
  }),
);

// ─── Assets ───────────────────────────────────────────────────────────────────

const file = z.string().describe("Absolute path to a .rbxm, .rbxmx, .rbxl or .rbxlx file");
async function assetPath(input: string): Promise<string> {
  if (!isAbsolute(input)) throw new Error("file must be an absolute path");
  if (!(await stat(input).catch(() => undefined))?.isFile()) throw new Error(`${input} does not exist`);
  return input;
}

server.registerTool(
  "asset_audit",
  {
    title: "Check a model or place file",
    description: "Reads a Roblox file without changing it: geometry faults, unanchored parts, and scripts that look like backdoors. Mesh shapes cannot be measured and are counted as not checked.",
    inputSchema: { file },
    annotations: READ,
  },
  guard(async (args) => {
    const raw = await engine("asset.audit", { path: await assetPath(args.file) });
    return json({ stats: raw.stats, counts: raw.counts, findings: summarise(list(raw.findings)), scripts: list<ScriptReport>(raw.scripts).slice(0, 40) });
  }),
);

server.registerTool(
  "asset_import",
  {
    title: "Import a model cleanly",
    description:
      "Copies a Roblox file into maps/imported with z-fighting, hairline gaps and duplicates repaired, parts anchored and all scripts removed. The original is untouched. Rojo syncs it to Workspace.Impor. Reports what could not be repaired.",
    inputSchema: {
      project,
      file,
      name: z.string().regex(/^[A-Za-z0-9_-]{0,60}$/).optional().describe("Name in the game; default is the file name"),
      anchor: z.boolean().default(true),
      keepScripts: z.boolean().default(false).describe("Only after reading every script; refused while a high-severity hit exists"),
    },
    annotations: WRITE,
  },
  guard(async (args) => {
    const target = await openProject(args.project);
    const source = await assetPath(args.file);
    if (args.keepScripts) {
      const audit = await engine("asset.audit", { path: source });
      const bad = list<ScriptReport>(audit.scripts).filter((s) => list<{ severity: string }>(s.hits).some((h) => h.severity === "high"));
      if (bad.length > 0) return { ...json({ refused: "scripts with high-severity hits", scripts: bad }), isError: true };
    }
    const name = args.name ?? basename(source, extname(source)).replace(/[^A-Za-z0-9_-]+/g, "_").slice(0, 60);
    const output = inside(target, join("maps", "imported", `${name}.rbxm`));
    if (await stat(output).catch(() => undefined)) throw new Error(`${output} already exists; pass another name`);
    const raw = await engine("asset.import", { path: source, output, anchor: args.anchor, scripts: args.keepScripts ? "keep" : "remove" });
    return json({ ...raw, remaining: summarise(list(raw.remaining), 20), scripts: list(raw.scripts), scriptsRemoved: list(raw.scriptsRemoved) });
  }),
);

// ─── Live Studio ──────────────────────────────────────────────────────────────

server.registerTool(
  "studio_status",
  { title: "Connected Studio windows", description: "Lists Studio windows connected through the roblox-mcp plugin.", annotations: READ },
  guard(async () => json({ studios: await bridge.studios() })),
);

server.registerTool(
  "studio_audit",
  {
    title: "Audit parts in the open place",
    description: "Checks the real parts in Studio for z-fighting, hairline gaps, duplicates and floating parts. Works on anything, however it was made.",
    inputSchema: {
      path, studio,
      floating: z.boolean().default(true),
      select: z.boolean().default(false).describe("Select the faulty parts in Studio"),
      limit: z.number().int().min(1).max(200).default(40),
    },
    annotations: READ,
  },
  guard(async ({ studio, ...args }) => json(await bridge.call("audit", args, 120_000, studio))),
);

server.registerTool(
  "studio_fix",
  {
    title: "Repair geometry in the open place",
    description: "Repairs z-fighting, hairline gaps and duplicates by moving faces about 0.05 studs, as one undo step, then audits again. Do not use on parts synced by Rojo: fix their layout instead, or the next sync undoes it.",
    inputSchema: { path, studio, dryRun: z.boolean().default(false) },
    annotations: { ...WRITE, destructiveHint: true },
  },
  guard(async ({ studio, ...args }) => json(await bridge.call("fix", args, 180_000, studio))),
);

const partSpec = z.object({
  name: z.string().optional(),
  shape: z.enum(["Block", "Wedge", "CornerWedge", "Cylinder", "Ball"]).optional().describe("Cylinder axis is local X. Wedge is tall at local +Z"),
  position: z.array(z.number()).length(3).describe("Centre [x, y, z]"),
  size: z.array(z.number()).length(3),
  rotation: z.array(z.number()).length(3).optional().describe("Degrees [x, y, z]"),
  color: z.string().regex(/^#[0-9a-fA-F]{6}$/).optional(),
  material: z.string().optional(),
  transparency: z.number().min(0).max(1).optional(),
  canCollide: z.boolean().optional(),
  castShadow: z.boolean().optional(),
  anchored: z.boolean().optional(),
  tags: z.array(z.string()).optional(),
});

server.registerTool(
  "studio_build",
  {
    title: "Place audited parts in Studio",
    description: "Adds parts to the open place all together or not at all. They are audited against each other and their surroundings first; if anything z-fights, leaves a hairline gap or floats, nothing is placed and the faults are returned.",
    inputSchema: {
      parts: z.array(partSpec).min(1).max(2000),
      parent: z.string().default("Workspace"),
      name: z.string().optional().describe("Group the parts in a Model with this name"),
      dryRun: z.boolean().default(false),
      allowFloating: z.boolean().default(false),
      force: z.boolean().default(false).describe("Place despite findings. Only when each one is intended"),
      studio,
    },
    annotations: WRITE,
  },
  guard(async ({ studio, ...args }) => {
    const result = (await bridge.call("build", args, 120_000, studio)) as { rejected?: boolean };
    return { ...json(result), isError: result.rejected === true };
  }),
);

// ─── Blender models ───────────────────────────────────────────────────────────

server.registerTool(
  "model_build",
  {
    title: "Build a Blender model",
    description: "Runs models/<name>.py in Blender without a window: builds the mesh, bakes colour, roughness, metalness and normal maps, checks it against Roblox limits and returns one picture with four views: three-quarter, front, close-up (the head of tall things), back. Look at all four before calling a model done. Needs Blender (optional part of setup.ps1). Read guide topic \"blender\" first.",
    inputSchema: {
      project,
      name: z.string().describe("File name in models/ without .py"),
      texture: z.union([z.literal(256), z.literal(512), z.literal(1024)]).default(512).describe("256 for things up to 2 studs, 512 up to 5, 1024 above"),
    },
    annotations: WRITE,
  },
  guard(async (args) => {
    const report = await buildModel(await openProject(args.project), args.name, args.texture);
    const photo = await readFile(join(report.folder, "preview.png"));
    const content: Content = [
      { type: "text", text: JSON.stringify(report, null, 1) },
      { type: "image", data: photo.toString("base64"), mimeType: "image/png" },
    ];
    return { content, isError: report.problems.length > 0 };
  }),
);

server.registerTool(
  "studio_model",
  {
    title: "Preview a Blender model in Studio",
    description: "Shows a built model in the open place, with its textures, without uploading anything. Place it with at/yaw, or use over to put it on top of every part-built thing it replaces and hide those parts. Not saved with the place.",
    inputSchema: {
      project,
      name: z.string(),
      clear: z.boolean().default(false).describe("Remove every preview and show the parts again"),
      at: z.array(z.number()).length(3).optional().describe("Where the model's floor centre goes"),
      yaw: z.number().default(0),
      over: z
        .object({ part: z.string().describe("Name of one part of the thing to replace"), at: z.array(z.number()).length(3).describe("Centre of that part in the model's own coordinates") })
        .optional(),
      path: z.string().default("Workspace").describe("Where to look for the parts to replace"),
      studio,
    },
    annotations: WRITE,
  },
  guard(async ({ studio, project: name, ...args }) => {
    if (args.clear) return json(await bridge.call("model", { clear: true }, 30_000, studio));
    const payload = await modelPayload(await openProject(name), args.name);
    return json(await bridge.call("model", { ...args, ...payload }, 120_000, studio));
  }),
);

server.registerTool(
  "studio_inspect",
  {
    title: "Measure a branch of the place",
    description: "Counts instances, parts, unanchored and far-away parts, lights with shadows and textures, and lists scripts that look like backdoors.",
    inputSchema: { path: z.string().default("Workspace"), studio },
    annotations: READ,
  },
  guard(async ({ studio, ...args }) => json(await bridge.call("inspect", args, 60_000, studio))),
);

server.registerTool(
  "studio_text",
  {
    title: "Find text that does not fit",
    description:
      "Measures every visible label, button and text box and reports text that runs off its sign or screen, out of its box, is cut off, or overlaps other text. Text written by scripts only exists while playing: start a playtest and use mode Client.",
    inputSchema: {
      mode: z.enum(["Edit", "Client"]).default("Edit"),
      path: z.string().optional().describe("Default: Workspace signs plus the player's or StarterGui interface"),
      studio,
    },
    annotations: READ,
  },
  guard(async ({ studio, mode, ...args }) => json(
      mode === "Client"
        ? await bridge.call("clientText", args, 60_000, studio, "Server")
        : await bridge.call("text", args, 60_000, studio),
    )),
);

server.registerTool(
  "studio_checkpoint",
  {
    title: "Save or restore part of the place",
    description: "Keeps a copy of one branch in Studio's memory before a risky change, and puts it back on request. Copies are lost when Studio closes.",
    inputSchema: { action: z.enum(["save", "restore", "list"]), name: z.string().default("default"), path: z.string().optional().describe("Needed for save"), studio },
    annotations: { ...WRITE, destructiveHint: true },
  },
  guard(async ({ studio, ...args }) => json(await bridge.call("checkpoint", args, 60_000, studio))),
);

server.registerTool(
  "studio_undo",
  { title: "Undo the last roblox-mcp change", description: "Undoes the last change only if this server made it.", inputSchema: { studio }, annotations: WRITE },
  guard(async ({ studio }) => json(await bridge.call("undo", {}, 30_000, studio))),
);

// ─── Judge ────────────────────────────────────────────────────────────────────

/** Rough limits for low-end phones; past them a map deserves profiling, not automatic failure. */
const BUDGET = { parts: 15_000, shadowLights: 12, textures: 150 };

server.registerTool(
  "quality_report",
  {
    title: "Judge a project",
    description: "Combines the gate, code review hints and, when Studio is connected, an audit of the live map. Returns blockers, warnings, and what this server cannot measure. Use it to decide what to improve next.",
    inputSchema: { project, path: z.string().default("Workspace").describe("Branch to audit in Studio"), studio },
    annotations: WRITE,
  },
  guard(async (args) => {
    const target = await openProject(args.project);
    const check = await checkProject(target);
    const blockers = check.steps.filter((s) => !s.ok).map((s) => ({ area: s.name, detail: s.detail }));
    const look = target.map && blockers.length === 0 ? await buildMap(target, { write: false }) : undefined;
    const warnings: { area: string; detail: string }[] = check.review.map((f) => ({ area: "code", detail: `${f.file}:${f.line} ${f.message}` }));
    if (look) for (const detail of [...look.advice, ...(await photoTodo(target)), ...[await photoNote() ?? []].flat()]) warnings.push({ area: "map look", detail });
    const measured = check.steps.filter((s) => !s.skipped).map((s) => `${s.name}: ${s.ok ? "pass" : "FAIL"}`);
    const notMeasured = check.steps.filter((s) => s.skipped).map((s) => `${s.name}: ${s.skipped}`);

    const connected = await bridge.studios().catch(() => []);
    if (connected.some((s) => s.mode === "Edit")) {
      const audit = (await bridge.call("audit", { path: args.path }, 120_000, args.studio)) as {
        parts: number; total: number; counts: Record<string, number>; meshesNotChecked: number;
      };
      const stats = (await bridge.call("inspect", { path: args.path }, 60_000, args.studio)) as {
        parts: number; unanchored: number; shadowLights: number; textures: number; suspiciousScripts: unknown;
      };
      const place = connected.filter((s) => s.mode === "Edit").map((s) => s.place).join(", ");
      const text = (await bridge.call("text", {}, 60_000, args.studio)) as { checked: number; total: number; findings: unknown };
      measured.push(`live text in edit mode: ${text.checked} labels, ${text.total} do not fit`);
      if (text.total > 0) blockers.push({ area: "text", detail: JSON.stringify(text.findings).slice(0, 2000) });
      measured.push(`live geometry of the open place "${args.studio ?? place}" (make sure it is this project): ${audit.parts} parts, ${audit.total} findings`);
      if (audit.total > 0) blockers.push({ area: "live geometry", detail: JSON.stringify(audit.counts) });
      if (audit.meshesNotChecked > 0) notMeasured.push(`shape of ${audit.meshesNotChecked} meshes: look at them in a screenshot`);
      const suspicious = list(stats.suspiciousScripts);
      if (suspicious.length > 0) blockers.push({ area: "scripts", detail: JSON.stringify(suspicious).slice(0, 2000) });
      if (stats.unanchored > 0) warnings.push({ area: "physics", detail: `${stats.unanchored} unanchored parts` });
      for (const key of ["parts", "shadowLights", "textures"] as const)
        if (stats[key] > BUDGET[key]) warnings.push({ area: "performance", detail: `${stats[key]} ${key}, more than ${BUDGET[key]}: profile on a low-end phone` });
    } else {
      notMeasured.push("live place: Studio is not connected");
    }
    notMeasured.push(
      "look and lighting: screenshot at player height with the Roblox Studio MCP",
      "text written by scripts: studio_text with mode Client during a playtest",
      "runtime errors and game flow: playtest and read the console with the Roblox Studio MCP",
      "fun, fear, difficulty, sound: needs a person",
    );
    return json({ verdict: blockers.length === 0 ? "no blockers in what was measured" : "blocked", blockers, warnings, measured, notMeasured });
  }),
);

// ─── Lifetime ─────────────────────────────────────────────────────────────────

const shutdown = () => {
  stopSync();
  process.exit(0);
};
process.on("SIGINT", shutdown);
process.on("SIGTERM", shutdown);
process.stdin.on("close", shutdown);
process.on("exit", () => void stopSync());

await server.connect(new StdioServerTransport());
// Studio should find the bridge as soon as a session starts, not on the first studio_* call.
// Retried so that this session takes over when the one owning the port ends.
const claim = () => bridge.start().catch((error: Error) => console.error(`[roblox-mcp] bridge: ${error.message}`));
await claim();
setInterval(claim, 3_000).unref();
