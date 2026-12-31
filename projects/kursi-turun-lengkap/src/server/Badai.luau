--!strict
--[[
	Kapan petir menyambar dan sejauh apa. Murni: waktu dan pengacak dari luar. Diputuskan server, supaya semua
	pemain melihat kilat yang sama dan gunturnya menutup langkah semua orang pada saat yang sama.

	Makin deras hujannya, makin sering dan makin dekat. Saat `tahan` (kursi sedang bergeser, orang harus
	mendengarkan) tidak ada petir sama sekali.
]]

export type Aturan = {
	sela: { number }, -- detik antar petir saat paling deras { min, max }
	selaTenang: { number }, -- saat baru gerimis
	dekat: number, -- peluang petir dekat saat paling deras
	jedaDekat: number, -- detik paling sedikit antar petir dekat
}
export type Petir = { jarak: number, arah: number } -- jarak 0 = di atas sekolah, 1 = di kejauhan; arah radian

local Badai = {}
Badai.__index = Badai

export type Badai = typeof(setmetatable(
	{} :: { aturan: Aturan, acak: () -> number, lagi: number?, dekatLagi: number },
	Badai
))

function Badai.new(aturan: Aturan, acak: () -> number): Badai
	return setmetatable({ aturan = aturan, acak = acak, lagi = nil, dekatLagi = 0 }, Badai)
end

function Badai.langkah(self: Badai, waktu: number, deras: number, tahan: boolean): Petir?
	local a = self.aturan
	local function berikut(): number
		local min = a.selaTenang[1] + (a.sela[1] - a.selaTenang[1]) * deras
		local max = a.selaTenang[2] + (a.sela[2] - a.selaTenang[2]) * deras
		return waktu + min + (max - min) * self.acak()
	end
	local lagi = self.lagi or berikut()
	self.lagi = lagi
	if deras <= 0 or waktu < lagi then
		return nil
	end
	if tahan then
		self.lagi = waktu + 3
		return nil
	end
	self.lagi = berikut()
	local arah = self.acak() * math.pi * 2
	if waktu >= self.dekatLagi and self.acak() < a.dekat * deras then
		self.dekatLagi = waktu + a.jedaDekat
		return { jarak = self.acak() * 0.25, arah = arah }
	end
	return { jarak = 0.5 + self.acak() * 0.5, arah = arah }
end

return Badai
