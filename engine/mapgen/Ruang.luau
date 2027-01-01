--!strict
-- Benda apa ada di ruangan mana. Dipakai nasihat isi ruangan dan pemilih sudut foto.

local Builder = require("./Builder")
local Schema = require("./Schema")

export type Room = {
	label: string, -- "stasiun/loket"
	spec: any,
	building: any,
	base: number,
	width: number, -- bentang sumbu X bangunan
	depth: number,
	toWorld: (x: number, y: number, z: number) -> vector, -- dari pusat ruangan
	toLocal: (p: vector) -> vector,
}

local Ruang = {}

function Ruang.each(layout: Schema.Layout): { Room }
	local out: { Room } = {}
	for _, building in layout.buildings or {} do
		local yaw = math.rad(Schema.yaw(building))
		local cos, sin = math.cos(yaw), math.sin(yaw)
		local base = building.base or 0.3
		for _, room in building.rooms do
			local r = room.rect
			local mx, mz = (r[1] + r[3]) / 2, (r[2] + r[4]) / 2
			local cx, cz = building.at[1] + mx * cos + mz * sin, building.at[2] - mx * sin + mz * cos
			table.insert(out, {
				label = `{building.id}/{room.name}`,
				spec = room,
				building = building,
				base = base,
				width = r[3] - r[1],
				depth = r[4] - r[2],
				toWorld = function(x, y, z)
					return vector.create(cx + x * cos + z * sin, base + y, cz - x * sin + z * cos)
				end,
				toLocal = function(p)
					local dx, dz = p.x - cx, p.z - cz
					return vector.create(dx * cos - dz * sin, p.y - base, dx * sin + dz * cos)
				end,
			})
		end
	end
	return out
end

-- Benda di dalam ruangan (bukan tembok dan lantainya), dengan toleransi `slack` stud.
function Ruang.within(room: Room, pieces: { Builder.Piece }, slack: number): { Builder.Piece }
	local out = {}
	for _, piece in pieces do
		local p = room.toLocal(piece.record.position)
		if
			math.abs(p.x) <= room.width / 2 + slack
			and math.abs(p.z) <= room.depth / 2 + slack
			and p.y >= -0.5
			and p.y <= room.building.height + 0.3
		then
			table.insert(out, piece)
		end
	end
	return out
end

return Ruang
