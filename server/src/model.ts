import { access, mkdir, readdir, readFile, rm, writeFile } from "node:fs/promises";
import { join } from "node:path";
import { promisify } from "node:util";
import { zstdCompress } from "node:zlib";
import { BLENDER_KIT, ROOT } from "./paths.ts";
import type { Project } from "./project.ts";
import { plain, run } from "./run.ts";

const pack = promisify(zstdCompress);
const NAME = /^[a-z][a-z0-9_-]{0,40}$/;

export interface ModelReport {
  triangles: number;
  vertices: number;
  /** Skeleton in Roblox axes, parents first. Absent for models that do not bend. */
  bones?: { name: string; parent: string | null; at: number[] }[];
  low: number[];
  high: number[];
  uvUsed: number;
  degenerate: number;
  problems: string[];
  texture: number;
}

export class BlenderMissing extends Error {
  constructor() {
    super(
      "Blender is not set up. It is optional: maps and parts work without it. Ask the user whether they want Blender models (about 400 MB, kept inside .tools), then run: .\\setup.ps1 -Blender ya",
    );
  }
}

/** The pinned copy from setup.ps1, or the program BLENDER_PATH points at. */
export async function findBlender(): Promise<string | undefined> {
  const names = process.platform === "win32" ? "blender.exe" : "blender";
  for (const file of [process.env.BLENDER_PATH, join(ROOT, ".tools", "blender", names)]) {
    if (file && (await access(file).then(() => true, () => false))) return file;
  }
  return undefined;
}

export const modelFolder = (project: Project, name: string): string => join(project.dir, "generated", "models", name);

export async function listModels(project: Project): Promise<string[]> {
  const files = await readdir(join(project.dir, "models")).catch(() => []);
  return files.filter((f) => f.endsWith(".py") && NAME.test(f.slice(0, -3))).map((f) => f.slice(0, -3)).sort();
}

export async function buildModel(project: Project, name: string, texture: number): Promise<ModelReport & { folder: string }> {
  if (!NAME.test(name)) throw new Error(`model name must be lowercase letters, digits, - or _: "${name}"`);
  const source = join(project.dir, "models", `${name}.py`);
  await access(source).catch(() => {
    throw new Error(`models/${name}.py does not exist in ${project.name}. Read guide topic "blender" for the format.`);
  });
  const blender = await findBlender();
  if (!blender) throw new BlenderMissing();
  const folder = modelFolder(project, name);
  // The first run on a graphics card compiles its kernels, which takes minutes; later runs take seconds.
  const result = await run(
    blender,
    ["-b", "--factory-startup", "--offline-mode", "--python-exit-code", "1", "--python", BLENDER_KIT, "--", source, folder, String(texture)],
    { cwd: project.dir, timeoutMs: 600_000 },
  );
  if (result.code !== 0) {
    const lines = plain(`${result.stdout}\n${result.stderr}`).split("\n");
    const trace = lines.findIndex((l) => l.startsWith("Traceback"));
    throw new Error(result.timedOut ? "Blender took longer than 10 minutes" : (trace >= 0 ? lines.slice(trace) : lines).slice(-25).join("\n"));
  }
  // Raw pixels are 16 MB per model at 1024; keep only the packed copy.
  const raw = join(folder, "textures.bin");
  await writeFile(`${raw}.zst`, await pack(await readFile(raw)));
  await rm(raw);
  return { ...(await readReport(project, name)), folder };
}

/** A built file as zstd, whether it was stored packed or not. */
async function packed(project: Project, name: string, file: string): Promise<string> {
  const path = join(modelFolder(project, name), file);
  const data = (await readFile(`${path}.zst`).catch(() => undefined)) ?? (await pack(await readFile(path)));
  return data.toString("base64");
}

export async function readReport(project: Project, name: string): Promise<ModelReport> {
  const text = await readFile(join(modelFolder(project, name), "report.json"), "utf8").catch(() => {
    throw new Error(`${name} has not been built yet; call model_build first`);
  });
  return JSON.parse(text);
}

/** Bounds of every built model, for the pieces "model", "wall_model" and "small_model" of a layout. */
export async function modelSizes(project: Project): Promise<Record<string, { low: number[]; high: number[] }>> {
  const names = await listModels(project);
  const reports = await Promise.all(names.map((n) => readReport(project, n).catch(() => undefined)));
  return Object.fromEntries(names.flatMap((n, i) => (reports[i] ? [[n, { low: reports[i]!.low, high: reports[i]!.high }]] : [])));
}

/** A StringValue holds at most 200,000 characters. */
const PIECE = 190_000;

/**
 * Every built model as files Rojo turns into StringValues, so a playtest can show them without an upload.
 * The client module ModelBlender (kit "blender") reads them back.
 */
export async function writePreviews(project: Project): Promise<{ folder: string; models: string[] }> {
  const folder = join(project.dir, "generated", "pratinjau");
  await rm(folder, { recursive: true, force: true });
  const models: string[] = [];
  for (const name of await listModels(project)) {
    const report = await readReport(project, name).catch(() => undefined);
    if (!report) continue;
    if (report.problems.length) throw new Error(`${name} has problems, fix them first: ${report.problems.join("; ")}`);
    const out = join(folder, name);
    await mkdir(out, { recursive: true });
    const save = async (file: string, prefix: string) => {
      const text = await packed(project, name, file);
      const count = Math.ceil(text.length / PIECE);
      await Promise.all(Array.from({ length: count }, (_, i) => writeFile(join(out, `${prefix}${i + 1}.txt`), text.slice(i * PIECE, (i + 1) * PIECE))));
      return count;
    };
    const [mesh, tekstur] = await Promise.all([save("mesh.bin", "mesh"), save("textures.bin", "tekstur")]);
    const tengah = report.low.map((v, i) => (v + (report.high[i] ?? v)) / 2);
    await writeFile(join(out, "info.json"), JSON.stringify({ mesh, tekstur, tengah, ukuran: report.texture, tulang: report.bones }));
    models.push(name);
  }
  if (!models.length) throw new Error("no model has been built yet; call model_build first");
  return { folder, models };
}

/** Mesh and textures, compressed for the Studio plugin. */
export async function modelPayload(project: Project, name: string): Promise<object> {
  const report = await readReport(project, name);
  if (report.problems.length) throw new Error(`${name} has problems, fix them first: ${report.problems.join("; ")}`);
  const [mesh, textures] = await Promise.all([packed(project, name, "mesh.bin"), packed(project, name, "textures.bin")]);
  return { name, mesh, textures, texture: report.texture, low: report.low, high: report.high, bones: report.bones };
}
