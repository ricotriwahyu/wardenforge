import { createHash } from "node:crypto";
import { access, mkdir, readdir, readFile, writeFile } from "node:fs/promises";
import { join } from "node:path";
import { engine, list } from "./engine.ts";
import { BlenderMissing, findBlender, listModels, modelFolder, modelSizes } from "./model.ts";
import { BLENDER_PHOTO } from "./paths.ts";
import { inside, type Project } from "./project.ts";
import { plain, run } from "./run.ts";

export interface View {
  name: string;
  from: number[];
  to: number[];
  fov: number;
  needs?: string[];
}

export interface Photo {
  name: string;
  file: string;
  /** Mean brightness 0-255, and percent of the picture that is black or burnt out. */
  brightness: number;
  black: number;
  burnt: number;
  verdict: string;
}

interface Record_ {
  hash: string;
  /** Every view of a room; each has to be looked at once. */
  rooms?: string[];
  photos: Photo[];
}

const MOST = 8;
/** Maps whose photos are remembered, newest first. */
const MAPS = 6;
const record = (project: Project): string => join(project.dir, "build", "map-photos.json");

async function imported(project: Project): Promise<string[]> {
  const folder = join(project.dir, "maps", "imported");
  const files = await readdir(folder).catch(() => []);
  return files.filter((f) => /\.(model\.json|rbxmx?)$/i.test(f)).sort().map((f) => join(folder, f));
}

/** Built Blender models by name. */
async function meshes(project: Project): Promise<Record<string, string>> {
  const files = (await listModels(project)).map((n) => [n, join(modelFolder(project, n), `${n}.glb`)] as const);
  const there = await Promise.all(files.map(([, f]) => access(f).then(() => true, () => false)));
  return Object.fromEntries(files.filter((_, i) => there[i]));
}

/** Fingerprint of everything a photo shows, so photos of an older map are recognised as old. */
async function fingerprint(project: Project, map: string): Promise<string> {
  const hash = createHash("sha256");
  for (const file of [map, ...(await imported(project))]) hash.update(await readFile(file));
  for (const file of Object.values(await meshes(project))) hash.update(await readFile(file));
  return hash.digest("hex");
}

/** Inside, a photo must be readable first; dark comes from contrast, not from everything being dark. */
export function judge(name: string, brightness: number, black: number, burnt: number, mood?: string, needs: string[] = []): string {
  const room = name.includes("/");
  const limit = room && mood === "horror" ? 90 : 135;
  if (brightness < (room ? 32 : 14)) return "TOO DARK: things cannot be made out. Raise light brightness or range, add a second light, or paint the walls lighter, then photograph again";
  if (black > (room ? 45 : 70)) return "TOO DARK in large areas: add a small light (lantern, desk_lamp, wall_lamp) where the picture is black";
  if (brightness > limit || burnt > 12) {
    // A number to start from; otherwise small steps cost many rounds.
    const factor = Math.max(0.2, Math.min(0.9, (limit * 0.72) / brightness) ** 1.6).toFixed(2);
    return `TOO BRIGHT${mood === "horror" ? " for horror" : ""}: flat and without shadow. Multiply the brightness of every light in it by about ${factor}, or remove lamps and keep one warm pool of light`;
  }
  if (needs.length) return `light is fine; now find these in the picture: ${needs.join(", ")}. What you cannot see, a player will not see either: move it. Then name the worst thing in the picture and fix it`;
  return "light is fine; now look at the picture for empty walls, blocked views, unreadable signs and things that look wrong";
}

export async function photograph(
  project: Project,
  options: { map?: string; views?: string[]; camera?: { from: number[]; to: number[] }; time: "night" | "dusk"; width: number },
): Promise<{ photos: Photo[]; otherViews: string[]; lights: number; texts: number; importedMeshes: number }> {
  const map = options.map ?? project.map;
  if (!map) throw new Error("the project has no map; pass map");
  const blender = await findBlender();
  if (!blender) throw new BlenderMissing();
  const folder = join(project.dir, "build", "photos");
  await mkdir(folder, { recursive: true });
  const model = join(folder, "map.model.json");
  const raw = await engine("map.views", { path: inside(project, map), output: model, models: await modelSizes(project) });
  const errors = list<string>(raw.errors);
  if (errors.length) throw new Error(`the layout has errors, fix them first:\n${errors.join("\n")}`);
  const all = list<View>(raw.views);
  const mood = raw.mood as string | undefined;

  let chosen: View[];
  if (options.camera) chosen = [{ name: "custom", ...options.camera, fov: 70 }];
  else if (options.views?.length) {
    const unknown = options.views.filter((v) => !all.some((a) => a.name === v));
    if (unknown.length) throw new Error(`no view ${unknown.join(", ")}. Views: ${all.map((v) => v.name).join(", ")}`);
    chosen = all.filter((v) => options.views!.includes(v.name)).slice(0, MOST);
  } else {
    // Rooms first, but always one look at the outside when there is one.
    const rooms = all.filter((v) => v.name.includes("/")), outside = all.filter((v) => !v.name.includes("/"));
    const out = outside.slice(0, 2);
    chosen = [...rooms.slice(0, MOST - out.length), ...out];
  }

  const stamp = Date.now().toString(36);
  const assets = await imported(project), binary = assets.filter((f) => !f.endsWith(".json"));
  const tree = join(folder, "imported.model.json");
  const importedMeshes = binary.length ? Number((await engine("asset.tree", { paths: binary, output: tree })).meshes) : 0;
  const request = {
    maps: [model, ...assets.filter((f) => f.endsWith(".json")), ...(binary.length ? [tree] : [])],
    models: await meshes(project),
    views: chosen.map((v, i) => ({ ...v, file: join(folder, `${stamp}-${i}.jpg`) })),
    width: options.width,
    height: Math.round((options.width * 9) / 16),
    time: options.time,
  };
  const file = join(folder, `${stamp}.json`);
  await writeFile(file, JSON.stringify(request));
  const result = await run(
    blender,
    ["-b", "--factory-startup", "--offline-mode", "--python-exit-code", "1", "--python", BLENDER_PHOTO, "--", file],
    { cwd: project.dir, timeoutMs: 600_000 },
  );
  const answer = /^FOTO (.+)$/m.exec(result.stdout)?.[1];
  if (!answer) throw new Error(result.timedOut ? "Blender took longer than 10 minutes" : plain(`${result.stdout}\n${result.stderr}`).split("\n").slice(-15).join("\n"));
  const { photos, lights, texts } = JSON.parse(answer) as { photos: Omit<Photo, "file" | "verdict">[]; lights: number; texts: number };
  const done = photos.map((p, i): Photo => ({ ...p, file: request.views[i]!.file, verdict: judge(p.name, p.brightness, p.black, p.burnt, mood, list<string>(request.views[i]!.needs)) }));

  if (!options.camera) {
    const hash = await fingerprint(project, model);
    const records = await seen(project);
    const kept = records.find((r) => r.hash === hash)?.photos.filter((p) => !done.some((d) => d.name === p.name)) ?? [];
    const now: Record_ = { hash, rooms: all.map((v) => v.name).filter((n) => n.includes("/")), photos: [...kept, ...done] };
    await writeFile(record(project), JSON.stringify([now, ...records.filter((r) => r.hash !== hash)].slice(0, MAPS)));
  }
  return { photos: done, otherViews: all.map((v) => v.name).filter((n) => !chosen.some((c) => c.name === n)), lights, texts, importedMeshes };
}

/** The photos of each map, found by the map's fingerprint. */
const seen = (project: Project): Promise<Record_[]> => readFile(record(project), "utf8").then((t) => [JSON.parse(t)].flat(), () => []);

/** Said instead of a todo when nothing here can take the pictures, because no call could ever clear it. */
export async function photoNote(): Promise<string | undefined> {
  return (await findBlender()) ? undefined : "nobody has seen this map yet: look at every room at player height in Studio. map_photo would do it, but Blender is not installed";
}

/** What is still to be looked at before the map counts as finished. */
export async function photoTodo(project: Project): Promise<string[]> {
  if (!(await findBlender())) return [];
  const output = inside(project, project.mapOutput);
  const hash = await fingerprint(project, output).catch(() => undefined);
  const last = (await seen(project)).find((r) => r.hash === hash);
  if (!last) return ["call map_photo and look at the pictures: the map has changed since the last ones, or there are none"];
  const unseen = (last.rooms ?? []).filter((n) => !last.photos.some((p) => p.name === n));
  return [
    ...(unseen.length ? [`not photographed yet: call map_photo with views ${JSON.stringify(unseen)}`] : []),
    ...last.photos.filter((p) => p.verdict.startsWith("TOO")).map((p) => `${p.name}: ${p.verdict}`),
  ];
}
