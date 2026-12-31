local Audit = require("../geometry/Audit")
local Fix = require("../geometry/Fix")
local Solid = require("../geometry/Solid")
local T = require("./harness")

local X, Y, Z = vector.create(1, 0, 0), vector.create(0, 1, 0), vector.create(0, 0, 1)

local function part(name: string, position: vector, size: vector, extra: any?): any
	local record = {
		name = name,
		shape = "Block",
		position = position,
		right = X,
		up = Y,
		back = Z,
		size = size,
		transparency = 0,
		canCollide = true,
	}
	for key, value in extra or {} do
		(record :: any)[key] = value
	end
	return record
end

local function yaw(degrees: number): any
	local c, s = math.cos(math.rad(degrees)), math.sin(math.rad(degrees))
	return { right = vector.create(c, 0, -s), up = Y, back = vector.create(s, 0, c) }
end

local v = vector.create
local NO_FLOAT = { checkFloating = false }

local function kinds(records: { any }, options: any?): { [string]: number }
	return Audit.countByKind(Audit.run(records, options or NO_FLOAT))
end

T.it("dua lantai sebidang yang tumpang tindih = z-fight", function()
	local n = kinds({ part("a", v(0, 0, 0), v(10, 1, 10)), part("b", v(5, 0, 5), v(10, 1, 10)) })
	-- Muka atas dan bawah dua-duanya kena.
	T.equal(n["z-fight"], 2)
end)

T.it("lantai bersebelahan persis = bersih", function()
	T.equal(#Audit.run({ part("a", v(0, 0, 0), v(10, 1, 10)), part("b", v(10, 0, 0), v(10, 1, 10)) }, NO_FLOAT), 0)
end)

T.it("benda duduk rapat di atas lantai = bersih", function()
	T.equal(#Audit.run({ part("lantai", v(0, 0, 0), v(10, 1, 10)), part("meja", v(0, 1, 0), v(2, 1, 2)) }, NO_FLOAT), 0)
end)

T.it("poster 0.01 di depan tembok = z-fight, 0.1 = bersih", function()
	local wall = part("tembok", v(0, 0, 0), v(10, 10, 1))
	T.equal(kinds({ wall, part("poster", v(0, 0, -0.41), v(2, 2, 0.2)) })["z-fight"], 1)
	T.equal(kinds({ wall, part("poster", v(0, 0, -0.5), v(2, 2, 0.2)) })["z-fight"], nil)
end)

T.it("z-fight pada part yang diputar tetap ketahuan", function()
	local r = yaw(37)
	T.equal(kinds({ part("a", v(0, 0, 0), v(8, 1, 8), r), part("b", v(1, 0, 1), v(8, 1, 8)) })["z-fight"], 2)
end)

T.it("putaran beda bidang tidak dituduh", function()
	local tilt = { right = X, up = vector.normalize(v(0, 1, 0.2)), back = vector.normalize(v(0, -0.2, 1)) }
	T.equal(kinds({ part("a", v(0, 0, 0), v(8, 1, 8)), part("b", v(0, 0, 0), v(6, 1, 6), tilt) })["z-fight"], nil)
end)

T.it("sebidang tapi terkubur di dalam part lain = tidak terlihat", function()
	local a, b = part("a", v(0, 0, 0), v(4, 1, 4)), part("b", v(1, 0, 0), v(4, 1, 4))
	-- Geser searah X saja: atas, bawah, depan, belakang sebidang.
	T.equal(kinds({ a, b })["z-fight"], 4)
	T.equal(kinds({ a, b, part("beton", v(0, 0, 0), v(20, 20, 20)) })["z-fight"], nil)
end)

T.it("part tembus pandang penuh tidak dihitung", function()
	local ghost = part("b", v(1, 0, 0), v(4, 1, 4), { transparency = 1 })
	T.equal(#Audit.run({ part("a", v(0, 0, 0), v(4, 1, 4)), ghost }, NO_FLOAT), 0)
end)

T.it("celah 0.03 antara dua tembok dilaporkan, celah 1 stud tidak", function()
	local a = part("a", v(0, 0, 0), v(4, 8, 1))
	T.equal(kinds({ a, part("b", v(4.03, 0, 0), v(4, 8, 1)) })["celah"], 1)
	T.equal(kinds({ a, part("b", v(5, 0, 0), v(4, 8, 1)) })["celah"], nil)
end)

T.it("duplikat dilaporkan sekali, bukan sebagai enam z-fight", function()
	local n = kinds({ part("a", v(0, 0, 0), v(4, 1, 4)), part("a", v(0, 0, 0), v(4, 1, 4)) })
	T.equal(n["duplikat"], 1)
	T.equal(n["z-fight"], nil)
end)

T.it("tutup silinder dan selimut silinder diperiksa", function()
	local c = { shape = "Cylinder" }
	T.equal(kinds({ part("a", v(0, 0, 0), v(4, 2, 2), c), part("b", v(1, 0, 0), v(4, 2, 2), c) })["z-fight"], 1)
	T.equal(kinds({ part("a", v(0, 0, 0), v(4, 2, 2), c), part("b", v(0, 5, 0), v(4, 2, 2), c) })["z-fight"], nil)
	-- Pojok kotak menembus bidang tutup, tapi di luar lingkarannya.
	local corner = part("pojok", v(1.5, 0.95, 0.95), v(1, 0.1, 0.1))
	T.equal(kinds({ part("a", v(0, 0, 0), v(4, 2, 2), c), corner })["z-fight"], nil)
end)

T.it("sisi miring wedge menempel ke atap = bersih; sisi segitiga sebidang = z-fight", function()
	local w = part("wedge", v(0, 0, 0), v(1, 4, 4), { shape = "Wedge" })
	T.equal(kinds({ w, part("b", v(0, 0, 1), v(1, 1, 1)) })["z-fight"], 2)
	-- Kotak di sisi kosong wedge (depan atas) sebidang di X tapi tidak bertumpuk.
	T.equal(kinds({ w, part("b", v(0, 1.4, -1.4), v(1, 0.5, 0.5)) })["z-fight"], nil)
end)

T.it("part melayang ketahuan, rantai kontak tidak", function()
	local ground = part("tanah", v(0, 0, 0), v(50, 1, 50))
	local pole = part("tiang", v(0, 5.5, 0), v(1, 10, 1))
	local lamp = part("lampu", v(1, 10, 0), v(1, 0.5, 0.5))
	local lost = part("hilang", v(10, 8, 0), v(1, 1, 1))
	local findings = Audit.run({ ground, pole, lamp, lost }, { ground = { 1 } })
	T.equal(#findings, 1)
	T.equal(findings[1].kind, "melayang")
	T.equal(findings[1].a, 4)
end)

T.it("contains menghormati bentuk", function()
	local wedge = Solid.fromRecord(part("w", v(0, 0, 0), v(2, 2, 2), { shape = "Wedge" }), 1)
	T.truthy(Solid.contains(wedge, v(0, -0.5, 0.5), 0))
	T.truthy(not Solid.contains(wedge, v(0, 0.5, -0.5), 0))
	local cylinder = Solid.fromRecord(part("c", v(0, 0, 0), v(2, 2, 2), { shape = "Cylinder" }), 1)
	T.truthy(not Solid.contains(cylinder, v(0, 0.9, 0.9), 0))
end)

T.it("Fix membersihkan z-fight, celah, dan duplikat", function()
	local result = Fix.run({
		part("lantai", v(0, 0, 0), v(20, 1, 20)),
		part("karpet", v(0, 0, 0), v(4, 1, 4)),
		part("tembok", v(0, 5.5, 0), v(4, 10, 1)),
		part("tembok2", v(4.03, 5.5, 0), v(4, 10, 1)),
		part("tembok2", v(4.03, 5.5, 0), v(4, 10, 1)),
	}, NO_FLOAT)
	T.equal(#result.remaining, 0)
	T.truthy(result.removed[5], "duplikat harus dibuang")
	T.truthy(not result.changed[1], "part besar tidak boleh diubah")
end)

T.it("Fix tidak mengaku beres kalau mustahil", function()
	-- Dua mesh identik beda posisi tipis: bentuk tak diketahui, jadi dibiarkan utuh.
	local mesh = { shape = "Mesh", meshId = "x" }
	local result =
		Fix.run({ part("m", v(0, 0, 0), v(4, 4, 4), mesh), part("m", v(0.5, 0, 0), v(4, 4, 4), mesh) }, NO_FLOAT)
	T.equal(next(result.changed), nil)
	T.equal(next(result.removed), nil)
end)

T.it("part tak terlihat boleh melayang, yang terlihat tidak", function()
	local lantai = part("lantai", v(0, 0, 0), v(10, 1, 10))
	T.equal(#Audit.run({ lantai, part("batas", v(0, 9, 0), v(1, 1, 1), { transparency = 1 }) }, { ground = { 1 } }), 0)
	T.equal(#Audit.run({ lantai, part("batu", v(0, 9, 0), v(1, 1, 1)) }, { ground = { 1 } }), 1)
end)
