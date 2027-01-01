import assert from "node:assert/strict";
import { mkdir, mkdtemp, readdir, readFile, rm, stat, writeFile } from "node:fs/promises";
import { join } from "node:path";
import { after, before, test } from "node:test";
import { Client } from "@modelcontextprotocol/sdk/client/index.js";
import { StdioClientTransport } from "@modelcontextprotocol/sdk/client/stdio.js";
import { findBlender } from "../src/model.ts";
import { PROJECTS, ROOT, tool } from "../src/paths.ts";
import { run } from "../src/run.ts";

/** Real server, real protocol, real toolchain; only Studio is absent. */
const client = new Client({ name: "test", version: "1" });
const names = ["uji-kosong", "uji-horor", "uji-lorong-tes", "uji-foto"];
let temp = "";

async function call(name: string, args: object = {}) {
  const result = (await client.callTool({ name, arguments: args as Record<string, unknown> })) as {
    isError?: boolean; content: { type: string; text?: string; data?: string }[];
  };
  const text = result.content.find((c) => c.type === "text")?.text ?? "";
  const data = (() => { try { return JSON.parse(text); } catch { return text; } })();
  return { error: result.isError === true, data, text, content: result.content };
}

before(async () => {
  for (const n of names) await rm(join(PROJECTS, n), { recursive: true, force: true });
  temp = await mkdtemp(join(ROOT, "server", "test", ".tmp-"));
  await client.connect(new StdioClientTransport({
    command: "node", args: [join(ROOT, "server", "src", "index.ts")], env: { ...process.env, ROBLOX_MCP_PORT: "34981" } as Record<string, string>,
  }));
});
after(async () => {
  await client.close();
  for (const n of names) await rm(join(PROJECTS, n), { recursive: true, force: true });
  await rm(temp, { recursive: true, force: true });
});

test("tools and prompts are listed", async () => {
  const tools = (await client.listTools()).tools;
  assert.ok(tools.length >= 20);
  assert.ok(tools.every((t) => (t.description ?? "").length > 20));
  assert.equal((await client.listPrompts()).prompts.length, (await readdir(join(ROOT, "skills"))).length);
  assert.match((await call("guide", { topic: "judge" })).text, /quality_report/);
});

test("an optional field sent as an empty string counts as not given", async () => {
  const whole = (await call("guide", { topic: "judge" })).text;
  assert.equal((await call("guide", { topic: "judge", part: "" })).text, whole);
  const invented = await call("guide", { topic: "judge", part: "main" });
  assert.equal(invented.error, false);
  assert.ok(invented.text.endsWith(whole));
});

test("templates", { concurrency: true }, async (t) => {
  await Promise.all(([["uji-kosong", "kosong"], ["uji-horor", "horor"], ["uji-lorong-tes", "lorong"]] as const).map(([name, template]) =>
    t.test(`${template} passes its own gate and builds`, async () => {
      assert.equal((await call("project_create", { name, template })).error, false);
      const check = await call("project_check", { project: name });
      assert.equal(check.error, false, check.text);
      assert.ok(!check.data.review.some((r: { rule: string }) => r.rule === "lighting-migration"), check.text);
      const built = await call("project_build", { project: name });
      assert.equal(built.data.built, true, built.text);
      assert.ok((await stat(built.data.file)).size > 1000);
    })));
});

test("map_preview reads the default map when map is an empty string", async () => {
  const map = await call("map_preview", { project: "uji-horor", map: "" });
  assert.equal(map.error, false, map.text);
});

test("kit_add brings the skills it depends on and never replaces a file", async () => {
  const mine = join(PROJECTS, "uji-kosong", "src", "shared", "KatalogSuara.luau");
  await writeFile(mine, "return {}\n");
  const first = await call("kit_add", { project: "uji-kosong", skills: ["jumpscare"] });
  assert.deepEqual(first.data.skills, ["jumpscare", "sfx-vfx"], first.text);
  assert.deepEqual(first.data.kept, ["src/shared/KatalogSuara.luau"]);
  assert.ok(first.data.added.includes("src/client/Terkam.luau"));
  assert.equal(await readFile(mine, "utf8"), "return {}\n");
  const second = await call("kit_add", { project: "uji-kosong", skills: ["jumpscare"] });
  assert.deepEqual(second.data.added, []);
  assert.match((await call("kit_add", { project: "uji-kosong", skills: ["judge"] })).text, /no code to add/);
  for (const file of first.data.added) await rm(join(PROJECTS, "uji-kosong", file));
  await rm(mine);
});

test("every template lists exactly the skills whose files it carries", async () => {
  const kit = await call("kit_add", { project: "uji-lorong-tes", skills: JSON.parse(await readFile(join(ROOT, "templates", "lorong", "roblox-mcp.json"), "utf8")).kit });
  assert.deepEqual(kit.data.added, [], kit.text);
  assert.deepEqual(kit.data.kept, [], kit.text);
});

test("preview_models carries the template's ghost into a separate place", async () => {
  const built = await call("project_build", { project: "uji-lorong-tes", preview_models: true });
  assert.equal(built.data.built, true, built.text);
  assert.match(built.data.file, /-pratinjau\.rbxl$/);
  assert.equal(built.data.models.length, 6);
  assert.ok((await stat(built.data.file)).size > 5_000_000);
  assert.match((await call("project_build", { project: "uji-kosong", preview_models: true })).text, /no model has been built/);
});

test("a project whose lighting Studio would rewrite is pointed out", async () => {
  const path = join(PROJECTS, "uji-kosong", "default.project.json");
  const original = await readFile(path, "utf8");
  const json = JSON.parse(original);
  delete json.tree.Lighting.$properties.Technology;
  await writeFile(path, JSON.stringify(json, null, 2));
  const { data } = await call("project_check", { project: "uji-kosong" });
  await writeFile(path, original);
  assert.ok(data.review.some((r: { rule: string }) => r.rule === "lighting-migration"));
});

test("creating over an existing project is refused", async () => {
  assert.match((await call("project_create", { name: "uji-kosong" })).text, /already exists/);
  assert.match((await call("project_create", { name: "../x" })).text, /lowercase/);
});

test("a broken map is refused and the last good one stays", async () => {
  const dir = join(PROJECTS, "uji-kosong");
  const output = join(dir, "generated", "Map.model.json");
  const good = await readFile(output, "utf8");
  const layout = JSON.parse(await readFile(join(dir, "maps", "map.json"), "utf8"));
  layout.parts = [
    { name: "a", position: [10, 0.5, 10], size: [8, 1, 8] },
    { name: "b", position: [12, 0.5, 10], size: [8, 1, 8] },
  ];
  await writeFile(join(dir, "maps", "rusak.json"), JSON.stringify(layout));
  const result = await call("map_build", { project: "uji-kosong", map: "maps/rusak.json" });
  assert.equal(result.error, true);
  assert.ok(result.data.findings.shown.some((f: { kind: string }) => f.kind === "z-fight"));
  assert.equal(await readFile(output, "utf8"), good);
  assert.match((await call("map_build", { project: "uji-kosong", map: "../../package.json" })).text, /outside/);
});

test("sync serves the project, and holds back a map that fails", async () => {
  const dir = join(PROJECTS, "uji-kosong");
  const map = join(dir, "maps", "map.json");
  const output = join(dir, "generated", "Map.model.json");
  const original = await readFile(map, "utf8");
  const started = await call("sync_start", { project: "uji-kosong", port: 34982 });
  assert.equal(started.data.running, true, started.text);
  const served = await fetch("http://localhost:34982/api/rojo");
  assert.equal(served.status, 200);

  const recent = async (want: RegExp) => {
    for (let i = 0; i < 50; i++) {
      const line = ((await call("project_status")).data.sync.recent as string[]).findLast((l) => l.startsWith("map "));
      if (line && want.test(line)) return line;
      await new Promise((r) => setTimeout(r, 100));
    }
    throw new Error(`sync never reported ${want}`);
  };
  const before = await readFile(output, "utf8");
  const layout = JSON.parse(original);
  await writeFile(map, JSON.stringify({ ...layout, parts: [{ name: "melayang", position: [0, 30, 20], size: [2, 2, 2] }] }));
  await recent(/REJECTED/);
  assert.equal(await readFile(output, "utf8"), before);
  await writeFile(map, JSON.stringify({ ...layout, parts: [{ name: "batu", position: [0, 1, 20], size: [2, 2, 2] }] }));
  await recent(/rebuilt/);
  assert.notEqual(await readFile(output, "utf8"), before);
  await writeFile(map, original);
  assert.equal((await call("sync_stop")).data.stopped, true);
  await assert.rejects(fetch("http://localhost:34982/api/rojo"));
});

test("preview returns an image", async () => {
  const preview = await call("map_preview", { project: "uji-horor" });
  assert.equal(preview.content[0]?.type, "image");
  assert.ok(preview.content[0]!.data!.length > 5000);
});

test("without Blender a finished map is ready, with a note to look in Studio", { skip: Boolean(await findBlender()) && "Blender is installed" }, async () => {
  const guide = (await call("guide", { topic: "build-map", part: "contoh-ruangan" })).text;
  await call("project_create", { name: "uji-foto", template: "kosong" });
  await writeFile(join(PROJECTS, "uji-foto", "maps", "map.json"), /```json\n([\s\S]*?)```/.exec(guide)![1]!);
  const built = await call("map_build", { project: "uji-foto" });
  assert.deepEqual([built.data.ready, built.data.todo], [true, []], built.text);
  assert.match(built.data.note, /Studio/);
});

test("a map becomes ready only after its advice is handled and the current version is photographed", { skip: !(await findBlender()) && "Blender is not installed" }, async () => {
  const dir = join(PROJECTS, "uji-foto");
  await call("project_create", { name: "uji-foto", template: "kosong" });
  const guide = (await call("guide", { topic: "build-map", part: "contoh-ruangan" })).text;
  const layout = JSON.parse(/```json\n([\s\S]*?)```/.exec(guide)![1]!);
  // A model that was never built is refused with the way to fix it.
  const map = join(dir, "maps", "map.json");
  await writeFile(map, JSON.stringify({ ...layout, pieces: [...layout.pieces, { type: "small_model", model: "kotak", at: [-4.7, 1] }] }));
  assert.match((await call("map_build", { project: "uji-foto" })).text, /model_build/);
  await mkdir(join(dir, "models"), { recursive: true });
  await writeFile(join(dir, "models", "kotak.py"), 'def build(kit):\n    kit.box("Kotak", -0.3, 0, -0.2, 0.3, 0.4, 0.2, kit.wood("#5a3d24"))\n');
  assert.equal((await call("model_build", { project: "uji-foto", name: "kotak", texture: 256 })).error, false);
  const first = await call("map_build", { project: "uji-foto" });
  assert.deepEqual([first.data.valid, first.data.advice, first.data.ready], [true, [], false], first.text);
  assert.match(first.data.todo[0], /map_photo/);
  const photos = await call("map_photo", { project: "uji-foto" });
  assert.equal(photos.content.filter((c) => c.type === "image").length >= 4, true, photos.text);
  assert.match(photos.text, /brightness \d+/);
  assert.equal((await call("map_build", { project: "uji-foto" })).data.ready, true);
  assert.match((await call("map_photo", { project: "uji-foto", views: ["pos/gudang"] })).text, /pos\/loket/);
  const photographed = await readFile(map, "utf8");
  await writeFile(map, JSON.stringify({ ...layout, seed: 12 }));
  assert.equal((await call("map_build", { project: "uji-foto" })).data.ready, false);
  // A second layout has its own photos, and the first one's are still there afterwards.
  await writeFile(join(dir, "maps", "lain.json"), JSON.stringify({ ...layout, seed: 13 }));
  const other = { project: "uji-foto", map: "maps/lain.json" };
  assert.equal((await call("map_build", other)).data.ready, false);
  await call("map_photo", other);
  assert.equal((await call("map_build", other)).data.ready, true);
  await writeFile(map, photographed);
  assert.equal((await call("map_build", { project: "uji-foto" })).data.ready, true);
  // An imported asset changes what the map looks like, so the old photos no longer count.
  const source = join(temp, "foto.rbxm");
  assert.equal((await run(tool("lune"), ["run", join(ROOT, "server", "test", "make-dirty.luau"), source], { cwd: ROOT })).code, 0);
  assert.equal((await call("asset_import", { project: "uji-foto", file: source })).error, false);
  assert.equal((await call("map_build", { project: "uji-foto" })).data.ready, false);
  const withAsset = await call("map_photo", { project: "uji-foto" });
  assert.equal(withAsset.error, false, withAsset.text);
  assert.equal((await call("map_build", { project: "uji-foto" })).data.ready, true);
});

test("import repairs geometry and removes the backdoor", async () => {
  const source = join(temp, "kotor.rbxm");
  const made = await run(tool("lune"), ["run", join(ROOT, "server", "test", "make-dirty.luau"), source], { cwd: ROOT });
  assert.equal(made.code, 0, made.stderr);
  const audit = await call("asset_audit", { file: source });
  assert.equal(audit.data.counts.duplikat, 1);
  assert.ok(audit.data.counts["z-fight"] >= 1);
  assert.equal(audit.data.scripts[0].hits[0].rule, "remote-require");

  const original = await readFile(source);
  const refused = await call("asset_import", { project: "uji-kosong", file: source, keepScripts: true });
  assert.equal(refused.error, true);
  const imported = await call("asset_import", { project: "uji-kosong", file: source });
  assert.equal(imported.error, false, imported.text);
  assert.equal(imported.data.remaining.total, 0, imported.text);
  assert.equal(imported.data.scriptsRemoved.length, 1);
  assert.deepEqual(await readFile(source), original);
  const again = await call("asset_audit", { file: imported.data.output });
  assert.equal(again.data.scripts.length, 0);
  assert.equal(again.data.stats.unanchored, 0);
});

test("studio tools explain what to do when Studio is absent", async () => {
  const result = await call("studio_audit", { path: "Workspace" });
  assert.equal(result.error, true);
  assert.match(result.text, /plugin_install/);
});

test("quality_report never calls unmeasured things good", async () => {
  const report = await call("quality_report", { project: "uji-horor" });
  assert.deepEqual(report.data.blockers, [], report.text);
  assert.ok(report.data.notMeasured.some((n: string) => n.includes("Studio is not connected")));
  assert.ok(report.data.notMeasured.some((n: string) => n.includes("needs a person")));
});
