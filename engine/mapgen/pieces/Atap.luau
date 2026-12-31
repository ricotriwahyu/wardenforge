--!strict
--[[
	Atap pelana (nok sejajar Z). Dua bidang berhenti tepat di garis nok bagian bawah lalu
	ditutup bubungan. Kalau keduanya saling tembus di nok, ujung segitiganya z-fight:
	itu cacat paling umum pada atap buatan AI.
]]

local Builder = require("../Builder")
local Palette = require("../Palette")

export type Options = {
	halfWidth: number, -- sampai sisi luar dinding
	overhang: number,
	z0: number,
	z1: number,
	base: number, -- tinggi puncak dinding samping
	pitch: number,
	style: Builder.Style,
}

local THICKNESS = 0.35

local Atap = {}

function Atap.rise(halfWidth: number, pitch: number): number
	return halfWidth * math.tan(math.rad(pitch))
end

function Atap.build(b: Builder.Builder, o: Options)
	local cos, sin = math.cos(math.rad(o.pitch)), math.sin(math.rad(o.pitch))
	local ridge = o.base + Atap.rise(o.halfWidth, o.pitch)
	local length = (o.halfWidth + o.overhang) / cos
	local middle = (o.z0 + o.z1) / 2
	for _, side in { 1, -1 } do
		local center = vector.create(
			side * (cos * length / 2 + sin * THICKNESS / 2),
			ridge - sin * length / 2 + cos * THICKNESS / 2,
			middle
		)
		b:add(
			"Atap",
			"Block",
			center,
			vector.create(length, THICKNESS, o.z1 - o.z0),
			vector.create(0, 0, -side * o.pitch),
			o.style
		)
	end
	b:box(
		"Bubungan",
		-0.55,
		ridge + 0.05,
		o.z0 - 0.15,
		0.55,
		ridge + THICKNESS / cos + 0.12,
		o.z1 + 0.15,
		Palette.style(o.style.color, "Slate")
	)
end

-- Segitiga penutup di atas dinding depan/belakang.
function Atap.gable(
	b: Builder.Builder,
	halfWidth: number,
	base: number,
	pitch: number,
	z0: number,
	z1: number,
	style: Builder.Style
)
	local rise = Atap.rise(halfWidth, pitch)
	for _, side in { 1, -1 } do
		b:add(
			"Gunungan",
			"Wedge",
			vector.create(side * halfWidth / 2, base + rise / 2, (z0 + z1) / 2),
			vector.create(z1 - z0, rise, halfWidth),
			vector.create(0, -side * 90, 0),
			style
		)
	end
end

return Atap
