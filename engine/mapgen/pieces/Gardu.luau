--!strict
-- Gardu kentongan (titik jawab pemain) dan pos ronda (titik mulai, papan sandi).

local Atap = require("./Atap")
local Builder = require("../Builder")
local Palette = require("../Palette")

local Gardu = {}

local function text(value: string, size: number, color: { number }, font: string?): any
	return {
		name = "Label",
		className = "TextLabel",
		properties = {
			Text = value,
			TextSize = size,
			TextColor3 = color,
			Font = font or "PatrickHand",
			BackgroundTransparency = 1,
			Size = { UDim2 = { { 1, 0 }, { 1, 0 } } },
			TextWrapped = true,
		},
	}
end

function Gardu.sign(value: string, size: number, face: string): any
	return {
		name = "Papan",
		className = "SurfaceGui",
		properties = { Face = face, SizingMode = "PixelsPerStud", PixelsPerStud = 40, LightInfluence = 1 },
		children = { text(value, size, { 0.86, 0.82, 0.7 }) },
	}
end

-- Batang bambu tergantung dengan celah suara.
function Gardu.kentongan(b: Builder.Builder, id: string, x: number, y: number, z: number)
	b:target(`kentongan {id}`, x, z, 5)
	b:post(
		"Kentongan",
		x,
		z,
		y - 1.6,
		y + 1.6,
		1.1,
		Palette.style("#93804a", "Wood", {
			tags = { "Kentongan" },
			attributes = { GarduId = id },
		})
	)
	b:box("Celah", x - 0.1, y - 1, z - 0.62, x + 0.1, y + 1, z - 0.4, Palette.gelap)
end

function Gardu.build(b: Builder.Builder, id: string)
	b:box("Tapak", -1.6, -1, -1.4, 1.6, 0.25, 1.4, Palette.semen)
	b:box("Tiang", -0.3, 0.25, 0.4, 0.3, 8.25, 1, Palette.kayuTua)
	b:box("Lengan", -0.2, 7.2, -1, 0.2, 7.6, 0.4, Palette.kayuTua)
	b:box("Tali", -0.06, 5.5, -0.56, 0.06, 7.2, -0.44, Palette.tali)
	Gardu.kentongan(b, id, 0, 3.9, -0.5)
	Atap.build(b, {
		halfWidth = 1.5,
		overhang = 0.4,
		z0 = -1.7,
		z1 = 1.7,
		base = 7.62,
		pitch = 24,
		style = Palette.atap.seng,
	})
	b:box(
		"PelatNama",
		-1.1,
		5.95,
		0.26,
		1.1,
		6.95,
		0.4,
		Palette.style("#2e3b34", "Wood", {
			children = { Gardu.sign(`GARDU {id}`, 28, "Front") },
		})
	)
end

function Gardu.pos(b: Builder.Builder, id: string)
	local w, d, floor, top = 5, 4, 1.4, 9.2
	b:box("Panggung", -w, 1, -d, w, floor, d, Palette.kayu)
	for _, x in { -w + 0.4, w - 1 } do
		for _, z in { -d + 0.4, d - 1 } do
			b:box("Umpak", x, -1, z, x + 0.6, 1, z + 0.6, Palette.semen)
			b:box("TiangPos", x + 0.1, floor, z + 0.1, x + 0.5, top - 0.4, z + 0.5, Palette.bambuTua)
		end
	end
	for _, z in { -d + 0.4, d - 1 } do
		b:box("BalokPos", -w + 0.2, top - 0.4, z + 0.05, w - 0.2, top, z + 0.55, Palette.bambuTua)
	end
	b:box("Tangga", -1.6, -1, -d - 1.2, 1.6, 0.6, -d, Palette.semen)

	-- Dinding anyaman setengah tinggi di tiga sisi, di antara tiang.
	b:box("Gedek", -w + 0.9, floor, d - 0.8, w - 0.9, 6, d - 0.65, Palette.bambu)
	b:box("Gedek", -w + 0.65, floor, -d + 0.9, -w + 0.8, 4, d - 0.9, Palette.bambu)
	b:box("Gedek", w - 0.8, floor, -d + 0.9, w - 0.65, 4, d - 0.9, Palette.bambu)

	b:target("papan sandi", 0, d - 0.9, 5)
	b:box(
		"PapanSandi",
		-2.6,
		2.6,
		d - 0.95,
		2.6,
		5.7,
		d - 0.8,
		Palette.style("#1e2a25", "Slate", {
			tags = { "PapanSandi" },
		})
	)
	b:box("Tikar", -3.4, floor, -1.6, 1.4, floor + 0.06, 2.4, Palette.style("#7a5b34", "Fabric"))
	b:post("Termos", 2.6, 2.2, floor, floor + 1.3, 0.6, Palette.style("#6b1f1f", "Metal"))
	b:post("Gelas", 1.9, 1.7, floor, floor + 0.45, 0.32, Palette.style("#8a8f8c", "Glass", { canCollide = false }))

	Atap.gable(b, w - 0.2, top, 22, -d + 0.55, -d + 0.8, Palette.bambu)
	Atap.gable(b, w - 0.2, top, 22, d - 0.8, d - 0.55, Palette.bambu)
	Atap.build(b, {
		halfWidth = w - 0.2,
		overhang = 1.4,
		z0 = -d - 1.2,
		z1 = d + 1,
		base = top,
		pitch = 22,
		style = Palette.atap.genteng,
	})
	b:box("KabelLampu", -0.05, top - 1.2, -d + 0.55, 0.05, top - 0.4, -d + 0.65, Palette.kabel)
	b:add(
		"LampuPos",
		"Ball",
		vector.create(0, top - 1.4, -d + 0.6),
		vector.create(0.6, 0.6, 0.6),
		vector.zero,
		Palette.style("#ffd49a", "Neon", {
			canCollide = false,
			castShadow = false,
			children = { Palette.point("#ffc27a", 24, 1.3, true) },
		})
	)

	b:box("LenganPos", -w - 1.5, 6.4, -d + 0.6, -w + 0.5, 6.7, -d + 0.8, Palette.bambuTua)
	b:box("Tali", -w - 1.16, 5.6, -d + 0.64, -w - 1.04, 6.4, -d + 0.76, Palette.tali)
	Gardu.kentongan(b, id, -w - 1.1, 4, -d + 0.7)
end

return Gardu
