import { dirname, join, resolve } from "node:path";
import { fileURLToPath } from "node:url";

export const ROOT = resolve(dirname(fileURLToPath(import.meta.url)), "..", "..");
export const BIN = join(ROOT, ".tools", "bin");
export const CACHE = join(ROOT, ".tools", "cache");
export const ENGINE = join(ROOT, "engine", "main");
export const TEMPLATES = join(ROOT, "templates");
export const BLENDER_KIT = join(ROOT, "blender", "run.py");
export const BLENDER_PHOTO = join(ROOT, "blender", "foto.py");
export const SKILLS = join(ROOT, "skills");
export const PROJECTS = join(ROOT, "projects");

const EXE = process.platform === "win32" ? ".exe" : "";
export const tool = (name: string): string => join(BIN, name + EXE);
