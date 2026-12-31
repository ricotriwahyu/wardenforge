--!strict
--[[
	Validator geometri. Mencari penyebab nyata map "ga seamless":
	  z-fight   dua muka searah di bidang (hampir) sama dan saling menutupi
	  celah     dua muka berhadapan nyaris menempel, cahaya bocor di antaranya
	  duplikat  part yang sama ditumpuk
	  melayang  part yang tidak tersambung ke tanah
]]

local Polygon = require("./Polygon")
local Solid = require("./Solid")

type Solid = Solid.Solid
type Face = Solid.Face

export type Finding = {
	kind: string, -- "z-fight" | "celah" | "duplikat" | "melayang"
	a: number, -- indeks record
	b: number?,
	faceA: string?,
	faceB: string?,
	gap: number?,
	area: number?,
	message: string,
}

export type Options = {
	-- Jarak minimum antar muka searah. Di bawah ini kedalaman GPU mulai rebutan.
	minLayer: number?,
	-- Celah antara muka berhadapan yang lebih sempit dari ini dianggap tidak sengaja.
	minGap: number?,
	-- Luas tumpang tindih yang diabaikan (stud persegi).
	minArea: number?,
	-- Indeks record yang dianggap tanah. Kosong = pakai gugus terbesar.
	ground: { number }?,
	checkFloating: boolean?,
}

local PARALLEL = 0.99995
local TOUCH = 0.004

local Audit = {}

local function describe(solid: Solid): string
	local p = solid.record.position
	return string.format("%s (%.1f, %.1f, %.1f)", solid.record.name, p.x, p.y, p.z)
end

local function buried(samples: { vector }, normal: vector, near: { Solid }, a: Solid, b: Solid, out: number): boolean
	for _, sample in samples do
		local point = sample + normal * out
		local covered = false
		for _, solid in near do
			if solid ~= a and solid ~= b and solid.record.transparency <= 0 and Solid.contains(solid, point, 0) then
				covered = true
				break
			end
		end
		if not covered then
			return false
		end
	end
	return true
end

local function curvedClash(a: Solid, b: Solid, eps: number): boolean
	local ra, rb = a.record, b.record
	if ra.shape ~= "Cylinder" or rb.shape ~= "Cylinder" then
		return false
	end
	if math.abs(vector.dot(ra.right, rb.right)) < PARALLEL then
		return false
	end
	local d = rb.position - ra.position
	local along = vector.dot(d, ra.right)
	if vector.magnitude(d - ra.right * along) > eps then
		return false
	end
	local radiusA, radiusB = math.min(ra.size.y, ra.size.z) / 2, math.min(rb.size.y, rb.size.z) / 2
	return math.abs(radiusA - radiusB) < eps and math.abs(along) < (ra.size.x + rb.size.x) / 2 - 0.01
end

local function isDuplicate(a: Solid, b: Solid): boolean
	local ra, rb = a.record, b.record
	return ra.shape == rb.shape
		and ra.meshId == rb.meshId
		and vector.magnitude(ra.position - rb.position) < 0.01
		and vector.magnitude(ra.size - rb.size) < 0.01
		and vector.dot(ra.right, rb.right) > PARALLEL
		and vector.dot(ra.up, rb.up) > PARALLEL
end

local function floating(solids: { Solid }, pairsList: { { Solid } }, ground: { number }?): { Finding }
	local parent: { number } = table.create(#solids)
	for i = 1, #solids do
		parent[i] = i
	end
	local function find(i: number): number
		while parent[i] ~= i do
			parent[i] = parent[parent[i]]
			i = parent[i]
		end
		return i
	end
	for _, pair in pairsList do
		local ra, rb = find(pair[1].index), find(pair[2].index)
		if ra ~= rb and Solid.touches(pair[1], pair[2], 0.02) then
			parent[ra] = rb
		end
	end

	local rooted: { [number]: boolean } = {}
	if ground and #ground > 0 then
		for _, i in ground do
			rooted[find(i)] = true
		end
	else
		local count: { [number]: number } = {}
		local best, bestCount = 0, 0
		for i = 1, #solids do
			local root = find(i)
			count[root] = (count[root] or 0) + 1
			if count[root] > bestCount then
				best, bestCount = root, count[root]
			end
		end
		rooted[best] = true
	end

	local findings: { Finding } = {}
	for i, solid in solids do
		-- Part tak terlihat (titik mulai, batas map) memang tidak perlu menempel.
		if not rooted[find(i)] and solid.record.transparency < 1 then
			table.insert(findings, {
				kind = "melayang",
				a = i,
				message = `{describe(solid)} tidak menyentuh apa pun yang tersambung ke tanah`,
			})
		end
	end
	return findings
end

function Audit.run(records: { Solid.PartRecord }, options: Options?): { Finding }
	local opts: Options = options or {}
	local minLayer = opts.minLayer or 0.04
	local minGap = opts.minGap or 0.08
	local minArea = opts.minArea or 0.01

	local solids = Solid.fromRecords(records)
	local pairsList = Solid.pairs(solids, minGap)
	local neighbours: { { Solid } } = table.create(#solids)
	for i = 1, #solids do
		neighbours[i] = {}
	end
	for _, pair in pairsList do
		table.insert(neighbours[pair[1].index], pair[2])
		table.insert(neighbours[pair[2].index], pair[1])
	end

	local findings: { Finding } = {}
	for _, pair in pairsList do
		local a, b = pair[1], pair[2]
		-- Muka yang tidak digambar tidak bisa berkedip.
		if a.record.transparency >= 1 or b.record.transparency >= 1 then
			continue
		end
		if isDuplicate(a, b) then
			table.insert(findings, {
				kind = "duplikat",
				a = a.index,
				b = b.index,
				message = `{describe(a)} dan {describe(b)} part yang sama, ditumpuk`,
			})
			continue
		end
		if curvedClash(a, b, minLayer) then
			table.insert(findings, {
				kind = "z-fight",
				a = a.index,
				b = b.index,
				faceA = "lengkung",
				faceB = "lengkung",
				message = `{describe(a)} dan {describe(b)}: selimut silinder berimpit`,
			})
		end

		for _, fa in a.faces do
			for _, fb in b.faces do
				local facing = vector.dot(fa.normal, fb.normal)
				local same = facing > PARALLEL
				if not same and facing > -PARALLEL then
					continue
				end
				local offset = vector.dot(fb.points[1] - fa.points[1], fa.normal)
				if same then
					if math.abs(offset) >= minLayer then
						continue
					end
				elseif offset <= TOUCH or offset >= minGap then
					-- offset negatif = saling tembus (tak terlihat), ~0 = menempel rapat (benar).
					continue
				end

				local area, samples = Polygon.overlap(fa.points, fb.points, fa.normal)
				if area < minArea then
					continue
				end
				-- Sampel ada di bidang A. Yang menentukan terlihat: tepat di luar muka terluar
				-- (z-fight), atau di tengah celah.
				local out = if same then math.max(offset, 0) + 0.03 else offset / 2
				if buried(samples, fa.normal, neighbours[a.index], a, b, out) then
					continue
				end

				local kind = if same then "z-fight" else "celah"
				table.insert(findings, {
					kind = kind,
					a = a.index,
					b = b.index,
					faceA = fa.label,
					faceB = fb.label,
					gap = math.abs(offset),
					area = area,
					message = string.format(
						"%s [%s] vs %s [%s]: jarak %.3f, tumpang tindih %.2f stud²",
						describe(a),
						fa.label,
						describe(b),
						fb.label,
						math.abs(offset),
						area
					),
				})
			end
		end
	end

	if opts.checkFloating ~= false and #solids > 0 then
		for _, finding in floating(solids, pairsList, opts.ground) do
			table.insert(findings, finding)
		end
	end
	return findings
end

function Audit.countByKind(findings: { Finding }): { [string]: number }
	local count: { [string]: number } = {}
	for _, finding in findings do
		count[finding.kind] = (count[finding.kind] or 0) + 1
	end
	return count
end

return Audit
