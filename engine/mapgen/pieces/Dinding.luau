--!strict
-- Dinding berlubang: lubang pintu/jendela dipotong lewat Rects, bukan ditumpuk part.

local Builder = require("../Builder")
local Rects = require("../Rects")

local Dinding = {}

--[[
	axis "x": membentang sepanjang X, tebal di Z (a0..a1 = X, t0..t1 = Z).
	axis "z": membentang sepanjang Z, tebal di X.
	Lubang memakai koordinat (sepanjang, tinggi).
]]
function Dinding.build(
	b: Builder.Builder,
	name: string,
	axis: string,
	a0: number,
	a1: number,
	y0: number,
	y1: number,
	t0: number,
	t1: number,
	holes: { Rects.Rect },
	style: Builder.Style
)
	for _, r in Rects.combine({ { x0 = a0, y0 = y0, x1 = a1, y1 = y1 } }, holes) do
		if axis == "x" then
			b:box(name, r.x0, r.y0, t0, r.x1, r.y1, t1, style)
		else
			b:box(name, t0, r.y0, r.x0, t1, r.y1, r.x1, style)
		end
	end
end

-- Bingkai di sekeliling lubang, menempel di luar dinding dan menonjol `depth`.
function Dinding.kusen(
	b: Builder.Builder,
	axis: string,
	hole: Rects.Rect,
	ring: number,
	surface: number,
	outward: number,
	depth: number,
	withSill: boolean,
	style: Builder.Style
)
	local outer: Rects.Rect = {
		x0 = hole.x0 - ring,
		x1 = hole.x1 + ring,
		y0 = if withSill then hole.y0 - ring else hole.y0,
		y1 = hole.y1 + ring,
	}
	local t0 = math.min(surface, surface + outward * depth)
	local t1 = math.max(surface, surface + outward * depth)
	Dinding.build(b, "Kusen", axis, outer.x0, outer.x1, outer.y0, outer.y1, t0, t1, { hole }, style)
end

return Dinding
