import assert from "node:assert/strict";
import { access, readdir, readFile } from "node:fs/promises";
import { join } from "node:path";
import { inflateSync } from "node:zlib";
import { test } from "node:test";
import { auditSource } from "../src/codeAudit.ts";
import { engine, mapResult } from "../src/engine.ts";
import { loadGuides } from "../src/guides.ts";
import { renderPlan } from "../src/preview.ts";
import { ROOT, SKILLS } from "../src/paths.ts";
import { judge } from "../src/photo.ts";
import { inside } from "../src/project.ts";

const rules = (source: string) => auditSource("x.luau", source).map((f) => f.rule);

test("remote handlers without type checks are flagged", () => {
  assert.deepEqual(rules("E.OnServerEvent:Connect(function(player, amount)\n\tgive(player, amount)\nend)"), ["remote-input"]);
  assert.deepEqual(rules('E.OnServerEvent:Connect(function(player, on)\n\tif type(on) ~= "boolean" then return end\nend)'), []);
  assert.deepEqual(rules("E.OnServerEvent:Connect(function(player)\n\tjump(player)\nend)"), []);
});

test("data store calls and frozen loops are flagged, comments are not", () => {
  assert.deepEqual(rules("store:SetAsync(key, 1)"), ["datastore-pcall"]);
  assert.deepEqual(rules("pcall(function()\n\tstore:SetAsync(key, 1)\nend)"), []);
  assert.deepEqual(rules("while true do\n\tx += 1\nend"), ["busy-loop"]);
  assert.deepEqual(rules("while true do\n\ttask.wait()\nend"), []);
  assert.deepEqual(rules("-- store:SetAsync(key, 1)\n--[[ while true do\nend ]]"), []);
});

test("text that may run off its sign is flagged", () => {
  assert.deepEqual(rules('local l = Instance.new("TextLabel")\nl.TextSize = 27\nl.Parent = p'), ["text-overflow"]);
  assert.deepEqual(rules('local l = Instance.new("TextLabel")\nl.TextWrapped = true\nl.Parent = p'), []);
});

test("the layout example in the guide builds without findings", async () => {
  const text = (await loadGuides()).find((g) => g.name === "build-map")!.text;
  const layout = JSON.parse(/```json\n([\s\S]*?)```/.exec(text)![1]!);
  const result = mapResult(await engine("map.build", { layout }));
  assert.ok(result.advice.every((a) => /^(empty|bare|facade|horizon|small|clean|missing|stretch|silent|yard):/.test(a)), result.advice.join("\n"));
  assert.deepEqual({ ...result, parts: 0, reachable: 0, advice: [] }, { valid: true, errors: [], findings: [], problems: [], advice: [], parts: 0, reachable: 0, written: false });
});

test("the full example leaves no advice, the short one only asks for more things", async () => {
  const guide = (await loadGuides()).find((g) => g.name === "build-map")!;
  const layout = JSON.parse(/```json\n([\s\S]*?)```/.exec(guide.parts.get("contoh-ruangan")!)![1]!);
  const result = mapResult(await engine("map.build", { layout }));
  assert.deepEqual([result.valid, result.errors, result.findings, result.problems, result.advice], [true, [], [], [], []]);
});

test("paths cannot leave the project", () => {
  const project = { dir: process.cwd(), name: "x", rojo: "", mapOutput: "" };
  assert.throws(() => inside(project, "../secret.json"), /outside/);
  assert.throws(() => inside(project, process.platform === "win32" ? "C:/Windows/x" : "/etc/x"), /outside/);
  assert.ok(inside(project, "maps/map.json").endsWith("map.json"));
});

test("plan image is a valid PNG with the shape where it belongs", () => {
  const square = (x: number, z: number, s: number): [number, number][] => [[x, z], [x + s, z], [x + s, z + s], [x, z + s]];
  const plan = renderPlan(
    [{ color: "#202020", top: 0, points: square(-50, -50, 100) }, { color: "#a00000", top: 5, points: square(20, 20, 20) }],
    [],
    200,
  );
  assert.equal(plan.png.subarray(1, 4).toString(), "PNG");
  assert.equal(plan.png.readUInt32BE(16), 200);
  const length = plan.png.readUInt32BE(33);
  const raw = inflateSync(plan.png.subarray(41, 41 + length));
  const pixel = (x: number, y: number) => raw.subarray(y * 601 + 1 + x * 3, y * 601 + 4 + x * 3);
  assert.ok(pixel(163, 163)[0]! > 150, "red square at x=30 z=30");
  assert.ok(pixel(25, 25)[0]! < 100, "dark ground elsewhere");
});

test("every guide loads, and the table of guides lists each one", async () => {
  const names = (await loadGuides()).map((g) => g.name).sort();
  assert.deepEqual(names, (await readdir(SKILLS)).sort());
  const index = (await loadGuides()).find((g) => g.name === "make-game")!.text;
  assert.deepEqual(names.filter((n) => n !== "make-game" && !index.includes(`\`${n}\``)), []);
});

test("every project file a guide points at exists", async () => {
  const paths = (await loadGuides()).flatMap((g) => [...g.text.matchAll(/`(projects\/[\w./-]+\.\w+)`/g)].map((m) => m[1]!));
  assert.ok(paths.length > 10);
  for (const p of paths) await access(join(ROOT, p));
});

test("guides only name tools that exist", async () => {
  const source = await readFile(new URL("../src/index.ts", import.meta.url), "utf8");
  const tools = new Set([...source.matchAll(/registerTool\(\s*"([a-z_]+)"/g)].map((m) => m[1]!));
  const family = new Set([...tools].map((t) => t.split("_")[0]!).concat("blender"));
  const wrong = (await loadGuides()).flatMap((g) =>
    [...g.text.matchAll(/`([a-z]+)_([a-z_]+)`/g)].filter((m) => family.has(m[1]!) && !tools.has(`${m[1]}_${m[2]}`)).map((m) => `${g.name}: ${m[0]}`));
  assert.deepEqual(wrong, []);
});

test("horror rooms have a lower light limit, and the answer names what to look for", () => {
  assert.match(judge("rs/lorong", 105, 0, 0, "horror"), /TOO BRIGHT for horror.*by about 0\.\d\d/);
  assert.match(judge("rs/lorong", 105, 0, 0, "normal"), /light is fine/);
  assert.match(judge("depan rs", 105, 0, 0, "horror"), /light is fine/);
  assert.match(judge("rs/lorong", 60, 0, 0, "horror", ["trolley"]), /find these in the picture: trolley/);
  assert.match(judge("rs/lorong", 20, 0, 0, "horror"), /TOO DARK/);
});
