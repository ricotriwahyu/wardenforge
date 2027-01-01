--!strict
--[[
	Isi ruangan: yang menempel di dinding, yang menggantung, perabot, dan barang kecil.
	  dinding   titik asal di muka tembok, Y=0 = tengah bendanya, tubuhnya ke arah -Z
	  gantung   titik asal di bawah plafon, tubuhnya ke bawah
	  lantai    Y=0 = lantai, depan = -Z, punggung perabot yang menempel tembok di Z=0
	  kecil     sama dengan lantai, tetapi Build menaruhnya di atas meja kalau ada meja di bawahnya
	Muka searah selalu berselisih 0.05 atau lebih supaya tidak berkedip.
]]

local Builder = require("../Builder")
local Cari = require("../Cari")
local Noda = require("./Noda")
local Palette = require("../Palette")
local Tulisan = require("../Tulisan")

type B = Builder.Builder
type Style = Builder.Style
type Spec = { [string]: any }
type Random = () -> number

local s = Palette.style
local v = vector.create

local KAYU = s("#5a4128", "Wood")
local KAYU_TUA = s("#3a2a1c", "Wood")
local BESI = s("#3a3d3f", "Metal")
local KARAT = s("#5b4334", "CorrodedMetal")
local KERTAS = "#cbbf9f"
local KUNINGAN = s("#8a6d35", "Metal")
local GELAP = s("#15130f", "SmoothPlastic")
local SAMPUL = { "#5d2b25", "#2f4038", "#6b5730", "#33424d", "#4a3b4a", "#7a6a4c" }

local Isi: { [string]: (b: B, spec: Spec, random: Random) -> () } = {}

local function between(random: Random, low: number, high: number): number
	return low + random() * (high - low)
end

local function pick(random: Random, list: { string }): string
	return list[1 + math.floor(random() * #list) % #list]
end

local function disc(b: B, name: string, x: number, y: number, z0: number, z1: number, wide: number, style: Style)
	b:add(name, "Cylinder", v(x, y, (z0 + z1) / 2), v(math.abs(z1 - z0), wide, wide), v(0, 90, 0), style)
end

local function lit(spec: Spec, color: string, range: number, brightness: number): { any }?
	if spec.lit == false then
		return nil
	end
	return { Palette.point(spec.lightColor or color, spec.range or range, spec.brightness or brightness, true) }
end

local function glow(spec: Spec, color: string, range: number, brightness: number): Style
	if spec.lit == false then
		return s("#2a2a28", "Glass")
	end
	return s(spec.lightColor or color, "Neon", {
		castShadow = false,
		tags = if spec.flicker then { "FlickerLight" } else nil,
		children = lit(spec, color, range, brightness),
	})
end

-- Sebaran spiral: titiknya merata dan tidak pernah berdempetan.
local function scatter(count: number, spread: number, random: Random, each: (x: number, z: number, i: number) -> ())
	local turn = random() * 6
	for i = 1, count do
		local radius = spread * math.sqrt((i - 0.5) / count)
		each(math.cos(turn + i * 2.4) * radius, math.sin(turn + i * 2.4) * radius, i)
	end
end

-- Tinggi permukaan di bawah titik lokal: kertas yang lewat tepi meja jatuh ke lantai.
local REACH = 4
local function rest(b: B, x: number, z: number): number
	local at = b:toWorld(v(x, 0, z))
	return Cari.surface(b.pieces, at.x, at.z, at.y - REACH, at.y + 0.25) - at.y
end

-- Barang sepanjang rak: buku berdiri, toples, kardus, dan celah kosong.
local function goods(b: B, x0: number, x1: number, y: number, deep: number, tall: number, fill: number, random: Random)
	local x = x0 + 0.12
	while x < x1 - 0.5 do
		if random() > fill then
			x += between(random, 0.4, 0.9)
			continue
		end
		local kind = random()
		if kind < 0.55 then
			for _ = 1, 3 + math.floor(random() * 5) do
				local wide = between(random, 0.12, 0.24)
				if x + wide > x1 - 0.1 then
					break
				end
				local high = math.min(tall, between(random, 0.7, 1.05))
				b:box("Buku", x, y, -deep + 0.2, x + wide, y + high, -0.2, s(pick(random, SAMPUL), "Cardboard"))
				x += wide
			end
		elseif kind < 0.8 then
			local wide = between(random, 0.4, 0.55)
			local high = math.min(tall, between(random, 0.55, 0.9))
			b:post("Toples", x + wide / 2, -deep / 2, y, y + high, wide, s("#59605a", "Glass"))
			x += wide
		else
			local wide = math.min(between(random, 0.7, 1.2), x1 - 0.1 - x)
			local high = math.min(tall, between(random, 0.5, 0.9))
			b:box("Kardus", x, y, -deep + 0.15, x + wide, y + high, -0.1, s("#6f5a3a", "Cardboard"))
			x += wide
		end
		x += between(random, 0.12, 0.4)
	end
end

-- Rak obat: botol cokelat, botol putih, dan dus bergaris, sebagian tumbang.
local BOTOL_OBAT = { "#5a3014", "#d8d4c4", "#6b3a18", "#3f6650", "#c9c6ba" }
local DUS_OBAT = { { "#d9d6ca", "#a33a30" }, { "#cfd6d4", "#2f6a86" }, { "#d8cfb4", "#4b7a4a" } }
local function medicine(
	b: B,
	x0: number,
	x1: number,
	y: number,
	deep: number,
	tall: number,
	fill: number,
	random: Random
)
	local x = x0 + 0.15
	while x < x1 - 0.6 do
		if random() > fill then
			x += between(random, 0.5, 1)
			continue
		end
		if random() < 0.62 then
			local color = pick(random, BOTOL_OBAT)
			for _ = 1, 2 + math.floor(random() * 3) do
				local wide = between(random, 0.24, 0.36)
				if x + wide > x1 - 0.15 then
					break
				end
				local high = math.min(tall - 0.16, between(random, 0.45, 0.75))
				local z = -deep * between(random, 0.42, 0.6)
				b:post("BotolObat", x + wide / 2, z, y, y + high, wide, s(color, "Glass"))
				b:post(
					"TutupObat",
					x + wide / 2,
					z,
					y + high,
					y + high + 0.12,
					wide * 0.6,
					s("#d5d2c6", "SmoothPlastic")
				)
				x += wide + 0.06
			end
		else
			local wide = math.min(between(random, 0.5, 0.9), x1 - 0.15 - x)
			local high, colors = math.min(tall, between(random, 0.35, 0.7)), pick(random, DUS_OBAT)
			b:box("DusObat", x, y, -deep + 0.25, x + wide, y + high, -0.2, s(colors[1], "Cardboard"))
			b:box(
				"GarisObat",
				x,
				y + high * 0.3,
				-deep + 0.2,
				x + wide,
				y + high * 0.55,
				-deep + 0.25,
				s(colors[2], "SmoothPlastic")
			)
			x += wide
		end
		x += between(random, 0.1, 0.35)
	end
end

-- ── Dinding ─────────────────────────────────────────────────────────────────

function Isi.poster(b, spec, random)
	local wide, high = spec.width or 1.6, spec.height or 2.2
	local size = v(wide, high, 0.06)
	b:add(
		"Poster",
		"Block",
		v(0, 0, -0.03),
		size,
		v(0, 0, spec.tilt or between(random, -2.5, 2.5)),
		s(spec.color or KERTAS, "SmoothPlastic", {
			castShadow = false,
			children = if spec.text then Tulisan.onBox(spec.text, size, spec.textColor or "#2b1f17", "Front") else nil,
		})
	)
end

local function board(b: B, spec: Spec, wide: number, high: number, z0: number, z1: number, faces: { string })
	local size = v(wide, high, z1 - z0)
	local texts = {}
	for _, face in if spec.text then faces else {} do
		for _, gui in Tulisan.onBox(spec.text, size, spec.textColor or "#e2d8ba", face, "Merriweather") do
			table.insert(texts, gui)
		end
	end
	b:box(
		"Papan",
		-wide / 2,
		-high / 2,
		z0,
		wide / 2,
		high / 2,
		z1,
		s(spec.color or "#2e3b34", "Wood", {
			children = if #texts > 0 then texts else nil,
		})
	)
	local a, c = z0 - 0.07, z1 + (if #faces > 1 then 0.07 else 0)
	b:box("Bingkai", -wide / 2 - 0.14, high / 2, a, wide / 2 + 0.14, high / 2 + 0.14, c, KAYU_TUA)
	b:box("Bingkai", -wide / 2 - 0.14, -high / 2 - 0.14, a, wide / 2 + 0.14, -high / 2, c, KAYU_TUA)
	for _, x in { -wide / 2 - 0.14, wide / 2 } do
		b:box("Bingkai", x, -high / 2, a, x + 0.14, high / 2, c, KAYU_TUA)
	end
end

function Isi.papanNama(b, spec, _random)
	board(b, spec, spec.width or 6, spec.height or 1.6, -0.18, 0, { "Front" })
end

function Isi.jam(b, spec, _random)
	local hour, minute = string.match(spec.time or "11:47", "^(%d+)[:.](%d+)$")
	local h, m = (tonumber(hour) or 11) % 12, (tonumber(minute) or 47) % 60
	disc(b, "BingkaiJam", 0, 0, -0.24, 0, 2, KAYU_TUA)
	disc(b, "MukaJam", 0, 0, -0.3, 0, 1.7, s("#c9c0a4", "SmoothPlastic"))
	for i = 0, 3 do
		b:add(
			"TandaJam",
			"Block",
			v(math.sin(i * math.pi / 2) * 0.7, math.cos(i * math.pi / 2) * 0.7, -0.325),
			v(0.08, 0.16, 0.05),
			v(0, 0, -i * 90),
			GELAP
		)
	end
	local function hand(degrees: number, long: number, wide: number, z: number)
		local a = math.rad(degrees)
		b:add(
			"JarumJam",
			"Block",
			v(-math.sin(a) * long / 2, math.cos(a) * long / 2, -0.3 - z / 2),
			v(wide, long, z),
			v(0, 0, degrees),
			GELAP
		)
	end
	hand(h * 30 + m / 2, 0.38, 0.1, 0.05)
	hand(m * 6, 0.56, 0.06, 0.1)
end

function Isi.foto(b, spec, _random)
	local wide, high = spec.width or 1.3, spec.height or 1.7
	b:pose(v(0, 0, 0), v(0, 0, spec.tilt or 0), function()
		b:box("BingkaiFoto", -wide / 2, -high / 2, -0.12, wide / 2, high / 2, 0, KAYU_TUA)
		b:box(
			"Foto",
			-wide / 2 + 0.13,
			-high / 2 + 0.13,
			-0.17,
			wide / 2 - 0.13,
			high / 2 - 0.13,
			-0.12,
			s("#8b7a5a", "SmoothPlastic")
		)
		disc(b, "Wajah", 0, high * 0.12, -0.22, -0.17, wide * 0.34, s("#3b3024", "SmoothPlastic"))
		b:box(
			"Bahu",
			-wide * 0.26,
			-high / 2 + 0.13,
			-0.27,
			wide * 0.26,
			-high * 0.08,
			-0.17,
			s("#2a221a", "SmoothPlastic")
		)
	end)
end

function Isi.papanPalang(b, spec, random)
	local wide, high = spec.width or 5, spec.height or 4
	local count = math.max(2, math.floor(high / 1.3 + 0.5))
	for i = 1, count do
		local y = -high / 2 + (i - 0.5) * high / count
		local far = if i % 2 == 0 then 0.27 else 0.4
		b:add(
			"PapanPalang",
			"Block",
			v(between(random, -0.2, 0.2), y, -far / 2),
			v(wide + 0.8, 0.6, far),
			v(0, 0, between(random, -5, 5)),
			KAYU
		)
	end
end

function Isi.tirai(b, spec, random)
	local wide, high = spec.width or 4, spec.height or 4.5
	b:add("BatangTirai", "Cylinder", v(0, high / 2, -0.5), v(wide + 0.6, 0.14, 0.14), v(0, 0, 0), KUNINGAN)
	for _, x in { -wide / 2 - 0.2, wide / 2 + 0.1 } do
		b:box("BraketTirai", x, high / 2 - 0.05, -0.5, x + 0.1, high / 2 + 0.05, 0, BESI)
	end
	local style = s(spec.color or "#5b4a3f", "Fabric", { canCollide = false })
	local step = wide / 8
	for i = 0, 7 do
		-- Dua lembar yang tersibak ke tepi; ujung bawahnya sobek tidak rata.
		if spec.open ~= false and (i == 3 or i == 4) then
			continue
		end
		local z = if i % 2 == 0 then -0.58 else -0.5
		b:box(
			"Tirai",
			-wide / 2 + i * step,
			-high / 2 + random() * 0.8,
			z,
			-wide / 2 + (i + 1) * step,
			high / 2,
			z + 0.1,
			style
		)
	end
end

function Isi.rakDinding(b, spec, random)
	local half = (spec.width or 4) / 2
	b:box("Rak", -half, -0.12, -1, half, 0, 0, KAYU)
	for _, x in { -half + 0.4, half - 0.52 } do
		b:box("SikuRak", x, -0.7, -0.6, x + 0.12, -0.12, 0, BESI)
	end
	local stock = if spec.goods == "medicine" then medicine else goods
	stock(b, -half, half, 0, 1, 1.1, spec.fill or 0.75, random)
end

function Isi.lampuDinding(b, spec, _random)
	b:box("DudukanLampu", -0.25, -0.4, -0.12, 0.25, 0.4, 0, BESI)
	b:box("LenganLampu", -0.06, 0.1, -0.6, 0.06, 0.19, -0.12, BESI)
	b:post("TudungLampu", 0, -0.6, 0.05, 0.25, 0.8, BESI)
	b:add("BohlamLampu", "Ball", v(0, -0.12, -0.6), v(0.42, 0.42, 0.42), v(0, 0, 0), glow(spec, "#ffca84", 16, 1.1))
end

function Isi.gantungan(b, spec, _random)
	local half = (spec.width or 3) / 2
	b:box("PapanGantungan", -half, -0.2, -0.12, half, 0.2, 0, KAYU_TUA)
	local count = math.max(2, math.floor(half * 2 / 0.9))
	for i = 1, count do
		local x = -half + (i - 0.5) * half * 2 / count
		b:box("Kait", x - 0.05, -0.12, -0.34, x + 0.05, 0, -0.12, BESI)
		if i == 1 then
			b:box("Jaket", x - 0.42, -2.5, -0.46, x + 0.42, -0.1, -0.12, s(spec.color or "#2f3a34", "Fabric"))
			b:box("LenganJaket", x - 0.62, -2.1, -0.4, x - 0.42, -0.3, -0.26, s(spec.color or "#2f3a34", "Fabric"))
			b:box("LenganJaket", x + 0.42, -2.1, -0.4, x + 0.62, -0.3, -0.26, s(spec.color or "#2f3a34", "Fabric"))
		elseif i == 3 then
			disc(b, "Topi", x, -0.35, -0.5, -0.12, 0.8, s("#4b2a22", "Fabric"))
		end
	end
end

-- ── Gantung ─────────────────────────────────────────────────────────────────

function Isi.kipas(b, spec, random)
	b:post("BatangKipas", 0, 0, -1.1, 0, 0.14, BESI)
	b:post("MesinKipas", 0, 0, -1.5, -1.1, 0.8, BESI)
	local turn = random() * 90
	for i = 0, if spec.broken then 2 else 3 do
		local a = math.rad(turn + i * 90)
		b:add(
			"BilahKipas",
			"Block",
			v(math.cos(a) * 1.75, -1.3, -math.sin(a) * 1.75),
			v(2.8, 0.08, 0.6),
			v(0, turn + i * 90, 0),
			KAYU
		)
	end
end

function Isi.lampuGantung(b, spec, _random)
	local drop = spec.drop or 2
	b:post("KabelLampu", 0, 0, -drop, 0, 0.08, Palette.kabel)
	b:post("LeherLampu", 0, 0, -drop - 0.35, -drop, 0.5, BESI)
	b:post("TudungLampu", 0, 0, -drop - 0.55, -drop - 0.35, 1.7, s(spec.color or "#2f4a40", "Metal"))
	b:add("BohlamLampu", "Ball", v(0, -drop - 0.72, 0), v(0.55, 0.55, 0.55), v(0, 0, 0), glow(spec, "#ffd090", 22, 1.2))
end

function Isi.papanGantung(b, spec, _random)
	local wide, high, drop = spec.width or 5, spec.height or 1.4, spec.drop or 1.2
	for _, x in { -wide / 2 + 0.5, wide / 2 - 0.5 } do
		b:post("RantaiPapan", x, 0, -drop, 0, 0.1, BESI)
	end
	b:pose(v(0, -drop - high / 2 - 0.14, 0), v(0, 0, 0), function()
		board(b, spec, wide, high, -0.1, 0.1, { "Front", "Back" })
	end)
end

-- ── Perabot ─────────────────────────────────────────────────────────────────

local function kursi(b: B, style: Style)
	for _, x in { -0.72, 0.58 } do
		b:box("KakiKursi", x, 0, -0.7, x + 0.14, 1.5, -0.56, KAYU_TUA)
		b:box("KakiKursi", x, 0, 0.56, x + 0.14, 3.6, 0.7, KAYU_TUA)
	end
	b:box("Dudukan", -0.8, 1.5, -0.78, 0.8, 1.64, 0.56, style)
	for _, y in { 2.3, 3.05 } do
		b:box("Sandaran", -0.58, y, 0.6, 0.58, y + 0.4, 0.66, style)
	end
end

function Isi.kursi(b, spec, random)
	local style = s(spec.color or "#6b4a2c", "Wood")
	if spec.fallen then
		b:pose(v(0, 0.7, 0), v(90, 0, 0), function()
			b:pose(v(0, 0, 0), v(0, between(random, -1, 1), 0), function()
				kursi(b, style)
			end)
		end)
	else
		kursi(b, style)
	end
end

function Isi.bangkuSandaran(b, spec, _random)
	local half = (spec.width or 6) / 2
	local style = s(spec.color or "#5a3d25", "WoodPlanks")
	for _, x in { -half + 0.25, half - 0.45 } do
		b:box("KakiBangku", x, 0, -0.75, x + 0.2, 1.4, 0.45, KAYU_TUA)
		b:box("TiangSandaran", x, 0, 0.45, x + 0.2, 3.4, 0.65, KAYU_TUA)
		b:box("LenganBangku", x, 2.2, -0.75, x + 0.2, 2.35, 0.45, KAYU_TUA)
		b:box("PenopangLengan", x, 1.4, -0.75, x + 0.2, 2.2, -0.6, KAYU_TUA)
	end
	for i = 0, 2 do
		b:box("BilahDudukan", -half, 1.4, -0.85 + i * 0.47, half, 1.55, -0.49 + i * 0.47, style)
	end
	for i = 0, 1 do
		b:box("BilahSandaran", -half, 2.05 + i * 0.7, 0.33, half, 2.5 + i * 0.7, 0.45, style)
	end
end

function Isi.sofa(b, spec, _random)
	local half = (spec.width or 5) / 2
	local kain, gelap = s(spec.color or "#5a3a33", "Fabric"), s("#2c211c", "Fabric")
	b:box("AlasSofa", -half, 0.2, -1.3, half, 1.1, 1, gelap)
	b:box("BantalanSofa", -half + 0.45, 1.1, -1.4, half - 0.45, 1.6, 0.45, kain)
	b:box("SandaranSofa", -half + 0.45, 1.1, 0.45, half - 0.45, 3.2, 1.05, kain)
	for _, x in { -half - 0.05, half - 0.45 } do
		b:box("LenganSofa", x, 0.15, -1.45, x + 0.5, 2.2, 1.1, kain)
	end
	for _, x in { -half + 0.08, half - 0.33 } do
		b:box("KakiSofa", x, 0, -1.1, x + 0.25, 0.2, -0.85, KAYU_TUA)
		b:box("KakiSofa", x, 0, 0.6, x + 0.25, 0.2, 0.85, KAYU_TUA)
	end
end

function Isi.rak(b, spec, random)
	local half, high, deep = (spec.width or 4) / 2, spec.height or 7, spec.depth or 1.3
	local kayu = s(spec.color or "#4a3522", "Wood")
	for _, x in { -half, half - 0.15 } do
		b:box("SisiRak", x, 0, -deep, x + 0.15, high, 0, kayu)
	end
	b:box("PunggungRak", -half + 0.15, 0, -0.1, half - 0.15, high - 0.1, 0, KAYU_TUA)
	local stock = if spec.goods == "medicine" then medicine else goods
	local levels = math.max(2, math.floor(high / 1.45))
	for i = 0, levels do
		local y = 0.15 + i * (high - 0.4) / levels
		b:box("PapanRak", -half + 0.15, y, -deep + 0.06, half - 0.15, y + 0.12, -0.1, kayu)
		if i < levels then
			stock(b, -half + 0.15, half - 0.15, y + 0.12, deep, (high - 0.4) / levels - 0.3, spec.fill or 0.7, random)
		end
	end
end

function Isi.lemariArsip(b, spec, _random)
	local besi = s(spec.color or "#4c5a54", "Metal")
	b:box("BadanArsip", -0.85, 0, -1.9, 0.85, 4.6, 0, besi)
	for i = 0, 3 do
		local y = 0.15 + i * 1.1
		local out = if spec.open and i == 2 then 1.1 else 0
		b:box("LaciArsip", -0.75, y, -2 - out, 0.75, y + 1, if out > 0 then -0.9 else -1.9, besi)
		b:box("LabelArsip", -0.25, y + 0.62, -2.06 - out, 0.25, y + 0.84, -2 - out, s(KERTAS, "SmoothPlastic"))
		b:box("GagangArsip", -0.25, y + 0.38, -2.12 - out, 0.25, y + 0.48, -2 - out, BESI)
	end
end

function Isi.konter(b, spec, _random)
	local half = (spec.width or 6) / 2
	local kayu = s(spec.color or "#4a3522", "WoodPlanks")
	b:box("BadanKonter", -half, 0.25, -0.8, half, 3.1, 0.8, kayu)
	b:box("AlasKonter", -half + 0.1, 0, -0.68, half - 0.1, 0.25, 0.7, KAYU_TUA)
	b:box("DaunKonter", -half - 0.2, 3.1, -1, half + 0.2, 3.28, 0.95, KAYU)
	local panels = math.max(2, math.floor(half * 2 / 1.8))
	for i = 1, panels do
		local x0, x1 = -half + (i - 1) * half * 2 / panels + 0.18, -half + i * half * 2 / panels - 0.18
		b:box("PanelKonter", x0, 0.6, -0.88, x1, 2.75, -0.8, KAYU_TUA)
	end
end

local function peti(b: B, x: number, y: number, z: number, size: number, yaw: number)
	b:pose(v(x, y, z), v(0, yaw, 0), function()
		local h = size / 2
		b:box("Peti", -h, 0, -h, h, size * 0.8, h, s("#6a5130", "WoodPlanks"))
		for _, side in { -h - 0.07, h } do
			for _, up in { 0.1, size * 0.8 - 0.4 } do
				b:box("BilahPeti", -h, up, side, h, up + 0.3, side + 0.07, KAYU_TUA)
			end
		end
	end)
end

function Isi.peti(b, spec, random)
	local count = math.clamp(spec.count or 3, 1, 5)
	local spots =
		{ { -1, 0, 0, 1.8 }, { 1.05, 0, 0.2, 1.6 }, { -0.7, 1.44, 0, 1.4 }, { 0, 0, -2, 1.5 }, { 2.7, 0, -0.4, 1.2 } }
	for i = 1, count do
		peti(b, spots[i][1], spots[i][2], spots[i][3], spots[i][4], between(random, -7, 7))
	end
end

function Isi.kardus(b, spec, random)
	local count = math.clamp(spec.count or 3, 1, 5)
	local spots = {
		{ -0.9, 0, 0, 1.5 },
		{ 0.95, 0, 0.1, 1.7 },
		{ -0.8, 1.05, 0, 1.2 },
		{ 0.2, 0, -1.8, 1.2 },
		{ 2.6, 0, -0.2, 1.1 },
	}
	for i = 1, count do
		local spot = spots[i]
		b:pose(v(spot[1], spot[2], spot[3]), v(0, between(random, -9, 9), 0), function()
			local w, h, d = spot[4] / 2, spot[4] * 0.7, spot[4] * 0.4
			b:box("Kardus", -w, 0, -d, w, h, d, s("#7a623d", "Cardboard"))
			b:box("Selotip", -w - 0.05, h - 0.4, -0.12, w + 0.05, h + 0.05, 0.12, s("#a08a5c", "SmoothPlastic"))
		end)
	end
end

function Isi.karpet(b, spec, _random)
	local size = spec.size or { 6, 4 }
	b:box("Karpet", -size[1] / 2, 0, -size[2] / 2, size[1] / 2, 0.1, size[2] / 2, s(spec.color or "#5a2f2a", "Fabric"))
end

function Isi.pot(b, spec, random)
	b:post("Pot", 0, 0, 0, 1.1, 1.2, s("#6e4130", "Slate"))
	b:post("TanahPot", 0, 0, 0.9, 1.16, 1, s("#241c15", "Ground"))
	local daun = if spec.dead then Palette.daunKering else Palette.daun
	for i = 1, 7 do
		local a = i * 0.9 + random() * 0.4
		local reach = between(random, 0.6, 1.2)
		local high = if spec.dead then between(random, 0.5, 1.2) else between(random, 1.3, 2.4)
		b:beam(
			"DaunPot",
			v(math.cos(a) * 0.15, 1.1, math.sin(a) * 0.15),
			v(math.cos(a) * reach, 1.1 + high, math.sin(a) * reach),
			0.3,
			0.05,
			daun
		)
	end
end

function Isi.ember(b, _spec, _random)
	b:post("Ember", 0, 0, 0, 1.1, 1.1, KARAT)
	b:post("AirEmber", 0, 0, 0.9, 1.16, 0.9, s("#11150f", "Glass", { transparency = 0.2 }))
	b:beam("GagangPel", v(0.1, 0.3, 0), v(1.3, 4.6, 0.3), 0.14, 0.14, KAYU)
end

function Isi.pintu(b, spec, _random)
	-- Engsel di kiri; `open` = derajat. Tidak menghalangi, karena buka-tutupnya urusan skrip.
	local wide, high = (spec.width or 3.5) - 0.3, (spec.height or 7.5) - 0.2
	local daun = s(spec.color or "#4b5a4c", "WoodPlanks", { canCollide = false, tags = { "DaunPintu" } })
	local besi = s("#8a6d35", "Metal", { canCollide = false })
	-- Lewat 100 derajat daunnya melipat ke tembok, jadi engselnya pindah ke muka kusen; kalau tidak, ia menembus kusennya.
	local open = math.min(spec.open or 65, 170)
	local out = 0.78 * math.clamp((open - 95) / 15, 0, 1)
	if out > 0 then
		for _, y in { high * 0.16, high * 0.82 } do
			b:box(
				"EngselPintu",
				-wide / 2 - 0.12,
				y,
				math.min(0.45, out - 0.1),
				-wide / 2 + 0.1,
				y + 0.3,
				out + 0.04,
				besi
			)
		end
	end
	b:pose(v(-wide / 2, 0, out), v(0, -open, 0), function()
		b:box("DaunPintu", 0, 0, -0.1, wide, high, 0.1, daun)
		for _, y in { 0.6, high * 0.52 } do
			for _, z in { -0.16, 0.1 } do
				b:box(
					"PanelPintu",
					0.4,
					y,
					z,
					wide - 0.4,
					y + high * 0.38,
					z + 0.06,
					s("#37443a", "WoodPlanks", { canCollide = false })
				)
			end
		end
		b:box("GagangPintu", wide - 0.35, high * 0.46, -0.28, wide - 0.2, high * 0.5, 0.28, besi)
	end)
end

function Isi.tangga(b, spec, _random)
	-- Bersandar ke tembok di belakangnya.
	local high = spec.height or 8
	for _, x in { -0.75, 0.75 } do
		b:beam("SisiTangga", v(x, 0, -2), v(x, high, -0.1), 0.16, 0.24, KAYU)
	end
	local steps = math.floor(high / 1.1)
	for i = 1, steps - 1 do
		local f = i / steps
		b:box(
			"AnakTangga",
			-0.67,
			high * f - 0.06,
			-2 + 1.9 * f - 0.09,
			0.67,
			high * f + 0.06,
			-2 + 1.9 * f + 0.09,
			KAYU_TUA
		)
	end
end

-- ── Barang kecil ────────────────────────────────────────────────────────────

function Isi.lampuMeja(b, spec, _random)
	b:post("AlasLampu", 0, 0, 0, 0.12, 0.8, KUNINGAN)
	b:post("BatangLampu", 0, 0, 0.12, 1.2, 0.1, KUNINGAN)
	b:box("TudungLampu", -0.55, 1.2, -0.32, 0.55, 1.42, 0.32, s(spec.color or "#2c4a3a", "Glass"))
	b:box("BohlamLampu", -0.42, 1.08, -0.2, 0.42, 1.2, 0.2, glow(spec, "#ffd28a", 11, 1.3))
end

function Isi.lilin(b, spec, random)
	for i = 1, math.clamp(spec.count or 3, 1, 7) do
		local a = i * 2.4
		local radius = if i == 1 then 0 else 0.22 + i * 0.07
		local high = between(random, 0.25, 0.7)
		local x, z = math.cos(a) * radius, math.sin(a) * radius
		b:post("Lilin", x, z, 0, high, 0.18, s("#cfc4a0", "SmoothPlastic", { canCollide = false }))
		b:post(
			"Api",
			x,
			z,
			high,
			high + 0.2,
			0.09,
			if i == 1
				then glow(spec, "#ffb35c", 10, 1.1)
				else s(
					if spec.lit == false then "#1b1814" else "#ffb35c",
					"Neon",
					{ castShadow = false, canCollide = false }
				)
		)
	end
end

function Isi.lentera(b, spec, _random)
	b:post("AlasLentera", 0, 0, 0, 0.2, 0.75, KARAT)
	b:post("KacaLentera", 0, 0, 0.2, 0.95, 0.5, glow(spec, "#ffbd6e", 14, 1.3))
	b:post("TutupLentera", 0, 0, 0.95, 1.15, 0.7, KARAT)
	b:box("GagangLentera", -0.06, 1.15, -0.06, 0.06, 1.45, 0.06, BESI)
end

function Isi.telepon(b, spec, _random)
	local hitam = s(spec.color or "#1b1a18", "SmoothPlastic")
	b:box("BadanTelepon", -0.5, 0, -0.42, 0.5, 0.42, 0.42, hitam)
	b:post("PutaranTelepon", 0, -0.08, 0.42, 0.5, 0.55, s("#b9ad8c", "SmoothPlastic"))
	if spec.off then
		-- Gagang terlepas di sampingnya.
		b:box("GagangTelepon", 0.7, 0, -0.55, 0.9, 0.18, 0.5, hitam)
	else
		b:box("KaitTelepon", -0.4, 0.42, 0.2, 0.4, 0.58, 0.36, hitam)
		b:box("GagangTelepon", -0.72, 0.58, 0.16, 0.72, 0.76, 0.4, hitam)
	end
end

function Isi.mesinTik(b, _spec, _random)
	b:box("BadanMesinTik", -0.7, 0, -0.6, 0.7, 0.35, 0.6, s("#26312c", "Metal"))
	b:add("RolMesinTik", "Cylinder", v(0, 0.55, 0.35), v(1.6, 0.34, 0.34), v(0, 0, 0), GELAP)
	b:box("DudukanRol", -0.6, 0.35, 0.2, 0.6, 0.45, 0.5, BESI)
	b:box("KertasMesinTik", -0.45, 0.62, 0.3, 0.45, 1.3, 0.36, s(KERTAS, "SmoothPlastic", { canCollide = false }))
	for row = 0, 1 do
		b:box("TutsMesinTik", -0.5, 0.35, -0.5 + row * 0.3, 0.5, 0.41, -0.32 + row * 0.3, s("#b9ad8c", "SmoothPlastic"))
	end
end

function Isi.radio(b, _spec, _random)
	b:box("BadanRadio", -0.85, 0, -0.35, 0.85, 1.05, 0.35, KAYU)
	disc(b, "SpeakerRadio", -0.32, 0.52, -0.41, -0.35, 0.7, s("#6b5a3c", "Fabric"))
	b:box("SkalaRadio", 0.15, 0.6, -0.41, 0.72, 0.85, -0.35, s("#c7a45c", "SmoothPlastic"))
	for _, x in { 0.28, 0.6 } do
		disc(b, "KenopRadio", x, 0.3, -0.47, -0.35, 0.2, GELAP)
	end
end

function Isi.buku(b, spec, random)
	local y = 0
	for _ = 1, math.clamp(spec.count or 4, 1, 9) do
		local high = between(random, 0.12, 0.2)
		local w, d = between(random, 0.42, 0.55), between(random, 0.3, 0.38)
		b:pose(v(0, y, 0), v(0, between(random, -14, 14), 0), function()
			b:box("Buku", -w, 0, -d, w, high, d, s(pick(random, SAMPUL), "Cardboard", { canCollide = false }))
		end)
		y += high
	end
end

function Isi.catatan(b, spec, random)
	-- Kertas atau buku terbuka yang bisa dibaca; tulisannya menghadap ke atas.
	local wide, deep = spec.width or 1.1, spec.height or 0.85
	local size = v(wide, 0.06, deep)
	b:add(
		"Catatan",
		"Block",
		v(0, 0.03, 0),
		size,
		v(0, between(random, -10, 10), 0),
		s(spec.color or "#d8ccaa", "SmoothPlastic", {
			canCollide = false,
			castShadow = false,
			children = if spec.text then Tulisan.onBox(spec.text, size, spec.textColor or "#2b1f17", "Top") else nil,
		})
	)
end

function Isi.botol(b, spec, random)
	scatter(math.clamp(spec.count or 4, 1, 8), 0.2 + (spec.count or 4) * 0.11, random, function(x, z)
		local high = between(random, 0.5, 0.85)
		b:post(
			"Botol",
			x,
			z,
			0,
			high,
			0.26,
			s(pick(random, { "#2f4a35", "#4a3520", "#59605a" }), "Glass", { canCollide = false })
		)
		b:post("LeherBotol", x, z, high, high + 0.28, 0.11, s("#2b3a2d", "Glass", { canCollide = false }))
	end)
end

function Isi.piring(b, _spec, _random)
	b:post("Piring", -0.3, 0, 0, 0.08, 0.7, s("#b5ae98", "SmoothPlastic", { canCollide = false }))
	b:post("SisaMakanan", -0.3, 0, 0.08, 0.17, 0.4, s("#2f2a1c", "Ground", { canCollide = false }))
	b:post("Gelas", 0.45, 0.1, 0, 0.42, 0.28, s("#7d8a84", "Glass", { canCollide = false }))
end

function Isi.boneka(b, spec, _random)
	local kain, kulit =
		s(spec.color or "#6d3f3a", "Fabric", { canCollide = false }), s("#a98d6c", "Fabric", { canCollide = false })
	b:box("BadanBoneka", -0.2, 0.1, -0.14, 0.2, 0.7, 0.14, kain)
	b:add("KepalaBoneka", "Ball", v(0.03, 0.92, -0.02), v(0.46, 0.46, 0.46), v(0, 0, 0), kulit)
	for _, x in { -0.19, 0.05 } do
		b:box("KakiBoneka", x, 0, -0.6, x + 0.14, 0.14, -0.06, kulit)
	end
	for _, x in { -0.33, 0.2 } do
		b:box("TanganBoneka", x, 0.2, -0.08, x + 0.13, 0.62, 0.08, kulit)
	end
end

function Isi.sepatu(b, spec, random)
	-- Berjajar rapi; yang terakhir selalu lebih kecil dan miring.
	local pairs = math.clamp(spec.count or 3, 1, 14)
	for i = 1, pairs do
		local x = (i - (pairs + 1) / 2) * 1.1
		local last = i == pairs and pairs > 1
		local size = if last then 0.65 else 1
		local style = s(
			if last then "#7a2f28" else pick(random, { "#2a211b", "#3d2f22", "#23282b" }),
			"Leather",
			{ canCollide = false }
		)
		for _, side in { -0.24 / size, 0.24 / size } do
			b:pose(v(x + side * size, rest(b, x + side * size, 0), 0), v(0, if last then 28 else 0, 0), function()
				b:box("Alas", -0.16 * size, 0, -0.42 * size, 0.16 * size, 0.12, 0.42 * size, style)
				b:box("Punggung", -0.13 * size, 0.12, -0.1 * size, 0.13 * size, 0.12 + 0.2 * size, 0.38 * size, style)
			end)
		end
	end
end

local function koper(b: B, spec: Spec)
	local kulit = s(spec.color or "#5b3a22", "Leather")
	b:box("Koper", -1.05, 0, -0.32, 1.05, 1.45, 0.32, kulit)
	for _, x in { -0.7, 0.55 } do
		b:box("SabukKoper", x, 0.06, -0.38, x + 0.15, 1.51, 0.38, KAYU_TUA)
	end
	b:box("GagangKoper", -0.3, 1.45, -0.07, 0.3, 1.68, 0.07, GELAP)
end

function Isi.koper(b, spec, random)
	if spec.fallen then
		b:pose(v(0, 0.38, 0), v(90, 0, 0), function()
			b:pose(v(0, -0.7, 0), v(0, 0, 0), function()
				koper(b, spec)
			end)
		end)
	else
		b:pose(v(0, 0, 0), v(0, between(random, -8, 8), 0), function()
			koper(b, spec)
		end)
	end
end

function Isi.tas(b, spec, _random)
	b:box("Tas", -0.6, 0, -0.35, 0.6, 1.05, 0.35, s(spec.color or "#3f4a3a", "Fabric"))
	b:box("TutupTas", -0.66, 0.6, -0.41, 0.66, 1.11, 0.41, s("#2f382c", "Fabric"))
	b:box("TaliTas", -0.35, 1.11, -0.05, 0.35, 1.4, 0.05, KAYU_TUA)
end

function Isi.kertas(b, spec, random)
	local count = math.clamp(spec.count or 7, 1, 20)
	scatter(count, spec.spread or 0.75 * math.sqrt(count), random, function(x, z)
		local style = s(
			pick(random, { "#b9ad8c", "#cbbf9f", "#a89c7c" }),
			"SmoothPlastic",
			{ canCollide = false, castShadow = false }
		)
		b:add("Kertas", "Block", v(x, rest(b, x, z) + 0.025, z), v(0.55, 0.05, 0.75), v(0, random() * 180, 0), style)
	end)
end

function Isi.reruntuh(b, spec, random)
	local count = math.clamp(spec.count or 9, 1, 24)
	local spread = spec.spread or 0.7 * math.sqrt(count)
	local tones = { spec.color or "#6f6b61", "#57534a", "#7d786c", "#5a3f33" }
	local n = 0
	scatter(count, spread, random, function(x, z)
		n += 1
		-- Sedikit bongkah, sisanya kerikil: ukuran yang seragam terlihat seperti balok mainan.
		local big = if n % 5 == 1 then 1 else 0.3 + random() * 0.3
		local w, h, d = between(random, 0.5, 1) * big, between(random, 0.2, 0.5) * big, between(random, 0.4, 0.9) * big
		b:add(
			"Reruntuh",
			if n % 3 == 0 then "Block" else "Wedge",
			v(x, rest(b, x, z) + h * 0.45, z),
			v(w, h, d),
			v(between(random, -9, 9), random() * 360, between(random, -9, 9)),
			s(tones[n % 4 + 1], if n % 4 == 3 then "Brick" else "Concrete", { canCollide = false })
		)
	end)
	-- Serbuk plester di sekelilingnya.
	for k = 1, 2 do
		local size = spread * between(random, 2.2, 3)
		Noda.cap(b, "floor", Noda.TEX.asap, 0, 0, size, size, random() * 360, 0.05 + k * 0.004, "#8f8a7e", 0.25)
	end
end

return Isi
