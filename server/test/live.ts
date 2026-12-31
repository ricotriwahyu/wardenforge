/**
 * Checks the studio_* tools against a real Studio: npm run test:live
 * Needs an open, disposable place with the plugin installed. Works only inside a temporary
 * model in Workspace and removes it through the same undo the user would use.
 */
import assert from "node:assert/strict";
import { join } from "node:path";
import { Client } from "@modelcontextprotocol/sdk/client/index.js";
import { StdioClientTransport } from "@modelcontextprotocol/sdk/client/stdio.js";
import { ROOT } from "../src/paths.ts";

const client = new Client({ name: "live", version: "1" });
await client.connect(new StdioClientTransport({ command: "node", args: [join(ROOT, "server", "src", "index.ts")] }));
async function call(name: string, args: Record<string, unknown> = {}) {
  const r = (await client.callTool({ name, arguments: args }, undefined, { timeout: 180_000 })) as { isError?: boolean; content: { text: string }[] };
  const text = r.content[0]!.text;
  let data: any = text;
  try { data = JSON.parse(text); } catch {}
  return { error: r.isError === true, data, text };
}
const done = (what: string, extra: unknown = "") => console.log("ok ", what, extra);

try {
  let studios: unknown[] = [];
  for (let i = 0; i < 30 && studios.length === 0; i++) {
    studios = (await call("studio_status")).data.studios;
    if (studios.length === 0) await new Promise((r) => setTimeout(r, 1000));
  }
  assert.equal(studios.length, 1, "open exactly one place in Studio with the plugin");
  done("connected", studios);

  const box = (name: string, x: number, y: number, size: number[]) => ({ name, position: [x, y, 5000], size });
  const base = box("Dasar", 5000, 100, [20, 1, 20]);
  const model = "McpUjiLive";
  const placed = await call("studio_build", { name: model, parts: [base, box("Tiang", 5000, 105.5, [2, 10, 2])] });
  assert.equal(placed.data.built, true, placed.text);
  done("clean parts are placed");

  const rejected = await call("studio_build", { parts: [box("Karpet", 5003, 100.01, [4, 1, 4])] });
  assert.equal(rejected.error, true, rejected.text);
  assert.equal(rejected.data.findings[0].kind, "z-fight");
  assert.equal((await call("studio_audit", { path: `Workspace.${model}`, floating: false })).data.parts, 2);
  done("z-fighting part is refused before it enters the place", rejected.data.findings[0].message);

  const floating = await call("studio_build", { parts: [box("Drone", 5000, 108, [1, 1, 1]), box("Awan", 5006, 103, [1, 1, 1])] });
  assert.ok(floating.data.findings.some((f: { kind: string }) => f.kind === "melayang"), floating.text);
  done("floating part is refused");

  const dirty = "McpUjiKotor";
  await call("studio_build", { name: dirty, force: true, parts: [
    box("Lantai", 5100, 100, [20, 1, 20]), box("Karpet", 5100, 100, [4, 1, 4]), box("Karpet", 5100, 100, [4, 1, 4]),
  ] });
  const dry = await call("studio_fix", { path: `Workspace.${dirty}`, dryRun: true });
  const before = await call("studio_audit", { path: `Workspace.${dirty}`, floating: false });
  assert.ok(before.data.total > 0 && dry.data.dryRun);
  const fixed = await call("studio_fix", { path: `Workspace.${dirty}` });
  assert.equal(fixed.data.remaining.length ?? 0, 0, fixed.text);
  done("repair leaves zero findings", { before: before.data.counts, changed: fixed.data.partsChanged, removed: fixed.data.partsRemoved });
  assert.equal((await call("studio_undo")).data.undone, true);
  const back = await call("studio_audit", { path: `Workspace.${dirty}`, floating: false });
  assert.deepEqual(back.data.counts, before.data.counts);
  done("one undo brings the original back");

  await call("studio_checkpoint", { action: "save", name: "uji", path: `Workspace.${model}` });
  await call("studio_fix", { path: `Workspace.${dirty}` });
  assert.equal((await call("studio_checkpoint", { action: "restore", name: "uji" })).data.restored, "uji");
  done("checkpoint saved and restored");

  assert.match((await call("studio_audit", { path: "Workspace.TidakAda" })).text, /does not exist/);
  const whole = await call("studio_audit", { path: "Workspace.Map" });
  done("map in the place", whole.error ? whole.text : { parts: whole.data.parts, total: whole.data.total, seconds: whole.data.seconds });
  for (let i = 0; i < 10; i++) {
    if (!(await call("studio_undo")).data.undone) break;
  }
  assert.match((await call("studio_audit", { path: `Workspace.${model}` })).text, /does not exist/);
  assert.match((await call("studio_audit", { path: `Workspace.${dirty}` })).text, /does not exist/);
  done("undo removed everything this test made");
  const inspect = await call("studio_inspect", {});
  console.log("inspect", JSON.stringify(inspect.data).slice(0, 700));
} finally {
  await client.close();
}
