local Misi = require("../src/shared/Misi")
local Rancangan = require("../src/shared/Rancangan")
local T = require("./harness")

local function dasar(): any
	return {
		mulai = "lorong",
		pintu = {
			{ id = "gudang", dari = "lorong", ke = "gudang", butuh = { "KunciGudang" } },
			{ id = "keluar", dari = "lorong", ke = "luar", butuh = { "KunciLuar" } },
		},
		benda = {
			{ id = "KunciGudang", ruang = "lorong", nama = "Kunci gudang" },
			{ id = "KunciLuar", ruang = "gudang", nama = "Kunci pintu depan" },
			{ id = "Foto", ruang = "gudang", nama = "Foto" },
		},
		tujuan = {
			{ id = "a", teks = "", selesai = { "KunciGudang" } },
			{ id = "b", teks = "", selesai = { "KunciLuar" } },
		},
		akhir = {
			{ id = "damai", ruang = "luar", judul = "", teks = "", butuh = { "Foto" } },
			{ id = "kabur", ruang = "luar", judul = "", teks = "", tanpa = { "Foto" } },
		},
	}
end

local function memuat(masalah: { string }, kata: string): boolean
	return string.find(table.concat(masalah, "\n"), kata, 1, true) ~= nil
end

T.it("rancangan yang benar lolos", function()
	T.equal(table.concat(Rancangan.periksa(dasar()), "\n"), "")
end)

T.it("kunci di balik pintunya sendiri ketahuan", function()
	local r = dasar()
	r.benda[1].ruang = "gudang"
	local m = Rancangan.periksa(r)
	T.truthy(memuat(m, "KunciGudang") and memuat(m, "softlock sejak awal"), table.concat(m, "\n"))
end)

T.it("benda opsional yang mematikan semua ending adalah softlock", function()
	local r = dasar()
	table.remove(r.akhir, 1)
	T.truthy(memuat(Rancangan.periksa(r), "softlock setelah membawa"), "ambil foto = tidak bisa tamat")
end)

T.it("ending mustahil dan salah ketik disebut namanya", function()
	local r = dasar()
	r.akhir[1].ruang = "atap"
	T.truthy(memuat(Rancangan.periksa(r), 'akhir "damai" tidak pernah bisa dicapai'))
	r = dasar()
	r.pintu[1].butuh = { "KunciGudnag" }
	T.truthy(memuat(Rancangan.periksa(r), "KunciGudnag"))
end)

T.it("dua cara main berakhir di dua ending", function()
	for _, kasus in { { true, "damai" }, { false, "kabur" } } do
		local m = Misi.new(dasar())
		T.equal(m:buka("gudang").ok, false)
		T.truthy(string.find(m:buka("gudang").alasan :: string, "Kunci gudang", 1, true), "alasannya menyebut kuncinya")
		T.truthy(m:ambil("KunciGudang").ok and m:buka("gudang").ok)
		T.near(m:progres(), 0.5, 0.001)
		if kasus[1] then
			m:ambil("Foto")
		end
		T.truthy(m:ambil("KunciLuar").ok)
		T.equal(m:ambil("KunciLuar").ok, false, "tidak bisa dua kali")
		T.equal(m:keluar("luar").kejadian[1].id, kasus[2])
		T.equal(m:keluar("luar").ok, false, "ending hanya sekali")
	end
end)

T.it("checkpoint hanya melapor saat berganti", function()
	local m = Misi.new(dasar())
	T.truthy(m:simpan("tengah").ok)
	T.equal(m:simpan("tengah").ok, false)
	T.equal(m.checkpoint, "tengah")
end)
