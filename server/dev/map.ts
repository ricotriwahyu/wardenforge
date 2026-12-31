// Audit satu map, temuan dikelompokkan: node server/dev/map.ts <proyek>
import { buildMap, openProject } from "../src/project.ts";
const r: any = await buildMap(await openProject(process.argv[2]!), { write: true });
console.log(r.valid ? "OK" : "GAGAL", r.parts, "part, ditulis:", r.written, r.errors);
for (const p of r.problems) console.log("!", p);
const k = new Map<string, [number, string]>();
for (const f of r.findings) {
	const kunci = `${f.kind} ${f.message.replace(/\([^)]*\)/g, "").replace(/[\d.]+/g, "#")}`;
	const lama = k.get(kunci);
	k.set(kunci, [(lama?.[0] ?? 0) + 1, lama?.[1] ?? f.message]);
}
for (const [a, [n, m]] of k) console.log(n, a.split(" ")[0], m);
process.exit(0);
