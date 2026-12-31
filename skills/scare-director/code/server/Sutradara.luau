--!strict
--[[
	Kapan menakuti, dan kapan diam. Murni: waktu, posisi, dan pengacak datang dari luar.
	Tiap pemain punya iramanya sendiri: tenang -> naik -> puncak -> lega -> tenang.
	Penampakan hanya boleh keluar di fase naik, dan tidak pernah saat ia sedang dikejar.
]]

export type Kelas = "halus" | "sedang" | "besar"
export type Fase = "tenang" | "naik" | "puncak" | "lega"

export type Adegan = {
	id: string,
	kelas: Kelas,
	zona: { string }?, -- tanpa zona = di mana saja
	progresMin: number?,
	progresMax: number?,
	jeda: number, -- detik sebelum adegan yang sama boleh terulang untuk pemain itu
	sekali: boolean?, -- sekali seumur ronde
	bobot: number?,
}

export type Aturan = {
	tenang: { number }, -- { min, max } detik tanpa apa-apa
	naik: { number }, -- { min, max } detik menunggu tempat yang pas
	lega: number, -- detik aman setelah puncak
	legaKejar: number, -- detik aman setelah lolos dari kejaran
	jedaServer: number, -- jarak antar penampakan bagi SEMUA pemain
	halusSebelumBesar: number,
}

export type Pemain = { id: number, zona: string, progres: number, dikejar: boolean, aman: boolean? }
export type Kejadian = { pemain: number, adegan: string, kelas: Kelas }

type Catatan = {
	fase: Fase,
	sampai: number,
	terakhir: { [string]: number },
	sebelumnya: string?,
	halus: number,
	dikejar: boolean,
}

local Sutradara = {}
Sutradara.__index = Sutradara

export type Sutradara = typeof(setmetatable(
	{} :: {
		aturan: Aturan,
		adegan: { Adegan },
		acak: () -> number,
		catatan: { [number]: Catatan },
		terakhir: number,
	},
	Sutradara
))

local function antara(self: Sutradara, rentang: { number }): number
	return rentang[1] + (rentang[2] - rentang[1]) * self.acak()
end

function Sutradara.new(aturan: Aturan, adegan: { Adegan }, acak: () -> number): Sutradara
	local id: { [string]: boolean } = {}
	for _, a in adegan do
		assert(not id[a.id], `adegan "{a.id}" ditulis dua kali`)
		id[a.id] = true
	end
	return setmetatable(
		{ aturan = aturan, adegan = adegan, acak = acak, catatan = {}, terakhir = -math.huge },
		Sutradara
	)
end

local function boleh(self: Sutradara, a: Adegan, p: Pemain, c: Catatan, waktu: number): boolean
	if a.zona and not table.find(a.zona, p.zona) then
		return false
	end
	if p.progres < (a.progresMin or 0) or p.progres > (a.progresMax or 1) then
		return false
	end
	local lalu = c.terakhir[a.id]
	if lalu and (a.sekali or waktu - lalu < a.jeda) then
		return false
	end
	if a.id == c.sebelumnya then
		return false
	end
	-- Kejutan besar harus diperoleh dari yang halus dulu.
	return a.kelas ~= "besar" or c.halus >= self.aturan.halusSebelumBesar
end

local function pilih(self: Sutradara, calon: { Adegan }): Adegan?
	local total = 0
	for _, a in calon do
		total += a.bobot or 1
	end
	local n = self.acak() * total
	for _, a in calon do
		n -= a.bobot or 1
		if n <= 0 then
			return a
		end
	end
	return calon[#calon]
end

function Sutradara.fase(self: Sutradara, id: number): Fase
	local c = self.catatan[id]
	return if c then c.fase else "tenang"
end

function Sutradara.keluar(self: Sutradara, id: number)
	self.catatan[id] = nil
end

function Sutradara.langkah(self: Sutradara, waktu: number, pemain: { Pemain }): { Kejadian }
	local kejadian: { Kejadian } = {}
	for _, p in pemain do
		local c: Catatan = self.catatan[p.id]
			or {
				fase = "tenang",
				sampai = waktu + antara(self, self.aturan.tenang),
				terakhir = {},
				sebelumnya = nil,
				halus = 0,
				dikejar = false,
			}
		self.catatan[p.id] = c
		if p.dikejar then
			c.dikejar = true
			continue
		elseif c.dikejar then
			-- Kejaran adalah puncaknya sendiri.
			c.dikejar = false
			c.fase, c.sampai = "lega", waktu + self.aturan.legaKejar
		end
		if c.fase == "naik" then
			if waktu >= c.sampai then
				-- Tidak ada tempat yang pas: lewati saja daripada memaksa.
				c.fase, c.sampai = "tenang", waktu + antara(self, self.aturan.tenang) / 2
			elseif not p.aman and waktu - self.terakhir >= self.aturan.jedaServer then
				local calon = {}
				for _, a in self.adegan do
					if boleh(self, a, p, c, waktu) then
						table.insert(calon, a)
					end
				end
				local a = pilih(self, calon)
				if a then
					table.insert(kejadian, { pemain = p.id, adegan = a.id, kelas = a.kelas })
					c.terakhir[a.id], c.sebelumnya = waktu, a.id
					c.halus = if a.kelas == "besar" then 0 else c.halus + 1
					c.fase = "puncak"
					c.sampai = waktu + (if a.kelas == "besar" then 4 else 2)
					self.terakhir = waktu
				end
			end
		elseif waktu >= c.sampai then
			if c.fase == "tenang" then
				c.fase, c.sampai = "naik", waktu + antara(self, self.aturan.naik)
			elseif c.fase == "puncak" then
				c.fase, c.sampai = "lega", waktu + self.aturan.lega
			else
				c.fase, c.sampai = "tenang", waktu + antara(self, self.aturan.tenang)
			end
		end
	end
	return kejadian
end

return Sutradara
