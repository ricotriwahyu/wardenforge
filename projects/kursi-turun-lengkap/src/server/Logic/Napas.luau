--!strict
--[[
	Napas di tempat sembunyi. Murni. Bersembunyi itu menahan napas: ada batasnya, dan sesudah keluar harus
	pulih dulu sebelum bisa masuk lagi. Batasnya selalu lebih lama dari waktu monster mencari (dijaga tes).
]]

export type Aturan = {
	tahan: number, -- detik sampai habis
	panik: number, -- pengali kalau monster ada di dekatnya
	pulih: number, -- detik dari kosong sampai penuh
	bisaMasuk: number, -- 0..1 paling sedikit untuk masuk lagi
}

local Napas = {}
Napas.__index = Napas

export type Napas = typeof(setmetatable({} :: { aturan: Aturan, isi: number }, Napas))

function Napas.new(aturan: Aturan): Napas
	return setmetatable({ aturan = aturan, isi = 1 }, Napas)
end

function Napas.bisaMasuk(self: Napas): boolean
	return self.isi >= self.aturan.bisaMasuk
end

-- Mengembalikan true tepat saat napasnya habis: ia harus keluar.
function Napas.langkah(self: Napas, dt: number, sembunyi: boolean, dekat: boolean): boolean
	local a = self.aturan
	if not sembunyi then
		self.isi = math.min(1, self.isi + dt / a.pulih)
		return false
	end
	local tadi = self.isi
	self.isi = math.max(0, tadi - dt / a.tahan * (if dekat then a.panik else 1))
	return tadi > 0 and self.isi == 0
end

return Napas
