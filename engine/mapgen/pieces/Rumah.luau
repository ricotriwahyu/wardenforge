--!strict
--[[
	Rumah kampung: fondasi, dinding berlubang, kusen, pita cat bawah, teras bertiang,
	atap pelana, lampu teras. Pusat rumah = tengah denah, depan = -Z.
	Interior tertutup: jendela menyala/gelap adalah status rumah dalam game.
]]

local Atap = require("./Atap")
local Builder = require("../Builder")
local Dinding = require("./Dinding")
local Palette = require("../Palette")

export type Spec = {
	id: string,
	at: { number },
	yaw: number,
	size: { number }?,
	wall: string?,
	color: string?,
	band: string?,
	roof: string?,
	empty: boolean?,
}

local FLOOR = 0.6
local HEIGHT = 9
local THICK = 0.5
local TERRACE = 4
local PITCH = 28

local Rumah = {}

function Rumah.build(b: Builder.Builder, spec: Spec)
	local size = spec.size or { 14, 14 }
	local w, d = size[1] / 2, size[2] / 2
	local top = FLOOR + HEIGHT
	local wallMaterial = Palette.dinding[spec.wall or "tembok"]
	local wall = Palette.style(spec.color or "#8d8a7c", wallMaterial)
	local band = Palette.style(spec.band or "#3f4f49", wallMaterial)
	local trim = Palette.kayuTua
	local empty = spec.empty == true

	b:target(`pintu rumah {spec.id}`, 0, -d - 1, 5)
	b:box("Fondasi", -w - 0.4, -1, -d - TERRACE, w + 0.4, FLOOR, d + 0.4, Palette.semen)
	b:box("Undakan", -2, -1, -d - TERRACE - 1.2, 2, 0.32, -d - TERRACE, Palette.semen)

	local door = { x0 = -1.8, x1 = 1.8, y0 = FLOOR, y1 = FLOOR + 7 }
	local windowLeft = { x0 = -w + 1.4, x1 = -w + 4.2, y0 = FLOOR + 3, y1 = FLOOR + 6.5 }
	local windowRight = { x0 = w - 4.2, x1 = w - 1.4, y0 = FLOOR + 3, y1 = FLOOR + 6.5 }
	local sideWindow = { x0 = -1.6, x1 = 1.6, y0 = FLOOR + 3, y1 = FLOOR + 6.5 }

	Dinding.build(b, "DindingDepan", "x", -w, w, FLOOR, top, -d, -d + THICK, { door, windowLeft, windowRight }, wall)
	Dinding.build(b, "DindingBelakang", "x", -w, w, FLOOR, top, d - THICK, d, {}, wall)
	Dinding.build(b, "DindingKiri", "z", -d + THICK, d - THICK, FLOOR, top, -w, -w + THICK, { sideWindow }, wall)
	Dinding.build(b, "DindingKanan", "z", -d + THICK, d - THICK, FLOOR, top, w - THICK, w, { sideWindow }, wall)

	-- Pita cat setinggi lutut. Lubangnya selebar kusen pintu supaya tidak saling timpa.
	local bandTop, out = FLOOR + 2.2, 0.08
	local doorGap = { x0 = door.x0 - 0.3, x1 = door.x1 + 0.3, y0 = FLOOR, y1 = bandTop }
	Dinding.build(b, "PitaDepan", "x", -w - out, w + out, FLOOR, bandTop, -d - out, -d, { doorGap }, band)
	Dinding.build(b, "PitaBelakang", "x", -w - out, w + out, FLOOR, bandTop, d, d + out, {}, band)
	Dinding.build(b, "PitaKiri", "z", -d, d, FLOOR, bandTop, -w - out, -w, {}, band)
	Dinding.build(b, "PitaKanan", "z", -d, d, FLOOR, bandTop, w, w + out, {}, band)

	Dinding.kusen(b, "x", door, 0.3, -d, -1, 0.14, false, trim)
	b:box(
		"Pintu",
		door.x0,
		door.y0,
		-d + 0.12,
		door.x1,
		door.y1,
		-d + 0.34,
		Palette.style("#3d2a1c", "WoodPlanks", {
			tags = { "PintuRumah" },
			attributes = { RumahId = spec.id },
		})
	)
	b:add(
		"Gagang",
		"Ball",
		vector.create(1.35, FLOOR + 3.2, -d + 0.08),
		vector.create(0.3, 0.3, 0.3),
		vector.zero,
		Palette.besi
	)

	local glass = Palette.style(if empty then "#0d0f10" else "#1a1c1c", "Glass", {
		reflectance = 0.05,
		tags = { "Jendela" },
		attributes = { RumahId = spec.id },
	})
	for _, hole in { windowLeft, windowRight } do
		Dinding.kusen(b, "x", hole, 0.25, -d, -1, 0.12, true, trim)
		b:box("Kaca", hole.x0, hole.y0, -d + 0.18, hole.x1, hole.y1, -d + 0.32, glass)
		local middle = (hole.x0 + hole.x1) / 2
		b:box("Teralis", middle - 0.08, hole.y0, -d + 0.06, middle + 0.08, hole.y1, -d + 0.18, trim)
	end
	for _, side in { -1, 1 } do
		Dinding.kusen(b, "z", sideWindow, 0.25, side * w, side, 0.12, true, trim)
		local inner, outer = side * (w - 0.32), side * (w - 0.18)
		b:box(
			"Kaca",
			math.min(inner, outer),
			sideWindow.y0,
			sideWindow.x0,
			math.max(inner, outer),
			sideWindow.y1,
			sideWindow.x1,
			glass
		)
	end

	-- Teras: dua tiang, balok, gunungan depan.
	local front = -d - TERRACE + 0.3
	for _, x in { -w + 0.3, w - 0.3 } do
		b:box("TiangTeras", x - 0.3, FLOOR, front, x + 0.3, top - 0.5, front + 0.6, trim)
	end
	b:box("BalokTeras", -w, top - 0.5, front, w, top, front + 0.6, trim)
	Atap.gable(b, w, top, PITCH, front + 0.12, front + 0.48, Palette.kayu)
	Atap.gable(b, w, top, PITCH, -d, -d + THICK, wall)
	Atap.gable(b, w, top, PITCH, d - THICK, d, wall)
	Atap.build(b, {
		halfWidth = w,
		overhang = 1.4,
		z0 = front - 0.9,
		z1 = d + 0.9,
		base = top,
		pitch = PITCH,
		style = Palette.atap[spec.roof or "genteng"],
	})

	-- Lampu teras menempel di atas pintu.
	b:box("DudukanLampu", -0.25, FLOOR + 7.7, -d - 0.5, 0.25, FLOOR + 7.95, -d, Palette.besi)
	b:add(
		"LampuTeras",
		"Ball",
		vector.create(0, FLOOR + 7.42, -d - 0.32),
		vector.create(0.6, 0.6, 0.6),
		vector.zero,
		Palette.style("#2b2822", "SmoothPlastic", {
			castShadow = false,
			canCollide = false,
			tags = { "LampuRumah" },
			attributes = { RumahId = spec.id },
			children = { Palette.point("#ffb35c", 18, 1.2, false) },
		})
	)

	if empty then
		-- Papan silang di pintu rumah kosong. Beda kedalaman supaya tidak sebidang.
		local plank = Palette.kayuTua
		b:add(
			"PapanSilang",
			"Block",
			vector.create(0, FLOOR + 3.5, -d - 0.24),
			vector.create(4.6, 0.7, 0.2),
			vector.create(0, 0, 38),
			plank
		)
		b:add(
			"PapanSilang",
			"Block",
			vector.create(0, FLOOR + 3.5, -d - 0.42),
			vector.create(4.6, 0.7, 0.2),
			vector.create(0, 0, -34),
			plank
		)
	else
		b:box("BangkuTeras", -w + 0.9, FLOOR + 1.5, -d - 1.9, -w + 4.4, FLOOR + 1.75, -d - 0.5, Palette.bambu)
		for _, x in { -w + 1.1, -w + 4 } do
			b:box("KakiBangku", x, FLOOR, -d - 1.7, x + 0.2, FLOOR + 1.5, -d - 0.7, Palette.bambuTua)
		end
		b:post("Pot", w - 1.2, -d - 1.1, FLOOR, FLOOR + 1, 1.2, Palette.style("#6e3a26", "Slate"))
		for i = 0, 3 do
			b:add(
				"DaunPot",
				"Block",
				vector.create(w - 1.2, FLOOR + 1.6, -d - 1.1),
				vector.create(0.3, 1.5, 0.08),
				vector.create(12 + i * 6, i * 47 + 11, 0),
				Palette.daun
			)
		end
	end
end

return Rumah
