--!strict
--[[
	Satu babak: bel, gelap, kursi turun, dan siapa yang boleh dinaikkan. Aturannya ada di Logic/Malam;
	di sini hanya urutannya di dunia. Klien tidak pernah diberi tahu kursi mana yang diduduki siapa.
	  Babak.siapkan(babak, pemain)   mengacak murid dan menulis denahnya
	  Babak.jalankan()               menunggu sampai kelas itu selesai; mengembalikan hasilnya
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Cerita = require(Shared.Cerita)
local Config = require(Shared.Config)
local Nama = require(Shared.Nama)
local NamaGaib = require(Shared.NamaGaib)
local Absen = require(script.Parent.Logic.Absen)
local Denah = require(script.Parent.Logic.Denah)
local Malam = require(script.Parent.Logic.Malam)
local Sekolah = require(script.Parent.Sekolah)

local Kejadian: RemoteEvent = (Shared:WaitForChild("Remotes") :: any).Kejadian

type Mode = { detik: number, titipan: number, berjelaga: { number }, luntur: number, merah: number }
-- Yang terjadi pada nama yang dipanggil: "panggil", "ulang", "jemput", "diam", atau "hadir".
export type SaatAbsen = (jenis: string, id: string, nama: string) -> ()
export type Hasil = { menang: boolean, sebab: string?, pelaku: Player? }

local Babak = {}

local LANGKAH = 0.1

local malam: Malam.Malam? = nil
local absen: Absen.Absen? = nil
local saatAbsen: SaatAbsen? = nil
local lanjut: Malam.Lanjut = { denah = {}, pulang = {}, tutup = {} }
local tulisan: { [string]: Denah.Sel } = {}
local waktu = 0
local berjalan = false
local peluangJelaga = 1
-- Selama gelap tidak ada kursi yang bisa diangkat: posisinya sedang berubah.
local gelap = false
local hasil: Hasil? = nil
local angkatTerakhir: { [Player]: number } = {}

function Babak.keadaan(): (Malam.Malam?, number, boolean)
	return malam, waktu, gelap
end

function Babak.maju(detik: number)
	waktu += detik
end

local function kabarkan(m: Malam.Malam)
	workspace:SetAttribute("Sisa", m.sisa)
	workspace:SetAttribute("Salah", m.salah)
end

-- Ronde baru: tidak ada yang sudah pulang, semua kursi naik kecuali bangku pemain.
function Babak.ulangDariAwal()
	lanjut = { denah = {}, pulang = {}, tutup = { [Config.kursiku] = true } }
	malam = nil
	Sekolah.naikkanSemua()
	Sekolah.pulihkanLampu()
end

function Babak.siapkan(babak: number, pemain: number, mode: Mode)
	local kelas: { [string]: boolean } = {}
	for i = 1, babak do
		kelas[Cerita.babak[i].kelas] = true
	end
	local kursi = {}
	for _, k in Sekolah.kursi() do
		if kelas[k.kelas] then
			table.insert(kursi, k)
		end
	end
	local aturan = Cerita.aturan(Config.Malam :: any, Config.TitipanBabak, Config.Jumlah :: any, babak, pemain)
	aturan.detikPerBel *= mode.detik
	for i, n in aturan.titipan do
		-- Bel pertama tidak pernah dibuat lebih sulit.
		aturan.titipan[i] = if i == 1 then n else n + mode.titipan
	end
	peluangJelaga = mode.berjelaga[babak]
	malam = Malam.new(aturan, kursi, Nama, function()
		return math.random()
	end, lanjut, NamaGaib)
	local m = malam :: Malam.Malam
	absen = Absen.new({
		jeda = Config.Absen.jeda,
		detik = Config.Absen.detik * mode.detik,
		mulaiBel = Config.Absen.mulaiBel[babak],
		gaib = Config.Absen.gaib[babak],
	}, function()
		return math.random()
	end)
	local terbaca = Config.Denah[babak]
	tulisan = Denah.papan(
		m.denah,
		m.gaib,
		m.pulang,
		{ luntur = terbaca.luntur * mode.luntur, merah = terbaca.merah * mode.merah },
		function()
			return math.random()
		end
	)
	hasil = nil
	Sekolah.naikkanSemua()
end

function Babak.tulis(milik: { [string]: boolean })
	local m = malam
	Sekolah.tulisDenah(if m then tulisan else {}, Cerita.terbaca(milik), if m then m.pulang else {})
	Sekolah.tulisDaftar()
end

-- Isi daftar murid satu kelas, menurut abjad; nil kalau kelas itu belum giliran.
function Babak.daftar(kelas: string): ({ string }?, { string })
	local m = malam
	local function pilih(sumber: { [string]: string }): { string }
		local nama = {}
		for id, n in sumber do
			if string.match(id, "^(.-)%-") == kelas then
				table.insert(nama, n)
			end
		end
		table.sort(nama)
		return nama
	end
	local murid = if m then pilih(m.denah) else {}
	return if #murid > 0 then murid else nil, if m then pilih(m.gaib) else {}
end

local function bunyikanBel(m: Malam.Malam, k: Malam.Kejadian, sosok: () -> Vector3?)
	local indeks, turun = k.indeks :: number, k.turun :: { Malam.Kursi }
	gelap = true
	Sekolah.bukaPrompt(false)
	Kejadian:FireAllClients("bel", indeks, indeks == #m.aturan.datang)
	task.wait(Config.Bel.sebelumGelap)
	Sekolah.semuaLampu(false)
	Kejadian:FireAllClients("gelap", true)
	task.wait(Config.Bel.sebelumGeser)
	for _, kursi in turun do
		-- Salah satu tanda, bukan rahasia: yang berjelaga jangan pernah dinaikkan.
		Sekolah.berjelaga(kursi.id, m.isi[kursi.id] == "titipan" and math.random() < peluangJelaga)
		Sekolah.pose(kursi.id, true)
		Kejadian:FireAllClients("geser", kursi.id)
		task.wait(Config.Bel.lamaGeser / #turun)
	end
	task.wait(Config.Bel.sebelumTerang)
	Sekolah.semuaLampu(true)
	Kejadian:FireAllClients("gelap", false)
	local titik = if m.salah > 0 then sosok() else nil
	if titik then
		Kejadian:FireAllClients("sosok", titik)
	end
	gelap = false
	Sekolah.bukaPrompt(berjalan and not m.selesai)
end

local function selesai(k: Malam.Kejadian, pelaku: Player?)
	Sekolah.bukaPrompt(false)
	hasil = { menang = k.menang == true, sebab = k.sebab, pelaku = pelaku }
	local kursi = k.kursi
	local badan = pelaku and pelaku.Character
	if k.sebab == "salah" and kursi and pelaku and badan then
		local papan = Sekolah.tulisNama(kursi.id, pelaku.DisplayName)
		if papan then
			-- Saat layarnya hitam, ia dipindah ke depan papan yang kini memuat namanya.
			Sekolah.hidupkanLampu(kursi.kelas)
			badan:PivotTo(papan.CFrame * CFrame.new(0, 3.2 - papan.Position.Y, -6.5) * CFrame.Angles(0, math.pi, 0))
			Kejadian:FireClient(pelaku, "lihat", papan)
		end
	end
end

-- Hanya yang benar-benar sedang duduk yang bisa dipanggil.
local function mengabsen(m: Malam.Malam, a: Absen.Absen)
	local murid: { [string]: string }, gaib: { [string]: string } = {}, {}
	for id, isi in m.isi do
		if isi == "murid" then
			murid[id] = m.denah[id]
		elseif m.gaib[id] then
			gaib[id] = m.gaib[id]
		end
	end
	local k, kabar = a:langkah(waktu, murid, gaib), saatAbsen
	if k and kabar then
		kabar(k.jenis, k.id, k.nama)
	end
end

-- Dipanggil prompt kursi, yang jaraknya sudah diperiksa ulang oleh pemanggil.
-- true = benar, false = bukan murid, nil = tidak terjadi apa-apa.
function Babak.angkat(player: Player, id: string): boolean?
	local m = malam
	if not m or not berjalan or m.selesai or gelap or id == Config.kursiku then
		return nil
	end
	if os.clock() - (angkatTerakhir[player] or 0) < Config.Kursi.jedaPemain then
		return nil
	end
	angkatTerakhir[player] = os.clock()
	local benar: boolean? = nil
	local a, kabar = absen, saatAbsen
	local menjawab = a ~= nil and a:angkat(id)
	for _, k in m:angkat(id) do
		local kursi = k.kursi
		if k.jenis == "pulang" and kursi then
			benar = true
			Sekolah.pose(kursi.id, false)
			Kejadian:FireAllClients("naik", kursi.id)
			-- Dicoret di papan kelasnya: siapa pun bisa memeriksa, tapi harus berjalan ke sana.
			Sekolah.coret(kursi.id)
			Kejadian:FireClient(player, "pulang", k.nama)
			if menjawab and kabar then
				kabar("hadir", kursi.id, k.nama :: string)
			end
		elseif k.jenis == "salah" and kursi then
			benar = false
			Sekolah.pose(kursi.id, false)
			Sekolah.berjelaga(kursi.id, false)
			Sekolah.matikanLampu(kursi.kelas)
			local gaib = m.gaib[kursi.id]
			local badan = player.Character
			if gaib and badan then
				-- Yang duduk di situ tidak mau dipindahkan.
				Kejadian:FireAllClients("lempar", kursi.id, badan:GetPivot().Position)
			else
				Kejadian:FireAllClients("naik", kursi.id)
			end
			-- Bangku murid yang sudah pulang diduduki yang lain: katakan sebabnya, atau terasa seperti kecurangan.
			Kejadian:FireAllClients(
				"salah",
				kursi.kelas,
				player.UserId,
				if m.pulang[kursi.id] then m.denah[kursi.id] else nil,
				gaib
			)
		elseif k.jenis == "selesai" then
			selesai(k, player)
		end
	end
	kabarkan(m)
	return benar
end

function Babak.lupakan(player: Player)
	angkatTerakhir[player] = nil
end

function Babak.hentikan()
	berjalan = false
	Sekolah.bukaPrompt(false)
end

-- Menahan pemanggilnya. nil = dihentikan dari luar (ending lain, atau semua pemain pergi).
function Babak.jalankan(sosok: () -> Vector3?, padaAbsen: SaatAbsen?): Hasil?
	local m, a = assert(malam, "Babak.siapkan dulu"), assert(absen, "Babak.siapkan dulu")
	berjalan, waktu, saatAbsen = true, 0, padaAbsen
	kabarkan(m)
	while berjalan and not hasil do
		-- Dipisah: `waktu += task.wait()` membaca nilai lama sebelum menunggu.
		local dt = task.wait(LANGKAH)
		waktu += dt
		for _, k in m:langkah(waktu) do
			if k.jenis == "bel" then
				-- Waktu bermain berhenti selama gelap.
				bunyikanBel(m, k, sosok)
				a:bel(k.indeks :: number, waktu)
			elseif k.jenis == "selesai" then
				selesai(k, nil)
			end
		end
		if berjalan and not m.selesai then
			mengabsen(m, a)
		end
	end
	berjalan = false
	Sekolah.bukaPrompt(false)
	if hasil and hasil.menang then
		lanjut = { denah = m.denah, pulang = m.pulang, tutup = m.tutup, gaib = m.gaib }
		-- Titipan yang tersisa ikut naik, supaya babak berikutnya mulai bersih.
		Sekolah.naikkanSemua()
	end
	return hasil
end

return Babak
