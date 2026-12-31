local Config = require("../src/shared/Config")
local Irama = require("../src/server/Logic/Irama")
local Jejak = require("../src/server/Logic/Jejak")
local Malam = require("../src/server/Logic/Malam")
local Sandi = require("../src/server/Logic/Sandi")
local T = require("./harness")

local TEMPO = { dalam = Config.Panggilan.jedaDalam, antar = Config.Panggilan.jedaAntar }

local function acak(seed: number): () -> number
	local state = seed
	return function()
		state = (state * 48271) % 2147483647
		return state / 2147483647
	end
end

local RUMAH = {}
for _, id in { "A", "B", "C", "D", "E", "F" } do
	table.insert(RUMAH, { id = id, nama = `Rumah {id}`, garduId = `g{id}`, kosong = false })
end
table.insert(RUMAH, { id = "X", nama = "Rumah Kosong", garduId = "gX", kosong = true })

local function pola(kelompok: { number }): any
	return { kelompok = kelompok, jeda = Sandi.jeda(kelompok, 0.25, 0.8), titir = false }
end
local TITIR = { kelompok = { 7 }, jeda = { 0.2, 0.2, 0.2, 0.2, 0.2, 0.2 }, titir = true }

-- Mainkan semalam penuh dengan strategi pemain tertentu.
local function main(seed: number, jawab: (malam: any, panggilan: any) -> any?): (any, { any })
	local malam = Malam.new(Config.Malam, TEMPO, RUMAH, acak(seed))
	local semua = {}
	local now = 0
	while not malam.selesai and now < 1000 do
		local kejadian = malam:langkah(now)
		for _, k in kejadian do
			table.insert(semua, k)
			if k.jenis == "panggilan" then
				local balasan = jawab(malam, k.panggilan)
				if balasan then
					for _, akibat in malam:dengar(k.panggilan.rumah.garduId, balasan) do
						table.insert(semua, akibat)
					end
				end
			end
		end
		now += 0.1
	end
	return semua[#semua], semua
end

local function jeli(malam: any, panggilan: any): any
	local sandi = malam.sandi[malam.jam]
	local asli = not panggilan.rumah.kosong and Irama.kunci(panggilan.kelompok) == Irama.kunci(sandi)
	return if asli then pola(sandi) else TITIR
end

T.it("ketukan dikelompokkan menurut jeda", function()
	local p = Irama.urai({ 0, 0.3, 1.2, 1.5, 1.8 }, Config.Irama)
	T.equal(Irama.kunci(p.kelompok), "2-3")
	T.truthy(not p.titir)
end)

T.it("pola selesai setelah diam, titir seketika", function()
	local irama = Irama.new(Config.Irama)
	irama:ketuk(0)
	irama:ketuk(0.3)
	T.equal(irama:ambil(1), nil)
	T.equal(Irama.kunci((irama:ambil(2) :: any).kelompok), "2")
	T.equal(irama:ambil(3), nil)
	for i = 0, 6 do
		irama:ketuk(10 + i * 0.2)
	end
	T.truthy((irama:ambil(11.2) :: any).titir)
end)

T.it("ketukan makro ditolak", function()
	local irama = Irama.new(Config.Irama)
	T.truthy(irama:ketuk(0))
	T.truthy(not irama:ketuk(0.01))
end)

T.it("tempo panggilan terbaca kembali sebagai pola yang sama", function()
	for seed = 1, 30 do
		for _, kelompok in Sandi.buat(6, acak(seed)) do
			local t, waktu = 0, { 0 }
			for _, j in Sandi.jeda(kelompok, TEMPO.dalam, TEMPO.antar) do
				t += j
				table.insert(waktu, t)
			end
			T.equal(Irama.kunci(Irama.urai(waktu, Config.Irama).kelompok), Irama.kunci(kelompok))
		end
	end
end)

T.it("enam sandi selalu unik", function()
	for seed = 1, 200 do
		local ada = {}
		for _, kelompok in Sandi.buat(6, acak(seed)) do
			local k = Irama.kunci(kelompok)
			T.truthy(not ada[k], `kembar {k}`)
			ada[k] = true
		end
	end
end)

T.it("selalu adil: sandi jam ini dari rumah berpenghuni pasti warga, dan sebaliknya", function()
	for seed = 1, 300 do
		local _, semua = main(seed, function(malam, panggilan)
			local sama = Irama.kunci(panggilan.kelompok) == Irama.kunci(malam.sandi[malam.jam])
			local tampakAsli = sama and not panggilan.rumah.kosong
			T.equal(tampakAsli, not panggilan.peniru, `seed {seed}`)
			-- Sesekali salah ketuk supaya perbendaharaan peniru ikut teruji.
			return if seed % 2 == 0 then pola({ 1, 1, 1, 1 }) else jeli(malam, panggilan)
		end)
		T.truthy(#semua > 0)
	end
end)

T.it("pemain jeli menang dengan semua rumah menyala", function()
	for seed = 1, 200 do
		local akhir = main(seed, jeli)
		T.equal(akhir.jenis, "selesai")
		T.truthy(akhir.menang and akhir.menyala == 6, `seed {seed}`)
	end
end)

T.it("strategi buta kalah hampir selalu", function()
	local strategi: { [string]: any } = {
		diam = function()
			return nil
		end,
		selaluSandi = function(malam)
			return pola(malam.sandi[malam.jam])
		end,
		selaluTitir = function()
			return TITIR
		end,
		selaluMeniru = function(_, panggilan)
			return pola(panggilan.kelompok)
		end,
	}
	for nama, jawab in strategi do
		local menang = 0
		for seed = 1, 300 do
			if main(seed, jawab).menang then
				menang += 1
			end
		end
		T.truthy(menang <= 30, `{nama} menang {menang}/300`)
	end
end)

T.it("peniru memutar ulang ketukan salah pemain dengan tempo aslinya", function()
	local malam = Malam.new(Config.Malam, TEMPO, RUMAH, acak(3))
	malam:langkah(0)
	malam:dengar("gA", { kelompok = { 1, 1, 1, 1 }, jeda = { 0.61, 0.77, 0.93 }, titir = false })
	local ketemu = false
	for _, t in malam.terdengar do
		ketemu = ketemu or (t.jeda ~= nil and t.jeda[2] == 0.77)
	end
	T.truthy(ketemu)
end)

T.it("salah gardu tidak menyelesaikan panggilan", function()
	local malam = Malam.new(Config.Malam, TEMPO, RUMAH, acak(9))
	malam:langkah(0)
	malam:langkah(12)
	T.truthy(malam.panggilan)
	local kejadian = malam:dengar("gardu-lain", pola(malam.sandi[1]))
	T.equal((kejadian[1] :: any).hasil, "salahGardu")
	T.truthy(malam.panggilan)
end)

T.it("tertangkap memadamkan satu rumah dan malam bisa berakhir karenanya", function()
	local malam = Malam.new(Config.Malam, TEMPO, RUMAH, acak(5))
	malam:langkah(0)
	malam:tertangkap()
	T.equal((malam:jumlahMenyala()), 5)
	malam:tertangkap()
	malam:tertangkap()
	T.truthy(malam.selesai)
end)

local v = vector.create

T.it("peniru menapaki titik yang sama, terlambat sesuai tingkat", function()
	local jejak = Jejak.new(Config.Peniru)
	local posisi
	for i = 0, 400 do
		local now = i * 0.1
		jejak:catat(now, v(now * 10, 0, 0))
		posisi = jejak:langkah(now, 0.1, 1)
	end
	T.near((posisi :: any).x, (40 - 18) * 10, 0.5)
end)

T.it("peniru tidak muncul di dekat pemain yang diam, tapi menyusul yang berhenti", function()
	local diam = Jejak.new(Config.Peniru)
	for i = 0, 400 do
		diam:catat(i * 0.1, v(0, 0, 0))
		T.equal(diam:langkah(i * 0.1, 0.1, 4), nil)
	end

	local jejak = Jejak.new(Config.Peniru)
	local tertangkapPada: number? = nil
	for i = 0, 600 do
		local now = i * 0.1
		jejak:catat(now, v(math.min(now, 30) * 10, 0, 0))
		local _, kena = jejak:langkah(now, 0.1, 1)
		if kena and tertangkapPada == nil then
			tertangkapPada = now
		end
	end
	-- Berhenti di detik 30, tertinggal 18 detik: tiba sekitar detik 48.
	T.near(tertangkapPada :: number, 48, 0.6)
end)

T.it("ancaman naik membuatnya mengejar mulus, bukan melompat", function()
	local jejak = Jejak.new(Config.Peniru)
	local sebelum: vector? = nil
	for i = 0, 700 do
		local now = i * 0.1
		jejak:catat(now, v(now * 10, 0, 0))
		local posisi = jejak:langkah(now, 0.1, if now < 40 then 1 else 4)
		if posisi and sebelum then
			T.truthy(vector.magnitude(posisi - sebelum) <= 1.7, `melompat {vector.magnitude(posisi - sebelum)}`)
		end
		sebelum = posisi
	end
end)
