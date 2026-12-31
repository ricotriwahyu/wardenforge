--!strict
--[[
	Bentuk padat konveks dari sebuah part, dihitung dari CFrame + Size aslinya.
	Murni (tanpa API Roblox) supaya kode yang sama jalan di Lune (CLI) dan di Studio.
]]

export type PartRecord = {
	name: string,
	-- Block | Wedge | CornerWedge | Cylinder | Ball | Mesh (Mesh = bentuk asli tidak diketahui)
	shape: string,
	position: vector,
	-- Sumbu lokal dalam koordinat dunia (kolom matriks rotasi).
	right: vector,
	up: vector,
	back: vector,
	size: vector,
	transparency: number,
	canCollide: boolean,
	-- Pembeda untuk deteksi duplikat mesh.
	meshId: string?,
}

export type Face = {
	label: string,
	normal: vector,
	points: { vector },
}

export type Solid = {
	index: number,
	record: PartRecord,
	faces: { Face },
	points: { vector },
	min: vector,
	max: vector,
}

local CYLINDER_SIDES = 24

local Solid = {}

local function face(label: string, points: { vector }, inside: vector): Face
	local normal = vector.normalize(vector.cross(points[2] - points[1], points[3] - points[1]))
	-- Arah normal selalu keluar, tak peduli urutan titik.
	if vector.dot(normal, points[1] - inside) < 0 then
		normal = -normal
	end
	return { label = label, normal = normal, points = points }
end

local function hull(record: PartRecord, corners: { [string]: vector }, layout: { { any } }): ({ Face }, { vector })
	local world: { [string]: vector } = {}
	local points: { vector } = {}
	local sum = vector.zero
	for key, c in corners do
		local p = record.position + record.right * c.x + record.up * c.y + record.back * c.z
		world[key] = p
		table.insert(points, p)
		sum += p
	end
	local inside = sum / #points
	local faces = {}
	for _, entry in layout do
		local list = {}
		for i = 2, #entry do
			table.insert(list, world[entry[i]])
		end
		table.insert(faces, face(entry[1], list, inside))
	end
	return faces, points
end

local function blockCorners(h: vector): { [string]: vector }
	-- Nama: x y z, huruf n = negatif, p = positif.
	return {
		nnn = vector.create(-h.x, -h.y, -h.z),
		nnp = vector.create(-h.x, -h.y, h.z),
		npn = vector.create(-h.x, h.y, -h.z),
		npp = vector.create(-h.x, h.y, h.z),
		pnn = vector.create(h.x, -h.y, -h.z),
		pnp = vector.create(h.x, -h.y, h.z),
		ppn = vector.create(h.x, h.y, -h.z),
		ppp = vector.create(h.x, h.y, h.z),
	}
end

local BLOCK_LAYOUT = {
	{ "+X", "pnn", "ppn", "ppp", "pnp" },
	{ "-X", "nnn", "npn", "npp", "nnp" },
	{ "+Y", "npn", "npp", "ppp", "ppn" },
	{ "-Y", "nnn", "nnp", "pnp", "pnn" },
	{ "+Z", "nnp", "npp", "ppp", "pnp" },
	{ "-Z", "nnn", "npn", "ppn", "pnn" },
}

-- WedgePart: sisi tegak di +Z, miring turun ke -Z.
local WEDGE_LAYOUT = {
	{ "+X", "pnn", "ppp", "pnp" },
	{ "-X", "nnn", "npp", "nnp" },
	{ "-Y", "nnn", "nnp", "pnp", "pnn" },
	{ "+Z", "nnp", "npp", "ppp", "pnp" },
	{ "miring", "nnn", "npp", "ppp", "pnn" },
}

-- CornerWedgePart: puncak tunggal di (+X, +Y, -Z).
local CORNER_LAYOUT = {
	{ "-Y", "nnn", "nnp", "pnp", "pnn" },
	{ "+X", "pnn", "ppn", "pnp" },
	{ "-Z", "nnn", "ppn", "pnn" },
	{ "miringKiri", "nnn", "ppn", "nnp" },
	{ "miringBelakang", "nnp", "ppn", "pnp" },
}

local function cylinder(record: PartRecord, h: vector): ({ Face }, { vector })
	-- Sumbu silinder Roblox = X lokal, diameter = min(Y, Z).
	local r = math.min(h.y, h.z)
	local caps: { { vector } } = { {}, {} }
	local points: { vector } = {}
	for i = 0, CYLINDER_SIDES - 1 do
		local a = i / CYLINDER_SIDES * 2 * math.pi
		local ring = record.up * (math.cos(a) * r) + record.back * (math.sin(a) * r)
		local positive = record.position + record.right * h.x + ring
		local negative = record.position - record.right * h.x + ring
		table.insert(caps[1], positive)
		table.insert(caps[2], negative)
		table.insert(points, positive)
		table.insert(points, negative)
	end
	return { face("+X", caps[1], record.position), face("-X", caps[2], record.position) }, points
end

function Solid.fromRecord(record: PartRecord, index: number): Solid
	local h = record.size / 2
	local faces: { Face }, points: { vector }

	if record.shape == "Wedge" then
		local c = blockCorners(h)
		c.npn, c.ppn = nil :: any, nil :: any
		faces, points = hull(record, c, WEDGE_LAYOUT)
	elseif record.shape == "CornerWedge" then
		local c = blockCorners(h)
		c.npn, c.npp, c.ppp = nil :: any, nil :: any, nil :: any
		faces, points = hull(record, c, CORNER_LAYOUT)
	elseif record.shape == "Cylinder" then
		faces, points = cylinder(record, h)
	else
		faces, points = hull(record, blockCorners(h), BLOCK_LAYOUT)
		if record.shape ~= "Block" then
			-- Ball dan Mesh: kotak pembungkus dipakai untuk kontak saja, bukan untuk muka datar.
			faces = {}
		end
	end

	local min, max = points[1], points[1]
	for _, p in points do
		min = vector.min(min, p)
		max = vector.max(max, p)
	end
	return { index = index, record = record, faces = faces, points = points, min = min, max = max }
end

function Solid.fromRecords(records: { PartRecord }): { Solid }
	local solids: { Solid } = table.create(#records)
	for i, record in records do
		solids[i] = Solid.fromRecord(record, i)
	end
	return solids
end

-- Titik di dalam padatan (dipakai untuk tahu apakah suatu muka terkubur).
function Solid.contains(solid: Solid, point: vector, tolerance: number): boolean
	local record = solid.record
	local d = point - record.position
	local x, y, z = vector.dot(d, record.right), vector.dot(d, record.up), vector.dot(d, record.back)
	local h = record.size / 2
	if math.abs(x) > h.x + tolerance or math.abs(y) > h.y + tolerance or math.abs(z) > h.z + tolerance then
		return false
	end
	if record.shape == "Cylinder" then
		local r = math.min(h.y, h.z) + tolerance
		return y * y + z * z <= r * r
	elseif record.shape == "Ball" then
		local r = math.min(h.x, h.y, h.z) + tolerance
		return x * x + y * y + z * z <= r * r
	elseif record.shape == "Mesh" then
		return false
	end
	for _, f in solid.faces do
		if vector.dot(point - f.points[1], f.normal) > tolerance then
			return false
		end
	end
	return true
end

local function separated(axis: vector, a: Solid, b: Solid, tolerance: number): boolean
	local minA, maxA, minB, maxB = math.huge, -math.huge, math.huge, -math.huge
	for _, p in a.points do
		local v = vector.dot(p, axis)
		minA, maxA = math.min(minA, v), math.max(maxA, v)
	end
	for _, p in b.points do
		local v = vector.dot(p, axis)
		minB, maxB = math.min(minB, v), math.max(maxB, v)
	end
	return minA > maxB + tolerance or minB > maxA + tolerance
end

--[[
	Uji sumbu pemisah. `tolerance` positif = "bersentuhan dihitung kena",
	negatif = "harus benar-benar tembus".
]]
function Solid.touches(a: Solid, b: Solid, tolerance: number): boolean
	for axis = 1, 3 do
		local k = if axis == 1 then "x" elseif axis == 2 then "y" else "z"
		if (a.min :: any)[k] > (b.max :: any)[k] + tolerance or (b.min :: any)[k] > (a.max :: any)[k] + tolerance then
			return false
		end
	end
	for _, solid in { a, b } do
		if #solid.faces > 0 then
			for _, f in solid.faces do
				if separated(f.normal, a, b, tolerance) then
					return false
				end
			end
		end
		local r = solid.record
		for _, axis in { r.right, r.up, r.back } do
			if separated(axis, a, b, tolerance) then
				return false
			end
		end
	end
	for _, u in { a.record.right, a.record.up, a.record.back } do
		for _, v in { b.record.right, b.record.up, b.record.back } do
			local axis = vector.cross(u, v)
			local length = vector.magnitude(axis)
			if length > 1e-3 and separated(axis / length, a, b, tolerance) then
				return false
			end
		end
	end
	return true
end

-- Pasangan yang kotak pembungkusnya berdekatan (sweep pada sumbu X).
function Solid.pairs(solids: { Solid }, margin: number): { { Solid } }
	local sorted = table.clone(solids)
	table.sort(sorted, function(a: Solid, b: Solid)
		return a.min.x < b.min.x
	end)
	local active: { Solid } = {}
	local result: { { Solid } } = {}
	for _, solid in sorted do
		local kept: { Solid } = {}
		for _, other in active do
			if other.max.x + margin >= solid.min.x then
				table.insert(kept, other)
				if
					other.min.y <= solid.max.y + margin
					and solid.min.y <= other.max.y + margin
					and other.min.z <= solid.max.z + margin
					and solid.min.z <= other.max.z + margin
				then
					table.insert(result, if other.index < solid.index then { other, solid } else { solid, other })
				end
			end
		end
		table.insert(kept, solid)
		active = kept
	end
	return result
end

return Solid
