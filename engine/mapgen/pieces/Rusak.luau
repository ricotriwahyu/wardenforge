--!strict
-- Tanda bangunan yang ditinggalkan, dan perlengkapan rumah sakit. Aturan sumbunya sama dengan Isi.luau.

local Builder = require("../Builder")
local Cari = require("../Cari")
local Gedung = require("./Gedung")
local Noda = require("./Noda")
local Palette = require("../Palette")

type B = Builder.Builder
type Spec = { [string]: any }
type Random = () -> number

local s = Palette.style
local v = vector.create

local BESI = s("#6b6a62", "Metal")
local KARAT = s("#6e4a30", "CorrodedMetal")
local KARET = s("#1c1b19", "Rubber")

local Rusak: { [string]: (b: B, spec: Spec, random: Random) -> () } = {}

local function between(random: Random, low: number, high: number): number
	return low + random() * (high - low)
end

local function rest(b: B, x: number, z: number): number
	local at = b:toWorld(v(x, 0, z))
	return Cari.surface(b.pieces, at.x, at.z, at.y - 4, at.y + 0.3) - at.y
end

function Rusak.sulur(b, spec, random)
	local half, high = (spec.width or 4) / 2, spec.height or 7
	Gedung.vines(b, -half, half, -high / 2, high / 2, spec.amount or 0.7, random)
end

-- Cat mengelupas: garis tepinya satu lengkung tak beraturan, diiris mendatar. Irisan yang lebarnya hampir sama
-- digabung, jadi tepinya halus dengan part sedikit. Luka yang lebih dalam duduk di dalam luka pertama.
function Rusak.catKelupas(b, spec, random)
	local wide, high = spec.width or 6, spec.height or 5
	local under, core = spec.color or "#77705f", "#54443a"
	local count = math.max(1, math.floor(wide / 2.6))
	local column = wide / count
	local paint = s(under, "Concrete", { canCollide = false, castShadow = false })
	local deep = s(core, "Brick", { canCollide = false, castShadow = false })
	local function wound(cx: number, cy: number, rx: number, ry: number, near: number, far: number, style: any)
		local STEP, SNAP = 0.07, 0.09
		local p1, p2, p3 = random() * 6.3, random() * 6.3, random() * 6.3
		-- Jari-jari ke kiri (side -1) atau kanan pada ketinggian f (-1..1).
		local function reach(f: number, side: number): number
			local round = math.sqrt(math.max(0, 1 - f * f))
			local a = f * 2.4 * side
			local rough = 0.2 * math.sin(a * 2 + p1) + 0.14 * math.sin(a * 5 + p2) + 0.09 * math.sin(a * 11 + p3 + side)
			return math.clamp(round * (0.86 + rough) * rx, 0, rx)
		end
		local rows = math.max(4, math.floor(ry * 2 / STEP))
		local from, left, right = 0, -1, -1
		local function slice(to: number)
			if left + right > 0.12 then
				local y0, y1 = cy - ry + from * STEP, cy - ry + to * STEP
				b:box("CatKelupas", cx - left, y0, -far, cx + right, y1, -near, style)
			end
		end
		for row = 0, rows - 1 do
			local f = ((row + 0.5) * STEP - ry) / ry
			local l, r = reach(f, -1), reach(f, 1)
			if left < 0 or math.abs(l - left) > SNAP or math.abs(r - right) > SNAP then
				if left >= 0 then
					slice(row)
				end
				from, left, right = row, l, r
			end
		end
		slice(rows)
	end
	for i = 1, count do
		local rx = math.min(column * between(random, 0.34, 0.5), column / 2 - 0.02)
		local ry = high * between(random, 0.22, 0.48)
		local cx = -wide / 2 + (i - 0.5) * column
		local cy = between(random, -(high / 2 - ry), high / 2 - ry)
		wound(cx, cy, rx, ry, 0, 0.05, paint)
		if rx > 0.8 then
			wound(
				cx + between(random, -0.1, 0.1) * rx,
				cy + between(random, -0.15, 0.15) * ry,
				rx * 0.55,
				ry * between(random, 0.35, 0.55),
				0.05,
				0.1,
				deep
			)
		end
		-- Kotoran yang menempel di plester terbuka membuat tepinya tidak tegas.
		Noda.cap(b, "wall", Noda.TEX.asap, cx, cy, rx * 2.9, ry * 2.7, random() * 360, 0.108, "#2b251b", 0)
		Noda.cap(b, "wall", Noda.TEX.urat, cx, cy, rx * 1.8, ry * 1.8, random() * 360, 0.112, "#6a6252", 0.35)
		-- Kulit cat yang masih menggantung di tepi luka.
		for _ = 1, 3 do
			local side = if random() < 0.5 then -1 else 1
			b:add(
				"CatGulung",
				"Wedge",
				v(cx + side * rx * 0.8, cy + between(random, -0.6, 0.6) * ry, -0.12),
				v(0.05, between(random, 0.3, 0.75), between(random, 0.16, 0.36)),
				v(between(random, 10, 20), 90 + side * between(random, 8, 24), between(random, -14, 14)),
				s("#a59f8c", "Plaster", { canCollide = false })
			)
		end
	end
end

function Rusak.panelRuntuh(b, spec, random)
	local count = math.clamp(spec.count or 5, 1, 12)
	local turn = random() * 6
	for i = 1, count do
		local radius = 0.85 * math.sqrt(i - 0.5) * (spec.spread or 1.6) / 1.2
		local x, z = math.cos(turn + i * 2.4) * radius, math.sin(turn + i * 2.4) * radius
		local tilt = between(random, 3, 11)
		local w, d = between(random, 1.6, 3), between(random, 1.2, 2.2)
		b:add(
			"PanelRuntuh",
			"Block",
			v(x, rest(b, x, z) + 0.03 + math.sin(math.rad(tilt)) * d / 2, z),
			v(w, 0.12, d),
			v(tilt, random() * 180, 0),
			s(if i % 3 == 0 then "#8f8b7c" else spec.color or "#3d5049", "Plaster", { canCollide = false })
		)
	end
end

function Rusak.kayuBekas(b, spec, random)
	for i = 1, math.clamp(spec.count or 5, 1, 10) do
		local long = between(random, 2.6, 5)
		local yaw = between(random, -38, 38)
		b:add(
			"KayuBekas",
			"Block",
			v(between(random, -0.5, 0.5), 0.11 + (i - 1) * 0.22, 0),
			v(long, 0.22, between(random, 0.3, 0.55)),
			v(0, yaw, 0),
			s(if i % 2 == 0 then "#5b4129" else "#3f2c1c", "Wood", { canCollide = false })
		)
	end
end

function Rusak.selang(b, spec, random)
	local long = spec.width or 8
	local steps = math.max(6, math.floor(long * 1.4))
	local phase = random() * 6
	local last: vector? = nil
	for i = 0, steps do
		local f = i / steps
		local p = v((f - 0.5) * long, 0.1, math.sin(phase + f * 7) * 1.1 + math.sin(phase * 2 + f * 13) * 0.4)
		if last then
			b:beam("Selang", last, p, 0.2, 0.2, s(spec.color or "#4a2f24", "Rubber", { canCollide = false }))
		end
		last = p
	end
end

local function roda(b: B, x: number, z: number)
	b:box("GarpuRoda", x - 0.05, 0.3, z - 0.05, x + 0.05, 0.6, z + 0.05, BESI)
	b:add("Roda", "Cylinder", v(x, 0.2, z), v(0.14, 0.4, 0.4), v(0, 0, 0), KARET)
end

function Rusak.troli(b, spec, _random)
	local style = if spec.color then s(spec.color, "CorrodedMetal") else KARAT
	local function body()
		for _, x in { -0.9, 0.9 } do
			for _, z in { -1.5, 1.5 } do
				b:box("TiangTroli", x - 0.07, 0.6, z - 0.07, x + 0.07, 3.6, z + 0.07, style)
				roda(b, x, z)
			end
		end
		for _, y in { 0.75, 2, 3.4 } do
			for _, x in { -0.9, 0.9 } do
				b:box("RangkaTroli", x - 0.05, y, -1.43, x + 0.05, y + 0.1, 1.43, style)
			end
			for _, z in { -1.5, 1.5 } do
				b:box("RangkaTroli", -0.83, y, z - 0.05, 0.83, y + 0.1, z + 0.05, style)
			end
		end
		b:box("RakTroli", -0.85, 0.79, -1.45, 0.85, 0.83, 1.45, s("#4b4a42", "DiamondPlate"))
		if spec.loaded ~= false then
			b:box("RakTroli", -0.85, 2.03, -1.45, 0.85, 2.08, 1.45, s("#4b4a42", "DiamondPlate"))
			for i = 0, 3 do
				b:post(
					"BotolObat",
					-0.4 + (i % 2) * 0.55,
					-1 + i * 0.6,
					2.08,
					2.6 + (i % 3) * 0.15,
					0.28,
					s(if i % 2 == 0 then "#4a3520" else "#59605a", "Glass")
				)
			end
		end
	end
	if spec.fallen then
		b:pose(v(0, 0.97, 0), v(0, 0, 90), function()
			b:pose(v(0, -2, 0), v(0, 0, 0), body)
		end)
	else
		body()
	end
end

function Rusak.ranjang(b, spec, _random)
	-- Ranjang dorong rumah sakit, 3 x 7; kepala di +Z.
	for _, x in { -1.2, 1.2 } do
		for _, z in { -3, 3 } do
			b:box("KakiRanjang", x - 0.08, 0.6, z - 0.08, x + 0.08, 1.7, z + 0.08, BESI)
			roda(b, x, z)
		end
		b:box("RangkaRanjang", x - 0.1, 1.7, -3.3, x + 0.1, 1.95, 3.3, BESI)
		b:box("PagarRanjang", x * 1.125 - 0.05, 2.75, -1.6, x * 1.125 + 0.05, 2.87, 1.8, BESI)
		for _, z in { -1.5, 0.1, 1.6 } do
			b:box("PagarRanjang", x * 1.125 - 0.05, 1.75, z, x * 1.125 + 0.05, 2.75, z + 0.1, BESI)
		end
	end
	b:box("PapanRanjang", -1.1, 1.76, -3.3, 1.1, 1.88, 3.3, BESI)
	for _, z in { -3.4, 3.3 } do
		b:box("UjungRanjang", -1.3, 1.6, z, 1.3, if z > 0 then 4 else 3.1, z + 0.1, s("#7c7f74", "Metal"))
	end
	b:box("Kasur", -1.1, 1.88, -3.2, 1.1, 2.35, 3.2, s(spec.color or "#8c8672", "Fabric"))
	b:box("Bantal", -0.8, 2.35, 2, 0.8, 2.65, 3, s("#a39d88", "Fabric"))
	if spec.straps then
		for _, z in { -1.8, 0.2 } do
			b:box("SabukRanjang", -1.16, 1.95, z, 1.16, 2.42, z + 0.25, s("#3a2618", "Leather"))
		end
	else
		b:box("Selimut", -1.18, 1.95, -3.1, 1.18, 2.42, 0.6, s("#5f7069", "Fabric"))
	end
end

function Rusak.kursiRoda(b, spec, _random)
	local kain = s(spec.color or "#2c3a3a", "Leather")
	for _, x in { -1, 1 } do
		for i = 0, 11 do
			local a, c = math.rad(i * 30), math.rad((i + 1) * 30)
			b:beam(
				"RodaBesar",
				v(x * 1.04, 1.1 + math.sin(a) * 1.05, 0.5 + math.cos(a) * 1.05),
				v(x * 1.04, 1.1 + math.sin(c) * 1.05, 0.5 + math.cos(c) * 1.05),
				0.12,
				0.12,
				KARET
			)
		end
		b:beam("JariRoda", v(x * 1.04, 0.1, 0.5), v(x * 1.04, 2.1, 0.5), 0.05, 0.05, BESI)
		b:beam("JariRoda", v(x * 1.04, 1.1, -0.5), v(x * 1.04, 1.1, 1.5), 0.06, 0.06, BESI)
		b:add("RodaKecil", "Cylinder", v(x * 0.8, 0.28, -1.1), v(0.22, 0.56, 0.56), v(0, 0, 0), KARET)
		b:box("RangkaKursi", x * 0.8 - 0.06, 0.4, -1.16, x * 0.8 + 0.06, 1.7, -1.04, BESI)
		b:box("LenganKursi", x * 0.8 - 0.1, 2.5, -0.97, x * 0.8 + 0.1, 2.62, 0.8, KARET)
		b:box("RangkaKursi", x * 0.8 - 0.06, 1.7, -0.9, x * 0.8 + 0.06, 2.5, -0.78, BESI)
		b:box("RangkaKursi", x * 0.8 - 0.06, 1.1, 0.8, x * 0.8 + 0.06, 3.7, 0.92, BESI)
		b:box("PijakanKaki", x * 0.45 - 0.3, 0.3, -1.9, x * 0.45 + 0.3, 0.38, -1.1, BESI)
		b:box("PegangKursi", x * 0.8 - 0.09, 3.7, 0.75, x * 0.8 + 0.09, 3.85, 1.35, KARET)
	end
	b:box("AsKursi", -1.04, 1.09, 0.44, 1.04, 1.21, 0.56, BESI)
	b:box("Dudukan", -0.74, 1.6, -1.1, 0.74, 1.78, 0.8, kain)
	b:box("Sandaran", -0.74, 1.78, 0.8, 0.74, 3.5, 0.92, kain)
end

function Rusak.tiangInfus(b, _spec, _random)
	for i = 0, 3 do
		local a = math.rad(i * 90 + 20)
		b:beam("KakiInfus", v(0, 0.3, 0), v(math.cos(a) * 0.9, 0.03, math.sin(a) * 0.9), 0.1, 0.1, BESI)
	end
	b:post("TiangInfus", 0, 0, 0.2, 6.1, 0.12, BESI)
	b:box("KaitInfus", -0.5, 5.9, -0.05, 0.5, 6, 0.05, BESI)
	b:box(
		"KantongInfus",
		0.22,
		4.9,
		-0.12,
		0.62,
		5.9,
		0.12,
		s("#a9a98f", "Glass", { transparency = 0.25, canCollide = false })
	)
	b:beam(
		"SelangInfus",
		v(0.42, 4.9, 0),
		v(0.16, 2.6, 0.1),
		0.05,
		0.05,
		s("#a9a98f", "SmoothPlastic", { canCollide = false })
	)
end

-- Kanopi beton datar di depan pintu masuk (titik asal di muka tembok).
function Rusak.kanopi(b, spec, _random)
	local half, deep, high = (spec.width or 14) / 2, spec.depth or 9, spec.height or 9.5
	local beton = s(spec.color or "#7a7870", "Concrete")
	b:box("Kanopi", -half, high, -deep, half, high + 1, 0, beton)
	b:box(
		"BibirKanopi",
		-half - 0.15,
		high - 0.3,
		-deep - 0.15,
		half + 0.15,
		high + 0.3,
		-deep,
		s("#55534c", "Concrete")
	)
	for _, x in { -half + 0.6, half - 1.8 } do
		b:box("TiangKanopi", x, 0, -deep + 0.6, x + 1.2, high, -deep + 1.8, beton)
	end
	if spec.text then
		local Tulisan = require("../Tulisan")
		local wide = half * 1.6
		b:box(
			"Papan",
			-wide / 2,
			high + 1,
			-deep + 0.1,
			wide / 2,
			high + 2.8,
			-deep + 0.4,
			s("#7c2f2a", "Metal", {
				children = Tulisan.onBox(
					spec.text,
					v(wide, 1.8, 0.3),
					spec.textColor or "#e2d8ba",
					"Front",
					"GothamBold"
				),
			})
		)
	end
end

return Rusak
