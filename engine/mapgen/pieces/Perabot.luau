--!strict
--[[
	Perabot dalam ruangan. Y=0 adalah lantai tempat benda berdiri; Build mengangkatnya ke
	permukaan lantai bangunan. Depan = -Z, jadi punggung benda yang menempel tembok ada di Z=0.
]]

local Atap = require("./Atap")
local Builder = require("../Builder")
local Palette = require("../Palette")
local Tulisan = require("../Tulisan")

type Builder = Builder.Builder
type Spec = { [string]: any }

local Perabot: { [string]: (b: Builder, spec: Spec, random: () -> number) -> () } = {}

local FORMIKA = Palette.style("#6f5a3e", "WoodPlanks")
local RANGKA = Palette.style("#41474a", "Metal")
local DUDUKAN = Palette.style("#7b4a2b", "Wood")
local LEMARI = Palette.style("#5d6660", "Metal")
local PAPAN = Palette.style("#1f332a", "Slate")

-- Ukuran kursi dipakai juga untuk pose terbalik di atas meja.
local MEJA, DUDUK = 2.6, 1.57
local MUNDUR = 1.3

function Perabot.bangku(b, spec, _random)
	b:box("DaunMeja", -1.2, MEJA - 0.15, -0.8, 1.2, MEJA, 0.8, FORMIKA)
	b:box("Laci", -1, 1.85, -0.7, 1, 1.95, 0.7, FORMIKA)
	for _, x in { -1.15, 1 } do
		for _, z in { -0.75, 0.6 } do
			b:box("KakiMeja", x, 0, z, x + 0.15, MEJA - 0.15, z + 0.15, RANGKA)
		end
	end
	if spec.chair == "none" then
		return
	end
	local up = spec.chair == "up"
	-- Terbalik: diputar 180 derajat pada sumbu Z, dudukan rebah di daun meja, sandaran
	-- menggantung tepat di belakang tepinya.
	local function part(
		name: string,
		x0: number,
		y0: number,
		z0: number,
		x1: number,
		y1: number,
		z1: number,
		style: Builder.Style
	)
		if up then
			local flip = DUDUK + MEJA
			b:box(name, -x1, flip - y1, z0 - MUNDUR, -x0, flip - y0, z1 - MUNDUR, style)
		else
			b:box(name, x0, y0, z0, x1, y1, z1, style)
		end
	end
	b:within("Kursi", 0, 0, 0, function()
		b.groups[b.group] = { tags = { "Kursi" } }
		part("Dudukan", -0.75, DUDUK - 0.12, 0.95, 0.75, DUDUK, 2.25, DUDUKAN)
		for _, x in { -0.7, 0.58 } do
			part("KakiKursi", x, 0, 1.05, x + 0.12, DUDUK - 0.12, 1.17, RANGKA)
			part("KakiKursi", x, 0, 2.1, x + 0.12, DUDUK - 0.12, 2.22, RANGKA)
			part("TiangSandaran", x, DUDUK, 2.1, x + 0.12, 3.1, 2.22, RANGKA)
		end
		part("Sandaran", -0.58, 2.4, 2.12, 0.58, 3.05, 2.2, DUDUKAN)
	end)
end

function Perabot.meja(b, _spec, _random)
	b:box("DaunMeja", -2.5, 2.7, -1.2, 2.5, 2.85, 1.2, FORMIKA)
	for _, x in { -2.35, 2.2 } do
		b:box("SisiMeja", x, 0, -1.05, x + 0.15, 2.7, 1.05, FORMIKA)
	end
	b:box("PanelDepan", -2.2, 0.6, -0.95, 2.2, 2.7, -0.85, FORMIKA)
	b:box("KotakLaci", 0.9, 1.5, -0.85, 2.2, 2.7, 0.9, FORMIKA)
	b:box("GagangLaci", 1.35, 2.1, 0.9, 1.75, 2.2, 1, RANGKA)
end

-- Muka papan dengan tulisannya, kalau layout memberinya.
local function papan(spec: Spec, width: number, height: number): Builder.Style
	if spec.text == nil then
		return PAPAN
	end
	return Palette.style(PAPAN.color, PAPAN.material, {
		children = Tulisan.onBox(spec.text, vector.create(width, height, 0.2), spec.textColor, "Front"),
	})
end

function Perabot.papanTulis(b, spec, _random)
	local half = (spec.width or 10) / 2
	local kayu = Palette.kayuTua
	b:box("Papan", -half, 3, -0.2, half, 7.2, 0, papan(spec, half * 2, 4.2))
	for _, x in { -half - 0.3, half } do
		b:box("TiangPapan", x, 0, -0.3, x + 0.3, 7.4, 0, kayu)
	end
	b:box("BingkaiAtas", -half, 7.2, -0.3, half, 7.4, 0, kayu)
	b:box("RakKapur", -half, 2.85, -0.6, half, 3, 0, kayu)
	b:box("Kapur", half * 0.4, 3, -0.45, half * 0.4 + 0.35, 3.08, -0.37, Palette.style("#d8d4c4", "SmoothPlastic"))
end

function Perabot.lemari(b, _spec, _random)
	b:box("BadanLemari", -1.8, 0, -1.6, 1.8, 7, 0, LEMARI)
	b:box("PintuLemari", -1.7, 0.3, -1.7, -0.05, 6.8, -1.6, LEMARI)
	-- Pintu kanan tidak pernah menutup rapat.
	b:box("PintuLemari", 0.05, 0.3, -1.75, 1.7, 6.8, -1.6, LEMARI)
	b:box("Gagang", -0.35, 3.3, -1.85, -0.2, 3.9, -1.7, RANGKA)
	b:box("Gagang", 0.2, 3.3, -1.9, 0.35, 3.9, -1.75, RANGKA)
end

function Perabot.dipan(b, _spec, _random)
	b:box("RangkaDipan", -1.6, 0.9, -3.2, 1.6, 1.2, 3.2, Palette.kayu)
	for _, x in { -1.6, 1.3 } do
		for _, z in { -3.2, 2.9 } do
			b:box("KakiDipan", x, 0, z, x + 0.3, 0.9, z + 0.3, Palette.kayuTua)
		end
	end
	b:box("Kasur", -1.5, 1.2, -3.1, 1.5, 1.7, 3.1, Palette.style("#7c7f78", "Fabric"))
	b:box("Bantal", -1, 1.7, 1.8, 1, 2.05, 2.9, Palette.style("#a39b88", "Fabric"))
	b:box("Selimut", -1.58, 1.65, -3.18, 1.58, 1.78, -0.6, Palette.style("#4d2f33", "Fabric"))
end

function Perabot.bangkuPanjang(b, spec, _random)
	local half = (spec.width or 6) / 2
	b:box("DudukanPanjang", -half, 1.5, -0.6, half, 1.7, 0.6, DUDUKAN)
	for _, x in { -half + 0.3, half - 0.6 } do
		b:box("KakiBangku", x, 0, -0.5, x + 0.3, 1.5, 0.5, Palette.kayuTua)
	end
end

function Perabot.tiangBendera(b, _spec, _random)
	b:box("Umpak", -2, -1, -2, 2, 0.5, 2, Palette.semen)
	b:box("Umpak", -1.1, 0.5, -1.1, 1.1, 1.2, 1.1, Palette.semen)
	b:post("Tiang", 0, 0, 1.2, 24, 0.35, Palette.style("#9a9d9a", "Metal"))
	b:add(
		"BolaTiang",
		"Ball",
		vector.create(0, 24.2, 0),
		vector.create(0.6, 0.6, 0.6),
		vector.zero,
		Palette.style("#8f7a3a", "Metal")
	)
	b:box("TaliBendera", 0.17, 3, -0.04, 0.25, 23.4, 0.04, Palette.tali)
end

function Perabot.papanPengumuman(b, spec, _random)
	local half = (spec.width or 7) / 2
	for _, x in { -half - 0.4, half } do
		b:box("TiangPapan", x, -1, -0.2, x + 0.4, 7.6, 0.2, Palette.kayuTua)
	end
	b:box("Papan", -half, 2.6, -0.12, half, 7, 0.12, papan(spec, half * 2, 4.4))
	Atap.build(b, {
		halfWidth = half + 0.4,
		overhang = 0.4,
		z0 = -1,
		z1 = 1,
		base = 7.6,
		pitch = 14,
		style = Palette.atap.genteng,
	})
end

return Perabot
