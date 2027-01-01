import { ENGINE, ROOT, tool } from "./paths.ts";
import { plain, run } from "./run.ts";

export interface Finding {
  kind: string;
  message: string;
  hint?: string;
}

export interface MapResult {
  valid: boolean;
  errors: string[];
  findings: Finding[];
  problems: string[];
  /** The map is valid, but these make it look empty, flat or unfinished. */
  advice: string[];
  parts: number;
  reachable: number;
  written: boolean;
}

export interface PreviewShape {
  color: string;
  top: number;
  points: [number, number][];
}

export interface ScriptHit {
  severity: "high" | "medium";
  rule: string;
  line: number;
  text: string;
  why: string;
}

export interface ScriptReport {
  path: string;
  class: string;
  hits: ScriptHit[];
}

/** Luau encodes an empty table as {}, so lists must be normalised. */
export const list = <T>(value: unknown): T[] => (Array.isArray(value) ? (value as T[]) : []);

/** Calls the Luau engine (Lune): one JSON request in, one JSON answer out. */
export async function engine(command: string, payload: object = {}): Promise<Record<string, unknown>> {
  const result = await run(tool("lune"), ["run", ENGINE], {
    cwd: ROOT,
    input: JSON.stringify({ command, ...payload }),
    timeoutMs: 180_000,
  });
  if (result.timedOut) throw new Error(`engine timed out on ${command}`);
  let answer: { ok: boolean; result?: Record<string, unknown>; error?: string };
  try {
    answer = JSON.parse(result.stdout);
  } catch {
    throw new Error(`engine failed on ${command}: ${plain(result.stderr || result.stdout).slice(0, 2000)}`);
  }
  if (!answer.ok) throw new Error(answer.error ?? "engine error");
  return answer.result ?? {};
}

export function mapResult(raw: Record<string, unknown>): MapResult {
  return {
    valid: raw.valid === true,
    errors: list(raw.errors),
    findings: list(raw.findings),
    problems: list(raw.problems),
    advice: list(raw.advice),
    parts: Number(raw.parts ?? 0),
    reachable: Number(raw.reachable ?? 0),
    written: raw.written === true,
  };
}
