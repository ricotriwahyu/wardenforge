--!strict
--[[
	Peniru tidak mengejar: ia menapaki jejakmu sekian detik kemudian.
	Tanpa pathfinding, tak pernah menembus tembok, dan berdiri diam = membiarkannya tiba.
]]

export type Aturan = {
	jarakWaktu: { number },
	lajuKejar: number,
	radiusTangkap: number,
	jarakMuncul: number,
}

type Titik = { t: number, p: vector }

local Jejak = {}
Jejak.__index = Jejak

export type Jejak = typeof(setmetatable(
	{} :: { aturan: Aturan, titik: { Titik }, tertinggal: number?, diamSampai: number },
	Jejak
))

local SIMPAN = 60

function Jejak.new(aturan: Aturan): Jejak
	return setmetatable({ aturan = aturan, titik = {}, tertinggal = nil, diamSampai = 0 }, Jejak)
end

function Jejak.catat(self: Jejak, now: number, p: vector)
	table.insert(self.titik, { t = now, p = p })
	while self.titik[1] and self.titik[1].t < now - SIMPAN do
		table.remove(self.titik, 1)
	end
end

function Jejak.pada(self: Jejak, waktu: number): vector?
	local titik = self.titik
	if #titik == 0 or waktu < titik[1].t then
		return nil
	end
	local low, high = 1, #titik
	while low < high do
		local mid = (low + high + 1) // 2
		if titik[mid].t <= waktu then
			low = mid
		else
			high = mid - 1
		end
	end
	local a, b = titik[low], titik[low + 1]
	if not b then
		return a.p
	end
	return a.p + (b.p - a.p) * math.clamp((waktu - a.t) / (b.t - a.t), 0, 1)
end

-- Hilang dulu; jejak lama dipertahankan kecuali `lupakan` (misalnya setelah teleport).
function Jejak.redakan(self: Jejak, sampai: number, lupakan: boolean)
	self.tertinggal = nil
	self.diamSampai = sampai
	if lupakan then
		self.titik = {}
	end
end

--[[
	Posisi peniru saat ini, atau nil kalau ia tidak ada.
	Nilai kedua: true kalau ia menyentuh pemain.
]]
function Jejak.langkah(self: Jejak, now: number, dt: number, tingkat: number): (vector?, boolean)
	local sasaran = self.aturan.jarakWaktu[tingkat]
	local pemain = self.titik[#self.titik]
	if sasaran == nil or now < self.diamSampai or pemain == nil then
		self.tertinggal = nil
		return nil, false
	end

	local tertinggal = self.tertinggal
	if tertinggal == nil then
		local calon = self:pada(now - sasaran)
		if calon == nil or vector.magnitude(calon - pemain.p) < self.aturan.jarakMuncul then
			return nil, false
		end
		tertinggal = sasaran
	else
		local beda = sasaran - tertinggal
		local laju = self.aturan.lajuKejar * dt
		tertinggal += math.clamp(beda, -laju, laju)
	end
	self.tertinggal = tertinggal

	local posisi = self:pada(now - (tertinggal :: number))
	if posisi == nil then
		return nil, false
	end
	return posisi, vector.magnitude(posisi - pemain.p) < self.aturan.radiusTangkap
end

return Jejak
