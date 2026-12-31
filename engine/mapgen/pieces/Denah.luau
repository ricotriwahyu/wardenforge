--!strict
--[[
	Bangunan bebas dari denah ruangan: lorong, sekolah, rumah sakit, ruko, apa pun.
	Dinding = (selubung luar) dikurangi (ruangan) dikurangi (bukaan), dihitung per lapis
	ketinggian. Ruangan yang berbagi tembok otomatis memakai satu tembok, bukan dua.
]]

local Atap = require("./Atap")
local Builder = require("../Builder")
local Palette = require("../Palette")
local Rects = require("../Rects")

type Rect = Rects.Rect

export type Opening = { at: { number }, along: string, width: number, bottom: number?, height: number, glass: boolean? }
export type Spec = {
	id: string,
	at: { number },
	yaw: number?,
	height: number,
	thickness: number?,
	base: number?,
	rooms: { { name: string, rect: { number }, light: any? } },
	doors: { Opening }?,
	windows: { Opening }?,
	wall: any?,
	floor: any?,
	ceiling: any?,
	roof: string?,
}

local Denah = {}

local ROOF_PITCH = 20

local function finish(value: any, color: string, material: string): Builder.Style
	local v = value or {}
	return Palette.style(v.color or color, v.material or material)
end

local function toRect(list: { number }): Rect
	return { x0 = list[1], y0 = list[2], x1 = list[3], y1 = list[4] }
end

type Layer = { rect: Rect, y0: number, y1: number }

local function walls(
	outer: { Rect },
	rooms: { Rect },
	cuts: { { rect: Rect, y0: number, y1: number } },
	y0: number,
	y1: number
): { Layer }
	local levels = { y0, y1 }
	for _, cut in cuts do
		for _, y in { cut.y0, cut.y1 } do
			if y > y0 and y < y1 and not table.find(levels, y) then
				table.insert(levels, y)
			end
		end
	end
	table.sort(levels)
	local layers: { Layer } = {}
	for i = 1, #levels - 1 do
		local low, high = levels[i], levels[i + 1]
		local remove = table.clone(rooms)
		for _, cut in cuts do
			if cut.y0 <= low and cut.y1 >= high then
				table.insert(remove, cut.rect)
			end
		end
		for _, rect in Rects.combine(outer, remove) do
			-- Sambung ke lapis di bawahnya kalau denahnya sama, supaya part tetap sedikit.
			local joined = false
			for _, layer in layers do
				local r = layer.rect
				if layer.y1 == low and r.x0 == rect.x0 and r.x1 == rect.x1 and r.y0 == rect.y0 and r.y1 == rect.y1 then
					layer.y1 = high
					joined = true
					break
				end
			end
			if not joined then
				table.insert(layers, { rect = rect, y0 = low, y1 = high })
			end
		end
	end
	return layers
end

function Denah.build(b: Builder.Builder, spec: Spec)
	local t = spec.thickness or 1
	local base = spec.base or 0.3
	local top = base + spec.height
	local rooms: { Rect }, outer: { Rect } = {}, {}
	for _, room in spec.rooms do
		local r = toRect(room.rect)
		table.insert(rooms, r)
		table.insert(outer, { x0 = r.x0 - t, y0 = r.y0 - t, x1 = r.x1 + t, y1 = r.y1 + t })
	end

	local cuts = {}
	local function cut(o: Opening, defaultBottom: number)
		local half, deep = o.width / 2, t / 2 + 0.05
		local dx, dz = if o.along == "x" then half else deep, if o.along == "x" then deep else half
		local y0 = base + (o.bottom or defaultBottom)
		local rect = { x0 = o.at[1] - dx, y0 = o.at[2] - dz, x1 = o.at[1] + dx, y1 = o.at[2] + dz }
		table.insert(cuts, { rect = rect, y0 = y0, y1 = y0 + o.height })
		return y0
	end
	for _, door in spec.doors or {} do
		cut(door, 0)
	end
	local glass = Palette.style("#26313a", "Glass", { transparency = 0.45 })
	for _, window in spec.windows or {} do
		local y0 = cut(window, 3)
		if window.glass ~= false then
			local x, z, half = window.at[1], window.at[2], window.width / 2
			if window.along == "x" then
				b:box("Glass", x - half, y0, z - 0.08, x + half, y0 + window.height, z + 0.08, glass)
			else
				b:box("Glass", x - 0.08, y0, z - half, x + 0.08, y0 + window.height, z + half, glass)
			end
		end
	end

	local wallStyle = finish(spec.wall, "#7d7a70", "Plaster")
	-- Cat bawah tembok: lapisnya dipotong, bukan ditumpuk, jadi tidak ada muka yang berebut.
	local band = spec.wall and spec.wall.band
	local bandTop = if band then base + (band.height or 3.4) else base
	local bandStyle = if band then finish(band, "#41544a", wallStyle.material) else wallStyle
	local layers = if band then walls(outer, rooms, cuts, base, bandTop) else {}
	for _, layer in walls(outer, rooms, cuts, bandTop, top) do
		table.insert(layers, layer)
	end
	for _, layer in layers do
		b:box(
			"Wall",
			layer.rect.x0,
			layer.y0,
			layer.rect.y0,
			layer.rect.x1,
			layer.y1,
			layer.rect.y1,
			if layer.y1 <= bandTop then bandStyle else wallStyle
		)
	end
	local floorStyle = finish(spec.floor, "#56524a", "CeramicTiles")
	for _, r in Rects.combine(outer, {}) do
		b:box("Floor", r.x0, base - 1.3, r.y0, r.x1, base, r.y1, floorStyle)
	end
	if spec.ceiling ~= false then
		local ceilingStyle = finish(spec.ceiling, "#4b4a46", "Concrete")
		for _, r in Rects.combine(outer, {}) do
			b:box("Ceiling", r.x0, top, r.y0, r.x1, top + 0.6, r.y1, ceilingStyle)
		end
	end

	if spec.roof then
		-- Schema menjamin selubungnya persegi. Nok mengikuti sisi terpanjang.
		local x0, z0, x1, z1 = math.huge, math.huge, -math.huge, -math.huge
		for _, r in outer do
			x0, z0, x1, z1 = math.min(x0, r.x0), math.min(z0, r.y0), math.max(x1, r.x1), math.max(z1, r.y1)
		end
		local along = x1 - x0 > z1 - z0
		local half, deep = (if along then z1 - z0 else x1 - x0) / 2, (if along then x1 - x0 else z1 - z0) / 2
		local eaves = if spec.ceiling == false then top else top + 0.6
		b:within("Atap", (x0 + x1) / 2, (z0 + z1) / 2, if along then 90 else 0, function()
			Atap.gable(b, half, eaves, ROOF_PITCH, -deep, -deep + t, wallStyle)
			Atap.gable(b, half, eaves, ROOF_PITCH, deep - t, deep, wallStyle)
			Atap.build(b, {
				halfWidth = half,
				overhang = 2,
				z0 = -deep - 1.5,
				z1 = deep + 1.5,
				base = eaves,
				pitch = ROOF_PITCH,
				style = Palette.atap[spec.roof :: string],
			})
		end)
	end

	for i, room in spec.rooms do
		local r = rooms[i]
		local x, z = (r.x0 + r.x1) / 2, (r.y0 + r.y1) / 2
		b:target(`ruang {spec.id}/{room.name}`, x, z, math.max(3, math.min(r.x1 - r.x0, r.y1 - r.y0) / 2))
		local light = room.light
		if light and spec.ceiling ~= false then
			local color = light.color or "#ffe2b8"
			-- `count` lampu berjajar di sumbu panjang ruangan; lorong panjang butuh lebih dari satu.
			local count = light.count or 1
			local long, deep = r.x1 - r.x0, r.y1 - r.y0
			for n = 1, count do
				local shift = (n - (count + 1) / 2) / count
				local lx, lz = x, z
				if long >= deep then
					lx += shift * long
				else
					lz += shift * deep
				end
				b:box(
					"RoomLight",
					lx - 0.9,
					top - 0.15,
					lz - 0.35,
					lx + 0.9,
					top,
					lz + 0.35,
					Palette.style(color, "Neon", {
						castShadow = false,
						tags = if light.flicker then { "FlickerLight" } else nil,
						attributes = { Room = room.name },
						children = { Palette.point(color, light.range or 22, light.brightness or 1, true) },
					})
				)
			end
		end
	end
end

return Denah
