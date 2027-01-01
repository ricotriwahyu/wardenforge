import { cp, mkdir, readdir, readFile, rm, stat, writeFile } from "node:fs/promises";
import { basename, isAbsolute, join, relative, resolve } from "node:path";
import { codeAudit, type CodeFinding } from "./codeAudit.ts";
import { addKit } from "./kit.ts";
import { engine, mapResult, type MapResult } from "./engine.ts";
import { modelSizes } from "./model.ts";
import { CACHE, PROJECTS, ROOT, TEMPLATES, tool } from "./paths.ts";
import { plain, run } from "./run.ts";

export interface Project {
  dir: string;
  name: string;
  rojo: string;
  map?: string;
  mapOutput: string;
  tests?: string;
}

export const CONFIG = "roblox-mcp.json";

const exists = (path: string): Promise<boolean> => stat(path).then(() => true, () => false);

/** Resolves a path inside the project and refuses anything that escapes it. */
export function inside(project: Project, path: string): string {
  const full = resolve(project.dir, path);
  const rel = relative(project.dir, full);
  if (rel.startsWith("..") || isAbsolute(rel)) throw new Error(`${path} is outside the project ${project.dir}`);
  return full;
}

/** Accepts a project name under projects/ or any path to a folder with roblox-mcp.json. */
export async function openProject(ref: string): Promise<Project> {
  const dir = isAbsolute(ref) ? resolve(ref) : join(PROJECTS, ref);
  let raw: Partial<Project>;
  try {
    raw = JSON.parse(await readFile(join(dir, CONFIG), "utf8"));
  } catch (error) {
    if ((error as NodeJS.ErrnoException).code !== "ENOENT") throw new Error(`${join(dir, CONFIG)}: ${(error as Error).message}`);
    const names = await listProjects();
    throw new Error(`no project at ${dir}. Existing: ${names.join(", ") || "none"}. Create one with project_create.`);
  }
  return {
    dir,
    name: raw.name ?? basename(dir),
    rojo: raw.rojo ?? "default.project.json",
    map: raw.map,
    mapOutput: raw.mapOutput ?? "generated/Map.model.json",
    tests: raw.tests,
  };
}

export async function listProjects(): Promise<string[]> {
  const entries = await readdir(PROJECTS, { withFileTypes: true }).catch(() => []);
  const names = await Promise.all(
    entries.filter((e) => e.isDirectory()).map(async (e) => ((await exists(join(PROJECTS, e.name, CONFIG))) ? e.name : undefined)),
  );
  return names.filter((n) => n !== undefined);
}

export async function listTemplates(): Promise<string[]> {
  const entries = await readdir(TEMPLATES, { withFileTypes: true });
  return entries.filter((e) => e.isDirectory() && !e.name.startsWith("_")).map((e) => e.name);
}

export async function createProject(name: string, template: string): Promise<Project> {
  if (!/^[a-z0-9][a-z0-9-]{0,48}$/.test(name)) throw new Error("name: lowercase letters, digits and dashes, e.g. rumah-sakit-tua");
  const templates = await listTemplates();
  if (!templates.includes(template)) throw new Error(`template "${template}" does not exist. Options: ${templates.join(", ")}`);
  const dir = join(PROJECTS, name);
  if (await exists(dir)) throw new Error(`${dir} already exists; nothing was changed`);
  await mkdir(PROJECTS, { recursive: true });
  await cp(join(TEMPLATES, "_common"), dir, { recursive: true });
  await cp(join(TEMPLATES, template), dir, { recursive: true });
  await mkdir(join(dir, "maps", "imported"), { recursive: true });
  let kit: string[] = [];
  for (const file of [CONFIG, "default.project.json"]) {
    const path = join(dir, file);
    const { kit: wanted, ...json } = JSON.parse(await readFile(path, "utf8"));
    if (wanted) kit = wanted;
    await writeFile(path, JSON.stringify({ ...json, name }, null, 2) + "\n");
  }
  const project = await openProject(name);
  // A template lists the skills it is made of instead of carrying a copy of their code that could drift.
  if (kit.length > 0) await addKit(project, kit);
  return project;
}

export async function buildMap(project: Project, options: { map?: string; write: boolean }): Promise<MapResult & { path: string }> {
  const map = options.map ?? project.map;
  if (!map) throw new Error(`${CONFIG} has no "map"; pass the layout path`);
  const path = inside(project, map);
  const output = inside(project, project.mapOutput);
  if (options.write) await mkdir(join(output, ".."), { recursive: true });
  return { ...mapResult(await engine("map.build", { path, models: await modelSizes(project), output: options.write ? output : undefined })), path };
}

export interface Step {
  name: string;
  ok: boolean;
  /** Set when the step could not run; it is neither passed nor failed. */
  skipped?: string;
  detail: string;
}

export interface CheckResult {
  ok: boolean;
  steps: Step[];
  review: CodeFinding[];
}

const clip = (text: string, max = 6000): string => (text.length > max ? `${text.slice(0, max)}\n… ${text.length - max} more characters` : text);

async function command(name: string, project: Project, file: string, args: string[]): Promise<Step> {
  const result = await run(file, args, { cwd: project.dir });
  const detail = result.timedOut ? "timed out" : plain(`${result.stdout}\n${result.stderr}`);
  return { name, ok: result.code === 0 && !result.timedOut, detail: clip(detail) };
}

async function types(project: Project, folders: string[]): Promise<Step> {
  const sourcemap = join("build", "sourcemap.json");
  await mkdir(join(project.dir, "build"), { recursive: true });
  const map = await command("types", project, tool("rojo"), ["sourcemap", project.rojo, "-o", sourcemap]);
  if (!map.ok) return map;
  const step = await command("types", project, tool("luau-lsp"), [
    "analyze",
    `--definitions=@roblox=${join(CACHE, "globalTypes.d.luau")}`,
    `--sourcemap=${sourcemap}`,
    "--base-luaurc=.luaurc",
    ...folders,
  ]);
  step.detail = step.detail.split("\n").filter((line) => !/^\[(INFO|WARN)\]/.test(line)).join("\n");
  return step;
}

async function hasLuau(dir: string): Promise<boolean> {
  const files = await readdir(dir, { recursive: true }).catch(() => []);
  return files.some((file) => file.endsWith(".luau") || file.endsWith(".lua"));
}

/** The full gate: map, format, lint, types, tests. Every step runs even if another fails. */
/**
 * Studio treats a place without Lighting.Technology as an old one and rewrites Brightness, ExposureCompensation and
 * LightingStyle while opening it, so the game does not look the way the project file says.
 */
async function lightingReview(project: Project): Promise<CodeFinding[]> {
  const text = await readFile(join(project.dir, project.rojo), "utf8").catch(() => "{}");
  const lighting = (() => { try { return JSON.parse(text).tree?.Lighting?.$properties; } catch { return undefined; } })();
  if (!lighting || lighting.Technology !== undefined) return [];
  const line = text.slice(0, text.indexOf('"Lighting"')).split("\n").length;
  return [{
    file: project.rojo, line, rule: "lighting-migration",
    message: 'Lighting has no "Technology": Studio will silently change Brightness, ExposureCompensation and LightingStyle on open. Add "Technology": "Future" and "PrioritizeLightingQuality": true.',
  }];
}

export async function checkProject(project: Project): Promise<CheckResult> {
  // The map comes first: Rojo needs its output to resolve the project tree.
  const mapStep: Step = project.map
    ? await buildMap(project, { write: true }).then(
        (map) => ({
          name: "map",
          ok: map.valid,
          detail: map.valid
            ? `${map.parts} parts, ${map.reachable} stud² walkable, 0 findings`
            : clip([...map.errors, ...map.problems, ...map.findings.map((f) => `${f.kind}: ${f.message}`)].join("\n")),
        }),
        (error: Error) => ({ name: "map", ok: false, detail: error.message }),
      )
    : { name: "map", ok: true, skipped: `no "map" in ${CONFIG}`, detail: "" };

  const code = (await hasLuau(join(project.dir, "src"))) ? ["src"] : [];
  const withTests = (await hasLuau(join(project.dir, "tests"))) ? [...code, "tests"] : code;
  const skip = (name: string): Step => ({ name, ok: true, skipped: "no Luau files in src/", detail: "" });
  const steps = await Promise.all([
    withTests.length ? command("format", project, tool("stylua"), ["--check", ...withTests]) : skip("format"),
    code.length ? command("lint", project, tool("selene"), code) : skip("lint"),
    code.length ? types(project, code) : skip("types"),
    project.tests
      ? command("tests", project, tool("lune"), ["run", project.tests])
      : { name: "tests", ok: true, skipped: `no "tests" in ${CONFIG}`, detail: "" },
  ]);
  const all = [mapStep, ...steps];
  const review = [...(await lightingReview(project)), ...(await codeAudit(join(project.dir, "src")))];
  return { ok: all.every((s) => s.ok), steps: all, review };
}

export async function formatProject(project: Project): Promise<void> {
  await run(tool("stylua"), ["src", "tests"], { cwd: project.dir });
}

/**
 * `previews`: folder of Blender models to carry inside the place for playtests in Studio. That place gets
 * its own name, so a file full of raw preview data is never mistaken for the one to publish.
 */
export async function buildPlace(project: Project, previews?: string): Promise<string> {
  const output = join(project.dir, "build", `${basename(project.dir)}${previews ? "-pratinjau" : ""}.rbxl`);
  await mkdir(join(project.dir, "build"), { recursive: true });
  let source = project.rojo;
  if (previews) {
    const tree = JSON.parse(await readFile(join(project.dir, project.rojo), "utf8"));
    // Preview data only: a playtest must never fetch, or re-pack and upload, assets of the account.
    const { ModelBlender: _uploaded, ...rest } = tree.tree.ReplicatedStorage ?? {};
    tree.tree.ReplicatedStorage = { ...rest, PratinjauModel: { $path: relative(project.dir, previews).replaceAll("\\", "/") } };
    source = "pratinjau.project.json";
    await writeFile(join(project.dir, source), JSON.stringify(tree));
  }
  const result = await run(tool("rojo"), ["build", source, "-o", output], { cwd: project.dir });
  if (previews) await rm(join(project.dir, source), { force: true });
  if (result.code !== 0) throw new Error(plain(result.stderr || result.stdout));
  return output;
}

export async function toolchain(): Promise<{ name: string; wanted: string; installed: boolean }[]> {
  const manifest = JSON.parse(await readFile(join(ROOT, "toolchain.json"), "utf8")) as { tools: { name: string; version: string }[] };
  return Promise.all(manifest.tools.map(async (t) => ({ name: t.name, wanted: t.version, installed: await exists(tool(t.name)) })));
}
