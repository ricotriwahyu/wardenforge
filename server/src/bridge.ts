import { randomUUID } from "node:crypto";
import { createServer, request, type IncomingMessage, type Server, type ServerResponse } from "node:http";

/**
 * Local HTTP bridge to the Studio plugin. Plugins can only make outgoing requests, so the
 * plugin long-polls /poll for commands and posts answers to /result.
 *
 * Several MCP sessions can run at once but only one can own the port; the others hand
 * their commands to the owner through /forward and take over when it goes away.
 */
const HOST = "127.0.0.1";
export const DEFAULT_PORT = 34910;
const HEADER = "x-roblox-mcp";
const POLL_MS = 20_000;
const STALE_MS = 45_000;
const MAX_BODY = 32 * 1024 * 1024;

export interface StudioInfo {
  id: string;
  place: string;
  /** Edit, or Server while a playtest runs. */
  mode: string;
  placeId: number;
  version: string;
}

interface Client {
  info: StudioInfo;
  seen: number;
  queue: string[];
  waiting?: ServerResponse;
}

interface Pending {
  resolve(value: unknown): void;
  reject(error: Error): void;
  timer: NodeJS.Timeout;
  studio: string;
}

async function body(message: IncomingMessage): Promise<Record<string, unknown>> {
  const chunks: Buffer[] = [];
  let size = 0;
  for await (const chunk of message) {
    size += (chunk as Buffer).length;
    if (size > MAX_BODY) throw new Error("request too large");
    chunks.push(chunk as Buffer);
  }
  return size === 0 ? {} : JSON.parse(Buffer.concat(chunks).toString("utf8"));
}

function send(response: ServerResponse, status: number, value?: unknown): void {
  response.writeHead(status, { "content-type": "application/json" });
  response.end(value === undefined ? "" : JSON.stringify(value));
}

export class Bridge {
  readonly port: number;
  #server?: Server;
  #clients = new Map<string, Client>();
  #pending = new Map<string, Pending>();

  constructor(port = Number(process.env.ROBLOX_MCP_PORT) || DEFAULT_PORT) {
    this.port = port;
  }

  /** True when this process owns the port, false when another session does. */
  async start(): Promise<boolean> {
    if (this.#server) return true;
    const server = createServer((req, res) => {
      this.#handle(req, res).catch((error: Error) => {
        if (!res.headersSent) send(res, 400, { error: error.message });
      });
    });
    const owned = await new Promise<boolean>((resolve, reject) => {
      server.once("error", (error: NodeJS.ErrnoException) => (error.code === "EADDRINUSE" ? resolve(false) : reject(error)));
      server.listen(this.port, HOST, () => resolve(true));
    });
    if (owned) {
      this.#server = server;
      server.unref();
    }
    return owned;
  }

  async stop(): Promise<void> {
    const server = this.#server;
    this.#server = undefined;
    for (const client of this.#clients.values()) client.waiting?.end();
    server?.closeAllConnections();
    await new Promise<void>((resolve) => (server ? server.close(() => resolve()) : resolve()));
  }

  async studios(): Promise<StudioInfo[]> {
    if (await this.start()) return this.#live().map((client) => client.info);
    return (await this.#remote("/studios", {}, 5_000)) as StudioInfo[];
  }

  async call(command: string, args: object, timeoutMs = 60_000, studio?: string, mode = "Edit"): Promise<unknown> {
    if (await this.start()) return this.#dispatch(command, args, timeoutMs, studio, mode);
    return this.#remote("/forward", { command, args, timeoutMs, studio, mode }, timeoutMs + 5_000);
  }

  #live(): Client[] {
    const now = Date.now();
    for (const [id, client] of this.#clients) if (now - client.seen > STALE_MS) this.#clients.delete(id);
    return [...this.#clients.values()];
  }

  #dispatch(command: string, args: object, timeoutMs: number, studio: string | undefined, mode: string): Promise<unknown> {
    const live = this.#live().filter((c) => c.info.mode === mode);
    if (live.length === 0 && mode !== "Edit") throw new Error(`no playtest is running; start one first`);
    const matches = studio ? live.filter((c) => c.info.id === studio || c.info.place === studio) : live;
    if (matches.length === 0) {
      throw new Error(
        studio
          ? `no connected Studio matches "${studio}". Connected: ${live.map((c) => c.info.place).join(", ") || "none"}`
          : "Roblox Studio is not connected. Open a place in Studio with the roblox-mcp plugin installed (tool: plugin_install) and allow its request to localhost.",
      );
    }
    if (matches.length > 1) {
      const names = matches.map((c) => `${c.info.place} (${c.info.id})`).join(", ");
      throw new Error(`several Studio windows are connected, pass studio: ${names}`);
    }
    const client = matches[0]!;
    const id = randomUUID();
    return new Promise((resolve, reject) => {
      const timer = setTimeout(() => {
        this.#pending.delete(id);
        reject(new Error(`Studio did not answer "${command}" within ${timeoutMs / 1000}s`));
      }, timeoutMs);
      this.#pending.set(id, { resolve, reject, timer, studio: client.info.id });
      client.queue.push(JSON.stringify({ id, command, args }));
      this.#flush(client);
    });
  }

  #flush(client: Client): void {
    if (!client.waiting || client.queue.length === 0) return;
    const response = client.waiting;
    client.waiting = undefined;
    response.writeHead(200, { "content-type": "application/json" });
    response.end(client.queue.shift());
  }

  async #handle(req: IncomingMessage, res: ServerResponse): Promise<void> {
    // A web page can reach localhost too. Browsers always send Origin on such requests and
    // cannot add a custom header without a preflight, which is never answered here.
    const host = (req.headers.host ?? "").split(":")[0];
    if (req.headers.origin || req.headers[HEADER] !== "1" || (host !== HOST && host !== "localhost")) {
      return send(res, 403, { error: "forbidden" });
    }
    const path = new URL(req.url ?? "/", `http://${HOST}`).pathname;
    if (req.method !== "POST") return send(res, 404, { error: "not found" });
    const data = await body(req);

    if (path === "/poll") {
      const info = data as unknown as StudioInfo;
      if (typeof info.id !== "string" || typeof info.place !== "string") return send(res, 400, { error: "bad poll" });
      const client = this.#clients.get(info.id) ?? { info, seen: 0, queue: [] };
      client.info = { id: info.id, place: info.place, mode: String(info.mode ?? "Edit"), placeId: Number(info.placeId) || 0, version: String(info.version) };
      client.seen = Date.now();
      this.#clients.set(info.id, client);
      client.waiting?.writeHead(204).end();
      client.waiting = res;
      const timer = setTimeout(() => {
        if (client.waiting === res) {
          client.waiting = undefined;
          client.seen = Date.now();
          res.writeHead(204).end();
        }
      }, POLL_MS);
      res.on("close", () => {
        clearTimeout(timer);
        // Closed before it was answered: the place or playtest is gone.
        if (client.waiting === res) this.#clients.delete(info.id);
      });
      return this.#flush(client);
    }
    if (path === "/result") {
      const pending = this.#pending.get(String(data.id));
      if (pending) {
        this.#pending.delete(String(data.id));
        clearTimeout(pending.timer);
        if (data.ok) pending.resolve(data.result);
        else pending.reject(new Error(String(data.error ?? "Studio error")));
      }
      return send(res, 200, {});
    }
    if (path === "/studios") return send(res, 200, { ok: true, result: this.#live().map((c) => c.info) });
    if (path === "/forward") {
      try {
        const timeoutMs = Math.min(Number(data.timeoutMs) || 60_000, 600_000);
        const studio = typeof data.studio === "string" ? data.studio : undefined;
        const result = await this.#dispatch(String(data.command), (data.args as object) ?? {}, timeoutMs, studio, String(data.mode ?? "Edit"));
        return send(res, 200, { ok: true, result });
      } catch (error) {
        return send(res, 200, { ok: false, error: (error as Error).message });
      }
    }
    return send(res, 404, { error: "not found" });
  }

  #remote(path: string, payload: object, timeoutMs: number): Promise<unknown> {
    return new Promise((resolve, reject) => {
      const req = request(
        { host: HOST, port: this.port, path, method: "POST", headers: { [HEADER]: "1", "content-type": "application/json" }, timeout: timeoutMs },
        (res) => {
          body(res)
            .then((answer) => (answer.ok ? resolve(answer.result) : reject(new Error(String(answer.error ?? `bridge answered ${res.statusCode}`)))))
            .catch(() => reject(new Error(`port ${this.port} is used by another program; set ROBLOX_MCP_PORT to a free port`)));
        },
      );
      req.on("timeout", () => req.destroy(new Error("the other roblox-mcp session did not answer")));
      req.on("error", reject);
      req.end(JSON.stringify(payload));
    });
  }
}
