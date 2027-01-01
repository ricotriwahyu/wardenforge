--!strict
-- Tenaga lari dan baterai senter satu pemain. Murni: tests/ memakai angka yang sama dengan server.

export type Aturan = {
	tenaga: number, -- detik lari dari penuh
	pulih: number, -- detik tenaga yang kembali tiap detik
	jedaPulih: number, -- detik sesudah berhenti lari sebelum mulai pulih
	bisaLagi: number, -- 0..1: sesudah habis, baru boleh lari lagi di atas ini
	baterai: number, -- detik senter menyala dari penuh
}

local Bekal = {}
Bekal.__index = Bekal

export type Bekal = typeof(setmetatable(
	{} :: { aturan: Aturan, tenaga: number, baterai: number, lelah: boolean, diam: number },
	Bekal
))

function Bekal.new(aturan: Aturan): Bekal
	return setmetatable({ aturan = aturan, tenaga = 1, baterai = 1, lelah = false, diam = math.huge }, Bekal)
end

-- true kalau sekarang boleh berlari.
function Bekal.langkah(self: Bekal, dt: number, ingin: boolean, bergerak: boolean, senter: boolean): boolean
	local a = self.aturan
	local berlari = ingin and bergerak and not self.lelah and self.tenaga > 0
	if berlari then
		self.diam = 0
		self.tenaga = math.max(0, self.tenaga - dt / a.tenaga)
		self.lelah = self.tenaga <= 0
	else
		self.diam += dt
		if self.diam > a.jedaPulih then
			self.tenaga = math.min(1, self.tenaga + dt * a.pulih / a.tenaga)
		end
		if self.tenaga >= a.bisaLagi then
			self.lelah = false
		end
	end
	if senter then
		self.baterai = math.max(0, self.baterai - dt / a.baterai)
	end
	return ingin and not self.lelah and self.tenaga > 0
end

function Bekal.isi(self: Bekal, sebanyak: number): boolean
	if self.baterai > 0.95 then
		return false
	end
	self.baterai = math.min(1, self.baterai + sebanyak)
	return true
end

return Bekal
