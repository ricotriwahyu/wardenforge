// node server/dev/muat-model.ts <proyek> <nama...>: memuat model ke place yang terbuka sebagai pratinjau sementara,
// bernama "nama|x,y,z" (titik tengahnya), siap diunggah dengan AssetService:CreatePlatformContentAsync.
import { readFile } from "node:fs/promises";
import { join } from "node:path";
import { Bridge } from "../src/bridge.ts";
import { modelPayload, readReport } from "../src/model.ts";
import { openProject } from "../src/project.ts";

const [proyek, ...nama] = process.argv.slice(2);
if (!proyek || !nama.length) throw new Error("pemakaian: muat-model.ts <proyek> <nama...>");
const project = await openProject(proyek);
// Satu gambar yang salah bisa mengunci akun pemiliknya. Yang boleh naik hanya yang sudah dilihat dan disetujui pemilik,
// ditulis namanya satu per satu di unggah-disetujui.json: { "kursi": "2026-12-31" }.
const izin = JSON.parse(await readFile(join(project.dir, "unggah-disetujui.json"), "utf8").catch(() => "{}")) as Record<string, string>;
const belum = nama.filter((n) => !izin[n]);
if (belum.length) throw new Error(`belum disetujui pemilik: ${belum.join(", ")}. Tunjukkan preview.png-nya dulu.`);
const bridge = new Bridge();
await bridge.start?.();
for (let i = 0; i < 40 && !(await bridge.studios()).some((s) => s.mode === "Edit"); i++) await new Promise((r) => setTimeout(r, 500));
for (const n of nama) {
  const r = await readReport(project, n);
  const tengah = r.low.map((v, i) => Number(((v + (r.high[i] ?? v)) / 2).toFixed(5)));
  const isi = await modelPayload(project, n);
  const hasil = (await bridge.call("model", { ...isi, name: `${n}|${tengah.join(",")}`, at: [0, 400, 0], yaw: 0 }, 120_000, undefined)) as { size: number[] };
  console.log(n, hasil.size.map((x) => x.toFixed(2)).join("x"));
}
process.exit(0);
