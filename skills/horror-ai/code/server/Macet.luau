--!strict
-- Ingin bergerak tapi tidak berpindah = macet. Tiap pengulangan memberi obat yang lebih kuat.

export type Obat = "lompat" | "jalurBaru" | "menyerah"

local Macet = {}
Macet.__index = Macet

export type Macet = typeof(setmetatable({} :: { sejak: number, posisi: vector?, kali: number, total: number }, Macet))

local JENDELA = 1.1
local PINDAH = 1.2

function Macet.new(): Macet
	return setmetatable({ sejak = 0, posisi = nil, kali = 0, total = 0 }, Macet)
end

function Macet.langkah(self: Macet, waktu: number, posisi: vector, inginGerak: boolean): Obat?
	local lama = self.posisi
	if not inginGerak or lama == nil then
		self.posisi, self.sejak = posisi, waktu
		self.kali = if inginGerak then self.kali else 0
		return nil
	end
	-- Mendatar saja: lompatan di tempat bukan kemajuan, dan pernah membuat hitungannya kembali ke nol terus.
	local geser = posisi - lama
	if vector.magnitude(vector.create(geser.x, 0, geser.z)) > PINDAH then
		self.posisi, self.sejak, self.kali = posisi, waktu, 0
		return nil
	end
	if waktu - self.sejak < JENDELA then
		return nil
	end
	self.sejak = waktu
	self.kali += 1
	self.total += 1
	if self.kali == 1 then
		return "lompat"
	elseif self.kali == 2 then
		return "jalurBaru"
	end
	self.kali = 0
	return "menyerah"
end

return Macet
