--!strict
--[[
	Titik kamera setinggi mata untuk memotret map: tiap ruangan dari sudut yang paling lapang,
	muka bangunan dari depan pintunya, pemandangan dari titik mulai, dan satu dari udara.
]]

local Builder = require("./Builder")
local Cari = require("./Cari")
local Ruang = require("./Ruang")
local Schema = require("./Schema")

export type View = { name: string, from: { number }, to: { number }, fov: number, needs: { string }? }

local EYE = 5.2

local Sudut = {}

local function seen(piece: Builder.Piece): boolean
	return piece.record.transparency < 0.35 or piece.record.name == "ModelBlender"
end

local function list(p: vector): { number }
	return { math.round(p.x * 100) / 100, math.round(p.y * 100) / 100, math.round(p.z * 100) / 100 }
end

-- Rata-rata jarak pandang dari `from` ke arah `to`; yang tertutup benda dekat dihukum.
local function openness(pieces: { Builder.Piece }, from: vector, to: vector, far: number): number
	local flat = to - from
	local base = math.atan2(flat.z, flat.x)
	local total, blocked, rays = 0, 0, 0
	for side = -4, 4 do
		for _, pitch in { -0.3, 0 } do
			local a = base + side * 0.125
			local direction = vector.normalize(vector.create(math.cos(a), pitch, math.sin(a)))
			local d = Cari.ray(pieces, from, direction, far, seen) or far
			total += d
			rays += 1
			if d < math.min(4.5, far * 0.3) then
				blocked += 1
			end
		end
	end
	return total / rays - blocked * far * 0.08
end

local function clear(pieces: { Builder.Piece }, p: vector): boolean
	for _, d in { vector.create(1, 0, 0), vector.create(-1, 0, 0), vector.create(0, 0, 1), vector.create(0, 0, -1) } do
		if Cari.ray(pieces, p, d, 0.9, seen) then
			return false
		end
	end
	return true
end

-- `side` memaksa satu ujung ruangan panjang: 1 atau -1.
local function roomView(room: Ruang.Room, pieces: { Builder.Piece }, side: number?): View
	local near = Ruang.within(room, pieces, 1.5)
	local far = math.sqrt(room.width ^ 2 + room.depth ^ 2)
	local best, from, to = -math.huge, nil, nil
	local x, z = room.width / 2 - 1.8, room.depth / 2 - 1.8
	local spots = { { -x, -z }, { x, -z }, { -x, z }, { x, z }, { 0, -z }, { 0, z }, { -x, 0 }, { x, 0 } }
	-- Ruangan yang penuh tetap difoto: dari tengahnya, lalu dari titik mana pun yang tidak di dalam benda.
	local inner = {}
	for _, spot in spots do
		table.insert(inner, { spot[1] / 2, spot[2] / 2 })
	end
	table.insert(inner, { 0, 0 })
	local function free(p: vector): boolean
		return not Cari.inside(near, p, seen)
	end
	local function open(p: vector): boolean
		return clear(near, p)
	end
	local function any(): boolean
		return true
	end
	local tries: { { any } } = { { spots, open }, { inner, open }, { spots, free }, { inner, free }, { spots, any } }
	for _, try in tries do
		if from then
			break
		end
		for _, spot in try[1] do
			local p = room.toWorld(spot[1], EYE, spot[2])
			local along = if room.width >= room.depth then spot[1] else spot[2]
			if (side and along * side <= 0) or not try[2](p) then
				continue
			end
			local aim = room.toWorld(-spot[1] * 0.45, 3.4, -spot[2] * 0.45)
			-- Lorong dilihat memanjang, dan sudut lebih baik daripada tengah tembok.
			local corner = if spot[1] ~= 0 and spot[2] ~= 0 then 1.15 else 1
			local score = (openness(near, p, aim, far) + vector.magnitude(aim - p) * 0.4) * corner
			if score > best then
				best, from, to = score, p, aim
			end
		end
	end
	assert(from and to, "ruangan tanpa titik kamera")
	return {
		name = room.label .. (if side == -1 then " 2" else ""),
		from = list(from),
		to = list(to),
		fov = 70,
		needs = room.spec.needs,
	}
end

-- Di dalam pagar, atau setidaknya di atas tanah: dari luar pagar yang terfoto hanya punggung temboknya.
local function within(layout: Schema.Layout): (p: vector) -> boolean
	local rect = (layout.perimeter and layout.perimeter.rect) or (layout.ground and layout.ground.rect)
	return function(p)
		return rect == nil or (p.x > rect[1] + 2 and p.z > rect[2] + 2 and p.x < rect[3] - 2 and p.z < rect[4] - 2)
	end
end

function Sudut.run(layout: Schema.Layout, builder: Builder.Builder): { View }
	local out: { View } = {}
	local inside = within(layout)
	local pieces = builder.pieces
	for _, room in Ruang.each(layout) do
		-- Ruangan panjang difoto dari kedua ujungnya; dari satu ujung, ujung lainnya tidak terlihat.
		local long = math.max(room.width, room.depth) >= 36
		for _, side in if long then { 1, -1 } else { 0 } do
			table.insert(out, roomView(room, pieces, if long then side else nil))
		end
	end

	local x0, z0, x1, z1, high = math.huge, math.huge, -math.huge, -math.huge, 8
	for _, building in layout.buildings or {} do
		local rooms = Ruang.each({ buildings = { building } } :: any)
		local yaw = math.rad(Schema.yaw(building))
		local cos, sin = math.cos(yaw), math.sin(yaw)
		for _, room in rooms do
			for _, c in { { -1, -1 }, { 1, 1 }, { -1, 1 }, { 1, -1 } } do
				local p = room.toWorld(c[1] * room.width / 2, 0, c[2] * room.depth / 2)
				x0, z0, x1, z1 = math.min(x0, p.x), math.min(z0, p.z), math.max(x1, p.x), math.max(z1, p.z)
			end
		end
		high = math.max(high, building.height)
		if layout.ground then
			for i, door in building.doors or {} do
				local function world(x: number, z: number, y: number): vector
					return vector.create(building.at[1] + x * cos + z * sin, y, building.at[2] - x * sin + z * cos)
				end
				for _, side in { -1, 1 } do
					local dx, dz = if door.along == "x" then 0 else side, if door.along == "x" then side else 0
					local free = true
					local p = world(door.at[1] + dx * 2, door.at[2] + dz * 2, 1)
					for _, room in rooms do
						local q = room.toLocal(p)
						free = free and (math.abs(q.x) > room.width / 2 or math.abs(q.z) > room.depth / 2)
					end
					if free then
						-- Mundur sejauh pandangannya masih bersih, sedikit menyerong supaya kedalaman terasa.
						local start = world(door.at[1] + dx * 2, door.at[2] + dz * 2, EYE)
						-- Gedung tinggi difoto dari jauh supaya atap dan namanya ikut.
						local upper = building.upper
						local total = building.height + (if upper then upper.floors * (upper.floorHeight or 10) else 0)
						local reach = math.max(26, total * 1.25)
						-- Dari jauh ke dekat dan dari dua sisi: pilih titik yang paling banyak melihat muka gedung.
						local marks = { world(door.at[1], door.at[2], math.min(door.height + 0.5, building.height)) }
						local ax, az = math.abs(dz), math.abs(dx)
						for _, off in { -14, -7, 7, 14 } do
							table.insert(marks, world(door.at[1] + ax * off, door.at[2] + az * off, total * 0.35))
							table.insert(marks, world(door.at[1] + ax * off, door.at[2] + az * off, total * 0.9))
						end
						local eye, most = start + vector.create(0, 0, 0), -1
						local back = 8
						for _, part in { 1, 0.85, 0.7, 0.55, 0.42, 0.3 } do
							for _, slant in { 0.45, -0.45, 0.15, -0.15 } do
								local away =
									vector.normalize(world(dx + slant * ax, dz + slant * az, 0) - world(0, 0, 0))
								local spot = start + away * (reach * part)
								local score = part * 1.5
								for _, mark in marks do
									local line = mark - spot
									local d =
										Cari.ray(pieces, spot, vector.normalize(line), vector.magnitude(line), seen)
									if d == nil or d > vector.magnitude(line) * 0.6 then
										score += 1
									end
								end
								if score > most and inside(spot) and clear(pieces, spot) then
									eye, most, back = spot, score, reach * part
								end
							end
						end
						table.insert(out, {
							name = `depan {building.id}` .. (if i > 1 then ` {i}` else ""),
							from = list(eye),
							to = list(world(door.at[1], door.at[2], if upper then math.max(6, back * 0.36) else 6)),
							fov = 62,
						})
					end
				end
			end
		end
	end

	local spawn = vector.create(layout.spawn[1], EYE, layout.spawn[2])
	local target = if x0 < math.huge then vector.create((x0 + x1) / 2, EYE, (z0 + z1) / 2) else nil
	if target and vector.magnitude(target - spawn) < 6 or not target then
		local best = -math.huge
		for i = 0, 15 do
			local a = i * math.pi / 8
			local aim = spawn + vector.create(math.cos(a), -0.05, math.sin(a)) * 20
			local score = openness(pieces, spawn, aim, 60)
			if score > best then
				best, target = score, aim
			end
		end
	end
	table.insert(out, { name = "mulai", from = list(spawn), to = list(target :: vector), fov = 66 })
	if x0 == math.huge then
		local g = if layout.ground then layout.ground.rect else { -30, -30, 30, 30 }
		x0, z0, x1, z1 = g[1], g[2], g[3], g[4]
	end
	local c = vector.create((x0 + x1) / 2, 0, (z0 + z1) / 2)
	local wide = math.clamp(math.max(x1 - x0, z1 - z0), 24, 160)
	table.insert(out, {
		name = "udara",
		from = list(c + vector.create(wide * 0.75, high + wide * 0.75, wide * 0.85)),
		to = list(c),
		fov = 50,
	})
	return out
end

return Sudut
