import { mkdir, readdir, readFile, writeFile } from "node:fs/promises";
import { dirname, join } from "node:path";
import { SKILLS } from "./paths.ts";
import { type Project } from "./project.ts";

/** Folders of skills/<name>/code and where they go in a project. */
const TARGET = { shared: "src/shared", server: "src/server", client: "src/client", tests: "tests" } as const;

export async function listKits(): Promise<string[]> {
  const names = (await readdir(SKILLS, { withFileTypes: true })).filter((e) => e.isDirectory()).map((e) => e.name);
  const has = await Promise.all(names.map((n) => readdir(join(SKILLS, n, "code")).then(() => true, () => false)));
  return names.filter((_, i) => has[i]).sort();
}

/** `needs: a, b` in the frontmatter names the skills whose code this one calls. */
async function withNeeds(skills: string[]): Promise<string[]> {
  const kits = await listKits();
  const found = new Set<string>();
  const visit = async (skill: string): Promise<void> => {
    if (found.has(skill)) return;
    if (!kits.includes(skill)) throw new Error(`skill "${skill}" has no code to add. Options: ${kits.join(", ")}`);
    found.add(skill);
    const head = (await readFile(join(SKILLS, skill, "SKILL.md"), "utf8")).replaceAll("\r\n", "\n").split("\n---\n")[0]!;
    for (const need of /^needs:\s*(.+)$/m.exec(head)?.[1]?.split(",") ?? []) await visit(need.trim());
  };
  for (const skill of skills) await visit(skill);
  return [...found];
}

export interface KitResult {
  skills: string[];
  added: string[];
  /** Already there with the same content. */
  same: string[];
  /** Already there and different: the project's own version was kept. */
  kept: string[];
}

/** Copies skill code into the project. A file the project already has is never replaced. */
export async function addKit(project: Project, skills: string[]): Promise<KitResult> {
  const result: KitResult = { skills: await withNeeds(skills), added: [], same: [], kept: [] };
  for (const skill of result.skills) {
    for (const [folder, target] of Object.entries(TARGET)) {
      const from = join(SKILLS, skill, "code", folder);
      for (const file of (await readdir(from).catch(() => [])).sort()) {
        const text = await readFile(join(from, file), "utf8");
        const to = join(project.dir, target, file);
        await mkdir(dirname(to), { recursive: true });
        const old = await readFile(to, "utf8").catch(() => undefined);
        if (old === undefined) await writeFile(to, text, { flag: "wx" });
        result[old === undefined ? "added" : old === text ? "same" : "kept"].push(`${target}/${file}`);
      }
    }
  }
  return result;
}
