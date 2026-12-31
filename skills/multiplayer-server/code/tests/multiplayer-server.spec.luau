local Laju = require("../src/server/Laju")
local Peserta = require("../src/server/Peserta")
local T = require("./harness")

local function jenis(kejadian: { any }): string
	local t = {}
	for _, k in kejadian do
		table.insert(t, k.jenis)
	end
	return table.concat(t, " ")
end

T.it("banjir permintaan dipotong, pemain lain tidak terpengaruh", function()
	local l = Laju.new(5, 8)
	local lolos = 0
	for i = 1, 1000 do
		lolos += if l:boleh(1, i / 1000) then 1 else 0
	end
	T.truthy(lolos <= 13, `lolos {lolos}`)
	T.truthy(l:boleh(2, 1))
end)

T.it("mati, menunggu, hidup lagi, lalu gugur saat nyawa habis", function()
	local p = Peserta.new({ nyawa = 2, jedaHidup = 5 })
	p:masuk(1, 0)
	T.equal(jenis(p:langkah(0)), "hidupkan")
	T.truthy(p:mati(1, 10))
	T.equal(p:mati(1, 10.1), false, "kematian yang sama tidak dihitung dua kali")
	T.equal(jenis(p:langkah(12)), "")
	T.equal(jenis(p:langkah(15)), "hidupkan")
	p:mati(1, 20)
	T.equal(jenis(p:langkah(30)), "kalah")
	T.equal(jenis(p:langkah(31)), "", "ronde hanya berakhir sekali")
end)

T.it("ronde lanjut selama masih ada yang bisa bermain", function()
	local p = Peserta.new({ nyawa = 1, jedaHidup = 5 })
	p:masuk(1, 0)
	p:masuk(2, 0)
	p:langkah(0)
	p:mati(1, 1)
	T.equal(jenis(p:langkah(2)), "")
	p:keluar(2)
	T.equal(jenis(p:langkah(3)), "kalah")
end)

T.it("semua keluar: ronde ditutup, bukan menggantung", function()
	local p = Peserta.new({ nyawa = 3, jedaHidup = 5 })
	T.equal(jenis(p:langkah(0)), "", "belum ada yang masuk")
	p:masuk(1, 0)
	p:langkah(0)
	p:keluar(1)
	T.equal(jenis(p:langkah(1)), "kosong")
end)

T.it("satu tempat sembunyi untuk satu orang, dan kosong lagi saat ia mati atau keluar", function()
	local p = Peserta.new({ nyawa = 3, jedaHidup = 5 })
	p:masuk(1, 0)
	p:masuk(2, 0)
	p:langkah(0)
	T.truthy(p:sembunyi(1, "lemari"))
	T.equal(p:sembunyi(2, "lemari"), false)
	p:mati(1, 1)
	T.truthy(p:sembunyi(2, "lemari"))
	p:keluar(2)
	T.equal(p:penghuni("lemari"), nil)
end)

T.it("yang gugur bisa dipulihkan dengan satu nyawa, yang masih hidup tidak berubah", function()
	local p = Peserta.new({ nyawa = 1, jedaHidup = 5 })
	p:masuk(1, 0)
	p:masuk(2, 0)
	p:langkah(0)
	p:mati(1, 1)
	T.equal(p:pulihkan(2, 2), false)
	T.truthy(p:pulihkan(1, 2))
	T.equal(jenis(p:langkah(7)), "hidupkan")
	T.equal(p.data[1].nyawa, 1)
end)

T.it("ditarik pertama sekarat, kedua mati, dan reda kalau berhasil menjauh", function()
	local p = Peserta.new({ nyawa = 3, jedaHidup = 1, sekarat = 60 })
	p:masuk(1, 0)
	p:langkah(0)
	T.equal(p:tarik(1, 10), true)
	T.truthy(p:hidup(1))
	T.near(p:sekarat(1, 40), 0.5, 0.01)
	T.equal(p:tarik(1, 50), false, "yang kedua harus mematikan")
	T.equal(p:tarik(1, 71), true, "sudah reda, dihitung dari awal")
	p:mati(1, 72)
	T.equal(p:sekarat(1, 73), 0)
end)

T.it("UserId sungguhan diterima; NaN, tak hingga, dan tipe lain ditolak", function()
	for _, id in { 1, 12_345_678, 9_876_543_210 } do
		T.truthy(Laju.cocok(id, "number"))
	end
	for _, buruk in { 0 / 0, math.huge, -math.huge, "1" } :: { any } do
		T.equal(Laju.cocok(buruk, "number"), false)
	end
	T.equal(Laju.cocok(string.rep("a", 201), "string"), false)
end)
