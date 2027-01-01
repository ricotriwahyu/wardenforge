--!strict
--[[
	Pemeriksaan tingkat map, setelah geometri:
	  jangkauan  setiap titik penting bisa didatangi dari titik mulai
	  bocor      pemain tidak bisa keluar dari tembok batas
	  zona       rumah punya satu gardu terdekat yang jelas
	  jalan      tidak ada benda yang berdiri di atas jalan, kecuali `onRoad`
	  tembus     potongan tidak menembus tembok atau benda lain, kecuali `overlaps`
	  pintu      tidak ada benda di ambang pintu, walau pemain masih bisa menyelip
	  baca       muka papan pengumuman dan papan tulis bisa didatangi, tidak menghadap tembok
]]

local Audit = require("../geometry/Audit")
local Build = require("./Build")
local Builder = require("./Builder")
local Pieces = require("./Pieces")
local Schema = require("./Schema")
local Solid = require("../geometry/Solid")

export type Report = {
	findings: { Audit.Finding },
	problems: { string },
	parts: number,
	reachable: number,
}

local STEP = 2.3 -- lebih rendah dari ini dilangkahi humanoid
local HEAD = 5.2
local RADIUS = 0.9
local MARGIN = 6
local ROAD_TOP = 0.12
local ON_ROAD = 0.3 -- anak tangga boleh bertemu tepi jalan
local PIERCE = 0.25 -- kurang dari ini dianggap sambungan, bukan tembus
local DOOR_DEPTH = 1.6 -- ruang kosong di tiap sisi pintu
local READ = { 2, 9 } -- jarak pembaca dari papan
local READABLE: { [string]: boolean } = { notice_board = true, blackboard = true, poster = true, sign = true }
local GROWS: { [string]: boolean } = {
	grass = true,
	bamboo = true,
	vines = true,
	peeling = true, -- catnya ada di tembok, di belakang lemari sekalipun
	bush = true,
	undergrowth = true,
	tree = true,
	fallen_panels = true,
	lumber = true,
	hose = true,
	debris = true,
	papers = true,
} -- wajar tumbuh menembus benda
local MAX_CELLS = 1000 * 1000

local MapAudit = {}

local function key(x: number, z: number): number
	return (x + 4096) * 8192 + (z + 4096)
end

local function obstacles(solids: { Solid.Solid }, bounds: { number }): { [number]: boolean }
	local blocked: { [number]: boolean } = {}
	for _, solid in solids do
		if not solid.record.canCollide or solid.max.y <= STEP or solid.min.y >= HEAD then
			continue
		end
		local x0, x1 = math.max(bounds[1], solid.min.x - RADIUS), math.min(bounds[3], solid.max.x + RADIUS)
		local z0, z1 = math.max(bounds[2], solid.min.z - RADIUS), math.min(bounds[4], solid.max.z + RADIUS)
		for x = math.ceil(x0), math.floor(x1) do
			for z = math.ceil(z0), math.floor(z1) do
				local k = key(x, z)
				if blocked[k] then
					continue
				end
				local body = Solid.fromRecord({
					name = "badan",
					shape = "Block",
					position = vector.create(x, (STEP + HEAD) / 2, z),
					right = vector.create(1, 0, 0),
					up = vector.create(0, 1, 0),
					back = vector.create(0, 0, 1),
					size = vector.create(RADIUS * 2, HEAD - STEP, RADIUS * 2),
					transparency = 0,
					canCollide = true,
				}, 0)
				if Solid.touches(body, solid, -0.001) then
					blocked[k] = true
				end
			end
		end
	end
	return blocked
end

local function flood(
	blocked: { [number]: boolean },
	start: { number },
	bounds: { number }
): ({ { number } }, { [number]: boolean })
	local sx, sz = math.round(start[1]), math.round(start[2])
	local seen: { [number]: boolean } = {}
	local queue: { { number } } = {}
	if not blocked[key(sx, sz)] then
		seen[key(sx, sz)] = true
		table.insert(queue, { sx, sz })
	end
	local head = 1
	while queue[head] do
		local x, z = queue[head][1], queue[head][2]
		head += 1
		for _, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
			local nx, nz = x + d[1], z + d[2]
			local k = key(nx, nz)
			if
				not seen[k]
				and not blocked[k]
				and nx >= bounds[1]
				and nx <= bounds[3]
				and nz >= bounds[2]
				and nz <= bounds[4]
			then
				seen[k] = true
				table.insert(queue, { nx, nz })
			end
		end
	end
	return queue, seen
end

-- Benda di atas jalan terlihat salah taruh walau pemain masih bisa lewat. Satu laporan per benda.
local function onRoads(layout: Schema.Layout, builder: Builder.Builder, solids: { Solid.Solid }): { string }
	local allowed: { [string]: boolean } = {}
	for i, spec in Build.expand(layout.pieces or {}) do
		local entry = Pieces[spec.type]
		if spec.onRoad or spec.type == "door" or entry.mount == "small" or entry.mount == "wall" or entry.surface then
			allowed[spec.id or `{spec.type}{i}`] = true
		end
	end
	for _, part in layout.parts or {} do
		if part.onRoad then
			allowed[part.name] = true
		end
	end
	local worst: { [string]: { depth: number, x: number, z: number } } = {}
	local order: { string } = {}
	for i, solid in solids do
		local piece = builder.pieces[i]
		local area = string.match(piece.group, "^[^/]*") :: string
		if area == "Lahan" or area == "Batas" or area == "Bangunan" then
			continue
		end
		-- Potongan dikenali dari Model-nya; part bebas dan pagar dari nama part-nya.
		local name = string.match(piece.group, "^[^/]+/([^/]+)") or piece.record.name
		if allowed[name] then
			continue
		end
		if piece.record.transparency >= 1 or solid.min.y >= HEAD or solid.max.y <= ROAD_TOP + 0.05 then
			continue
		end
		for _, road in layout.roads or {} do
			local r = road.rect
			local depth = math.min(solid.max.x - r[1], r[3] - solid.min.x, solid.max.z - r[2], r[4] - solid.min.z)
			local before = worst[name]
			if depth > ON_ROAD and (not before or depth > before.depth) then
				if not before then
					table.insert(order, name)
				end
				worst[name] = { depth = depth, x = solid.record.position.x, z = solid.record.position.z }
			end
		end
	end
	local out = {}
	for _, name in order do
		local w = worst[name]
		table.insert(
			out,
			string.format(
				'road: %s stands %.1f studs into a road at (%.1f, %.1f); move it off, or set "onRoad": true if it belongs there',
				name,
				w.depth,
				w.x,
				w.z
			)
		)
	end
	return out
end

-- Nama Model tiap potongan dari `pieces`, dan apakah ia boleh menembus.
local function pieceNames(layout: Schema.Layout): { [string]: any }
	local out: { [string]: any } = {}
	for i, spec in Build.expand(layout.pieces or {}) do
		out[spec.id or `{spec.type}{i}`] = spec
		if GROWS[spec.type] or Pieces[spec.type].surface then
			spec.overlaps = true
		end
	end
	return out
end

local function owner(group: string): string?
	return string.match(group, "^[^/]+/([^/]+)")
end

local function overlaps(layout: Schema.Layout, builder: Builder.Builder, solids: { Solid.Solid }): { string }
	local specs = pieceNames(layout)
	local out: { string }, said: { [string]: boolean } = {}, {}
	for _, pair in Solid.pairs(solids, 0) do
		local a, b = builder.pieces[pair[1].index], builder.pieces[pair[2].index]
		local pieceA, pieceB = owner(a.group), owner(b.group)
		local specA, specB = specs[pieceA or ""], specs[pieceB or ""]
		if (not specA and not specB) or (pieceA == pieceB and specA) then
			continue
		end
		if (specA and specA.overlaps) or (specB and specB.overlaps) then
			continue
		end
		if string.match(a.group, "^Lahan") or string.match(b.group, "^Lahan") then
			continue
		end
		-- Kotak tak terlihat tidak dihitung, kecuali kotak model Blender: itu benda sungguhan.
		local function hidden(piece: any): boolean
			return piece.record.transparency >= 1 and piece.record.name ~= "ModelBlender"
		end
		if hidden(a) or hidden(b) then
			continue
		end
		-- Barang yang berdiri di dudukan atau kasur model (`top`) memang berada di dalam kotaknya.
		local function seated(box: any, thing: any): boolean
			local seat = box.record.name == "ModelBlender" and box.style.attributes.Atas
			local low = box.record.position.y - box.record.size.y / 2
			return seat and thing.record.position.y >= low + seat
		end
		if seated(a, b) or seated(b, a) then
			continue
		end
		-- Dari benda bebas disebut nama part-nya, dari potongan nama Model-nya.
		local nameA = if specA then pieceA :: string else a.record.name
		local nameB = if specB then pieceB :: string else b.record.name
		if not specA then
			nameA, nameB = nameB, nameA
		end
		-- Kabel lampu gantung boleh melewati balok plafon.
		local lead = if specA then specA else specB
		if nameB == "BalokPlafon" and Pieces[lead.type].mount == "ceiling" then
			continue
		end
		-- Papan palang dan tirai memang dipasang menutupi kusen dan ambangnya.
		if (nameB == "AmbangJendela" or nameB == "Kusen") and (Pieces[lead.type].over or lead.over == true) then
			continue
		end
		local label = `{nameA}|{nameB}`
		if not said[label] and Solid.touches(pair[1], pair[2], -PIERCE) then
			said[label] = true
			local p = a.record.position
			table.insert(
				out,
				string.format(
					'overlap: %s cuts into %s near (%.1f, %.1f); move one of them, or set "overlaps": true on the piece if it is meant to',
					nameA,
					nameB,
					p.x,
					p.z
				)
			)
		end
	end
	return out
end

local function doorways(layout: Schema.Layout, builder: Builder.Builder, solids: { Solid.Solid }): { string }
	local out: { string } = {}
	for _, building in layout.buildings or {} do
		local yaw = math.rad(Schema.yaw(building))
		local cos, sin = math.cos(yaw), math.sin(yaw)
		local base = building.base or 0.3
		for _, door in building.doors or {} do
			local x = building.at[1] + door.at[1] * cos + door.at[2] * sin
			local z = building.at[2] - door.at[1] * sin + door.at[2] * cos
			local deep = (building.thickness or 1) + DOOR_DEPTH * 2
			local wide = door.width - 0.5
			local gap = Solid.fromRecord({
				name = "ambang",
				shape = "Block",
				position = vector.create(x, base + HEAD / 2, z),
				right = vector.create(cos, 0, -sin),
				up = vector.create(0, 1, 0),
				back = vector.create(sin, 0, cos),
				size = if door.along == "x"
					then vector.create(wide, HEAD - 1, deep)
					else vector.create(deep, HEAD - 1, wide),
				transparency = 0,
				canCollide = true,
			}, 0)
			for i, solid in solids do
				local piece = builder.pieces[i]
				-- Papan yang sengaja memalang pintu; kalau menutup jalan, "reach" yang bicara.
				if
					piece.record.name ~= "PapanPalang"
					and solid.record.canCollide
					and Solid.touches(gap, solid, -0.05)
				then
					table.insert(
						out,
						string.format(
							"doorway: %s stands in the door of %s at (%.1f, %.1f); keep %.1f studs free on both sides",
							(if string.match(piece.group, "^Bangunan") then nil else owner(piece.group))
								or piece.record.name,
							building.id,
							x,
							z,
							DOOR_DEPTH
						)
					)
					break
				end
			end
		end
	end
	return out
end

local function unreadable(
	layout: Schema.Layout,
	builder: Builder.Builder,
	solids: { Solid.Solid },
	seen: { [number]: boolean }
): { string }
	local out: { string } = {}
	for name, spec in pieceNames(layout) do
		if not READABLE[spec.type] then
			continue
		end
		local placed = builder.placed[name]
		if not placed then
			continue -- sudah dilaporkan sebagai masalah tembok
		end
		local at, yaw = placed.at, math.rad(placed.yaw)
		local cos, sin = math.cos(yaw), math.sin(yaw)
		local near = READ[1]
		-- Pandangan dari mata pembaca ke papan tidak boleh lewat tembok.
		local view = Solid.fromRecord({
			name = "pandangan",
			shape = "Block",
			position = vector.create(at[1] - sin * (near / 2 + 0.2), 4.5, at[2] - cos * (near / 2 + 0.2)),
			right = vector.create(cos, 0, -sin),
			up = vector.create(0, 1, 0),
			back = vector.create(sin, 0, cos),
			size = vector.create(1, 1, near),
			transparency = 0,
			canCollide = true,
		}, 0)
		local ok, walled = false, false
		for i, solid in solids do
			local group = builder.pieces[i].group
			if string.match(group, "^Bangunan") or string.match(group, "^Batas") then
				walled = walled or Solid.touches(view, solid, -0.05)
			end
		end
		for ahead = near, READ[2] do
			local x, z = at[1] - sin * ahead, at[2] - cos * ahead
			ok = ok or (not walled and seen[key(math.round(x), math.round(z))] == true)
		end
		if not ok then
			table.insert(
				out,
				`sign: nobody can stand in front of {name} at ({spec.at[1]}, {spec.at[2]}); turn its facing or clear the space`
			)
		end
	end
	table.sort(out)
	return out
end

local HINT: { [string]: string } = {
	["z-fight"] = "move one face at least 0.04 studs, or cut an opening instead of stacking parts",
	celah = "make the parts touch exactly, or leave more than 0.08 studs",
	duplikat = "remove one copy",
	melayang = "rest it on something connected to the ground",
}
MapAudit.HINT = HINT

function MapAudit.run(layout: Schema.Layout, builder: Builder.Builder): Report
	local records: { Solid.PartRecord }, groundIndex: { number } = {}, {}
	for i, piece in builder.pieces do
		records[i] = piece.record
		if string.match(piece.group, "^Lahan") or piece.record.name == "Floor" then
			table.insert(groundIndex, i)
		end
	end
	-- Celah tipis antara dua benda yang berbeda (buku di dekat mesin tik) tidak terlihat dan bukan salah susun;
	-- celah di dalam satu benda, antar tembok, dan antar part bebas tetap dilaporkan.
	local specs = pieceNames(layout)
	local findings: { Audit.Finding } = {}
	for _, finding in Audit.run(records, { ground = groundIndex, checkFloating = true }) do
		local a, b = builder.pieces[finding.a], if finding.b then builder.pieces[finding.b] else nil
		local loose = b ~= nil
			and finding.kind == "celah"
			and a.group ~= b.group
			and (specs[owner(a.group) or ""] ~= nil or specs[owner(b.group) or ""] ~= nil)
		-- Puing dan daun yang berserakan memang nyaris bersentuhan; sulur sewarna boleh berimpit.
		local leafA, leafB = a.record.name == "Sulur", b ~= nil and b.record.name == "Sulur"
		local leaves = (leafA and leafB)
			or ((leafA or leafB) and finding.kind == "celah")
			-- Gerigi kaca pecah memang nyaris menyentuh kusennya.
			or (b ~= nil and (a.record.name == "KacaPecah" or b.record.name == "KacaPecah"))
		local scattered = b ~= nil
			and finding.kind == "celah"
			and a.group == b.group
			and specs[owner(a.group) or ""] ~= nil
			and not a.record.canCollide
			and not b.record.canCollide
		-- Noda dan serpihan: cakramnya saling menutup dan serpihnya boleh terangkat. Yang tetap salah hanya dua noda
		-- dari potongan berbeda yang benar-benar sebidang.
		local function surface(piece: any): boolean
			local spec = piece and specs[owner(piece.group) or ""]
			return spec ~= nil and Pieces[spec.type].surface == true
		end
		local stained = (surface(a) or surface(b))
			and not (
				finding.kind == "z-fight"
				and b ~= nil
				and a.group ~= b.group
				and math.abs(finding.gap or 0) < 0.006
				and a.style.color ~= b.style.color
			)
		local speckled = b ~= nil
			and a.group == b.group
			and (a.style.color == b.style.color or math.abs(finding.gap or 0) >= 0.006)
			and a.style.castShadow == false
			and b.style.castShadow == false
			and not a.record.canCollide
		if not loose and not scattered and not leaves and not stained and not speckled then
			table.insert(findings, finding)
		end
	end

	local solids = Solid.fromRecords(records)
	local problems = table.clone(builder.problems)
	table.move(onRoads(layout, builder, solids), 1, #records, #problems + 1, problems)
	table.move(overlaps(layout, builder, solids), 1, #records, #problems + 1, problems)
	table.move(doorways(layout, builder, solids), 1, #records, #problems + 1, problems)
	local fence = if layout.perimeter then layout.perimeter.rect else nil
	local bounds: { number }
	if fence then
		bounds = { fence[1] - MARGIN, fence[2] - MARGIN, fence[3] + MARGIN, fence[4] + MARGIN }
	else
		bounds = { math.huge, math.huge, -math.huge, -math.huge }
		for _, solid in solids do
			bounds[1], bounds[2] = math.min(bounds[1], solid.min.x), math.min(bounds[2], solid.min.z)
			bounds[3], bounds[4] = math.max(bounds[3], solid.max.x), math.max(bounds[4], solid.max.z)
		end
	end
	if (bounds[3] - bounds[1]) * (bounds[4] - bounds[2]) > MAX_CELLS then
		table.insert(problems, "reach: map is larger than 1000 x 1000 studs, walkability was NOT checked; split it")
		return { findings = findings, problems = problems, parts = #records, reachable = 0 }
	end
	local cells, seen = flood(obstacles(solids, bounds), layout.spawn, bounds)
	if #cells == 0 then
		table.insert(problems, "reach: spawn is inside a part")
	end
	if fence then
		for _, cell in cells do
			if cell[1] < fence[1] or cell[1] > fence[3] or cell[2] < fence[2] or cell[2] > fence[4] then
				table.insert(problems, `leak: players can walk out of the perimeter at ({cell[1]}, {cell[2]})`)
				break
			end
		end
	end
	table.move(unreadable(layout, builder, solids, seen), 1, #records, #problems + 1, problems)
	for _, target in builder.targets do
		local p, reach = target.position, target.reach
		local reached = false
		for x = math.ceil(p.x - reach), math.floor(p.x + reach) do
			for z = math.ceil(p.z - reach), math.floor(p.z + reach) do
				if seen[key(x, z)] and (x - p.x) ^ 2 + (z - p.z) ^ 2 <= reach * reach then
					reached = true
				end
			end
		end
		if not reached then
			table.insert(problems, `reach: {target.label} cannot be walked to from spawn`)
		end
	end

	if layout.rules and layout.rules.nearestPost then
		local posts = Build.posts(layout)
		for _, piece in layout.pieces or {} do
			if piece.type ~= "house" or #posts < 2 then
				continue
			end
			local best, first, second = Build.nearest(posts, piece.at)
			if first > second * 0.8 then
				table.insert(
					problems,
					string.format(
						"nearestPost: house %s is almost as close to another post (%s at %.0f, next at %.0f); move the house or a post",
						piece.id,
						best.id,
						first,
						second
					)
				)
			end
		end
	end
	return { findings = findings, problems = problems, parts = #records, reachable = #cells }
end

return MapAudit
