--!strict
-- Layout (makna) -> daftar part (geometri). Deterministik: seed sama, hasil sama.

local Builder = require("./Builder")
local Cari = require("./Cari")
local Denah = require("./pieces/Denah")
local Gardu = require("./pieces/Gardu")
local Palette = require("./Palette")
local Pieces = require("./Pieces")
local Rects = require("./Rects")
local Schema = require("./Schema")
local Solid = require("../geometry/Solid")
local Tulisan = require("./Tulisan")

type Rect = Rects.Rect
type B = Builder.Builder

local DEPTH = -4
local ROAD_TOP = 0.12
local LIP = 0.15

local Build = {}

-- Generator acak kecil (LCG) supaya hasil identik di semua mesin dan runtime.
local function randomizer(seed: number): () -> number
	local state = seed % 2147483647
	if state <= 0 then
		state += 2147483646
	end
	return function()
		state = (state * 48271) % 2147483647
		return state / 2147483647
	end
end

local function toRect(list: { number }): Rect
	return { x0 = list[1], y0 = list[2], x1 = list[3], y1 = list[4] }
end

local function slabs(b: B, name: string, list: { Rect }, y0: number, y1: number, style: Builder.Style)
	for _, r in list do
		b:box(name, r.x0, y0, r.y0, r.x1, y1, r.y1, style)
	end
end

local function ground(b: B, layout: Schema.Layout)
	local paving: { Rect }, cement: { Rect }, roads: { Rect }, gutters: { Rect } = {}, {}, {}, {}
	local field = layout.ground :: any
	for _, road in layout.roads or {} do
		local r = toRect(road.rect)
		table.insert(roads, r)
		table.insert(if road.surface == "cement" then cement else paving, r)
	end
	for _, gutter in layout.gutters or {} do
		table.insert(gutters, toRect(gutter))
	end
	-- Jalan melintas di atas selokan (gorong-gorong), jadi jalan menang.
	local channel = Rects.combine(gutters, roads)
	local cut = table.clone(roads)
	table.move(gutters, 1, #gutters, #cut + 1, cut)
	slabs(
		b,
		"Tanah",
		Rects.combine({ toRect(field.rect) }, cut),
		DEPTH,
		0,
		Palette.style(field.color or Palette.tanah.color, field.material or Palette.tanah.material)
	)
	local surface = Palette.style(field.paving or Palette.paving.color, Palette.paving.material)
	slabs(b, "Jalan", Rects.combine(paving, {}), DEPTH, ROAD_TOP, surface)
	slabs(b, "Jalan", Rects.combine(cement, paving), DEPTH, ROAD_TOP, Palette.semen)
	slabs(b, "Selokan", channel, DEPTH, -1.1, Palette.selokan)
end

local function perimeter(b: B, layout: Schema.Layout)
	local spec = layout.perimeter :: any
	local r = toRect(spec.rect)
	local h, t = spec.height, 1
	local gate = spec.gate
	-- Tiap sisi: sumbu, rentang, posisi tebal ke arah luar.
	local sides = {
		N = { axis = "x", a0 = r.x0 - t, a1 = r.x1 + t, t0 = r.y0 - t, t1 = r.y0 },
		S = { axis = "x", a0 = r.x0 - t, a1 = r.x1 + t, t0 = r.y1, t1 = r.y1 + t },
		W = { axis = "z", a0 = r.y0, a1 = r.y1, t0 = r.x0 - t, t1 = r.x0 },
		E = { axis = "z", a0 = r.y0, a1 = r.y1, t0 = r.x1, t1 = r.x1 + t },
	}
	local invisible = Palette.style("#000000", "SmoothPlastic", { transparency = 1, castShadow = false })
	local function wall(
		axis: string,
		name: string,
		a0: number,
		a1: number,
		y0: number,
		y1: number,
		t0: number,
		t1: number,
		style: Builder.Style
	)
		if axis == "x" then
			b:box(name, a0, y0, t0, a1, y1, t1, style)
		else
			b:box(name, t0, y0, a0, t1, y1, a1, style)
		end
	end
	for _, side in { "N", "E", "S", "W" } do
		local s = (sides :: any)[side]
		local segments = { { s.a0, s.a1 } }
		if gate and gate.side == side then
			segments = { { s.a0, gate.from }, { gate.to, s.a1 } }
			wall(s.axis, "BatasTakTerlihat", gate.from, gate.to, 0.2, h, s.t0, s.t1, invisible)
		end
		for _, segment in segments do
			wall(s.axis, "TembokBatas", segment[1], segment[2], -1, h, s.t0, s.t1, Palette.tembokKampung)
			-- Kepala tembok menonjol LIP; sisi U/S menutup sudut, sisi B/T berhenti di depannya.
			local first, last = segment[1] == s.a0, segment[2] == s.a1
			local grow = if s.axis == "x" then LIP else -LIP
			-- Di gerbang ujungnya masuk ke balik muka pilar, tidak rata dengannya.
			local a0 = segment[1] - (if first then grow else -LIP)
			local a1 = segment[2] + (if last then grow else -LIP)
			wall(s.axis, "KepalaTembok", a0, a1, h, h + 0.3, s.t0 - LIP, s.t1 + LIP, Palette.semen)
		end
		wall(s.axis, "BatasTakTerlihat", s.a0, s.a1, h + 0.3, h + 30, s.t0, s.t1, invisible)
	end
	if gate then
		-- Gapura dibangun di sisi dalam gerbang.
		local s = (sides :: any)[gate.side]
		local middle = (gate.from + gate.to) / 2
		local edge = if gate.side == "N" or gate.side == "W" then s.t1 else s.t0
		local x, z = if s.axis == "x" then middle else edge, if s.axis == "x" then edge else middle
		b:within("Gapura", x, z, Schema.yaw({ facing = gate.side }), function()
			local half = (gate.to - gate.from) / 2
			local pillar = Palette.style("#4a4f4a", "Concrete")
			for _, side in { -1, 1 } do
				local a, c = side * half, side * (half + 1.6)
				b:box("PilarGapura", math.min(a, c), -1, 0, math.max(a, c), 13, 1.8, pillar)
				b:box("KepalaPilar", math.min(a, c) - 0.2, 13, -0.2, math.max(a, c) + 0.2, 13.5, 2, Palette.semen)
			end
			b:box(
				"PapanGapura",
				-half,
				10.4,
				0.7,
				half,
				12.6,
				1.3,
				Palette.style("#2e3b34", "Wood", {
					children = { Gardu.sign(string.upper(gate.label or layout.name), 60, "Back") },
				})
			)
			b:box("Portal", -half, 3, 0.85, half, 3.35, 1.15, Palette.style("#8c2f26", "Metal"))
		end)
	end
end

local LAMP_TOP = 15

local function lamps(b: B, layout: Schema.Layout)
	local list = layout.lamps or {}
	for i, lamp in list do
		b:within(`Tiang{i}`, lamp.at[1], lamp.at[2], Schema.yaw(lamp), function()
			b:post("TiangListrik", 0, 0, -1, LAMP_TOP + 1.2, 0.8, Palette.semen)
			b:box("Travers", -1.2, LAMP_TOP + 0.2, -0.15, 1.2, LAMP_TOP + 0.45, 0.15, Palette.kayuTua)
			b:box("LenganLampu", -0.12, 11.6, -3.4, 0.12, 11.84, -0.2, Palette.besi)
			local dead = lamp.dead == true
			b:box("KepalaLampu", -0.5, 11.3, -4, 0.5, 11.6, -2.8, Palette.besi)
			b:box(
				"BohlamLampu",
				-0.35,
				11.18,
				-3.85,
				0.35,
				11.3,
				-2.95,
				Palette.style(if dead then "#2a2a28" else "#ffcf8f", if dead then "Glass" else "Neon", {
					castShadow = false,
					tags = if lamp.flicker then { "FlickerLight" } else nil,
					children = if dead then nil else { Palette.spot("#ffb968", 40, 3, lamp.shadow == true) },
				})
			)
		end)
	end
	-- Kabel melendut: tiga ruas, tebal beda tipis supaya sisi sampingnya tidak sebidang.
	b:within("Kabel", 0, 0, 0, function()
		for _, pair in layout.cables or {} do
			local a, c = list[pair[1]].at, list[pair[2]].at
			local from = vector.create(a[1], LAMP_TOP + 0.55, a[2])
			local to = vector.create(c[1], LAMP_TOP + 0.55, c[2])
			local sag = vector.create(0, -vector.magnitude(to - from) * 0.03, 0)
			local points = { from, from + (to - from) * 0.33 + sag, from + (to - from) * 0.67 + sag, to }
			for i = 1, 3 do
				b:beam("Kabel", points[i], points[i + 1], if i == 2 then 0.2 else 0.1, 0.1, Palette.kabel)
			end
		end
	end)
end

local function fences(b: B, layout: Schema.Layout)
	b:within("Pagar", 0, 0, 0, function()
		for _, fence in layout.fences or {} do
			local height = fence.height or 3.6
			for i, point in fence.points do
				b:post("TiangPagar", point[1], point[2], -0.6, height + 0.4, 0.55, Palette.bambuTua)
				local after = fence.points[i + 1]
				if after then
					local from, to = vector.create(point[1], 0, point[2]), vector.create(after[1], 0, after[2])
					local direction = vector.normalize(to - from)
					local a, c = from + direction * 0.2, to - direction * 0.2
					-- Anyaman tebal di antara tiang + dua palang lebih tebal di depannya.
					local mid = vector.create(0, height / 2 + 0.05, 0)
					b:beam("AnyamanPagar", a + mid, c + mid, 0.12, height - 0.3, Palette.bambu)
					for _, level in { 0.25, 0.8 } do
						local lift = vector.create(0, height * level, 0)
						b:beam("PalangPagar", a + lift, c + lift, 0.28, 0.22, Palette.bambuTua)
					end
				end
			end
		end
	end)
end

-- Setinggi ini benda masih dianggap meja atau rak, bukan loteng.
local REACH = 5.5

-- Part bebas untuk hal yang belum punya potongan. Tetap melewati audit yang sama.
local function freeParts(b: B, list: { any })
	for _, part in list do
		if part.from then
			local a, c, thick = part.from, part.to, part.thickness or 0.3
			b:within(part.group or "Bebas", 0, 0, 0, function()
				b:beam(
					part.name,
					vector.create(a[1], a[2], a[3]),
					vector.create(c[1], c[2], c[3]),
					thick,
					thick,
					Palette.style(part.color or "#3a2a1c", part.material or "Wood", {
						canCollide = part.canCollide,
						tags = part.tags,
					})
				)
			end)
			continue
		end
		local r = part.rotation or { 0, 0, 0 }
		local size = vector.create(part.size[1], part.size[2], part.size[3])
		local x, y, z = part.position[1], part.position[2], part.position[3]
		if part.on then
			-- Berdiri di atas apa pun yang ada di bawahnya: meja, lantai, atau tanah.
			y = Cari.surface(b.pieces, x, z, -4, math.max(y, REACH))
				+ Builder.tall(part.shape or "Block", size, vector.create(r[1], r[2], r[3])) / 2
		end
		local children = {}
		if part.text then
			children = Tulisan.onBox(part.text, size, part.textColor, part.textFace)
		end
		local light = part.light
		if light then
			table.insert(
				children,
				if light.type == "spot"
					then Palette.spot(
						light.color or "#ffd9a0",
						light.range or 24,
						light.brightness or 1.5,
						light.shadow == true
					)
					else Palette.point(light.color or "#ffd9a0", light.range or 16, light.brightness or 1, true)
			)
			if light.type == "spot" then
				children[#children].properties.Face = light.face or "Bottom"
				children[#children].properties.Angle = light.angle or 90
			end
		end
		local tags = if part.tags then table.clone(part.tags) else {}
		if light and light.flicker then
			table.insert(tags, "FlickerLight")
		end
		b:within(part.group or "Bebas", 0, 0, 0, function()
			b:add(
				part.name,
				part.shape or "Block",
				vector.create(x, y, z),
				size,
				vector.create(r[1], r[2], r[3]),
				Palette.style(part.color or "#8a8a8a", part.material or "SmoothPlastic", {
					children = if #children > 0 then children else nil,
					transparency = part.transparency,
					canCollide = part.canCollide,
					castShadow = part.castShadow,
					reflectance = part.reflectance,
					tags = if #tags > 0 then tags else nil,
					attributes = part.attributes,
				})
			)
		end)
	end
end

-- Titik jawab (gardu/pos) dalam layout, untuk aturan `nearestPost`.
function Build.posts(layout: Schema.Layout): { any }
	local posts = {}
	for _, piece in layout.pieces or {} do
		if piece.type == "guard_post" or piece.type == "drum_post" then
			table.insert(posts, piece)
		end
	end
	return posts
end

-- `grid` -> salinan berbaris. Dihitung pada kerangka potongannya: kolom 1 paling kiri bagi yang
-- menghadap ke depan, baris 1 paling depan, dan `at` adalah pusatnya.
function Build.expand(pieces: { any }): { any }
	local out = {}
	for i, spec in pieces do
		local grid = spec.grid
		if not grid then
			table.insert(out, spec)
			continue
		end
		local yaw = math.rad(Schema.yaw(spec))
		local cos, sin = math.cos(yaw), math.sin(yaw)
		for row = 1, grid.count[2] do
			for column = 1, grid.count[1] do
				local x = (column - (grid.count[1] + 1) / 2) * grid.step[1]
				local z = (row - (grid.count[2] + 1) / 2) * grid.step[2]
				local copy = table.clone(spec)
				copy.grid = nil
				copy.id = `{spec.id or `{spec.type}{i}`}-{column}-{row}`
				copy.at = { spec.at[1] + x * cos + z * sin, spec.at[2] - x * sin + z * cos }
				copy.attributes = table.clone(spec.attributes or {})
				copy.attributes.Kolom = column
				copy.attributes.Baris = row
				table.insert(out, copy)
			end
		end
	end
	return out
end

-- Menempelkan potongan dinding ke muka tembok terdekat. Tanpa `facing`, arahnya dicari sendiri.
-- Mengembalikan tempat barunya, atau alasan ia tidak bisa dipasang.
local function onWall(b: B, spec: any, entry: any, floor: number): ({ at: { number }, yaw: number }?, string?)
	local extent = entry.extent :: { number }
	local over = entry.over == true or spec.over == true
	local wide, high = spec.width or extent[1], spec.height or extent[2]
	if over then
		-- Yang menutup bukaan bertumpu pada tembok di sekelilingnya.
		wide, high = wide + 0.7, high + 0.7
	elseif extent[1] == 0 then
		wide, high = 0, 0
	end
	local y = floor + (if extent[1] == 0 then spec.height or 8.6 else spec.y or entry.y or 5)
	local yaws = if spec.facing or spec.yaw then { Schema.yaw(spec) } else { 0, 90, 180, 270 }
	local best: number?, bestYaw, whole = nil, 0, false
	for _, yaw in yaws do
		local a = math.rad(yaw)
		local back, right = vector.create(math.sin(a), 0, math.cos(a)), vector.create(math.cos(a), 0, -math.sin(a))
		local distances: { number }, missing = {}, 0
		for _, u in { -0.5, 0, 0.5 } do
			for _, w in { -0.5, 0, 0.5 } do
				local from = vector.create(spec.at[1], y + w * high, spec.at[2]) + right * (u * wide) - back * 1.5
				local d =
					Cari.ray(b.pieces, from, back, 3.6, if over or extent[1] == 0 then Cari.wall else Cari.wallOrFrame)
				if d then
					table.insert(distances, d)
				else
					missing += 1
				end
			end
		end
		if #distances == 0 then
			continue
		end
		local near = math.min(table.unpack(distances))
		local flat = missing == 0
		for _, d in distances do
			flat = flat and d - near < 0.3
		end
		if best == nil or math.abs(near - 1.5) < math.abs(best - 1.5) then
			best, bestYaw, whole = near, yaw, flat or over or extent[1] == 0
		end
	end
	if best == nil then
		return nil, "has no wall within 2 studs behind it; put `at` on the wall face and point `facing` into the room"
	end
	if not whole then
		return nil,
			string.format(
				"needs %.1f x %.1f studs of flat wall at height %.1f, but hangs over an opening, a corner or the wall's end; move it along the wall, change y, or make it smaller",
				wide,
				high,
				spec.y or entry.y or 5
			)
	end
	local a = math.rad(bestYaw)
	local shift = best - 1.5
	return { at = { spec.at[1] + math.sin(a) * shift, spec.at[2] + math.cos(a) * shift }, yaw = bestYaw }, nil
end

-- Daun pintu mengambil ukuran dan arah dari bukaan terdekat.
local function doorway(layout: Schema.Layout, at: { number }): any?
	local found, nearest = nil, 2
	for _, building in layout.buildings or {} do
		local yaw = Schema.yaw(building)
		local cos, sin = math.cos(math.rad(yaw)), math.sin(math.rad(yaw))
		for _, door in building.doors or {} do
			local x = building.at[1] + door.at[1] * cos + door.at[2] * sin
			local z = building.at[2] - door.at[1] * sin + door.at[2] * cos
			local d = math.max(math.abs(x - at[1]), math.abs(z - at[2]))
			if d < nearest then
				nearest = d
				found = {
					base = building.base or 0.3,
					at = { x, z },
					yaw = yaw + (if door.along == "z" then 90 else 0),
					width = door.width,
					height = door.height,
				}
			end
		end
	end
	return found
end

-- Plin dihentikan di balik perabot yang merapat ke tembok, seperti tukang memasangnya.
local function skirting(b: B)
	local strips: { [number]: boolean }, others: { Solid.Solid } = {}, {}
	for i, piece in b.pieces do
		if piece.record.name == "Plin" then
			strips[i] = true
		elseif piece.style.extra and piece.style.extra.CanQuery == false then
			continue -- noda tidak memotong plin
		elseif not string.match(piece.group, "^Bangunan") and not string.match(piece.group, "^Lahan") then
			table.insert(others, Solid.fromRecord(piece.record, i))
		end
	end
	if next(strips) == nil then
		return
	end
	local kept: { Builder.Piece } = {}
	for i, piece in b.pieces do
		if not strips[i] then
			table.insert(kept, piece)
			continue
		end
		local r = piece.record
		local alongX = r.size.x >= r.size.z
		local axis = if alongX then r.right else r.back
		local half = (if alongX then r.size.x else r.size.z) / 2
		local spans = { { -half, half } }
		local box = Solid.fromRecord(r, i)
		for _, solid in others do
			if Solid.touches(box, solid, 0.1) then
				local low, high = math.huge, -math.huge
				for _, p in solid.points do
					local d = vector.dot(p - r.position, axis)
					low, high = math.min(low, d - 0.12), math.max(high, d + 0.12)
				end
				local rest = {}
				for _, span in spans do
					if span[1] < low then
						table.insert(rest, { span[1], math.min(span[2], low) })
					end
					if span[2] > high then
						table.insert(rest, { math.max(span[1], high), span[2] })
					end
				end
				spans = rest
			end
		end
		for _, span in spans do
			local long = span[2] - span[1]
			if long > 0.3 then
				local record = table.clone(r)
				record.position = r.position + axis * ((span[1] + span[2]) / 2)
				record.size = if alongX
					then vector.create(long, r.size.y, r.size.z)
					else vector.create(r.size.x, r.size.y, long)
				table.insert(kept, { group = piece.group, record = record, style = piece.style } :: any)
			end
		end
	end
	b.pieces = kept
end

function Build.run(layout: Schema.Layout): Builder.Builder
	local b = Builder.new()
	local random = randomizer(layout.seed)

	if layout.ground then
		b:within("Lahan", 0, 0, 0, function()
			ground(b, layout)
		end)
	end
	if layout.perimeter then
		b:within("Batas", 0, 0, 0, function()
			perimeter(b, layout)
		end)
	end
	b:within("Bangunan", 0, 0, 0, function()
		for _, spec in layout.buildings or {} do
			b:within(spec.id, spec.at[1], spec.at[2], Schema.yaw(spec), function()
				Denah.build(b, spec)
			end)
		end
	end)

	-- Potongan di dalam bangunan berdiri di lantainya, bukan di tanah.
	local function floorAt(at: { number }): number
		for _, spec in layout.buildings or {} do
			local yaw = math.rad(Schema.yaw(spec))
			local dx, dz = at[1] - spec.at[1], at[2] - spec.at[2]
			local x, z = dx * math.cos(yaw) - dz * math.sin(yaw), dx * math.sin(yaw) + dz * math.cos(yaw)
			for _, room in spec.rooms do
				local r = room.rect
				if x >= r[1] - 0.01 and x <= r[3] + 0.01 and z >= r[2] - 0.01 and z <= r[4] + 0.01 then
					return spec.base or 0.3
				end
			end
		end
		return 0
	end

	local posts = Build.posts(layout)
	local containers = { house = "Rumah", guard_post = "Gardu", drum_post = "Gardu" }
	local expanded = Build.expand(layout.pieces or {})
	-- Perabot yang sedikit masuk ke tembok digeser keluar, seperti orang merapatkannya ke tembok.
	local function settle(first: number, yaw: number)
		local walls: { Solid.Solid } = {}
		for i = 1, first - 1 do
			if Cari.wallOrFrame(b.pieces[i]) then
				table.insert(walls, Solid.fromRecord(b.pieces[i].record, i))
			end
		end
		local mine = {}
		for i = first, #b.pieces do
			table.insert(mine, b.pieces[i].record)
		end
		local function clear(shift: vector): boolean
			for _, record in mine do
				local moved = table.clone(record)
				moved.position += shift
				local solid = Solid.fromRecord(moved, 0)
				for _, wall in walls do
					if Solid.touches(solid, wall, -0.02) then
						return false
					end
				end
			end
			return true
		end
		if clear(vector.zero) then
			return
		end
		local a = math.rad(yaw)
		local ahead, right = vector.create(-math.sin(a), 0, -math.cos(a)), vector.create(math.cos(a), 0, -math.sin(a))
		for step = 1, 16 do
			for _, direction in { ahead, right, -right, -ahead } do
				local shift = direction * (step * 0.1)
				if clear(shift) then
					for _, record in mine do
						record.position += shift
					end
					return
				end
			end
		end
	end
	local function movable(builder: Builder.Builder, name: string): { { string } }
		local group: any = builder.groups[name] or {}
		local tags = table.clone(group.tags or {})
		builder.groups[name] = { tags = tags, attributes = group.attributes }
		return { tags }
	end
	local function place(i: number, spec: any)
		local entry = Pieces[spec.type]
		local label = spec.id or `{spec.type}{i}`
		local at, yaw, floor = spec.at, Schema.yaw(spec), floorAt(spec.at)
		local y = floor + (spec.y or 0)
		if entry.mount == "wall" then
			local spot, why = onWall(b, spec, entry, floor)
			if spot == nil then
				table.insert(b.problems, `wall: {label} at ({spec.at[1]}, {spec.at[2]}) {why}`)
				return
			end
			at, yaw = spot.at, spot.yaw
			y = floor + (if (entry.extent :: { number })[1] == 0 then 0 else spec.y or entry.y or 5)
		elseif entry.mount == "ceiling" then
			local pick = if entry.hole then Cari.overheadOrHole else Cari.overhead
			local up = Cari.ray(b.pieces, vector.create(at[1], y + 3, at[2]), vector.create(0, 1, 0), 40, pick)
			if up == nil then
				table.insert(b.problems, `ceiling: {label} at ({at[1]}, {at[2]}) has nothing above it to hang from`)
				return
			end
			y += 3 + up
		elseif entry.mount == "small" and spec.y == nil then
			y = Cari.surface(b.pieces, at[1], at[2], floor, floor + REACH)
		elseif entry.surface and entry.mount == nil then
			-- Noda tipis naik ke permukaan jalan; tanpa ini ia terkubur di bawah aspalnya.
			y = Cari.surface(b.pieces, at[1], at[2], floor, floor + 0.3)
		elseif spec.type == "door" then
			local opening = doorway(layout, at)
			if opening then
				spec = table.clone(spec)
				spec.width, spec.height = opening.width, opening.height
				at = opening.at
				y = opening.base
				-- `facing` memilih ke sisi mana daunnya membuka.
				yaw = opening.yaw + (if spec.facing and math.cos(math.rad(yaw - opening.yaw)) < -0.5 then 180 else 0)
			end
		end
		b.placed[label] = { at = at, yaw = yaw }
		local first = #b.pieces + 1
		local container = (containers :: any)[spec.type] or "Properti"
		b:within(container, 0, 0, 0, function()
			b:within(label, at[1], at[2], yaw, function()
				if spec.type == "house" then
					b.groups[b.group] = {
						tags = { "Rumah" },
						attributes = {
							RumahId = spec.id,
							Nama = spec.name or spec.id,
							Kosong = spec.empty == true,
							GarduId = if #posts > 0 then Build.nearest(posts, spec.at).id else nil,
						},
					}
				end
				if spec.tags or spec.attributes then
					local group: any = b.groups[b.group] or {}
					local attributes = table.clone(group.attributes or {})
					for key, value in spec.attributes or {} do
						attributes[key] = value
					end
					b.groups[b.group] = { tags = spec.tags or group.tags, attributes = attributes }
				end
				entry.build(b, spec, random)
			end, y)
			if entry.moves then
				-- Tag saja: tanpa modul SetHidup bendanya diam seperti biasa.
				for _, group in movable(b, `{container}/{label}`) do
					table.insert(group, entry.moves)
				end
			end
			if floor > 0 and entry.mount == nil and not entry.surface and spec.type ~= "door" and not spec.overlaps then
				settle(first, yaw)
			end
		end)
	end
	-- Barang kecil paling akhir: mejanya harus sudah berdiri.
	for i, spec in expanded do
		if Pieces[spec.type].mount ~= "small" then
			place(i, spec)
		end
	end
	for i, spec in expanded do
		if Pieces[spec.type].mount == "small" then
			place(i, spec)
		end
	end
	skirting(b)
	b:within("Listrik", 0, 0, 0, function()
		lamps(b, layout)
	end)
	fences(b, layout)
	freeParts(b, layout.parts or {})
	b:box(
		"TitikMulai",
		layout.spawn[1] - 2,
		0.35,
		layout.spawn[2] - 2,
		layout.spawn[1] + 2,
		0.55,
		layout.spawn[2] + 2,
		{
			color = "#000000",
			material = "SmoothPlastic",
			transparency = 1,
			canCollide = false,
			castShadow = false,
			className = "SpawnLocation",
			-- Tanpa perisai spawn: kilaunya menutupi layar di map gelap.
			extra = { Duration = 0 },
		}
	)
	return b
end

function Build.nearest(posts: { any }, at: { number }): (any, number, number)
	local best, first, second = posts[1], math.huge, math.huge
	for _, post in posts do
		local d = math.sqrt((post.at[1] - at[1]) ^ 2 + (post.at[2] - at[2]) ^ 2)
		if d < first then
			best, first, second = post, d, first
		elseif d < second then
			second = d
		end
	end
	return best, first, second
end

return Build
