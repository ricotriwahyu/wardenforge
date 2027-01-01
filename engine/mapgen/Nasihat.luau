--!strict
--[[
	Nasihat: map yang lolos audit tetapi masih terlihat kosong, polos, atau tidak bercerita.
	Bukan kesalahan; map tetap ditulis. Tiap kalimat menyebut tempat dan apa yang ditambahkan.
]]

local Build = require("./Build")
local Builder = require("./Builder")
local Pieces = require("./Pieces")
local Ruang = require("./Ruang")
local Schema = require("./Schema")
local Tulisan = require("./Tulisan")

type Piece = Builder.Piece

local BARE = 9 -- tembok kosong sepanjang ini terlihat seperti kotak
local NEAR_WALL = 2.6
local TALL = 14
local COMMON: { [string]: boolean } = {
	type = true,
	id = true,
	at = true,
	facing = true,
	yaw = true,
	y = true,
	grid = true,
	tags = true,
	attributes = true,
	onRoad = true,
	overlaps = true,
}
-- Tanda kerusakan; map horor tanpa ini terlihat seperti gedung yang baru dipel.
local WORN = {
	peeling = true,
	debris = true,
	fallen_panels = true,
	vines = true,
	hose = true,
	lumber = true,
	papers = true,
	puddle = true,
	planks = true,
	undergrowth = true,
	crack = true,
	floor_crack = true,
	broken_tiles = true,
	broken_glass = true,
	mold = true,
	water_stain = true,
	ceiling_stain = true,
	scorch = true,
	burn_mark = true,
	moss = true,
	wall_moss = true,
	cobweb = true,
	leaves = true,
	leak = true,
	hanging_cable = true,
}
local STRETCH = 13 -- lorong dinilai per penggal sepanjang ini
local SMALLEST = { note = 0.07, poster = 0.13 }

local Nasihat = {}

local function lights(piece: Piece): boolean
	for _, child in piece.style.children or {} do
		if child.className == "PointLight" or child.className == "SpotLight" then
			return true
		end
	end
	return false
end

local function says(piece: Piece): boolean
	for _, child in piece.style.children or {} do
		if child.className == "SurfaceGui" then
			return true
		end
	end
	return false
end

-- Jenis benda: nama potongannya, atau kelompok / nama part untuk part bebas.
local function kinds(layout: Schema.Layout): (piece: Piece) -> string?
	local types: { [string]: string } = {}
	for i, spec in Build.expand(layout.pieces or {}) do
		types[spec.id or `{spec.type}{i}`] = spec.model or spec.type
	end
	return function(piece)
		local area, name = string.match(piece.group, "^([^/]+)/?([^/]*)")
		if area == "Bangunan" or area == "Lahan" or area == "Batas" then
			return nil
		end
		return types[name :: string] or (if area == "Bebas" then piece.record.name else area)
	end
end

local function bareWall(room: Ruang.Room, inside: { Piece }, kind: (Piece) -> string?): string?
	local worst, text = BARE, nil
	for _, wall in
		{
			{ long = room.width, across = room.depth / 2, axis = "x", sign = -1 },
			{ long = room.width, across = room.depth / 2, axis = "x", sign = 1 },
			{ long = room.depth, across = room.width / 2, axis = "z", sign = -1 },
			{ long = room.depth, across = room.width / 2, axis = "z", sign = 1 },
		}
	do
		local spans: { { number } } = {}
		local function cover(along: number, away: number, half: number)
			if wall.across - away * wall.sign <= NEAR_WALL then
				local low, high = math.max(along - half, -wall.long / 2), math.min(along + half, wall.long / 2)
				if low < high then
					table.insert(spans, { low, high })
				end
			end
		end
		for _, piece in inside do
			if kind(piece) then
				local p, s = room.toLocal(piece.record.position), piece.record.size
				local half = math.max(s.x, s.z) / 2
				if wall.axis == "x" then
					cover(p.x, p.z, half)
				else
					cover(p.z, p.x, half)
				end
			end
		end
		local mx = (room.spec.rect[1] + room.spec.rect[3]) / 2
		local mz = (room.spec.rect[2] + room.spec.rect[4]) / 2
		for _, group in { room.building.doors or {}, room.building.windows or {} } do
			for _, o in group do
				if (o.along == "x") == (wall.axis == "x") then
					local x, z = o.at[1] - mx, o.at[2] - mz
					local away = if wall.axis == "x" then z else x
					if math.abs(away * wall.sign - wall.across) < 2 then
						cover(if wall.axis == "x" then x else z, away, o.width / 2)
					end
				end
			end
		end
		table.insert(spans, { wall.long / 2, wall.long / 2 })
		table.sort(spans, function(a, b)
			return a[1] < b[1]
		end)
		local reach = -wall.long / 2
		for _, span in spans do
			if span[1] - reach > worst then
				worst = span[1] - reach
				local m = (span[1] + reach) / 2
				local at = if wall.axis == "x"
					then room.toWorld(m, 0, wall.across * wall.sign)
					else room.toWorld(wall.across * wall.sign, 0, m)
				text = string.format(
					"bare: %s has %.0f studs of empty wall around (%.1f, %.1f); hang or stand something there (poster, wall_shelf, picture, shelf, coat_rack, curtain)",
					room.label,
					worst,
					at.x,
					at.z
				)
			end
			reach = math.max(reach, span[2])
		end
	end
	return text
end

function Nasihat.target(width: number, depth: number): number
	if math.min(width, depth) <= 8 then
		return math.clamp(math.floor(2 + width * depth / 50), 3, 7)
	end
	return math.clamp(math.floor(4 + width * depth / 40), 6, 14)
end

-- "hospital_bed x4" -> "hospital_bed", 4
local function need(text: string): (string, number)
	local name, count = string.match(text, "^%s*(.-)%s+x(%d+)%s*$")
	return name or string.match(text, "^%s*(.-)%s*$") :: string, tonumber(count) or 1
end

-- Isi yang diminta pengguna, dicatat di `needs`, dan belum ada di ruangannya.
local function missing(room: Ruang.Room, builder: Builder.Builder, kind: (Piece) -> string?): { string }
	local groups: { [string]: { [string]: boolean } } = {}
	local amount: { [string]: number } = {}
	for _, piece in Ruang.within(room, builder.pieces, 1.2) do
		for _, name in { kind(piece) or "", piece.record.name } do
			groups[name] = groups[name] or {}
			if not groups[name][piece.group] then
				groups[name][piece.group] = true
				amount[name] = (amount[name] or 0) + 1
			end
		end
	end
	local r = room.spec.rect
	for _, hole in (room.building.ceiling and room.building.ceiling.holes) or {} do
		if hole[1] < r[3] and hole[3] > r[1] and hole[2] < r[4] and hole[4] > r[2] then
			amount.ceiling_hole = (amount.ceiling_hole or 0) + 1
		end
	end
	local out = {}
	for _, text in room.spec.needs or {} do
		local name, count = need(text)
		if (amount[name] or 0) < count then
			table.insert(out, if count > 1 then `{name} ({amount[name] or 0} of {count})` else name)
		end
	end
	return out
end

-- Lorong panjang: satu ujung yang penuh tidak menutupi tengah yang kosong.
local function stretches(room: Ruang.Room, inside: { Piece }, kind: (Piece) -> string?, out: { string })
	local alongX = room.width >= room.depth
	local long = math.max(room.width, room.depth)
	if long < STRETCH * 2 or math.min(room.width, room.depth) > 10 then
		return
	end
	local count = math.floor(long / STRETCH)
	local step = long / count
	local empty = {}
	for i = 1, count do
		local from = -long / 2 + (i - 1) * step
		local seen: { [string]: boolean }, found = {}, 0
		for _, piece in inside do
			local p = room.toLocal(piece.record.position)
			local along = if alongX then p.x else p.z
			local name = kind(piece)
			if name and along >= from and along < from + step and not seen[name] then
				seen[name] = true
				found += 1
			end
		end
		if found < 3 then
			local m = from + step / 2
			local at = if alongX then room.toWorld(m, 0, 0) else room.toWorld(0, 0, m)
			table.insert(empty, string.format("(%.0f, %.0f) has %d", at.x, at.z, found))
		end
	end
	if #empty > 0 then
		table.insert(
			out,
			`stretch: {room.label} is long; every {math.round(step)} studs of it needs 3 kinds of things, but around {table.concat(
				empty,
				", around "
			)}`
		)
	end
end

local function rooms(layout: Schema.Layout, builder: Builder.Builder, out: { string })
	local kind = kinds(layout)
	local unlit: { string }, untold: { string }, unplanned: { string } = {}, {}, {}
	local silent: { string }, all = {}, 0
	for _, room in Ruang.each(layout) do
		local inside = Ruang.within(room, builder.pieces, 0.6)
		local seen: { [string]: boolean }, count, light, worn = {}, 0, false, 0
		for _, piece in inside do
			light = light or lights(piece)
			local name = kind(piece)
			if name and not seen[name] then
				seen[name] = true
				count += 1
				worn += if WORN[name] then 1 else 0
			end
		end
		if layout.mood == "horror" and worn < 2 then
			table.insert(
				out,
				`clean: {room.label} looks freshly cleaned, with {worn} kinds of decay; add 2 or more that fit what happened there: peeling, crack, water_stain, mold, leak, broken_tiles, broken_glass, cobweb, debris, fallen_panels, papers, vines, planks`
			)
		end
		if room.spec.needs then
			local lacks = missing(room, builder, kind)
			if #lacks > 0 then
				table.insert(out, `missing: {room.label} still lacks {table.concat(lacks, ", ")}`)
			end
		else
			table.insert(unplanned, room.label)
		end
		stretches(room, inside, kind, out)
		all += 1
		local written = false
		for _, piece in inside do
			written = written or says(piece)
		end
		if not written then
			table.insert(silent, room.label)
		end
		local target = Nasihat.target(room.width, room.depth)
		if count < target then
			table.insert(
				out,
				`empty: {room.label} ({math.round(room.width)} x {math.round(room.depth)}) has {count} different things, aim for {target}; add what its people used, left behind, or broke`
			)
		end
		if not light then
			table.insert(unlit, room.label)
		end
		local bare = bareWall(room, inside, kind)
		if bare then
			table.insert(out, bare)
		end
		if type(room.spec.story) ~= "string" or #room.spec.story < 12 then
			table.insert(untold, room.label)
		end
	end
	if layout.mood == "horror" and #silent > all * 0.3 then
		table.insert(
			out,
			`silent: nothing to read in {table.concat(silent, ", ")}; the story is told by writing: put the same person's name on a schedule, a label, a bill, a note, each in another room, big enough to read from the door`
		)
	end
	if layout.mood == nil and layout.buildings and #layout.buildings > 0 then
		table.insert(
			out,
			'mood: write "mood": "horror" or "normal" at the top of the layout; light and decay are judged by it'
		)
	end
	if #unplanned > 0 then
		table.insert(
			out,
			`plan: write "needs" in {table.concat(unplanned, ", ")}: every piece the request asks for in that room, e.g. ["counter", "bench_back x3", "ceiling_hole"]; they are then checked for you`
		)
	end
	if #unlit > 0 then
		table.insert(
			out,
			`dark: no light at all in {table.concat(unlit, ", ")}; give the room "light", or put a wall_lamp, desk_lamp, lantern or candles in it`
		)
	end
	if #untold > 0 then
		table.insert(
			out,
			`story: write "story" in {table.concat(untold, ", ")}: one sentence on what happened there and which 2 or 3 things in the room show it, then place those things`
		)
	end
end

local function writing(layout: Schema.Layout, out: { string })
	for i, spec in Build.expand(layout.pieces or {}) do
		local entry = Pieces[spec.type]
		local label = spec.id or `{spec.type}{i}`
		for key in spec do
			if spec.model and (key == "low" or key == "high" or key == "height") then
				continue -- diisi mesin dari ukuran modelnya
			end
			if not COMMON[key] and entry.params[key] == nil and key ~= "width" then
				table.insert(
					out,
					`ignored: {spec.type} has no "{key}"; remove it, or check map_schema for the right name`
				)
			end
		end
		if entry.readable and spec.text == nil then
			table.insert(
				out,
				`blank: {label} at ({spec.at[1]}, {spec.at[2]}) has nothing written on it; give it "text"`
			)
		elseif spec.text and entry.extent and entry.extent[1] > 0 then
			local extent = entry.extent :: { number }
			local letter = Tulisan.fit(spec.text, spec.width or extent[1], spec.height or extent[2]).letter
			if letter < ((SMALLEST :: any)[spec.type] or 0.2) then
				table.insert(
					out,
					string.format(
						"small: the writing on %s is only %.2f studs tall and cannot be read; use fewer words or a bigger board",
						label,
						letter
					)
				)
			end
		end
	end
end

local function outside(layout: Schema.Layout, builder: Builder.Builder, out: { string })
	local kind = kinds(layout)
	for _, building in layout.buildings or {} do
		if not building.trim then
			table.insert(
				out,
				`plain: {building.id} has no door frames, window bars, skirting or beams; add "trim": \{ "color": "#3a2a1c" }`
			)
		end
		if layout.ground and building.roof == nil and building.upper == nil and building.ceiling ~= false then
			table.insert(
				out,
				`roof: {building.id} ends in a flat slab; add "roof": "genteng" or "seng", or "upper" floors`
			)
		end
		if not layout.ground then
			continue
		end
		-- Pintu yang menghadap ke luar: satu sisinya tidak masuk ruangan mana pun.
		local rooms = Ruang.each({ buildings = { building } } :: any)
		for _, door in building.doors or {} do
			local yaw = math.rad(Schema.yaw(building))
			local cos, sin = math.cos(yaw), math.sin(yaw)
			local function world(x: number, z: number): vector
				return vector.create(building.at[1] + x * cos + z * sin, 1, building.at[2] - x * sin + z * cos)
			end
			local dx, dz = if door.along == "x" then 0 else 1.5, if door.along == "x" then 1.5 else 0
			local open: vector? = nil
			for _, side in { -1, 1 } do
				local p, free = world(door.at[1] + dx * side, door.at[2] + dz * side), true
				for _, room in rooms do
					local q = room.toLocal(p)
					free = free and (math.abs(q.x) > room.width / 2 or math.abs(q.z) > room.depth / 2)
				end
				if free then
					open = p
				end
			end
			if not open then
				continue
			end
			local seen: { [string]: boolean }, count, text = {}, 0, false
			for _, piece in builder.pieces do
				local p = piece.record.position
				local name = kind(piece)
				if name and vector.magnitude(vector.create(p.x - open.x, 0, p.z - open.z)) < 11 then
					local inner = false
					for _, room in rooms do
						local q = room.toLocal(p)
						inner = inner or (math.abs(q.x) < room.width / 2 and math.abs(q.z) < room.depth / 2)
					end
					if not inner then
						text = text or says(piece)
						if not seen[name] then
							seen[name] = true
							count += 1
						end
					end
				end
			end
			if count < 3 or not text then
				table.insert(
					out,
					string.format(
						"facade: the entrance of %s at (%.0f, %.0f) has %d kinds of things around it%s; aim for 3 or more: porch, sign with the place's name, wall_lamp, steps, a bench, something left behind",
						building.id,
						open.x,
						open.z,
						count,
						if text then "" else " and no name to read"
					)
				)
			end
		end
	end
	if layout.ground and layout.mood == "horror" and layout.buildings and #layout.buildings > 0 then
		local wild = 0
		for _, spec in Build.expand(layout.pieces or {}) do
			if
				spec.type == "undergrowth"
				or spec.type == "grass"
				or spec.type == "bush"
				or (spec.type == "tree" and spec.dead)
			then
				wild += 1
			end
		end
		if wild < 12 then
			table.insert(
				out,
				`yard: only {wild} wild plants outside, so the grounds look kept; use a dry brown ground color, 12 or more undergrowth, grass and bush along the walls and the path, and dead trees between the spawn and the front`
			)
		end
	end
	if layout.ground then
		local tall: { [string]: boolean }, count = {}, 0
		for _, piece in builder.pieces do
			local name = kind(piece)
			if name and not tall[name] and piece.record.position.y + piece.record.size.y / 2 > TALL then
				tall[name] = true
				count += 1
			end
		end
		for _, building in layout.buildings or {} do
			if building.upper then
				count += 1 -- gedungnya sendiri sudah menjadi tengara
			end
		end
		if count < 2 then
			table.insert(
				out,
				`horizon: only {count} kinds of things rise above {TALL} studs, so every view outside ends in empty sky; add trees on two or three sides and one landmark (water_tower, power_pole, banyan)`
			)
		end
	end
end

function Nasihat.run(layout: Schema.Layout, builder: Builder.Builder): { string }
	local out: { string } = {}
	rooms(layout, builder, out)
	writing(layout, out)
	outside(layout, builder, out)
	return out
end

return Nasihat
