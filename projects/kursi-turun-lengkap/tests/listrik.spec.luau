local Listrik = require("../src/server/Listrik")
local T = require("./harness")

local ATURAN = {
	sela = { 30, 60 },
	jarak = 40,
	jeda = 12,
	peluangHantu = 1,
	awalGelap = 0.5,
	terang = { "koridor" },
	macet = 0,
}
local TEMPAT = { koridor = vector.create(0, 0, 0), aula = vector.create(20, 0, 0), jauh = vector.create(900, 0, 0) }
local DI = { vector.create(0, 0, 0) }

local function buat(seed: number)
	local s, mati = seed, {}
	local l = Listrik.new(ATURAN, TEMPAT, function(nama)
		return not mati[nama]
	end, function()
		s = (s * 48271) % 2147483647
		return s / 2147483647
	end)
	return l, mati
end

T.it("listrik: yang padam hanya yang menyala, dekat pemain, dan jarang", function()
	for seed = 1, 20 do
		local l, mati = buat(seed * 7919)
		local lalu, n = -math.huge, 0
		for t = 0, 1200 do
			local r = l:langkah(t, DI, nil, false)
			if r then
				n += 1
				T.truthy(r ~= "jauh", "memadamkan ruangan yang tidak terlihat")
				T.truthy(not mati[r], "memadamkan yang sudah padam")
				T.truthy(t - lalu >= ATURAN.sela[1], "terlalu rapat")
				lalu = t
				mati[r] = true
				if n % 2 == 0 then
					table.clear(mati)
				end
			end
		end
		T.truthy(n >= 15, `hanya {n} kali`)
	end
end)

T.it("listrik: ruangan yang dimasuki hantu padam sekali, dan tidak pernah saat bel", function()
	local l, mati = buat(3)
	T.equal(l:langkah(1, DI, "koridor", true), nil)
	T.equal(l:langkah(2, DI, "aula", false), "aula")
	mati.aula = true
	T.equal(l:langkah(3, DI, "aula", false), nil)
	T.equal(l:langkah(4, DI, "koridor", false), nil, "jeda dilanggar")
	T.equal(l:langkah(20, DI, "aula", false), nil, "aula sudah gelap")
	T.equal(l:langkah(21, DI, "koridor", false), "koridor")
end)

T.it("listrik: malam dimulai dengan koridor yang terang", function()
	for seed = 1, 40 do
		T.truthy(not table.find(buat(seed * 104729):awal(), "koridor"))
	end
end)
