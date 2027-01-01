--!strict
--[[
	Tempat model Blender di dalam map: satu kotak tak terlihat seukuran modelnya. Kotak itu yang diaudit dan
	ditabrak pemain; bentuk aslinya dipasang klien (`ModelMap`) dan ikut terlihat di map_photo.
	`low` dan `high` datang dari report.json model itu, diisi mesin sebelum map dibangun.
]]

local Builder = require("../Builder")
local Palette = require("../Palette")

local ModelJadi = {}

function ModelJadi.size(spec: any): vector
	local scale = spec.scale or 1
	return vector.create(
		(spec.high[1] - spec.low[1]) * scale,
		(spec.high[2] - spec.low[2]) * scale,
		(spec.high[3] - spec.low[3]) * scale
	)
end

local function box(b: Builder.Builder, spec: any, y0: number, back: number)
	local size = ModelJadi.size(spec)
	b:box(
		"ModelBlender",
		-size.x / 2,
		y0,
		back - size.z,
		size.x / 2,
		y0 + size.y,
		back,
		Palette.style("#8a8a8a", "SmoothPlastic", {
			transparency = 1,
			canCollide = spec.solid ~= false,
			castShadow = false,
			tags = { "ModelBlender" },
			attributes = { Model = spec.model, Atas = if spec.top then spec.top * (spec.scale or 1) else nil },
		})
	)
end

function ModelJadi.floor(b: Builder.Builder, spec: any, _random: () -> number)
	box(b, spec, 0, ModelJadi.size(spec).z / 2)
end

-- Menempel di dinding: `y` adalah tengahnya, punggungnya rata dengan tembok.
function ModelJadi.wall(b: Builder.Builder, spec: any, _random: () -> number)
	box(b, spec, -ModelJadi.size(spec).y / 2, 0)
end

return ModelJadi
