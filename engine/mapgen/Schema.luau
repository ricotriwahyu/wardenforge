--!strict
--[[
	Pemeriksa layout map (JSON) sebelum dibangun. Pesannya menyebut letak persis
	kesalahan, karena pembaca utamanya AI yang akan memperbaiki file itu sendiri.
]]

local Materials = require("./Materials")
local Palette = require("./Palette")
local Pieces = require("./Pieces")
local Rects = require("./Rects")

export type Layout = {
	name: string,
	seed: number,
	spawn: { number },
	ground: { rect: { number }, color: string?, material: string? }?,
	perimeter: { rect: { number }, height: number, gate: { side: string, from: number, to: number, label: string? }? }?,
	roads: { { rect: { number }, surface: string? } }?,
	gutters: { { number } }?,
	lamps: { any }?,
	cables: { { number } }?,
	fences: { any }?,
	pieces: { any }?,
	buildings: { any }?,
	parts: { any }?,
	rules: { nearestPost: boolean? }?,
	mood: string?,
}

local Schema = {}

local FACING: { [string]: number } = { N = 0, W = 90, S = 180, E = 270 }
local SHAPES = { Block = true, Wedge = true, CornerWedge = true, Cylinder = true, Ball = true }
local FACES = { Front = true, Back = true, Left = true, Right = true, Top = true, Bottom = true }
local NUMBERS = { "y", "height", "depth", "drop", "tilt", "count", "spread", "rise", "fill", "range", "brightness" }
local PAIR = { rug = 1, floor_crack = 0.5, broken_tiles = 0.5, moss = 0.5, dust = 0.5 } -- size = [lebar, dalam]
local SINGLE =
	{ puddle = 1, cobweb = 0.2, ceiling_stain = 0.2, burn_mark = 0.2, leak = 0.2, footprints = 0.2, handprints = 0.2 }
local KEYS = {
	name = true,
	seed = true,
	spawn = true,
	ground = true,
	perimeter = true,
	roads = true,
	gutters = true,
	lamps = true,
	cables = true,
	fences = true,
	pieces = true,
	buildings = true,
	parts = true,
	rules = true,
	mood = true,
}

function Schema.yaw(spec: any): number
	return FACING[spec.facing] or spec.yaw or 0
end

function Schema.check(raw: any): { string }
	local errors: { string } = {}
	local function fail(path: string, message: string)
		table.insert(errors, `{path}: {message}`)
	end
	local function numbers(path: string, value: any, count: number): boolean
		if type(value) ~= "table" or #value ~= count then
			fail(path, `must be an array of {count} numbers`)
			return false
		end
		for i, n in value do
			if type(n) ~= "number" or n ~= n or math.abs(n) > 1e5 then
				fail(`{path}[{i}]`, "must be a finite number")
				return false
			end
		end
		return true
	end
	local function positive(path: string, value: any, min: number): boolean
		if type(value) ~= "number" or value < min then
			fail(path, `must be a number >= {min}`)
			return false
		end
		return true
	end
	local function rect(path: string, value: any): boolean
		if not numbers(path, value, 4) then
			return false
		end
		if value[1] >= value[3] or value[2] >= value[4] then
			fail(path, "order is [x0, z0, x1, z1] with x0 < x1 and z0 < z1")
			return false
		end
		return true
	end
	local function side(path: string, value: any)
		if type(value) ~= "string" or FACING[value] == nil then
			fail(path, '"N", "E", "S" or "W" (N = -Z)')
		end
	end
	local function direction(path: string, item: any)
		if item.facing ~= nil then
			side(`{path}.facing`, item.facing)
		elseif item.yaw ~= nil and type(item.yaw) ~= "number" then
			fail(`{path}.yaw`, "must be degrees")
		end
	end
	local function look(path: string, item: any)
		if type(item) ~= "table" then
			return
		end
		if item.color ~= nil and not string.match(tostring(item.color), "^#%x%x%x%x%x%x$") then
			fail(`{path}.color`, "must be #rrggbb")
		end
		if item.material ~= nil and not Materials.set[item.material] then
			fail(`{path}.material`, `"{item.material}" is not an Enum.Material usable on parts`)
		end
	end
	local function words(path: string, item: any)
		if item.text ~= nil and (type(item.text) ~= "string" or not string.find(item.text, "%S")) then
			fail(`{path}.text`, "must be text")
		end
		for _, key in { "textColor", "lightColor" } do
			if item[key] ~= nil and not string.match(tostring(item[key]), "^#%x%x%x%x%x%x$") then
				fail(`{path}.{key}`, "must be #rrggbb")
			end
		end
	end
	local function list(path: string, value: any, each: (path: string, item: any) -> ())
		if value == nil then
			return
		end
		if type(value) ~= "table" or (next(value) ~= nil and #value == 0) then
			fail(path, "must be an array")
			return
		end
		for i, item in value do
			if type(item) ~= "table" then
				fail(`{path}[{i}]`, "must be an object or array")
			else
				each(`{path}[{i}]`, item)
			end
		end
	end

	if type(raw) ~= "table" then
		return { "root: must be a JSON object" }
	end
	for key in raw do
		if not KEYS[key] then
			fail(tostring(key), "unknown key (call map_schema for the layout format)")
		end
	end
	if type(raw.name) ~= "string" then
		fail("name", "required text")
	end
	if type(raw.seed) ~= "number" then
		fail("seed", "required number, so rebuilds are identical")
	end
	numbers("spawn", raw.spawn, 2)
	if raw.mood ~= nil and raw.mood ~= "horror" and raw.mood ~= "normal" then
		fail("mood", '"horror" (decayed and dim) or "normal"')
	end

	if raw.ground ~= nil then
		if type(raw.ground) ~= "table" then
			fail("ground", "must be { rect, color?, material?, paving? }")
		else
			rect("ground.rect", raw.ground.rect)
			look("ground", raw.ground)
		end
	elseif type(raw.buildings) ~= "table" or #raw.buildings == 0 then
		fail("ground", "required unless the map has buildings with their own floors")
	end
	if raw.perimeter ~= nil then
		rect("perimeter.rect", raw.perimeter.rect)
		positive("perimeter.height", raw.perimeter.height, 8)
		local gate = raw.perimeter.gate
		if gate ~= nil then
			side("perimeter.gate.side", gate.side)
			numbers("perimeter.gate[from,to]", { gate.from, gate.to }, 2)
		end
	end
	if (raw.roads or raw.gutters) and raw.ground == nil then
		fail("roads", "roads and gutters are cut into the ground, so they need ground")
	end
	list("roads", raw.roads, function(path, road)
		rect(`{path}.rect`, road.rect)
		if road.surface ~= nil and road.surface ~= "paving" and road.surface ~= "cement" then
			fail(`{path}.surface`, '"paving" or "cement"')
		end
	end)
	list("gutters", raw.gutters, function(path, gutter)
		rect(path, gutter)
	end)

	local ids: { [string]: string } = {}
	local function unique(path: string, id: any)
		if type(id) ~= "string" or id == "" or string.find(id, "/") then
			fail(`{path}.id`, "required text without '/'")
		elseif ids[id] then
			fail(`{path}.id`, `"{id}" is already used by {ids[id]}`)
		else
			ids[id] = path
		end
	end

	list("pieces", raw.pieces, function(path, piece)
		local entry = Pieces[piece.type]
		if entry == nil then
			local known = {}
			for name in Pieces do
				table.insert(known, name)
			end
			table.sort(known)
			fail(`{path}.type`, `"{piece.type}" is unknown. Options: {table.concat(known, ", ")}`)
			return
		end
		if string.match(piece.type, "model$") then
			if type(piece.model) ~= "string" then
				fail(`{path}.model`, "required: the name of a model built with model_build")
			elseif type(piece.low) ~= "table" or type(piece.high) ~= "table" then
				fail(
					`{path}.model`,
					`"{piece.model}" has not been built yet; write models/{piece.model}.py and call model_build`
				)
			end
			if piece.scale ~= nil then
				positive(`{path}.scale`, piece.scale, 0.05)
			end
			if piece.top ~= nil then
				positive(`{path}.top`, piece.top, 0.05)
			end
		end
		if entry.needsId then
			unique(path, piece.id)
		end
		numbers(`{path}.at`, piece.at, 2)
		direction(path, piece)
		if piece.grid ~= nil then
			local grid = if type(piece.grid) == "table" then piece.grid else {}
			if numbers(`{path}.grid.count`, grid.count, 2) then
				for _, n in grid.count do
					if n % 1 ~= 0 or n < 1 or n > 50 then
						fail(`{path}.grid.count`, "[columns, rows], whole numbers from 1 to 50")
						break
					end
				end
			end
			if numbers(`{path}.grid.step`, grid.step, 2) and (grid.step[1] <= 0 or grid.step[2] <= 0) then
				fail(`{path}.grid.step`, "[across, back], both above 0")
			end
		end
		if piece.tags ~= nil and (type(piece.tags) ~= "table" or type(piece.tags[1]) ~= "string") then
			fail(`{path}.tags`, "must be an array of text")
		end
		if piece.attributes ~= nil and type(piece.attributes) ~= "table" then
			fail(`{path}.attributes`, "must be an object")
		end
		for _, flag in { "onRoad", "overlaps" } do
			if piece[flag] ~= nil and type(piece[flag]) ~= "boolean" then
				fail(`{path}.{flag}`, "must be true or false")
			end
		end
		if piece.width ~= nil then
			positive(`{path}.width`, piece.width, if entry.mount or piece.type == "door" or piece.model then 0.4 else 3)
		end
		for _, key in NUMBERS do
			if piece[key] ~= nil and type(piece[key]) ~= "number" then
				fail(`{path}.{key}`, "must be a number")
			end
		end
		for _, key in { "height", "depth" } do
			if type(piece[key]) == "number" and piece[key] < 0.4 then
				fail(`{path}.{key}`, "must be a number >= 0.4")
			end
		end
		words(path, piece)
		if piece.type ~= "house" then
			look(path, { color = piece.color })
		end
		local pair, single = PAIR[piece.type], SINGLE[piece.type]
		if pair and piece.size ~= nil and numbers(`{path}.size`, piece.size, 2) then
			if piece.size[1] < pair or piece.size[2] < pair then
				fail(`{path}.size`, `min [{pair}, {pair}]`)
			end
		end
		if single and piece.size ~= nil then
			positive(`{path}.size`, piece.size, single)
		end
		if piece.type == "porch" and piece.roof ~= nil and Palette.atap[piece.roof] == nil then
			fail(`{path}.roof`, '"genteng" or "seng"')
		end
		if piece.type == "house" then
			look(path, { color = piece.color })
			look(`{path}.band`, { color = piece.band })
			if piece.wall ~= nil and Palette.dinding[piece.wall] == nil then
				fail(`{path}.wall`, '"tembok", "papan" or "bata"')
			end
			if piece.roof ~= nil and Palette.atap[piece.roof] == nil then
				fail(`{path}.roof`, '"genteng" or "seng"')
			end
			if
				piece.size ~= nil
				and numbers(`{path}.size`, piece.size, 2)
				and (piece.size[1] < 12 or piece.size[2] < 10)
			then
				fail(`{path}.size`, "min [12, 10] so the door and windows fit")
			end
		end
	end)

	list("buildings", raw.buildings, function(path, building)
		unique(path, building.id)
		numbers(`{path}.at`, building.at, 2)
		direction(path, building)
		if building.thickness ~= nil then
			positive(`{path}.thickness`, building.thickness, 0.4)
		end
		local tall = positive(`{path}.height`, building.height, 7)
		if building.trim ~= nil and type(building.trim) ~= "table" then
			fail(`{path}.trim`, "must be { color?, material? }")
		end
		for _, key in { "wall", "floor", "ceiling", "trim" } do
			look(`{path}.{key}`, building[key])
		end
		local band = if type(building.wall) == "table" then building.wall.band else nil
		if band ~= nil then
			look(`{path}.wall.band`, band)
			if
				type(band) ~= "table"
				or (
					band.height ~= nil
					and (type(band.height) ~= "number" or band.height <= 0 or (tall and band.height >= building.height))
				)
			then
				fail(`{path}.wall.band`, "{ color, height? } with height above 0 and below the wall height")
			end
		end
		if type(building.rooms) ~= "table" or #building.rooms == 0 then
			fail(`{path}.rooms`, "at least one { name, rect }")
		end
		list(`{path}.rooms`, building.rooms, function(roomPath, room)
			if type(room.name) ~= "string" then
				fail(`{roomPath}.name`, "required text")
			end
			if
				rect(`{roomPath}.rect`, room.rect)
				and (room.rect[3] - room.rect[1] < 4 or room.rect[4] - room.rect[2] < 4)
			then
				fail(`{roomPath}.rect`, "rooms and corridors must be at least 4 studs wide")
			end
			look(`{roomPath}.light`, room.light)
			if room.needs ~= nil then
				local words = type(room.needs) == "table"
				for _, need in if words then room.needs else {} do
					words = words and type(need) == "string"
				end
				if not words then
					fail(
						`{roomPath}.needs`,
						'must be a list of piece types, e.g. ["stairs", "hospital_bed x4", "ceiling_hole"]'
					)
				end
			end
			local count = type(room.light) == "table" and room.light.count
			if count and (type(count) ~= "number" or count % 1 ~= 0 or count < 1 or count > 20) then
				fail(`{roomPath}.light.count`, "a whole number from 1 to 20")
			end
		end)
		local upper = building.upper
		if upper ~= nil then
			if type(upper) ~= "table" then
				fail(`{path}.upper`, "must be { floors, bays?, front?, sign?, symbol?, lit?, vines?, color? }")
				upper = nil
			else
				look(`{path}.upper`, { color = upper.color })
				local n = upper.floors
				if type(n) ~= "number" or n % 1 ~= 0 or n < 1 or n > 8 then
					fail(`{path}.upper.floors`, "a whole number from 1 to 8")
				end
				if
					upper.bays ~= nil
					and (type(upper.bays) ~= "number" or upper.bays % 1 ~= 0 or upper.bays < 1 or upper.bays > 10)
				then
					fail(`{path}.upper.bays`, "a whole number from 1 to 10")
				end
				if upper.floorHeight ~= nil then
					positive(`{path}.upper.floorHeight`, upper.floorHeight, 7)
				end
				if upper.front ~= nil then
					side(`{path}.upper.front`, upper.front)
				end
				if upper.sign ~= nil then
					words(`{path}.upper.sign`, { text = upper.sign })
				end
				if upper.vines ~= nil and (type(upper.vines) ~= "number" or upper.vines < 0 or upper.vines > 1) then
					fail(`{path}.upper.vines`, "0 to 1")
				end
				list(`{path}.upper.lit`, upper.lit, function(litPath, spot)
					numbers(litPath, spot, 2)
				end)
				if building.roof ~= nil then
					fail(`{path}.upper`, "a building has either upper floors or a gable roof, not both")
				end
			end
		end
		if type(building.ceiling) == "table" then
			list(`{path}.ceiling.holes`, building.ceiling.holes, function(holePath, hole)
				if rect(holePath, hole) and (hole[3] - hole[1] < 1.5 or hole[4] - hole[2] < 1.5) then
					fail(holePath, "a hole must be at least 1.5 studs wide")
				end
			end)
		end
		if building.roof ~= nil or upper ~= nil then
			if building.roof ~= nil and Palette.atap[building.roof] == nil then
				fail(`{path}.roof`, '"genteng" or "seng"')
			elseif #errors == 0 then
				local t = building.thickness or 1
				local outer: { Rects.Rect } = {}
				local x0, z0, x1, z1 = math.huge, math.huge, -math.huge, -math.huge
				for _, room in building.rooms do
					local r = room.rect
					table.insert(outer, { x0 = r[1] - t, y0 = r[2] - t, x1 = r[3] + t, y1 = r[4] + t })
					x0, z0 = math.min(x0, r[1] - t), math.min(z0, r[2] - t)
					x1, z1 = math.max(x1, r[3] + t), math.max(z1, r[4] + t)
				end
				if math.abs(Rects.area(Rects.combine(outer, {})) - (x1 - x0) * (z1 - z0)) > 0.01 then
					fail(
						`{path}.roof`,
						"a gable roof or upper floors need rooms that together fill a rectangle; fill the notch or split the building"
					)
				end
			end
		end
		for _, kind in { "doors", "windows" } do
			list(`{path}.{kind}`, building[kind], function(openPath, opening)
				numbers(`{openPath}.at`, opening.at, 2)
				if opening.along ~= "x" and opening.along ~= "z" then
					fail(`{openPath}.along`, '"x" or "z": the axis the wall runs along')
				end
				if opening.broken ~= nil and type(opening.broken) ~= "boolean" then
					fail(`{openPath}.broken`, "true or false: only jagged glass left in the frame")
				end
				positive(`{openPath}.width`, opening.width, if kind == "doors" then 3 else 0.5)
				if positive(`{openPath}.height`, opening.height, if kind == "doors" then 6 else 0.5) and tall then
					local bottom = opening.bottom or (if kind == "doors" then 0 else 3)
					if bottom + opening.height > building.height then
						fail(`{openPath}.height`, "opening is taller than the wall")
					end
				end
			end)
		end
	end)

	list("lamps", raw.lamps, function(path, lamp)
		numbers(`{path}.at`, lamp.at, 2)
		direction(path, lamp)
	end)
	list("cables", raw.cables, function(path, pair)
		if numbers(path, pair, 2) then
			for _, i in pair do
				if raw.lamps == nil or raw.lamps[i] == nil then
					fail(path, `lamp number {i} does not exist (counting from 1)`)
				end
			end
		end
	end)
	list("fences", raw.fences, function(path, fence)
		if type(fence.points) ~= "table" or #fence.points < 2 then
			fail(`{path}.points`, "at least 2 points")
			return
		end
		for i, point in fence.points do
			numbers(`{path}.points[{i}]`, point, 2)
		end
	end)
	list("parts", raw.parts, function(path, part)
		if type(part.name) ~= "string" then
			fail(`{path}.name`, "required text")
		end
		if part.shape ~= nil and not SHAPES[part.shape] then
			fail(`{path}.shape`, "Block, Wedge, CornerWedge, Cylinder or Ball")
		end
		if part.from ~= nil or part.to ~= nil then
			-- Balok, kabel, atau dahan dari satu titik ke titik lain; miringnya dihitung mesin.
			if numbers(`{path}.from`, part.from, 3) and numbers(`{path}.to`, part.to, 3) then
				local a, b = part.from, part.to
				if math.abs(a[1] - b[1]) + math.abs(a[2] - b[2]) + math.abs(a[3] - b[3]) < 0.1 then
					fail(`{path}.to`, "must be at least 0.1 studs away from `from`")
				end
			end
			if part.thickness ~= nil then
				positive(`{path}.thickness`, part.thickness, 0.05)
			end
			look(path, part)
			return
		end
		numbers(`{path}.position`, part.position, 3)
		if numbers(`{path}.size`, part.size, 3) then
			for i = 1, 3 do
				if part.size[i] < 0.05 or part.size[i] > 2048 then
					fail(`{path}.size[{i}]`, "must be between 0.05 and 2048")
				end
			end
		end
		if part.rotation ~= nil then
			numbers(`{path}.rotation`, part.rotation, 3)
		end
		look(path, part)
		words(path, part)
		if part.textFace ~= nil and not FACES[part.textFace] then
			fail(`{path}.textFace`, "Front, Back, Left, Right, Top or Bottom")
		end
		if part.on ~= nil and type(part.on) ~= "boolean" then
			fail(`{path}.on`, "must be true or false")
		end
		local light = part.light
		if light ~= nil then
			if type(light) ~= "table" then
				fail(`{path}.light`, "must be { color?, range?, brightness?, type?, angle?, face?, flicker?, shadow? }")
			else
				look(`{path}.light`, { color = light.color })
				for _, key in { "range", "brightness", "angle" } do
					if light[key] ~= nil then
						positive(`{path}.light.{key}`, light[key], 0)
					end
				end
				if light.type ~= nil and light.type ~= "point" and light.type ~= "spot" then
					fail(`{path}.light.type`, '"point" or "spot"')
				end
				if light.face ~= nil and not FACES[light.face] then
					fail(`{path}.light.face`, "Front, Back, Left, Right, Top or Bottom")
				end
			end
		end
	end)
	return errors
end

return Schema
