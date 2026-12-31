import assert from "node:assert/strict";
import { request } from "node:http";
import { after, test } from "node:test";
import { Bridge } from "../src/bridge.ts";

const PORT = 34971;
const open: Bridge[] = [];
const make = (port = PORT) => {
  const bridge = new Bridge(port);
  open.push(bridge);
  return bridge;
};
after(() => Promise.all(open.map((b) => b.stop())));

function post(path: string, body: unknown, headers: Record<string, string> = { "x-roblox-mcp": "1" }, port = PORT) {
  return new Promise<{ status: number; text: string }>((resolve, reject) => {
    const req = request({ host: "127.0.0.1", port, path, method: "POST", headers }, (res) => {
      let text = "";
      res.on("data", (c) => (text += c)).on("end", () => resolve({ status: res.statusCode!, text }));
    });
    req.on("error", reject);
    req.end(JSON.stringify(body));
  });
}
const studio = (id: string, place = id) => ({ id, place, mode: "Edit", placeId: 0, version: "1" });

/** Behaves like the plugin: polls once, answers once. */
async function answerOnce(id: string, reply: (message: { command: string; args: unknown }) => object, port = PORT) {
  const poll = await post("/poll", studio(id), undefined, port);
  const message = JSON.parse(poll.text);
  await post("/result", { id: message.id, ...reply(message) }, undefined, port);
}

test("command reaches Studio and the answer comes back", async () => {
  const bridge = make();
  assert.equal(await bridge.start(), true);
  const plugin = answerOnce("a", (m) => ({ ok: true, result: { echo: m.command, args: m.args } }));
  while ((await bridge.studios()).length === 0) await new Promise((r) => setTimeout(r, 5));
  assert.deepEqual(await bridge.call("audit", { path: "Workspace" }), { echo: "audit", args: { path: "Workspace" } });
  await plugin;
});

test("Studio errors and timeouts are reported", async () => {
  const plugin = answerOnce("a", () => ({ ok: false, error: "no such path" }));
  await assert.rejects(open[0]!.call("audit", {}), /no such path/);
  await plugin;
  await assert.rejects(open[0]!.call("audit", {}, 50), /did not answer/);
  // The unanswered command is still queued; drain it so it does not leak into the next test.
  await post("/poll", studio("a"));
});

test("a second session forwards through the first and takes over when it ends", async () => {
  const second = make();
  assert.equal(await second.start(), false);
  const plugin = answerOnce("a", () => ({ ok: true, result: 42 }));
  assert.equal(await second.call("inspect", {}), 42);
  await plugin;
  await open[0]!.stop();
  assert.equal(await second.start(), true);
});

test("several Studio windows need an explicit choice", async () => {
  const bridge = make(PORT + 1);
  await bridge.start();
  const one = answerOnce("x", () => ({ ok: true, result: "x" }), PORT + 1);
  const two = answerOnce("y", () => ({ ok: true, result: "y" }), PORT + 1);
  while ((await bridge.studios()).length < 2) await new Promise((r) => setTimeout(r, 5));
  await assert.rejects(bridge.call("inspect", {}), /pass studio/);
  assert.equal(await bridge.call("inspect", {}, 1000, "y"), "y");
  assert.equal(await bridge.call("inspect", {}, 1000, "x"), "x");
  await Promise.all([one, two]);
});

test("web pages cannot use the bridge", async () => {
  const bridge = make(PORT + 2);
  await bridge.start();
  assert.equal((await post("/studios", {}, {}, PORT + 2)).status, 403);
  assert.equal((await post("/studios", {}, { "x-roblox-mcp": "1", origin: "https://evil.example" }, PORT + 2)).status, 403);
  assert.equal((await post("/studios", {}, { "x-roblox-mcp": "1", host: "evil.example" }, PORT + 2)).status, 403);
  assert.equal((await post("/studios", {}, undefined, PORT + 2)).status, 200);
});
