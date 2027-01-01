--!strict
-- Benda luar ruangan yang memberi siluet dan muka bangunan. Y=0 = tanah, depan = -Z.

local Builder = require("../Builder")
local Palette = require("../Palette")
local Tulisan = require("../Tulisan")

type B = Builder.Builder
type Spec = { [string]: any }
type Random = () -> number

local s = Palette.style
local v = vector.create

local KAYU_TUA = s("#3a2a1c", "Wood")
local BESI = s("#3a3d3f", "Metal")

local Luar: { [string]: (b: B, spec: Spec, random: Random) -> () } = {}

local function between(random: Random, low: number, high: number): number
	return low + random() * (high - low)
end

-- Teras yang menempel di tembok (titik asal di muka temboknya).
function Luar.teras(b, spec, _random)
	local half, deep, high = (spec.width or 10) / 2, spec.depth or 5, spec.height or 8
	local slope = 9
	local tan, cos = math.tan(math.rad(slope)), math.cos(math.rad(slope))
	local thick = 0.25
	-- Sisi bawah atap di kedalaman z (z negatif = menjauh dari tembok).
	local function under(z: number): number
		return high + (deep + z) * tan
	end
	local long = (deep + 0.6) / cos
	local middle = -(deep + 0.6) / 2
	b:add(
		"AtapTeras",
		"Block",
		v(0, under(middle) + thick / 2 / cos, middle),
		v(half * 2 + 1.2, thick, long),
		v(slope, 0, 0),
		Palette.atap[spec.roof or "seng"]
	)
	local front = -deep + 0.3
	local count = math.max(2, math.floor(half * 2 / 7) + 1)
	for i = 1, count do
		local x = -half + 0.35 + (i - 1) * (half * 2 - 0.7) / (count - 1)
		b:box("UmpakTiang", x - 0.45, 0, front - 0.45, x + 0.45, 0.9, front + 0.45, Palette.semen)
		b:box("TiangTeras", x - 0.22, 0.9, front - 0.22, x + 0.22, high - 0.4, front + 0.22, KAYU_TUA)
		for _, side in { -1, 1 } do
			if (i > 1 or side > 0) and (i < count or side < 0) then
				b:beam(
					"SkurTeras",
					v(x + side * 0.2, high - 1.6, front),
					v(x + side * 1.2, high - 0.4, front),
					0.2,
					0.2,
					KAYU_TUA
				)
			end
		end
	end
	b:box("BalokTeras", -half, high - 0.4, front - 0.17, half, under(front) + 0.05, front + 0.17, KAYU_TUA)
	b:box("BalokTembok", -half, under(-0.3) - 0.4, -0.3, half, under(-0.3) + 0.05, 0, KAYU_TUA)
end

function Luar.undakan(b, spec, _random)
	local half, count = (spec.width or 5) / 2, math.clamp(spec.count or 2, 1, 8)
	local rise = spec.rise or 0.5
	for i = 1, count do
		b:box("Undakan", -half, 0, -(count - i + 1) * 1.2, half, i * rise, -(count - i) * 1.2, Palette.semen)
	end
end

function Luar.gapura(b, spec, _random)
	local half = (spec.width or 10) / 2
	local tembok = s(spec.color or "#8b8778", "Plaster")
	for _, side in { -1, 1 } do
		local x = side * (half + 0.9)
		b:box("PilarGapura", x - 0.9, -1, -0.9, x + 0.9, 9, 0.9, tembok)
		b:box("KakiPilar", x - 1.1, -1, -1.1, x + 1.1, 1.2, 1.1, Palette.semen)
		b:box("KepalaPilar", x - 1.15, 9, -1.15, x + 1.15, 9.5, 1.15, Palette.semen)
	end
	local size = v(half * 2, 1.8, 0.4)
	b:box(
		"Papan",
		-half,
		6.9,
		-0.2,
		half,
		8.7,
		0.2,
		s("#2e3b34", "Wood", {
			children = if spec.text
				then Tulisan.onBox(spec.text, size, spec.textColor or "#e2d8ba", nil, "Merriweather")
				else nil,
		})
	)
	b:box("BalokGapura", -half, 8.7, -0.32, half, 9, 0.32, KAYU_TUA)
	b:box("BalokGapura", -half, 6.6, -0.32, half, 6.9, 0.32, KAYU_TUA)
end

function Luar.papanTiang(b, spec, _random)
	local half, high = (spec.width or 5) / 2, spec.height or 2
	for _, x in { -half - 0.3, half } do
		b:box("TiangPapan", x, 0, -0.15, x + 0.3, 3.4 + high, 0.15, KAYU_TUA)
	end
	local size = v(half * 2, high, 0.2)
	b:box(
		"Papan",
		-half,
		3,
		-0.1,
		half,
		3 + high,
		0.1,
		s(spec.color or "#c9c0a4", "Wood", {
			children = if spec.text
				then Tulisan.onBox(spec.text, size, spec.textColor or "#1f1a14", nil, "Merriweather")
				else nil,
		})
	)
end

-- Pohon mati: batang bengkok, lalu dahan yang bercabang tiga kali sampai ranting halus.
local function pohonMati(b: any, high: number, random: () -> number)
	local kulit = s("#2e2620", "Wood")
	local tengah = v(between(random, -0.7, 0.7), high * 0.34, between(random, -0.7, 0.7))
	local atas = v(between(random, -1.4, 1.4), high * 0.7, between(random, -1.4, 1.4))
	b:beam("Batang", v(0, -1, 0), tengah, 1.3, 1.3, kulit)
	b:beam("BatangAtas", tengah, atas, 0.8, 0.8, kulit)
	local function grow(from: vector, heading: number, lift: number, long: number, thick: number, depth: number)
		local tip = from + v(math.cos(heading) * long, long * lift, math.sin(heading) * long)
		b:beam(if depth == 1 then "Dahan" else "Ranting", from, tip, thick, thick, kulit)
		if depth < 3 then
			for i = 1, 3 do
				local start = from + (tip - from) * (0.35 + 0.32 * (i - 1))
				local turn = heading + (if i % 2 == 0 then -1 else 1) * between(random, 0.4, 0.95)
				grow(
					start,
					turn,
					lift * between(random, 0.5, 1.4),
					long * between(random, 0.45, 0.65),
					thick * 0.5,
					depth + 1
				)
			end
		end
	end
	for i = 1, 6 do
		local along = 0.05 + i * 0.155
		grow(
			tengah + (atas - tengah) * along,
			i * 2.4 + random(),
			between(random, 0.35, 0.9),
			high * between(random, 0.24, 0.36),
			0.44,
			1
		)
	end
end

function Luar.pohon(b, spec, random)
	local high = spec.height or 16
	if spec.dead then
		pohonMati(b, high, random)
		return
	end
	local kulit = s("#3d3226", "Wood")
	b:post("Batang", 0, 0, -1, high * 0.5, 1.9, kulit)
	b:beam(
		"BatangAtas",
		v(0, high * 0.42, 0),
		v(between(random, -0.8, 0.8), high * 0.85, between(random, -0.8, 0.8)),
		1.1,
		1.1,
		kulit
	)
	for i = 1, 6 do
		local a = i * 2.4 + random() * 0.5
		local y = high * (0.36 + i * 0.065)
		local reach = between(random, 3, 5.5) * (high / 16)
		local tip = v(math.cos(a) * reach, y + between(random, 1.5, 3.2), math.sin(a) * reach)
		b:beam("Dahan", v(0, y, 0), tip, 0.5, 0.5, kulit)
		local size = between(random, 5, 7.5) * (high / 16)
		b:add(
			"Rimbun",
			"Ball",
			tip + v(0, 0.8, 0),
			v(size, size, size),
			v(0, 0, 0),
			s(if i % 3 == 0 then "#2a3d22" else "#22331d", "Grass", { canCollide = false })
		)
	end
end

function Luar.semak(b, _spec, random)
	for i = 1, 9 do
		local a, size = i * 2.4, between(random, 0.9, 2.1)
		local far = 0.3 + 0.16 * i
		b:add(
			"Semak",
			"Ball",
			v(math.cos(a) * far, size * 0.28 + between(random, 0, 0.7) * (1.8 - far), math.sin(a) * far),
			v(size, size * between(random, 0.7, 1.1), size),
			v(0, 0, 0),
			s(({ "#2a3d22", "#33451f", "#22331d" })[i % 3 + 1], "Grass", { canCollide = false })
		)
	end
end

-- Pakis dan ilalang: daun melengkung dari satu pangkal, yang membuat halaman terlihat lama ditinggal.
function Luar.pakis(b, spec, random)
	local reach = spec.spread or 2.6
	for i = 1, 18 do
		local a = i * 2.4 + random() * 0.4
		local far, up = reach * between(random, 0.5, 1), between(random, 0.9, 2.3)
		local base = v(math.cos(a) * 0.35, -0.05, math.sin(a) * 0.35)
		local bend = v(math.cos(a) * far * 0.55, up, math.sin(a) * far * 0.55)
		local tip = v(math.cos(a) * far, up * between(random, 0.45, 0.9), math.sin(a) * far)
		local daun = s(({ "#2f4224", "#3d4f2a", "#27381f" })[i % 3 + 1], "Grass", { canCollide = false })
		b:beam("Pakis", base, bend, 0.22, 0.1, daun)
		b:beam("Pakis", bend, tip, 0.16, 0.08, daun)
	end
end

function Luar.batu(b, _spec, random)
	for i = 1, 3 do
		local size = between(random, 0.9, 2) / i ^ 0.4
		b:add(
			"Batu",
			"Block",
			v(math.cos(i * 2.2) * 1.1, size * 0.25, math.sin(i * 2.2) * 1.1),
			v(size * 1.3, size, size),
			v(between(random, -20, 20), random() * 180, between(random, -20, 20)),
			s("#4e4c46", "Slate")
		)
	end
end

function Luar.menaraAir(b, spec, _random)
	local high = spec.height or 18
	for _, x in { -2.4, 2 } do
		for _, z in { -2.4, 2 } do
			b:box("KakiMenara", x, -1, z, x + 0.4, high, z + 0.4, BESI)
		end
	end
	for _, y in { high * 0.33, high * 0.66 } do
		b:box("PalangMenara", -2, y, -2.33, 2, y + 0.3, -2.07, BESI)
		b:box("PalangMenara", -2, y, 2.07, 2, y + 0.3, 2.33, BESI)
		b:box("PalangMenara", -2.33, y, -2, -2.07, y + 0.3, 2, BESI)
		b:box("PalangMenara", 2.07, y, -2, 2.33, y + 0.3, 2, BESI)
	end
	b:box("LantaiMenara", -3, high, -3, 3, high + 0.3, 3, KAYU_TUA)
	b:post("Tangki", 0, 0, high + 0.3, high + 5.3, 5.6, s("#5b4334", "CorrodedMetal"))
	b:post("TutupTangki", 0, 0, high + 5.3, high + 5.7, 6, BESI)
	b:post("PipaMenara", 0, 0, -1, high, 0.4, s("#5b4334", "CorrodedMetal"))
end

function Luar.sepeda(b, _spec, _random)
	local cat = s("#2c3a33", "Metal", { canCollide = false })
	local karet = s("#1a1917", "Rubber", { canCollide = false })
	for _, z in { -1.5, 1.5 } do
		for i = 0, 11 do
			local a, c = math.rad(i * 30), math.rad((i + 1) * 30)
			b:beam(
				"RodaSepeda",
				v(0, 1.05 + math.sin(a) * 1, z + math.cos(a) * 1),
				v(0, 1.05 + math.sin(c) * 1, z + math.cos(c) * 1),
				0.12,
				0.12,
				karet
			)
		end
		b:beam("JariSepeda", v(0, 0.1, z), v(0, 2, z), 0.06, 0.06, BESI)
	end
	b:beam("RangkaSepeda", v(0, 1.05, 1.5), v(0, 2.5, 0.5), 0.14, 0.14, cat)
	b:beam("RangkaSepeda", v(0, 1.05, 1.5), v(0, 1, 0.1), 0.13, 0.13, cat)
	b:beam("RangkaSepeda", v(0, 1, 0.1), v(0, 2.9, 0.65), 0.15, 0.15, cat)
	b:beam("RangkaSepeda", v(0, 1, 0.1), v(0, 2.6, -1.1), 0.16, 0.16, cat)
	b:beam("RangkaSepeda", v(0, 2.45, 0.5), v(0, 2.7, -1.1), 0.12, 0.12, cat)
	b:beam("GarpuSepeda", v(0, 1.05, -1.5), v(0, 3.2, -1), 0.17, 0.17, cat)
	b:box("SadelSepeda", -0.2, 2.85, 0.35, 0.2, 3, 1.05, s("#2a1d14", "Leather", { canCollide = false }))
	b:box("SetangSepeda", -0.75, 3.12, -1.08, 0.75, 3.24, -0.94, BESI)
	b:beam("StandarSepeda", v(0, 1, 0.3), v(0.6, 0, 0.4), 0.1, 0.1, BESI)
end

function Luar.drum(b, spec, _random)
	b:post("Drum", 0, 0, 0, 3, 2, s(spec.color or "#39505a", "CorrodedMetal"))
	for _, y in { 0.9, 1.9 } do
		b:post("RingDrum", 0, 0, y, y + 0.15, 2.12, BESI)
	end
	if spec.fire then
		b:post(
			"BaraDrum",
			0,
			0,
			2.7,
			3.08,
			1.7,
			s("#ff8a3c", "Neon", {
				castShadow = false,
				tags = { "FlickerLight" },
				children = { Palette.point("#ff9a4a", 20, 1.5, true) },
			})
		)
	end
end

function Luar.nisan(b, spec, _random)
	b:box("AlasNisan", -0.9, -0.5, -0.5, 0.9, 0.3, 0.5, Palette.semen)
	local size = v(1.4, 1.9, 0.3)
	b:box(
		"Nisan",
		-0.7,
		0.3,
		-0.15,
		0.7,
		2.2,
		0.15,
		s(spec.color or "#6d6a63", "Slate", {
			children = if spec.text then Tulisan.onBox(spec.text, size, spec.textColor or "#1d1b17", "Front") else nil,
		})
	)
	b:box("Gundukan", -0.8, -0.5, -4.2, 0.8, 0.45, -0.7, s("#33291d", "Ground"))
end

function Luar.genangan(b, spec, _random)
	local size = spec.size or 4
	b:post("Genangan", 0, 0, -0.3, 0.18, size, s("#0e1418", "Glass", { reflectance = 0.25, canCollide = false }))
	b:post(
		"Genangan",
		size * 0.35,
		size * 0.25,
		-0.3,
		0.24,
		size * 0.6,
		s("#0e1418", "Glass", { reflectance = 0.25, canCollide = false })
	)
end

return Luar
