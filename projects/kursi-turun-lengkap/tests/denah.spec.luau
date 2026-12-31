-- Papan yang luntur tetap bisa dipecahkan, dan yang gaib tidak pernah berisi murid.
local fs = require("@lune/fs")
local Denah = require("../src/server/Logic/Denah")
local Malam = require("../src/server/Logic/Malam")
local Nama = require("../src/shared/Nama")
local NamaGaib = require("../src/shared/NamaGaib")
local T = require("./harness")

local function acak(benih: number): () -> number
	local s = benih
	return function()
		s = (s * 48271) % 2147483647
		return s / 2147483647
	end
end

local KURSI = {}
for _, kelas in { "4", "5" } do
	for baris = 1, 3 do
		for kolom = 1, 4 do
			table.insert(KURSI, { id = `{kelas}-{baris}-{kolom}`, kelas = kelas, kolom = kolom, baris = baris })
		end
	end
end
local ATURAN = {
	muridPerKelas = 6,
	datang = { 4, 4, 4 },
	titipan = { 1, 2, 2 },
	mulaiMeniru = 2,
	detikPerBel = 60,
	detikKalauBeres = 8,
	salahMaksimum = 3,
	gaibPerKelas = 2,
}

T.it("denah: nama gaib tidak pernah sama dengan nama murid, dan muat di sel", function()
	for _, n in NamaGaib do
		T.equal(table.find(Nama, n), nil, n)
		T.truthy(#n <= 7, n)
	end
end)

T.it("denah: tiap nama yang luntur hanya cocok dengan satu nama di daftar kelasnya", function()
	for benih = 1, 300 do
		local f = acak(benih * 104729)
		local m = Malam.new(ATURAN, KURSI, Nama, f, nil, NamaGaib)
		local papan = Denah.papan(m.denah, m.gaib, {}, { luntur = 1, merah = 0.5 }, f)
		local semua = {}
		for _, daftar in { m.denah, m.gaib } do
			for id, nama in daftar do
				semua[id] = nama
			end
		end
		for id, sel in papan do
			local cocok = 0
			for _, nama in semua do
				cocok += if Denah.cocok(sel.nama, nama) then 1 else 0
			end
			T.equal(cocok, 1, `{sel.nama} ({semua[id]})`)
			T.truthy(string.find(sel.nama, "%a") ~= nil, "terhapus seluruhnya")
		end
	end
end)

T.it("denah: hanya nama gaib yang merah, dan yang sudah pulang tidak luntur", function()
	for benih = 1, 100 do
		local f = acak(benih * 7919)
		local m = Malam.new(ATURAN, KURSI, Nama, f, nil, NamaGaib)
		local pulang = { [next(m.denah) :: string] = true }
		for id, sel in Denah.papan(m.denah, m.gaib, pulang, { luntur = 1, merah = 1 }, f) do
			T.equal(sel.merah, m.gaib[id] ~= nil)
			T.truthy(not (pulang[id] and sel.luntur))
		end
	end
end)

T.it("denah: kursi gaib tidak pernah berisi murid, dan memang dipakai", function()
	local dipakai = 0
	for benih = 1, 200 do
		local f = acak(benih * 31337)
		local m = Malam.new(ATURAN, KURSI, Nama, f, nil, NamaGaib)
		local n = 0
		for id in m.gaib do
			n += 1
			T.equal(m.denah[id], nil)
		end
		T.equal(n, 4)
		local t = 0
		while not m.selesai do
			m:langkah(t)
			for id, isi in m.isi do
				if m.gaib[id] then
					T.equal(isi, "titipan")
					dipakai += 1
				elseif isi == "murid" and f() < 0.05 then
					m:angkat(id)
					break
				end
			end
			t += 1
		end
	end
	T.truthy(dipakai > 200, tostring(dipakai))
end)

T.it("denah: Config punya aturan untuk tiap babak dan tiap mode", function()
	local isi = fs.readFile("src/shared/Config.luau")
	local _, babak = string.gsub(string.match(isi, "Config%.Denah = (%b{})") :: string, "luntur =", "")
	T.equal(babak, 3)
end)
