import { readdir, readFile } from "node:fs/promises";
import { join } from "node:path";

export interface CodeFinding {
  file: string;
  line: number;
  rule: string;
  message: string;
}

const strip = (source: string): string =>
  source.replace(/--\[(=*)\[[\s\S]*?\]\1\]/g, (m) => m.replace(/[^\n]/g, " ")).replace(/--[^\n]*/g, "");

/** Text of the function that starts at `from`, found by matching indentation of its closing `end`. */
function functionBody(lines: string[], from: number): string {
  const indent = /^\s*/.exec(lines[from] ?? "")![0];
  const end = lines.findIndex((line, i) => i > from && line.startsWith(`${indent}end`));
  return lines.slice(from, end === -1 ? from + 40 : end + 1).join("\n");
}

/**
 * Heuristics for mistakes a linter cannot see. They ask for a look, they do not prove a bug,
 * so they never fail the gate.
 */
export function auditSource(file: string, source: string): CodeFinding[] {
  const lines = strip(source).split("\n");
  const findings: CodeFinding[] = [];
  const add = (line: number, rule: string, message: string) => findings.push({ file, line: line + 1, rule, message });

  lines.forEach((line, i) => {
    const handler = /OnServer(?:Event\s*:\s*Connect\s*\(|Invoke\s*=)\s*function\s*\(([^)]*)\)/.exec(line);
    if (handler) {
      const payload = handler[1]!.split(",").slice(1).map((p) => p.split(":")[0]!.trim()).filter(Boolean);
      const text = functionBody(lines, i);
      const unchecked = payload.filter((p) => p !== "..." && !new RegExp(`type(?:of)?\\s*\\(\\s*${p}\\b`).test(text));
      if (unchecked.length > 0) {
        add(i, "remote-input", `${unchecked.join(", ")} comes from the client and its type is never checked here`);
      }
    }
    if (/:(?:GetAsync|SetAsync|UpdateAsync|RemoveAsync|IncrementAsync)\s*\(/.test(line)) {
      const context = lines.slice(Math.max(0, i - 6), i + 1).join("\n");
      if (!/pcall/.test(context)) add(i, "datastore-pcall", "data store calls fail in production; wrap in pcall and handle the failure");
    }
    const label = /(\w+)\s*=\s*Instance\.new\(\s*["'](?:TextLabel|TextButton)["']/.exec(line);
    if (label) {
      const text = lines.slice(i, i + 30).join("\n");
      if (!new RegExp(`${label[1]}\\.(?:TextWrapped|TextScaled|AutomaticSize|TextTruncate)\\b`).test(text))
        add(i, "text-overflow", "nothing keeps this text inside its box; set TextWrapped with AutomaticSize.Y, or TextScaled, then measure with studio_text");
    }
    if (/\bwhile\s+true\s+do\b/.test(line)) {
      const text = functionBody(lines, i);
      if (!/wait|:Wait\(|yield/i.test(text)) add(i, "busy-loop", "loop never yields and will freeze the server");
    }
    if (/\b(?:Body(?:Velocity|Position|Gyro|Force|AngularVelocity|Thrust))\b/.test(line)) {
      add(i, "legacy-mover", "legacy body mover; use LinearVelocity, AlignPosition, AlignOrientation, …");
    }
  });
  return findings;
}

export async function codeAudit(dir: string): Promise<CodeFinding[]> {
  const files = await readdir(dir, { recursive: true }).catch(() => [] as string[]);
  const found = await Promise.all(
    files.filter((f) => /\.luau?$/.test(f)).map(async (f) => auditSource(f.replaceAll("\\", "/"), await readFile(join(dir, f), "utf8"))),
  );
  return found.flat();
}
