--!strict
--[[
	Dua kunci yang jawabannya lain tiap ronde, jadi tidak bisa disalin dari video orang. Murni: pengacaknya dari luar.
	  gembok: tiga angka berbeda, ditemukan di dunia, urutannya ditandai titik
	  panel:  enam sakelar dengan beban berbeda; tepat SATU susunan yang jumlahnya pas
]]

export type Panel = { ampere: { number }, butuh: number }

local Sandi = {}

local ANGKA = { 1, 2, 3, 4, 5, 6, 7, 8, 9 }
local AMPERE = { 2, 3, 4, 5, 6, 7, 8, 9, 11, 13 }

local function ambilAcak(dari: { number }, n: number, acak: () -> number): { number }
	local sisa, hasil = table.clone(dari), {}
	for _ = 1, n do
		local i = math.min(math.floor(acak() * #sisa) + 1, #sisa)
		table.insert(hasil, table.remove(sisa, i) :: number)
	end
	return hasil
end

function Sandi.gembok(acak: () -> number): { number }
	return ambilAcak(ANGKA, 3, acak)
end

-- Klien mengirim satu bilangan, misalnya 482.
function Sandi.bilangan(angka: { number }): number
	return angka[1] * 100 + angka[2] * 10 + angka[3]
end

-- `nyala` adalah bitmask: sakelar ke-1 = 1, ke-2 = 2, ke-3 = 4, dan seterusnya.
function Sandi.beban(panel: Panel, nyala: number): number
	local n = 0
	for i, a in panel.ampere do
		if bit32.btest(nyala, bit32.lshift(1, i - 1)) then
			n += a
		end
	end
	return n
end

function Sandi.jawaban(panel: Panel): { number }
	local hasil = {}
	for nyala = 0, bit32.lshift(1, #panel.ampere) - 1 do
		if Sandi.beban(panel, nyala) == panel.butuh then
			table.insert(hasil, nyala)
		end
	end
	return hasil
end

function Sandi.panel(acak: () -> number): Panel
	for _ = 1, 200 do
		local p: Panel = { ampere = ambilAcak(AMPERE, 6, acak), butuh = 0 }
		p.butuh = p.ampere[1] + p.ampere[2] + p.ampere[3]
		if #Sandi.jawaban(p) == 1 then
			-- Jawabannya jangan selalu tiga sakelar pertama.
			p.ampere = ambilAcak(p.ampere, 6, acak)
			return p
		end
	end
	return { ampere = { 13, 2, 7, 3, 11, 4 }, butuh = 27 } -- 13 + 3 + 11
end

return Sandi
