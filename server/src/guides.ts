import { readdir, readFile } from "node:fs/promises";
import { join } from "node:path";
import { SKILLS } from "./paths.ts";

export interface Guide {
  name: string;
  description: string;
  text: string;
  /** Longer references, read one at a time so a guide does not flood the context. */
  parts: Map<string, string>;
}

export async function loadGuides(): Promise<Guide[]> {
  const entries = await readdir(SKILLS, { withFileTypes: true });
  return Promise.all(
    entries
      .filter((entry) => entry.isDirectory())
      .map(async (entry) => {
        const raw = (await readFile(join(SKILLS, entry.name, "SKILL.md"), "utf8")).replaceAll("\r\n", "\n");
        const match = /^---\n([\s\S]*?)\n---\n([\s\S]*)$/.exec(raw);
        const description = /^description:\s*(.+)$/m.exec(match?.[1] ?? "")?.[1];
        if (!match || !description) throw new Error(`skills/${entry.name}/SKILL.md needs a frontmatter description`);
        const dir = join(SKILLS, entry.name, "references");
        const files = (await readdir(dir).catch(() => [])).filter((f) => f.endsWith(".md")).sort();
        const parts = new Map(await Promise.all(
          files.map(async (f) => [f.slice(0, -3), (await readFile(join(dir, f), "utf8")).replaceAll("\r\n", "\n").trim()] as const),
        ));
        const index = parts.size ? `\n\nParts (guide topic "${entry.name}" with part): ${[...parts.keys()].join(", ")}` : "";
        return { name: entry.name, description: description.replace(/^"(.*)"$/, "$1"), text: match[2]!.trim() + index, parts };
      }),
  );
}
