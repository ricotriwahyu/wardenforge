import { spawn, type ChildProcess } from "node:child_process";
import { watch, type FSWatcher } from "node:fs";
import { basename, dirname } from "node:path";
import { tool } from "./paths.ts";
import { buildMap, inside, type Project } from "./project.ts";
import { plain } from "./run.ts";

interface Session {
  project: Project;
  child: ChildProcess;
  watcher?: FSWatcher;
  port: number;
  log: string[];
}

const PORT = 34872;
let session: Session | undefined;

export interface SyncStatus {
  running: boolean;
  project?: string;
  port?: number;
  recent?: string[];
}

export function syncStatus(): SyncStatus {
  return session ? { running: true, project: session.project.name, port: session.port, recent: session.log.slice(-8) } : { running: false };
}

export function stopSync(): boolean {
  if (!session) return false;
  session.watcher?.close();
  session.child.kill();
  session = undefined;
  return true;
}

/**
 * Starts `rojo serve` and rebuilds the map whenever its JSON changes. A layout that fails
 * the audit is not written, so Studio keeps the last good version.
 */
export async function startSync(project: Project, port = PORT): Promise<SyncStatus> {
  stopSync();
  if (project.map) {
    const map = await buildMap(project, { write: true });
    if (!map.valid) throw new Error("the map does not pass its audit yet; run map_build and fix it before syncing");
  }
  const child = spawn(tool("rojo"), ["serve", project.rojo, "--port", String(port)], {
    cwd: project.dir,
    windowsHide: true,
    env: { ...process.env, NO_COLOR: "1" },
  });
  const current: Session = { project, child, port, log: [] };
  const note = (text: string) => {
    current.log.push(...plain(text).split("\n").filter(Boolean));
    current.log.splice(0, current.log.length - 50);
  };

  await new Promise<void>((resolve, reject) => {
    const timer = setTimeout(() => reject(new Error(`rojo did not start: ${current.log.join(" ")}`)), 15_000);
    const settle = (error?: Error) => {
      clearTimeout(timer);
      error ? reject(error) : resolve();
    };
    const read = (chunk: Buffer) => {
      note(chunk.toString("utf8"));
      if (current.log.some((line) => line.includes("listening"))) settle();
    };
    child.stdout.on("data", read);
    child.stderr.on("data", read);
    child.on("error", settle);
    child.on("exit", () => {
      settle(new Error(`rojo stopped: ${current.log.join(" ") || `is port ${port} already in use?`}`));
      if (session === current) {
        current.watcher?.close();
        session = undefined;
      }
    });
  }).catch((error) => {
    child.kill();
    throw error;
  });

  if (project.map) {
    const path = inside(project, project.map);
    let timer: NodeJS.Timeout | undefined;
    // Editors replace files instead of writing in place, so the folder is watched, not the file.
    current.watcher = watch(dirname(path), (_event, name) => {
      if (name !== basename(path)) return;
      clearTimeout(timer);
      timer = setTimeout(() => {
        buildMap(project, { write: true }).then(
          (map) => {
            const count = map.errors.length + map.problems.length + map.findings.length;
            note(map.valid ? `map rebuilt: ${map.parts} parts` : `map REJECTED: ${count} problems, Studio keeps the previous version`);
          },
          (error: Error) => note(`map error: ${error.message}`),
        );
      }, 200);
    });
  }
  session = current;
  return syncStatus();
}
