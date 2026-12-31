local Sutradara = require("../src/server/Sutradara")
local T = require("./harness")

local ATURAN =
	{ tenang = { 10, 20 }, naik = { 8, 15 }, lega = 12, legaKejar = 20, jedaServer = 4, halusSebelumBesar = 2 }
local ADEGAN = {
	{ id = "bisik", kelas = "halus", jeda = 40 },
	{ id = "lampu", kelas = "halus", jeda = 40 },
	{ id = "jatuh", kelas = "sedang", zona = { "gudang" }, jeda = 60 },
	{ id = "sosok", kelas = "besar", zona = { "lorong" }, progresMin = 0.3, jeda = 90 },
	{ id = "akhir", kelas = "besar", progresMin = 0.8, jeda = 1, sekali = true },
}

local function acak(seed: number)
	local s = seed
	return function()
		s = (s * 48271) % 2147483647
		return s / 2147483647
	end
end

local function malam(seed: number, detik: number, pemain: (number) -> { any }): { any }
	local s = Sutradara.new(ATURAN, ADEGAN, acak(seed))
	local semua = {}
	for i = 0, detik * 4 do
		local waktu = i / 4
		for _, k in s:langkah(waktu, pemain(waktu)) do
			table.insert(semua, { waktu = waktu, pemain = k.pemain, adegan = k.adegan, kelas = k.kelas })
		end
	end
	return semua
end

local function satu(zona: string, progres: number)
	return function()
		return { { id = 1, zona = zona, progres = progres, dikejar = false } }
	end
end

T.it("ada jeda tenang di antara penampakan", function()
	for seed = 1, 60 do
		local k = malam(seed, 600, satu("lorong", 0.5))
		T.truthy(#k >= 8, `terlalu sepi: {#k}`)
		for i = 2, #k do
			T.truthy(k[i].waktu - k[i - 1].waktu >= ATURAN.lega, "terlalu rapat")
			T.truthy(k[i].adegan ~= k[i - 1].adegan, "adegan sama dua kali berturut-turut")
		end
	end
end)

T.it("posisi dan progres menentukan adegan", function()
	for seed = 1, 40 do
		for _, k in malam(seed, 600, satu("lorong", 0.1)) do
			T.truthy(k.adegan == "bisik" or k.adegan == "lampu", k.adegan)
		end
	end
	local ada = false
	for seed = 1, 10 do
		for _, k in malam(seed, 600, satu("gudang", 0.1)) do
			ada = ada or k.adegan == "jatuh"
			T.truthy(k.adegan ~= "sosok", "sosok hanya di lorong")
		end
	end
	T.truthy(ada, "adegan gudang keluar di gudang")
end)

T.it("yang besar didahului yang halus, dan yang sekali tidak terulang", function()
	for seed = 1, 40 do
		local halus, akhir = 0, 0
		for _, k in malam(seed, 900, satu("lorong", 0.9)) do
			if k.kelas == "besar" then
				T.truthy(halus >= ATURAN.halusSebelumBesar, "besar tanpa pembuka")
				halus = 0
			else
				halus += 1
			end
			akhir += if k.adegan == "akhir" then 1 else 0
		end
		T.truthy(akhir <= 1, "sekali seumur ronde")
	end
end)

T.it("tidak menakuti saat dikejar, dan memberi napas sesudahnya", function()
	for seed = 1, 40 do
		for _, k in
			malam(seed, 200, function(waktu)
				return { { id = 1, zona = "lorong", progres = 0.5, dikejar = waktu > 30 and waktu < 90 } }
			end)
		do
			T.truthy(k.waktu <= 30 or k.waktu >= 90 + ATURAN.legaKejar, `muncul di {k.waktu}`)
		end
	end
end)

T.it("urutannya berbeda tiap ronde tapi sama untuk benih yang sama", function()
	local function jejak(seed: number): string
		local t = {}
		for _, k in malam(seed, 600, satu("lorong", 0.5)) do
			table.insert(t, k.adegan .. k.waktu)
		end
		return table.concat(t, " ")
	end
	T.equal(jejak(5), jejak(5))
	T.truthy(jejak(5) ~= jejak(6))
end)

T.it("dua pemain tidak dikejutkan bersamaan, dan yang keluar dilupakan", function()
	local k = malam(9, 600, function(waktu)
		local daftar = { { id = 1, zona = "lorong", progres = 0.5, dikejar = false } }
		if waktu < 300 then
			table.insert(daftar, { id = 2, zona = "gudang", progres = 0.5, dikejar = false })
		end
		return daftar
	end)
	for i = 2, #k do
		T.truthy(k[i].waktu - k[i - 1].waktu >= ATURAN.jedaServer)
	end
end)
