--!strict
--[[
	Cara hantu bergerak: berjalan, merangkak, tiarap, atau melayang. Murni. Lajunya tidak berubah, hanya rupanya,
	jadi keseimbangan kejar-kejarannya tetap. Diputuskan server supaya semua pemain melihat yang sama.
]]

export type Nama = "jalan" | "rangkak" | "tiarap" | "terbang"
export type Aturan = {
	lama: { number }, -- detik sebelum boleh berganti di state yang sama { min, max }
	peluang: { [string]: { [string]: number } }, -- state -> gaya -> bobot; state lain meneruskan gaya sebelumnya
}

local Gaya = {}
Gaya.__index = Gaya

local URUT: { Nama } = { "jalan", "rangkak", "tiarap", "terbang" }

export type Gaya = typeof(setmetatable(
	{} :: { aturan: Aturan, acak: () -> number, kini: Nama, state: string, lagi: number },
	Gaya
))

function Gaya.new(aturan: Aturan, acak: () -> number): Gaya
	return setmetatable({ aturan = aturan, acak = acak, kini = "jalan" :: Nama, state = "", lagi = 0 }, Gaya)
end

-- `tegak`: sedang menangis atau mengintip lemari; keduanya punya sikap sendiri.
function Gaya.langkah(self: Gaya, waktu: number, state: string, tegak: boolean): Nama
	if tegak then
		self.kini, self.lagi = "jalan", waktu + 2
		return self.kini
	end
	local bobot = self.aturan.peluang[state]
	if not bobot or (state == self.state and waktu < self.lagi) then
		return self.kini
	end
	self.state = state
	self.lagi = waktu + self.aturan.lama[1] + (self.aturan.lama[2] - self.aturan.lama[1]) * self.acak()
	local jumlah = 0
	for nama, n in bobot do
		-- Yang baru saja dilihat jarang terulang.
		jumlah += if nama == self.kini then n * 0.4 else n
	end
	local x = self.acak() * jumlah
	for _, nama in URUT do
		local n = bobot[nama] or 0
		x -= if nama == self.kini then n * 0.4 else n
		if n > 0 and x <= 0 then
			self.kini = nama
			break
		end
	end
	return self.kini
end

return Gaya
