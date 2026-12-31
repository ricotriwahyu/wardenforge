--!strict
--[[
	Keputusan monster, tanpa satu pun panggilan ke Roblox: waktu, posisi, dan "terlihat atau tidak"
	diberikan dari luar. Karena itu satu malam bisa disimulasikan dalam sekejap di tests/.

	patroli -> curiga -> investigasi -> cari -> kembali -> patroli
	                 \-> kejar ------/

	Dengan `waktuIntip`, tempat sembunyi benar-benar melindungi: di depannya ia mengintip dulu, dan hanya
	menarik keluar (`tarik`) kalau ia TAHU ada orang: melihatnya masuk, atau mendengar napasnya. Tanpa itu,
	yang ditemukan langsung `tangkap`.
]]

export type State = "patroli" | "curiga" | "investigasi" | "kejar" | "cari" | "kembali"

export type Aturan = {
	jarakLihat: number,
	sudutLihat: number, -- derajat, lebar penuh
	jarakRasa: number, -- sedekat ini ketahuan walau di belakangnya
	waktuSadar: number, -- detik terlihat dari dekat sampai yakin
	waktuReda: number, -- detik sampai lupa
	waktuCuriga: number, -- diam menatap sebelum mendatangi
	waktuIngat: number, -- masih tahu arahmu setelah kamu hilang dari pandangan
	waktuCari: number,
	waktuPeriksa: number, -- di depan tempat sembunyi sebelum membukanya
	peluangPeriksa: number, -- 0..1 untuk tempat sembunyi yang tidak ia lihat kamu masuki
	radiusCari: number,
	jedaPatroli: number,
	-- 0..1: sesudah satu titik, langsung ke titik terdekat dari seorang pemain. Untuk map besar; kosong = 0.
	peluangMendekat: number?,
	jarakTangkap: number,
	redamTembok: number, -- 0..1, sisa jangkauan suara lewat tembok
	waktuIntip: number?, -- mengintip sebelum menarik atau pergi; kosong = langsung tangkap
	waktuLepas: number?, -- diam menatap setelah menarik keluar: kesempatan lari
	peluangHafal: number?, -- 0..1, tambahan peluang memeriksa untuk tiap kali seseorang pernah ada di sana
	waktuPuas: number, -- diam setelah menangkap, supaya yang kembali sempat menjauh
	laju: { [State]: number },
}

-- sesak: napasnya hampir habis dan terdengar dari luar tempat sembunyinya.
-- tampak: pengali jarak lihat untuk pemain itu, misalnya 0.6 saat senternya mati. Kosong = 1.
export type Pemain = { id: number, posisi: vector, sembunyi: string?, tampak: number?, sesak: boolean? }
export type Suara = { posisi: vector, keras: number }
export type Masukan = {
	waktu: number,
	dt: number,
	posisi: vector,
	arah: vector, -- arah KEPALA, bukan badan
	pemain: { Pemain },
	suara: { Suara },
	tembus: (vector, vector) -> boolean, -- true kalau tidak ada tembok di antaranya
}
export type Perintah = {
	state: State,
	tujuan: vector?,
	tatap: vector?,
	laju: number,
	sadar: number,
	tangkap: number?,
	periksa: string?, -- tempat sembunyi yang baru saja ia buka
	intip: number?, -- pemain di dalam tempat yang sedang ia intip
	tahu: boolean?, -- saat mengintip: ia yakin ada orang
	hafal: number?, -- saat mengintip: sudah berapa kali ada orang di tempat ini
	tarik: number?, -- ditarik keluar, bukan ditangkap
	berubah: boolean,
}

type Tempat = { posisi: vector, tempat: string?, tahu: boolean? }

local Otak = {}
Otak.__index = Otak

export type Otak = typeof(setmetatable(
	{} :: {
		aturan: Aturan,
		titik: { vector },
		sembunyi: { [string]: vector },
		acak: () -> number,
		state: State,
		sejak: number,
		indeks: number,
		tunggu: number?,
		sadar: { [number]: number },
		sasaran: number?,
		terakhir: vector?, -- tempat terakhir pemain atau suara diketahui
		terlihat: number, -- kapan sasaran terakhir terlihat
		daftar: { Tempat },
		hafal: { [string]: number },
		lepasSampai: number?,
		sampaiPada: number?,
		butaSampai: number,
	},
	Otak
))

local SAMPAI = 3
local TINGGI_MATA = vector.create(0, 1.5, 0)

local function datar(v: vector): vector
	return vector.create(v.x, 0, v.z)
end

local function jarak(a: vector, b: vector): number
	-- Beda lantai tidak pernah dianggap dekat.
	local d = a - b
	return vector.magnitude(datar(d)) + math.max(0, math.abs(d.y) - 3) * 4
end

function Otak.new(aturan: Aturan, titik: { vector }, sembunyi: { [string]: vector }, acak: () -> number): Otak
	assert(#titik > 0, "monster butuh minimal satu titik patroli")
	return setmetatable({
		aturan = aturan,
		titik = titik,
		sembunyi = sembunyi,
		acak = acak,
		state = "patroli" :: State,
		sejak = 0,
		indeks = 1,
		tunggu = nil,
		sadar = {},
		sasaran = nil,
		terakhir = nil,
		terlihat = -math.huge,
		daftar = {},
		hafal = {},
		lepasSampai = nil,
		sampaiPada = nil,
		butaSampai = 0,
	}, Otak)
end

local function pindah(self: Otak, state: State, waktu: number)
	self.state = state
	self.sejak = waktu
	self.tunggu = nil
	self.sampaiPada = nil
end

-- Terlihat = dalam jarak, dalam sudut kepala, dan tidak terhalang. Yang bersembunyi tidak terlihat.
function Otak.melihat(self: Otak, m: Masukan, p: Pemain): boolean
	if p.sembunyi then
		return false
	end
	local ke = p.posisi - m.posisi
	local d = jarak(m.posisi, p.posisi)
	if d > self.aturan.jarakLihat * (p.tampak or 1) then
		return false
	end
	if d > self.aturan.jarakRasa then
		local rata = datar(ke)
		if vector.magnitude(rata) < 0.01 then
			return true
		end
		local cos = vector.dot(vector.normalize(rata), vector.normalize(datar(m.arah)))
		if cos < math.cos(math.rad(self.aturan.sudutLihat / 2)) then
			return false
		end
	end
	return m.tembus(m.posisi + TINGGI_MATA, p.posisi + TINGGI_MATA)
end

-- Dipisah juga supaya pemeriksa tipe tidak menyempitkan self.
local function santai(self: Otak): boolean
	return self.state == "patroli" or self.state == "kembali"
end

local function susunPencarian(self: Otak, pusat: vector, pasti: string?)
	self.daftar = {}
	local dekat: { Tempat } = {}
	for id, posisi in self.sembunyi do
		if id ~= pasti and jarak(posisi, pusat) < self.aturan.radiusCari then
			table.insert(dekat, { posisi = posisi, tempat = id })
		end
	end
	table.sort(dekat, function(a: Tempat, b: Tempat)
		return (a.tempat :: string) < (b.tempat :: string)
	end)
	if pasti and self.sembunyi[pasti] then
		table.insert(self.daftar, { posisi = self.sembunyi[pasti], tempat = pasti, tahu = true })
	end
	for _, tempat in dekat do
		local hafal = (self.hafal[tempat.tempat :: string] or 0) * (self.aturan.peluangHafal or 0)
		if self.acak() < math.min(0.9, self.aturan.peluangPeriksa + hafal) then
			table.insert(self.daftar, tempat)
		end
	end
	for _ = 1, 2 do
		local sudut, r = self.acak() * math.pi * 2, self.aturan.radiusCari * (0.3 + self.acak() * 0.5)
		table.insert(
			self.daftar,
			{ posisi = pusat + vector.create(math.cos(sudut) * r, 0, math.sin(sudut) * r), tempat = nil }
		)
	end
end

local function mulaiCari(self: Otak, waktu: number, pasti: string?)
	pindah(self, "cari", waktu)
	susunPencarian(self, self.terakhir or self.titik[self.indeks], pasti)
end

-- Badan melapor: tujuan sekarang tidak bisa didatangi.
function Otak.buntu(self: Otak, waktu: number)
	if self.state == "cari" and #self.daftar > 0 then
		table.remove(self.daftar, 1)
		self.sampaiPada = nil
	elseif santai(self) then
		self.indeks = self.indeks % #self.titik + 1
	elseif self.state ~= "cari" then
		mulaiCari(self, waktu, nil)
	end
end

-- Pemain tertangkap, mati, atau keluar dari game. `puasDi` = tempat ia akan hidup lagi: monster buta dan tuli
-- sebentar dan pergi ke titik patroli terjauh dari sana, supaya tidak ada yang ditangkap di titik lahir.
function Otak.lupakan(self: Otak, id: number, waktu: number, puasDi: vector?)
	self.sadar[id] = nil
	if puasDi or self.sasaran == id then
		self.lepasSampai = nil
	end
	if puasDi then
		self.butaSampai = waktu + self.aturan.waktuPuas
		local terjauh = -1
		for i, titik in self.titik do
			local d = jarak(titik, puasDi)
			if d > terjauh then
				self.indeks, terjauh = i, d
			end
		end
		self.sasaran, self.terakhir = nil, nil
		pindah(self, "kembali", waktu)
		return
	end
	if self.sasaran == id then
		self.sasaran = nil
		self.terakhir = nil
		pindah(self, "kembali", waktu)
	end
end

-- Baru saja menarik seseorang keluar: ia diam menatapnya lari, lalu menyusul ke arah terakhir yang ia lihat.
function Otak.lepas(self: Otak, id: number, posisi: vector, waktu: number)
	self.sadar = {}
	self.sasaran, self.terakhir, self.daftar = id, posisi, {}
	self.lepasSampai = waktu + (self.aturan.waktuLepas or 5)
	self.butaSampai = self.lepasSampai :: number
	pindah(self, "cari", waktu)
end

local function titikTerdekat(self: Otak, posisi: vector): number
	local pilih, terbaik = 1, math.huge
	for i, titik in self.titik do
		local d = jarak(titik, posisi)
		if d < terbaik then
			pilih, terbaik = i, d
		end
	end
	return pilih
end

local function perbaruiKesadaran(self: Otak, m: Masukan): (Pemain?, boolean)
	local a = self.aturan
	local utama: Pemain? = nil
	local utamaTerlihat, tertinggi = false, 0
	local ada: { [number]: boolean } = {}
	for _, p in m.pemain do
		ada[p.id] = true
		local terlihat = m.waktu >= self.butaSampai and self:melihat(m, p)
		local sadar = self.sadar[p.id] or 0
		if terlihat then
			local dekat = 1 - jarak(m.posisi, p.posisi) / a.jarakLihat
			sadar += m.dt / a.waktuSadar * (0.25 + 0.75 * math.clamp(dekat * 1.4, 0, 1))
		else
			sadar -= m.dt / a.waktuReda
		end
		sadar = math.clamp(sadar, 0, 1)
		self.sadar[p.id] = sadar
		-- Yang sedang dikejar tetap diutamakan, supaya ia tidak bolak-balik di antara dua orang.
		local nilai = sadar + (if p.id == self.sasaran then 0.3 else 0) + (if terlihat then 0.1 else 0)
		if sadar > 0 and nilai > tertinggi then
			utama, utamaTerlihat, tertinggi = p, terlihat, nilai
		end
	end
	for id in self.sadar do
		if not ada[id] then
			self.sadar[id] = nil
		end
	end
	return utama, utamaTerlihat
end

local function terdengar(self: Otak, m: Masukan): vector?
	if m.waktu < self.butaSampai then
		return nil
	end
	local pilih: vector? = nil
	local terkuat = 0
	for _, s in m.suara do
		local jangkau = s.keras
			* (if m.tembus(m.posisi + TINGGI_MATA, s.posisi + TINGGI_MATA) then 1 else self.aturan.redamTembok)
		local kuat = jangkau - jarak(m.posisi, s.posisi)
		if kuat > terkuat then
			pilih, terkuat = s.posisi, kuat
		end
	end
	return pilih
end

-- Menengok kiri-kanan di tempat.
local function tengok(m: Masukan, sejak: number): vector
	local sudut = math.sin((m.waktu - sejak) * 1.3) * 1.1
	local c, s = math.cos(sudut), math.sin(sudut)
	local arah = vector.normalize(datar(m.arah) + vector.create(1e-4, 0, 0))
	return m.posisi + vector.create(arah.x * c - arah.z * s, 0, arah.x * s + arah.z * c) * 10
end

local function menungguLari(self: Otak, m: Masukan, sampai: number): Perintah?
	for _, p in m.pemain do
		if p.id == self.sasaran and not p.sembunyi and m.tembus(m.posisi + TINGGI_MATA, p.posisi + TINGGI_MATA) then
			self.terakhir = p.posisi
		end
	end
	if m.waktu < sampai then
		return { state = self.state, tatap = self.terakhir, laju = 0, sadar = 0, berubah = false }
	end
	self.lepasSampai, self.sasaran = nil, nil
	pindah(self, "investigasi", m.waktu)
	return nil
end

-- Di depan tempat sembunyi yang ada orangnya. Menarik hanya kalau ia tahu; kalau tidak, ia pergi lagi.
local function mengintip(self: Otak, m: Masukan, di: Tempat, orang: Pemain, perintah: Perintah)
	di.tahu = di.tahu or orang.sesak == true
	local tempat = di.tempat :: string
	perintah.intip, perintah.tahu, perintah.hafal = orang.id, di.tahu == true, self.hafal[tempat] or 0
	if m.waktu - (self.sampaiPada :: number) < (self.aturan.waktuIntip :: number) then
		return
	end
	table.remove(self.daftar, 1)
	self.sampaiPada = nil
	self.hafal[tempat] = (self.hafal[tempat] or 0) + 1
	perintah.periksa = tempat
	if di.tahu then
		perintah.tarik = orang.id
	end
end

function Otak.langkah(self: Otak, m: Masukan): Perintah
	local a = self.aturan
	local awal = self.state
	local utama, terlihat = perbaruiKesadaran(self, m)
	local bunyi = terdengar(self, m)
	if self.lepasSampai then
		local diam = menungguLari(self, m, self.lepasSampai)
		if diam then
			return diam
		end
	end
	local sadar = if utama then self.sadar[utama.id] else 0
	local perintah: Perintah = { state = awal, laju = 0, sadar = sadar, berubah = false }

	if utama and terlihat then
		self.terakhir = utama.posisi
		self.terlihat = m.waktu
		if sadar >= 1 and self.state ~= "kejar" then
			self.sasaran = utama.id
			pindah(self, "kejar", m.waktu)
		elseif sadar >= 0.35 and (santai(self)) then
			pindah(self, "curiga", m.waktu)
		end
	elseif bunyi and self.state ~= "kejar" then
		self.terakhir = bunyi
		if santai(self) then
			pindah(self, "curiga", m.waktu)
		elseif self.state == "cari" and not (self.daftar[1] and self.daftar[1].tahu) then
			pindah(self, "investigasi", m.waktu)
		end
	end

	if self.state == "patroli" then
		local tujuan = self.titik[self.indeks]
		if jarak(m.posisi, tujuan) < SAMPAI then
			self.tunggu = self.tunggu or m.waktu + a.jedaPatroli
			perintah.tatap = tengok(m, self.tunggu :: number)
			if m.waktu >= self.tunggu :: number then
				self.indeks = self.indeks % #self.titik + 1
				self.tunggu = nil
				if #m.pemain > 0 and self.acak() < (a.peluangMendekat or 0) then
					local p = m.pemain[math.min(math.floor(self.acak() * #m.pemain) + 1, #m.pemain)]
					local dekat = titikTerdekat(self, p.posisi)
					if jarak(self.titik[dekat], m.posisi) > SAMPAI then
						self.indeks = dekat
					end
				end
			end
		else
			perintah.tujuan = tujuan
		end
	elseif self.state == "curiga" then
		perintah.tatap = self.terakhir
		if m.waktu - self.sejak > a.waktuCuriga then
			pindah(self, "investigasi", m.waktu)
		end
	end

	if self.state == "investigasi" then
		local tujuan = self.terakhir or m.posisi
		perintah.tujuan, perintah.tatap = tujuan, tujuan
		if jarak(m.posisi, tujuan) < SAMPAI then
			mulaiCari(self, m.waktu, nil)
		end
	elseif self.state == "kejar" then
		local sasaran: Pemain? = nil
		for _, p in m.pemain do
			if p.id == self.sasaran then
				sasaran = p
			end
		end
		if sasaran == nil then
			self.sasaran = nil
			mulaiCari(self, m.waktu, nil)
		elseif sasaran.sembunyi and m.waktu - self.terlihat < a.waktuIngat then
			-- Masuk lemari di depan matanya tidak menolong.
			self.terakhir = self.sembunyi[sasaran.sembunyi] or sasaran.posisi
			mulaiCari(self, m.waktu, sasaran.sembunyi)
		elseif self:melihat(m, sasaran) then
			self.terakhir, self.terlihat = sasaran.posisi, m.waktu
			if m.waktu >= self.butaSampai and jarak(m.posisi, sasaran.posisi) < a.jarakTangkap then
				perintah.tangkap = sasaran.id
			end
		elseif m.waktu - self.terlihat < a.waktuIngat then
			self.terakhir = sasaran.posisi
		elseif jarak(m.posisi, self.terakhir :: vector) < SAMPAI or m.waktu - self.terlihat > a.waktuIngat + 8 then
			mulaiCari(self, m.waktu, nil)
		end
		perintah.tujuan, perintah.tatap = self.terakhir, self.terakhir
	end

	if self.state == "cari" then
		local berikut = self.daftar[1]
		local orang: Pemain? = nil
		if berikut and berikut.tempat and a.waktuIntip then
			for _, p in m.pemain do
				orang = if p.sembunyi == berikut.tempat then p else orang
			end
		end
		local tengahMengintip = orang ~= nil and self.sampaiPada ~= nil
		if berikut == nil or (m.waktu - self.sejak > a.waktuCari and not tengahMengintip) then
			self.sasaran, self.terakhir = nil, nil
			self.indeks = titikTerdekat(self, m.posisi)
			pindah(self, "kembali", m.waktu)
		elseif jarak(m.posisi, berikut.posisi) < SAMPAI then
			self.sampaiPada = self.sampaiPada or m.waktu
			perintah.tujuan = nil
			perintah.tatap = if berikut.tempat then berikut.posisi else tengok(m, self.sampaiPada :: number)
			if orang then
				mengintip(self, m, berikut, orang, perintah)
			elseif m.waktu - (self.sampaiPada :: number) >= a.waktuPeriksa then
				table.remove(self.daftar, 1)
				self.sampaiPada = nil
				perintah.periksa = berikut.tempat
				for _, p in m.pemain do
					if berikut.tempat and p.sembunyi == berikut.tempat then
						perintah.tangkap = p.id
					end
				end
			end
		else
			self.sampaiPada = nil
			perintah.tujuan, perintah.tatap = berikut.posisi, berikut.posisi
		end
	end

	if self.state == "kembali" then
		local tujuan = self.titik[self.indeks]
		perintah.tujuan = tujuan
		if jarak(m.posisi, tujuan) < SAMPAI then
			pindah(self, "patroli", m.waktu)
		end
	end

	perintah.state = self.state
	perintah.laju = if perintah.tujuan then a.laju[self.state] else 0
	perintah.berubah = self.state ~= awal
	return perintah
end

return Otak
