local Macet = require("../src/server/Macet")
local Otak = require("../src/server/Otak")
local Rasa = require("../src/server/Rasa")
local T = require("./harness")

local ATURAN = {
	jarakLihat = 40,
	sudutLihat = 90,
	jarakRasa = 3,
	waktuSadar = 0.8,
	waktuReda = 5,
	waktuCuriga = 1.2,
	waktuIngat = 1.5,
	waktuCari = 16,
	waktuPeriksa = 1.5,
	peluangPeriksa = 0.5,
	radiusCari = 18,
	jedaPatroli = 1,
	jarakTangkap = 3.5,
	redamTembok = 0.5,
	waktuPuas = 6,
	laju = { patroli = 6, curiga = 0, investigasi = 9, kejar = 15, cari = 8, kembali = 7 },
}
local v = vector.create

-- Badan tiruan: berjalan lurus ke tujuan, kepala langsung menoleh.
local function dunia(opsi: any)
	local otak = Otak.new(
		opsi.aturan or ATURAN,
		opsi.titik or { v(0, 0, 0), v(30, 0, 0) },
		opsi.sembunyi or {},
		opsi.acak or function()
			return 0.4
		end
	)
	local d = {
		otak = otak,
		posisi = opsi.posisi or v(0, 0, 0),
		arah = v(1, 0, 0),
		waktu = 0,
		pemain = {},
		suara = {},
		dilalui = {},
	}
	function d.jalan(detik: number, tiap: ((any) -> ())?): any
		local p
		for _ = 1, math.floor(detik / 0.1 + 0.5) do
			d.waktu += 0.1
			if tiap then
				tiap(d)
			end
			p = otak:langkah({
				waktu = d.waktu,
				dt = 0.1,
				posisi = d.posisi,
				arah = d.arah,
				pemain = d.pemain,
				suara = d.suara,
				tembus = opsi.tembus or function()
					return true
				end,
			})
			d.suara = {}
			if p.berubah then
				table.insert(d.dilalui, p.state)
			end
			local ke = p.tujuan and p.tujuan - d.posisi
			if ke and vector.magnitude(ke) > 0.1 then
				d.arah = vector.normalize(ke)
				d.posisi += d.arah * math.min(p.laju * 0.1, vector.magnitude(ke))
			elseif p.tatap and vector.magnitude(p.tatap - d.posisi) > 0.1 then
				d.arah = vector.normalize(p.tatap - d.posisi)
			end
			if p.tangkap then
				d.tangkap = p.tangkap
				otak:lupakan(p.tangkap, d.waktu, opsi.lahir or v(0, 0, 0))
			end
			if p.periksa then
				d.periksa = p.periksa
			end
		end
		return p
	end
	return d
end

T.it("patroli mengunjungi semua titiknya", function()
	local d = dunia({ titik = { v(0, 0, 0), v(20, 0, 0), v(20, 0, 20) } })
	local kena = {}
	d.jalan(40, function()
		for i, t in d.otak.titik do
			if vector.magnitude(d.posisi - t) < 3 then
				kena[i] = true
			end
		end
	end)
	T.equal(#kena, 3, "titik yang didatangi")
	T.equal(d.otak.state, "patroli")
end)

T.it("terlihat di depan: sadar bertahap, lalu mengejar dan menangkap", function()
	local d = dunia({})
	d.pemain = { { id = 1, posisi = v(25, 0, 0) } }
	d.jalan(0.3)
	T.truthy(d.otak.state ~= "kejar", "tidak langsung tahu")
	d.jalan(6)
	T.equal(d.tangkap, 1, "tertangkap")
end)

T.it("di belakang, terlalu jauh, atau di balik tembok: tidak terlihat", function()
	for nama, kasus in
		{
			belakang = { v(-15, 0, 0) },
			jauh = { v(60, 0, 0) },
			tembok = {
				v(15, 0, 0),
				function()
					return false
				end,
			},
			["beda lantai"] = { v(15, 14, 0) },
		}
	do
		local d = dunia({ titik = { v(0, 0, 0) }, tembus = kasus[2] })
		d.pemain = { { id = 1, posisi = kasus[1] } }
		-- Titik tunggal: ia berdiri dan menengok; arah dikunci ke depan supaya yang diuji hanya penglihatan.
		d.jalan(4, function()
			d.arah = v(1, 0, 0)
		end)
		T.equal(d.otak.state, "patroli", nama)
	end
end)

T.it("senter mati memendekkan jarak ia melihat", function()
	for _, kasus in { { 1, true }, { 0.5, false } } do
		local d = dunia({ posisi = v(0, 0, 0) })
		d.pemain = { { id = 7, posisi = v(30, 0, 0), tampak = kasus[1] } }
		local p = d.jalan(1.5)
		T.equal(p.sadar > 0, kasus[2])
	end
end)

T.it("di map besar ia berpindah ke titik di dekat pemain, bukan ke pemainnya", function()
	local titik = { v(0, 0, 0), v(30, 0, 0), v(60, 0, 0), v(200, 0, 0) }
	local d = dunia({
		titik = titik,
		acak = function()
			return 0
		end,
		tembus = function()
			return false
		end,
	})
	d.otak.aturan = table.clone(ATURAN)
	d.otak.aturan.peluangMendekat = 0.5
	d.pemain = { { id = 7, posisi = v(210, 0, 15) } }
	d.jalan(1.5)
	T.equal(d.otak.indeks, 4)
	d.jalan(34)
	T.truthy(vector.magnitude(d.posisi - titik[4]) < 30, "belum sampai di dekat pemain")
	T.equal(d.tangkap, nil)
end)

T.it("suara mengundang: curiga, investigasi, cari, kembali, patroli", function()
	local d = dunia({ posisi = v(0, 0, 0) })
	d.jalan(0.2)
	d.suara = { { posisi = v(0, 0, 18), keras = 30 } }
	d.jalan(60)
	T.equal(table.concat(d.dilalui, " "), "curiga investigasi cari kembali patroli")
end)

T.it("tembok meredam suara", function()
	local d = dunia({
		tembus = function()
			return false
		end,
	})
	d.suara = { { posisi = v(0, 0, 18), keras = 30 } }
	d.jalan(0.1)
	T.equal(d.otak.state, "patroli", "30 x 0.5 = 15 stud, tidak sampai 18")
	d.suara = { { posisi = v(0, 0, 18), keras = 50 } }
	d.jalan(0.1)
	T.equal(d.otak.state, "curiga")
end)

T.it("sembunyi di depan matanya sia-sia, sembunyi tanpa terlihat bisa lolos", function()
	local tempat = { lemari = v(20, 0, 0) }
	local d = dunia({
		sembunyi = tempat,
		acak = function()
			return 0.99
		end,
	})
	d.pemain = { { id = 1, posisi = v(16, 0, 0) } }
	d.jalan(12, function()
		if d.otak.state == "kejar" then
			d.pemain = { { id = 1, posisi = v(20, 0, 0), sembunyi = "lemari" } }
		end
	end)
	T.equal(d.periksa, "lemari", "yang dilihatnya pasti diperiksa")
	T.equal(d.tangkap, 1)

	local aman = dunia({
		sembunyi = tempat,
		acak = function()
			return 0.99
		end,
	})
	aman.pemain = { { id = 1, posisi = v(20, 0, 0), sembunyi = "lemari" } }
	aman.suara = { { posisi = v(18, 0, 0), keras = 40 } }
	aman.jalan(40)
	T.equal(aman.tangkap, nil, "peluang memeriksa gagal")
end)

-- Permintaan pemain: lemari itu benar-benar melindungi, dan ia harus terasa pintar.
local function denganIntip(ubah: any?): any
	local a: any = table.clone(ATURAN)
	a.waktuIntip, a.waktuLepas, a.peluangHafal = 3, 4, 0.3
	for k, n in ubah or {} do
		a[k] = n
	end
	return a
end

T.it("melihatmu masuk lemari: mengintip, lalu menarik keluar, tidak pernah langsung membunuh", function()
	local d = dunia({ aturan = denganIntip(), sembunyi = { lemari = v(20, 0, 0) } })
	d.pemain = { { id = 1, posisi = v(16, 0, 0) } }
	local mulai, selesai
	for _ = 1, 150 do
		if d.otak.state == "kejar" then
			d.pemain = { { id = 1, posisi = v(23, 0, 0), sembunyi = "lemari" } }
		end
		local p = d.jalan(0.1)
		if p.intip and not mulai then
			mulai = d.waktu
			T.equal(p.tahu, true)
		end
		if p.tarik then
			selesai = d.waktu
			break
		end
	end
	T.equal(d.tangkap, nil, "membunuh orang di dalam lemari")
	T.truthy(selesai, "tidak pernah menarik")
	T.near(selesai - mulai, 3, 0.3)

	-- Ditarik lalu lari: ia diam dulu, baru menyusul.
	d.otak:lepas(1, v(24, 0, 0), d.waktu)
	local di = d.posisi
	d.pemain = { { id = 1, posisi = v(26, 0, 0) } }
	d.jalan(3.5)
	T.near(vector.magnitude(d.posisi - di), 0, 0.01)
	T.equal(d.tangkap, nil, "menangkap saat memberi kesempatan")
	d.pemain = { { id = 1, posisi = v(38, 0, 0) } }
	d.jalan(4)
	T.truthy(vector.magnitude(d.posisi - di) > 5, "tidak menyusul")
end)

T.it("lemari yang tidak ia lihat dimasuki: paling jauh diintip, lalu ia pergi", function()
	local d = dunia({
		aturan = denganIntip({ peluangPeriksa = 1 }),
		sembunyi = { lemari = v(20, 0, 0) },
	})
	d.pemain = { { id = 1, posisi = v(23, 0, 0), sembunyi = "lemari" } }
	d.suara = { { posisi = v(18, 0, 0), keras = 40 } }
	local diintip = false
	for _ = 1, 600 do
		local p = d.jalan(0.1)
		diintip = diintip or p.intip == 1
		T.equal(p.tarik, nil, "menarik tanpa tahu")
		T.equal(p.tangkap, nil, "menangkap di dalam lemari")
	end
	T.truthy(diintip)
	T.equal(d.otak.hafal.lemari, 1, "tempat itu tidak diingat")
end)

T.it("napas yang hampir habis terdengar dari luar lemari", function()
	local d = dunia({
		aturan = denganIntip({ peluangPeriksa = 1 }),
		sembunyi = { lemari = v(20, 0, 0) },
	})
	d.pemain = { { id = 1, posisi = v(23, 0, 0), sembunyi = "lemari", sesak = true } }
	d.suara = { { posisi = v(18, 0, 0), keras = 40 } }
	local ditarik = false
	for _ = 1, 300 do
		ditarik = ditarik or d.jalan(0.1).tarik == 1
	end
	T.truthy(ditarik)
end)

T.it("ditarik pertama sekarat, kedua mati, dan reda kalau berhasil menjauh", function()
	local Peserta = require("../src/server/Peserta")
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

T.it("kadang ia memeriksa tempat sembunyi yang tidak ia lihat", function()
	local d = dunia({
		sembunyi = { lemari = v(20, 0, 0) },
		acak = function()
			return 0.1
		end,
	})
	d.pemain = { { id = 1, posisi = v(20, 0, 0), sembunyi = "lemari" } }
	d.suara = { { posisi = v(18, 0, 0), keras = 40 } }
	d.jalan(30)
	T.equal(d.tangkap, 1)
end)

T.it("sasaran keluar dari game: berhenti mengejar tanpa error", function()
	local d = dunia({})
	d.pemain = { { id = 1, posisi = v(25, 0, 0) } }
	d.jalan(12, function()
		if d.otak.state == "kejar" then
			d.pemain = {}
		end
	end)
	T.truthy(table.find(d.dilalui, "cari"), "mencari dulu")
	d.jalan(30)
	T.equal(d.otak.state, "patroli")
end)

T.it("setelah menangkap ia memberi waktu", function()
	local d = dunia({})
	d.pemain = { { id = 1, posisi = v(8, 0, 0) } }
	d.jalan(8, function()
		if d.tangkap and not d.kapan then
			d.kapan, d.tangkap = d.waktu, nil
		elseif d.kapan and d.waktu - d.kapan < 5 then
			T.equal(d.tangkap, nil, "tidak menangkap lagi dalam 5 detik")
		end
	end)
	T.truthy(d.kapan, "pernah menangkap")
end)

T.it("tujuan buntu tidak membuatnya terpaku", function()
	local d = dunia({ titik = { v(0, 0, 0), v(20, 0, 0) } })
	d.jalan(2)
	local lama = d.otak.indeks
	d.otak:buntu(d.waktu)
	T.truthy(d.otak.indeks ~= lama, "pindah ke titik lain")
end)

T.it("macet: lompat, lalu jalur baru, lalu menyerah; bergerak menghapusnya", function()
	local m = Macet.new()
	local obat = {}
	for i = 1, 60 do
		local o = m:langkah(i * 0.1, v(0, 0, 0), true)
		if o then
			table.insert(obat, o)
		end
	end
	T.equal(table.concat({ obat[1], obat[2], obat[3] }, " "), "lompat jalurBaru menyerah")
	-- Obat pertamanya lompat; naik turun di tempat tidak boleh dihitung sebagai pindah.
	local lompat, hasil = Macet.new(), {}
	for i = 1, 60 do
		local o = lompat:langkah(i * 0.1, v(0, if i % 11 < 5 then 4 else 0, 0), true)
		if o then
			table.insert(hasil, o)
		end
	end
	T.equal(table.concat({ hasil[1], hasil[2], hasil[3] }, " "), "lompat jalurBaru menyerah")
	local n = Macet.new()
	for i = 1, 60 do
		T.equal(n:langkah(i * 0.1, v(i, 0, 0), true), nil)
	end
	local diam = Macet.new()
	for i = 1, 60 do
		T.equal(diam:langkah(i * 0.1, v(0, 0, 0), false), nil, "diam karena memang mau diam")
	end
end)

-- Pernah terjadi di Studio: pemain yang baru hidup lagi langsung tertangkap di titik lahirnya.
T.it("setelah menangkap ia pergi ke ujung lain, bukan menunggui titik lahir", function()
	local d = dunia({ titik = { v(0, 0, 0), v(30, 0, 0), v(60, 0, 0) }, lahir = v(0, 0, 0) })
	d.pemain = { { id = 1, posisi = v(8, 0, 0) } }
	local pada: number?, terjauh = nil, 0
	d.jalan(5 + ATURAN.waktuPuas, function()
		if d.tangkap and not pada then
			pada = d.waktu
			d.pemain = { { id = 1, posisi = v(0, 0, 0) } } -- hidup lagi di titik lahir, diam
			d.tangkap = nil
		end
		if pada and d.waktu - pada < ATURAN.waktuPuas then
			terjauh = math.max(terjauh, d.posisi.x)
			T.equal(d.tangkap, nil)
		end
	end)
	T.truthy(pada, "tidak pernah menangkap")
	T.truthy(terjauh > 8 + ATURAN.laju.kembali * ATURAN.waktuPuas * 0.7, `hanya sampai {terjauh}`)
end)

local RASA = {
	selaNangis = { 4, 6 },
	lamaNangis = { 5, 5 },
	lihatSaatNangis = 0.25,
	selaKikik = { 2, 3 },
	lamaKikik = 2,
	selaTawa = { 3, 4 },
	lamaTawa = 3,
}
local function perasaan(): any
	return Rasa.new(RASA, function()
		return 0.5
	end)
end

T.it("perasaan: menangis hanya saat patroli, dan putus begitu ia menyadari sesuatu", function()
	local r = perasaan()
	local nangis = 0
	for i = 0, 200 do
		nangis += if r:langkah(i / 10, "patroli") == "nangis" then 1 else 0
	end
	T.truthy(nangis > 80 and nangis < 130, `menangis {nangis / 10} dari 20 detik`)
	while r:langkah(30, "patroli") ~= "nangis" and r:langkah(40, "patroli") ~= "nangis" do
		error("tidak menangis lagi")
	end
	T.equal(r:langkah(40.1, "curiga"), "tenang")
	for i = 0, 300 do
		T.equal(r:langkah(41 + i / 10, "investigasi"), "tenang")
	end
end)

T.it("perasaan: terkikik saat mencari, tertawa saat lama mengejar dan sesudah menangkap", function()
	local r = perasaan()
	T.equal(r:langkah(0, "cari"), "tenang")
	T.equal(r:langkah(3, "cari"), "terkikik")
	T.equal(r:langkah(3.2, "kejar"), "tenang")
	T.equal(r:langkah(7, "kejar"), "tawa")
	local ke = r.ke
	r:tertangkap(20)
	T.equal(r:langkah(20.1, "kembali"), "tawa")
	T.equal(r.ke, ke + 1)
	T.equal(r:langkah(23.2, "kembali"), "tenang")
end)

T.it("saat menangis ia melewatkan yang jauh, tapi tidak yang di depan hidungnya", function()
	for _, kasus in { { 20, false }, { 7, true } } do
		local d = dunia({})
		d.pemain = { { id = 1, posisi = v(kasus[1], 0, 0), tampak = RASA.lihatSaatNangis } }
		T.equal(
			d.otak:melihat(
				{
					posisi = v(0, 0, 0),
					arah = v(1, 0, 0),
					tembus = function()
						return true
					end,
				} :: any,
				d.pemain[1]
			),
			kasus[2]
		)
	end
end)
