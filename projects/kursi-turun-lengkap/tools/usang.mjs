// Halaman yang tidak pernah dipangkas, tembok yang retak dan dicakar, tempat sembunyi selain lemari, dan sesajen.
// Dijalankan paling akhir: semua letak dihitung dari apa yang sudah ada, supaya tidak menutup pintu, jalan, atau barang.
import { readFileSync, writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import { simpanMap } from "./penata.mjs";

const DIR = join(dirname(fileURLToPath(import.meta.url)), ".."), MAP = join(DIR, "maps/map.json");
const map = JSON.parse(readFileSync(MAP, "utf8"));
map.parts = map.parts.filter((p) => !p.group?.startsWith("Usang/"));
const LANTAI = 0.3, parts = [];
let benih = 1998;
const acak = () => ((benih = (benih * 48271) % 2147483647) / 2147483647), antara = (a, b) => a + (b - a) * acak();
const r = (v) => Math.round(v * 1000) / 1000;
const model = (kelompok, nama, x, y, z, putar = 0, skala = 1, lain = {}) =>
	parts.push({ name: "Letak" + nama, position: [r(x), r(y + 0.5), r(z)], size: [0.4, 0.4, 0.4], transparency: 1, canCollide: false, castShadow: false, group: "Usang/" + kelompok, tags: ["Model3D"], attributes: { Nama: nama, Dasar: r(y), Putar: r(putar), Rebah: 0, Skala: r(skala) }, ...lain });

// ---- pohon pisang dan bambu lama dari part: diganti model yang sama letaknya
for (const p of map.pieces.filter((p) => p.type === "banana_tree" || p.type === "bamboo")) model("Pohon", p.type === "bamboo" ? "bambu" : "pisang", p.at[0], 0, p.at[1], antara(0, 360), antara(0.95, 1.2));
const lama = map.pieces.filter((p) => p.type === "banana_tree" || p.type === "bamboo");
map.pieces = map.pieces.filter((p) => !lama.includes(p));

// ---- kotak pembatas tiap part (yang miring dihitung dari diagonalnya)
const kotak = map.parts.filter((p) => !/^Letak|^Titik|Genangan|^Kabel$/.test(p.name)).map((p) => {
	let [w, h, d] = p.size;
	const [a, b, c] = p.rotation ?? [0, 0, 0], siku = (v) => Math.abs(v % 90) < 0.01;
	if (siku(a) && siku(b) && siku(c)) {
		if (Math.round(c / 90) % 2) [w, h] = [h, w];
		if (Math.round(a / 90) % 2) [h, d] = [d, h];
		if (Math.round(b / 90) % 2) [w, d] = [d, w];
	} else if (siku(a) && siku(b)) { const k = Math.hypot(w, h); if (Math.round(b / 90) % 2) [w, h, d] = [d, k, k]; else [w, h] = [k, k]; } else { const k = Math.hypot(w, h, d); [w, h, d] = [k, k, k]; }
	const [x, y, z] = p.position;
	return { p, x0: x - w / 2, x1: x + w / 2, y0: y - h / 2, y1: y + h / 2, z0: z - d / 2, z1: z + d / 2 };
});

// ---- tempat sembunyi. Letak pemain dan arahnya ada di Config.Sembunyi (dijaga tes).
const sembunyi = (id, nama, position, size, putar, lain = {}) => parts.push({ name: "TempatSembunyi", position, size, rotation: [0, putar, 0], transparency: 1, canCollide: false, castShadow: false, group: "Usang/Sembunyi", ...lain, tags: ["TempatSembunyi", ...(lain.tags ?? [])], attributes: { TempatId: id, Nama: nama, ...(lain.attributes ?? {}) } });
sembunyi("tiraiPanggung", "Tirai", [-97.65, 5.5, -37.4], [3, 6.8, 1.6], 180, { attributes: { Samar: "TiraiPanggung" } });
sembunyi("bilikWc", "Bilik WC", [92.2, 3.8, -39.75], [3.2, 6.8, 2.8], 90, { attributes: { Samar: "PintuBilik" } });
sembunyi("kolongMejaGuru", "Kolong meja", [-19.4, 1.7, -63.5], [2.6, 2.6, 2.3], 0);
sembunyi("kolongRanjangUks", "Kolong ranjang", [3, 1.1, -75.2], [2.8, 1.4, 6.2], 180);
const JERAMI = [["jeramiKebun", 36, -94, 180], ["jeramiBarat", -112, 8, 270], ["jeramiTimur", 98, -66, 90]];
for (const [id, x, z, putar] of JERAMI)
	sembunyi(id, "Jerami", [x, 1.9, z], [4.4, 3.8, 4.4], putar, { transparency: 0, canCollide: true, castShadow: true, color: "#6f6136", material: "Grass", tags: ["Model3D"], attributes: { Nama3D: "jerami", Dasar: 0, Putar: putar, Rebah: 0, Skala: 1 } });

// ---- tujuh sesajen, dan meja batu tempat membakarnya
const SESAJEN = [[-48.6, 0, 18.6], [-8.6, 0, -121], [-112.4, 0, -51], [-84.5, LANTAI, -54.6], [6.6, LANTAI, -77.4], [84.4, LANTAI, -48.9], [15.6, LANTAI, -60.4]];
SESAJEN.forEach(([x, y, z], i) => parts.push({ name: "Sesajen", position: [x, r(y + 0.15), z], size: [1.5, 0.3, 1.5], color: "#7a6038", material: "Wood", canCollide: false, group: "Usang/Sesajen", tags: ["Sesajen", "Model3D"], attributes: { Nama: "sesajen", Dasar: y, Putar: r(antara(0, 360)), Rebah: 0, Skala: 1, No: i + 1 } }));
const ALTAR = [-25.6, 33.6];
parts.push({ name: "Altar", position: [ALTAR[0], 1.05, ALTAR[1]], size: [3.4, 2.3, 2.4], rotation: [0, 270, 0], color: "#5b5b55", material: "Slate", group: "Usang/Sesajen", tags: ["Altar", "Model3D"], attributes: { Nama: "altar", Dasar: 0, Putar: 270, Rebah: 0, Skala: 1 } });

// ---- tembok: retak, cakaran, plester rontok
const LEWATI = /^(Plin|Lis|LisPlafon|Tembok|TembokBatas|Noda|GarisPlafon|KertasJatuh|Sulur)/;
const JENIS = { retak: { w: 5.8, h: 4.6, cx: 1.84, y0: 1, y: [0.4, 4.6] }, cakaran: { w: 1.8, h: 2.9, cx: 1.16, y0: 0.42, y: [2.2, 4.4] }, kelupas: { w: 4.6, h: 3.8, cx: 2.42, y0: 0, y: [0.5, 6] }, darah: { w: 2.8, h: 3.8, cx: 0.25, y0: 0.25, y: [0.3, 2.4] }, seretan: { w: 2.6, h: 3.4, cx: 0, y0: 0.3, y: [0.8, 2.6] } };
const tembok = [], bukaan = map.buildings.flatMap((g) => [...g.doors, ...g.windows].map((o) => ({ ...o, pintu: !("bottom" in o) })));
for (const g of map.buildings) for (const m of g.rooms) {
	const [x0, z0, x1, z1] = m.rect;
	tembok.push(["x", z0, 1, x0, x1, LANTAI], ["x", z1, -1, x0, x1, LANTAI], ["z", x0, 1, z0, z1, LANTAI], ["z", x1, -1, z0, z1, LANTAI]);
}
for (const [x0, z0, x1, z1] of [[-48, -26, 38, 5], [-48, -80, 38, -48], [-107, -57, -67, -15], [61, -51, 97, -9]])
	tembok.push(["x", z0, -1, x0, x1, 0, true], ["x", z1, 1, x0, x1, 0, true], ["z", x0, -1, z0, z1, 0, true], ["z", x1, 1, z0, z1, 0, true]);
const [bx0, bz0, bx1, bz1] = map.perimeter.rect;
tembok.push(["x", bz0 + 0.5, 1, bx0, bx1, 0, true], ["x", bz1 - 0.5, -1, bx0, bx1, 0, true], ["z", bx0 + 0.5, 1, bz0, bz1, 0, true], ["z", bx1 - 0.5, -1, bz0, bz1, 0, true]);
// Gerbangnya bolong di tembok keliling, berikut pilarnya.
{ const g = map.perimeter.gate; bukaan.push({ at: [(g.from + g.to) / 2, map.perimeter.rect[3]], along: "x", width: g.to - g.from + 5, pintu: true }); }
const terpasang = [];
function muat([sumbu, di, , a0, a1], a, y, w, h, kecil = false) {
	if (a - w / 2 < a0 + 0.4 || a + w / 2 > a1 - 0.4) return false;
	for (const o of bukaan) {
		const [p, q] = sumbu === "x" ? o.at : [o.at[1], o.at[0]];
		if (o.along === sumbu && Math.abs(q - di) < 1.2 && Math.abs(p - a) < (w + o.width) / 2 + (kecil ? 0.32 : 0.5)) return false;
	}
	for (const b of kotak) {
		if (LEWATI.test(b.p.name) && b.p.name !== "LisPlafon") continue;
		const [p0, p1, q0, q1] = sumbu === "x" ? [b.x0, b.x1, b.z0, b.z1] : [b.z0, b.z1, b.x0, b.x1];
		if (q0 < di + 0.45 && q1 > di - 0.45 && p0 < a + w / 2 && p1 > a - w / 2 && b.y0 < y + h && b.y1 > y) return false;
	}
	for (const p of map.pieces) {
		const [p0, q0] = sumbu === "x" ? p.at : [p.at[1], p.at[0]];
		if (Math.abs(q0 - di) < (kecil ? 1.2 : 2.4) && Math.abs(p0 - a) < w / 2 + (p.type === "blackboard" ? 6.4 : kecil ? 1.6 : 2.6)) return false;
	}
	return !terpasang.some((l) => l.sumbu === sumbu && Math.abs(l.di - di) < 0.6 && Math.abs(l.a - a) < (l.w + w) / 2 + 1 && Math.abs(l.y - y) < 4);
}
function pasangDi(nama, t, skala) {
	const j = JENIS[nama], [sumbu, di, n, a0, a1, lantai] = t;
	const w = j.w * skala, h = j.h * skala, a = antara(a0, a1), y = lantai + antara(...j.y);
	if (y + h > (sumbu && lantai ? 10.8 : 8.6) || !muat(t, a, y, w, h)) return false;
	const putar = sumbu === "x" ? (n > 0 ? 180 : 0) : n > 0 ? 270 : 90, q = (putar * Math.PI) / 180;
	const geser = j.cx * skala, [x, z] = sumbu === "x" ? [a, di] : [di, a];
	model("Tembok", nama, x - Math.cos(q) * geser, y - j.y0 * skala, z + Math.sin(q) * geser, putar, skala);
	terpasang.push({ sumbu, di, a, y, w });
	return true;
}
// Sakelar tiap ruangan yang lampunya menyala: di dalam, tepat di samping pintunya.
const LAMPU = { koridor: 1, penjaga: 1, 4: 1, 5: 1, 6: 1, selasar: 1, perpustakaan: 1, guru: 1, uks: 1, gudang: 1, genset: 1, aula: 1, panggung: 1, kantin: 1, dapur: 1, wc: 1 };
for (const g of map.buildings) for (const m of g.rooms) if (LAMPU[m.name]) {
	const [x0, z0, x1, z1] = m.rect, calon = [];
	for (const d of g.doors) for (const [sumbu, di, n, a0, a1] of [["x", z0, 1, x0, x1], ["x", z1, -1, x0, x1], ["z", x0, 1, z0, z1], ["z", x1, -1, z0, z1]]) {
		const [p, q] = d.along === "x" ? d.at : [d.at[1], d.at[0]];
		if (d.along === sumbu && Math.abs(q - di) < 1 && p > a0 && p < a1) for (let k = 0; k < 40; k++) for (const s of [1, -1]) calon.push({ t: [sumbu, di, n, a0, a1], a: p + s * (d.width / 2 + 0.7 + k * 0.15), k });
	}
	// Tembok pintunya penuh? Tembok lain, sedekat mungkin dengan pintu itu.
	for (const d of g.doors) if (d.at[0] > x0 - 1 && d.at[0] < x1 + 1 && d.at[1] > z0 - 1 && d.at[1] < z1 + 1)
		for (const [sumbu, di, n, a0, a1] of [["x", z0, 1, x0, x1], ["x", z1, -1, x0, x1], ["z", x0, 1, z0, z1], ["z", x1, -1, z0, z1]])
			for (let a = a0 + 0.8; a < a1 - 0.8; a += 0.2) {
				const [x, z] = sumbu === "x" ? [a, di] : [di, a];
				calon.push({ t: [sumbu, di, n, a0, a1], a, k: 100 + Math.hypot(x - d.at[0], z - d.at[1]) });
			}
	const y = LANTAI + 3.5, pas = calon.sort((a, b) => a.k - b.k).find((c) => muat(c.t, c.a, y, 0.7, 2.6, true));
	if (!pas) throw new Error(`tidak ada tempat sakelar di ${m.name}`);
	const [sumbu, di, n] = pas.t, tepi = di + n * 0.12, [x, z] = sumbu === "x" ? [pas.a, tepi] : [tepi, pas.a];
	parts.push({ name: "Saklar", position: [r(x), r(y + 0.45), r(z)], size: [0.5, 0.8, 0.5], transparency: 1, canCollide: false, castShadow: false, group: "Usang/Saklar", tags: ["Saklar", "Model3D"], attributes: { Ruang: m.name, Nama: "saklar", Dasar: r(y), Putar: sumbu === "x" ? (n > 0 ? 180 : 0) : n > 0 ? 270 : 90, Rebah: 0, Skala: 1 } });
	terpasang.push({ sumbu, di, a: pas.a, y, w: 1.2 });
}

// Radio tua, di sela barang di tiap meja (permukaannya 3,15). Radio kotak yang lama di ruang penjaga dibuang.
map.parts = map.parts.filter((p) => !["Radio", "KisiRadio", "PutaranRadio"].includes(p.name));
for (const [x, z] of [[-42.35, -23.97], [-27.7, -65.5], [78.1, -30.5], [-19.3, -71.75]])
	parts.push({ name: "Radio", position: [x, 3.59, z], size: [1.52, 0.88, 0.46], rotation: [0, 180, 0], color: "#4a2417", material: "Wood", group: "Usang/Radio", tags: ["Radio", "Model3D"], attributes: { Nama: "radio", Dasar: 3.15, Putar: 180, Rebah: 0, Skala: 0.8 } });

const jumlah = {};
// Daftar murid di dinding belakang tiap kelas, di atas gantungan tas. Kertas-kertas yang tertimpa dibuang.
const DAFTAR = [["4", -13], ["5", 12], ["6", 37]];
map.parts = map.parts.filter((p) => !(p.name === "Kertas" && DAFTAR.some(([, x]) => Math.abs(p.position[0] - x) < 0.3) && Math.abs(p.position[2] + 15) < 3.5));
for (const [kelas, x] of DAFTAR) {
	model("Daftar", "daftar_murid", x - 0.01, LANTAI + 6.05, -15, 90);
	parts.push({ name: "DaftarMurid", position: [r(x - 0.215), LANTAI + 7.8, -15], size: [4, 2.9, 0.05], rotation: [0, 90, 0], transparency: 1, canCollide: false, castShadow: false, group: "Usang/Daftar", tags: ["DaftarMurid"], attributes: { Kelas: kelas } });
}

// Sepatu di rak pintu kelas: dari balok menjadi modelnya, sepasang-sepasang.
const pasangan = map.parts.filter((p) => p.name === "Sepatu" && p.size[1] === 0.2);
map.parts = map.parts.filter((p) => p.name !== "Sepatu");
for (let i = 0; i + 1 < pasangan.length; i += 2) { const [a, b] = [pasangan[i].position, pasangan[i + 1].position]; model("Rak", "sepatu", (a[0] + b[0]) / 2, a[1] - 0.1, -3.58, 180 + antara(-7, 7), 0.72); }

// Tas di gantungan kelas: dari balok menjadi modelnya, mukanya ke dalam ruangan.
for (const p of map.parts.filter((p) => p.name === "Tas")) model("Tas", "tas", p.position[0] - 0.22, 3.95, p.position[2], 90 + antara(-9, 9), antara(0.8, 0.9));
map.parts = map.parts.filter((p) => p.name !== "Tas" && p.name !== "SakuTas");
// Selembar kertas, bukan papan: ukuran part ada batas bawahnya, jadi sisanya ditanam di lantai.
for (const p of map.parts) if (p.name === "KertasJatuh") { p.size[1] = 0.05; p.position[1] = r(LANTAI - 0.008); }

// Lantai dan jalan yang pecah. Sedikit di atas permukaannya, tanpa tabrakan; dijauhkan dari kertas dan tikar.
const tipis = kotak.filter((b) => b.y1 < 0.75 && b.y0 > 0.05 && b.x1 - b.x0 < 12 && b.z1 - b.z0 < 12 && !/^(Plin|Lantai|Tangga)/.test(b.p.name)), pecah = [];
const LUAS = { retak_lantai: [2.9, 2.6], ubin: [2.4, 2.4], lubang: [2.6, 2.1], papan_lepas: [2.7, 2.1] };
function pecahkan([x0, z0, x1, z1], y, jenis, banyak) {
	for (let n = 0; n < banyak; n++) for (let i = 0; i < 30; i++) {
		const nama = jenis[Math.floor(acak() * jenis.length)], k = antara(0.65, 1.05), rebah = nama === "papan_lepas" || nama === "ubin";
		const putar = rebah ? 90 * Math.floor(acak() * 4) : antara(0, 360), j = Math.hypot(...LUAS[nama]) * k * (rebah ? 0.8 : 0.9);
		const x = antara(x0, x1), z = antara(z0, z1);
		if (x - j < x0 || x + j > x1 || z - j < z0 || z + j > z1) { if (nama !== "retak_lantai" || i < 15 || x - j * 0.7 < x0 || x + j * 0.7 > x1 || z - j * 0.7 < z0 || z + j * 0.7 > z1) continue; }
		if (tipis.some((b) => b.x0 < x + j && b.x1 > x - j && b.z0 < z + j && b.z1 > z - j) || pecah.some((q) => Math.hypot(q[0] - x, q[1] - z) < q[2] + j)) continue;
		pecah.push([x, z, j]);
		model("Lantai", nama, x, y + 0.012, z, putar, k);
		jumlah[nama] = (jumlah[nama] ?? 0) + 1;
		break;
	}
}
for (const g of map.buildings) for (const m of g.rooms) {
	const [x0, z0, x1, z1] = m.rect;
	pecahkan(m.rect, LANTAI, g.id === "aula" ? ["papan_lepas"] : ["ubin", "ubin", "retak_lantai"], Math.max(1, Math.round((x1 - x0) * (z1 - z0) / 110)));
}
for (const { rect } of map.roads) pecahkan(rect, 0.12, ["retak_lantai", "lubang", "retak_lantai"], Math.max(1, Math.round((rect[2] - rect[0]) * (rect[3] - rect[1]) / 70)));
pecahkan([-70, 55.6, 60, 65.4], 0.22, ["lubang", "retak_lantai", "retak_lantai"], 16);

for (const t of tembok) {
	// Kerusakan tiap sekian stud tembok, jenisnya bergantian. Dinding luar lebih parah, dan di sana goresannya paling banyak.
	const panjang = t[4] - t[3], luar = t[6], pilihan = luar ? ["retak", "retak", "kelupas", "cakaran", "kelupas", "cakaran", "kelupas", "retak"] : ["retak", "kelupas", "cakaran", "retak", "retak", "kelupas", "retak", "cakaran"];
	for (let k = 0; k < Math.max(1, Math.round(panjang / (luar ? 7 : 11))); k++) {
		const nama = pilihan[Math.floor(acak() * pilihan.length)];
		for (let i = 0; i < 24; i++) if (pasangDi(nama, t, nama === "cakaran" ? antara(0.8, 1.05) : antara(0.6, 1.1))) { jumlah[nama] = (jumlah[nama] ?? 0) + 1; break; }
	}
}

// ---- jaring laba-laba: di sudut plafon, dan sesekali rendah di pojok ruangan
let jaring = 0;
for (const g of map.buildings) for (const m of g.rooms) {
	const [x0, z0, x1, z1] = m.rect;
	for (const [x, z, putar] of [[x0, z0, 0], [x1, z0, 270], [x1, z1, 180], [x0, z1, 90]]) {
		const bebas = (y0, y1) => !kotak.some((b) => !/^(Plin|Lis|LisPlafon|Tembok|Noda|GarisPlafon|Plafon|Lantai|Atap)/.test(b.p.name) && b.x1 - b.x0 < 20 && b.z1 - b.z0 < 20 && b.x0 < x + 1.4 && b.x1 > x - 1.4 && b.z0 < z + 1.4 && b.z1 > z - 1.4 && b.y0 < y1 && b.y1 > y0);
		const dx = putar === 0 || putar === 90 ? 0.06 : -0.06, dz = putar === 0 || putar === 270 ? 0.06 : -0.06;
		if (acak() < 0.8) { model("Jaring", "jaring", x + dx, 10.9, z + dz, putar, antara(1, 1.7)); jaring++; }
		if (acak() < 0.4 && bebas(1.5, 5)) { model("Jaring", "jaring", x + dx, antara(4.2, 5.4), z + dz, putar, antara(0.7, 1)); jaring++; }
	}
}

// ---- rumput dan semak: rapat di kaki tembok, jarang di jalur orang
const GEDUNG = [[-48, -26, 38, 5], [-48, -80, 38, -48], [-107, -57, -67, -15], [61, -51, 97, -9]];
const jarakKotak = ([x0, z0, x1, z1], x, z) => Math.hypot(Math.max(x0 - x, 0, x - x1), Math.max(z0 - z, 0, z - z1));
const penting = [
	...map.parts.concat(parts).filter((p) => p.tags?.some((t) => ["Benda", "Baterai", "Pintu", "Gerbang", "TempatSembunyi", "Sesajen", "Altar", "TitikSosok"].includes(t))).map((p) => [p.position[0], p.position[2], p.tags.includes("Pintu") ? 4.5 : p.tags.includes("TempatSembunyi") ? 6 : 2.4]),
	...map.pieces.filter((p) => !p.grid).map((p) => [p.at[0], p.at[1], 2.2]), [-5, 33, 6],
	...parts.filter((p) => p.group === "Usang/Pohon").map((p) => [p.position[0], p.position[2], 1.5]),
];
const kebun = [-62, -146, 44, -101], rendah = kotak.filter((b) => b.y0 < 1.5 && !/^Tanah|Jalan/.test(b.p.name) && b.x1 - b.x0 < 60);
const boleh = (x, z, jari) =>
	x > bx0 + 1 && x < bx1 - 1 && z > bz0 + 1 && z < bz1 - 1 &&
	GEDUNG.every((g) => jarakKotak(g, x, z) > jari) && jarakKotak(kebun, x, z) > 0 &&
	map.roads.every((j) => jarakKotak(j.rect, x, z) > jari * 0.8) &&
	penting.every(([a, b, d]) => Math.hypot(a - x, b - z) > d + jari * 0.4) &&
	rendah.every((b) => jarakKotak([b.x0, b.z0, b.x1, b.z1], x, z) > jari * 0.45);
const tanam = [];
function coba(nama, x, z, jari, skala) {
	if (!boleh(x, z, jari) || tanam.some((q) => Math.hypot(q[0] - x, q[1] - z) < (q[2] + jari) * 0.75)) return;
	tanam.push([x, z, jari]);
	model("Halaman", nama, x, 0, z, antara(0, 360), skala);
}
const tepi = [];
for (const [x0, z0, x1, z1] of [...GEDUNG.map(([a, b, c, d]) => [a - 1, b - 1, c + 1, d + 1]), [bx0 + 2, bz0 + 2, bx1 - 2, bz1 - 2]]) {
	for (let x = x0; x <= x1; x += 2.6) tepi.push([x, z0], [x, z1]);
	for (let z = z0; z <= z1; z += 2.6) tepi.push([x0, z], [x1, z]);
}
for (const [x, z] of tepi) {
	const q = acak(), X = x + antara(-0.7, 0.7), Z = z + antara(-0.7, 0.7);
	if (q < 0.1) coba("semak", X, Z, 1.5, antara(0.8, 1.35)); else if (q < 0.55) coba("rumput", X, Z, 0.75, antara(0.8, 1.4));
}
for (let i = 0; i < 26; i++) {
	// Gerombolan: satu semak dikelilingi ilalang.
	const x = antara(bx0 + 5, bx1 - 5), z = antara(bz0 + 5, bz1 - 5);
	coba("semak", x, z, 1.5, antara(0.9, 1.5));
	for (let k = 0; k < 9; k++) coba("rumput", x + antara(-5, 5), z + antara(-5, 5), 0.75, antara(0.8, 1.5));
}
for (const [x, z] of [[-114, 44], [-60, 44], [-44, 44], [-72, 18], [34, 44], [60, 42], [80, 30], [100, 18], [-114, -30], [-58, -92], [58, -96], [100, -120], [-90, -100], [80, -100], [-100, -130], [76, -135], [50, -30]]) coba(acak() < 0.55 ? "bambu" : "pisang", x + antara(-2, 2), z + antara(-2, 2), 2.2, antara(0.85, 1.15));

// Kebun pisang di belakang: tempat pocongnya berdiri (client/TelurPaskah.luau).
for (const [x, z] of [[-54, -93], [60, -101], [-84, -96], [84, -106], [-90, -128]]) for (let k = 0; k < 7; k++) coba("pisang", x + antara(-6.5, 6.5), z + antara(-6.5, 6.5), 1.6, antara(0.9, 1.25));

map.parts.push(...parts);

// ---- model Blender lawan perabot: audit map hanya mengenal kotak part, jadi yang saling menembus diperiksa di sini.
const MENEMPEL = /^(retak|cakaran|kelupas|darah|seretan|jaring|sulur|retak_lantai|ubin|lubang|papan_lepas|rumput|semak|daftar_murid|saklar|kabel|noda|puing|plafon)/, ukuran = {};
const tabrak = [];
for (const p of map.parts.filter((p) => p.tags?.includes("Model3D"))) {
	const a = p.attributes, nama = a.Nama3D ?? a.Nama;
	if (MENEMPEL.test(nama)) continue;
	try { ukuran[nama] ??= JSON.parse(readFileSync(join(DIR, "generated/models", nama, "report.json"), "utf8")); } catch { continue; }
	const { low, high } = ukuran[nama], q = (a.Putar * Math.PI) / 180, c = Math.cos(q), t = Math.sin(q), xs = [], zs = [];
	for (const u of [low[0], high[0]]) for (const v of [low[2], high[2]]) { xs.push((u * c + v * t) * a.Skala); zs.push((-u * t + v * c) * a.Skala); }
	const [x, , z] = p.position, S = 0.12, m = { x0: x + Math.min(...xs) + S, x1: x + Math.max(...xs) - S, z0: z + Math.min(...zs) + S, z1: z + Math.max(...zs) - S, y0: a.Dasar + low[1] * a.Skala + S, y1: a.Dasar + high[1] * a.Skala - S };
	if (a.Rebah || high[0] - low[0] > 7) continue;
	const b = kotak.find((b) => b.p !== p && b.p.name !== "Sepatu" && !/Tas$/.test(b.p.name) && !(b.p.transparency >= 1) && b.p.name !== "Ilalang" && b.p.tags?.includes("Model3D") !== true && b.x1 - b.x0 < 14 && b.z1 - b.z0 < 14 && b.x0 < m.x1 && b.x1 > m.x0 && b.y0 < m.y1 && b.y1 > m.y0 && b.z0 < m.z1 && b.z1 > m.z0);
	if (b) tabrak.push(`${nama} di ${x},${z} menembus ${b.p.name}`);
}
if (tabrak.length) console.log("! model menembus perabot:\n  " + tabrak.join("\n  "));
simpanMap(MAP, map);
console.log(JSON.stringify({ part: parts.length, ...jumlah, jaring, halaman: tanam.length }));
