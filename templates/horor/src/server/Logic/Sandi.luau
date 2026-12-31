--!strict
-- Sandi malam ini: enam pola unik, dari yang pendek ke yang panjang.

local Irama = require("./Irama")

local Sandi = {}

local KUMPULAN: { { number } } = {
	{ 2 },
	{ 3 },
	{ 1, 1 },
	{ 1, 2 },
	{ 2, 1 },
	{ 1, 3 },
	{ 3, 1 },
	{ 2, 2 },
	{ 1, 1, 1 },
	{ 2, 3 },
	{ 3, 2 },
	{ 1, 1, 2 },
	{ 1, 2, 1 },
	{ 2, 1, 1 },
	{ 3, 3 },
	{ 1, 2, 2 },
	{ 2, 1, 2 },
	{ 2, 2, 1 },
}

local function jumlah(kelompok: { number }): number
	local total = 0
	for _, n in kelompok do
		total += n
	end
	return total + #kelompok * 0.5
end

function Sandi.buat(banyak: number, acak: () -> number): { { number } }
	local sisa = table.clone(KUMPULAN)
	local hasil = {}
	for _ = 1, banyak do
		table.insert(hasil, table.remove(sisa, math.min(#sisa, 1 + math.floor(acak() * #sisa))) :: { number })
	end
	table.sort(hasil, function(a, b)
		local ja, jb = jumlah(a), jumlah(b)
		if ja ~= jb then
			return ja < jb
		end
		return Irama.kunci(a) < Irama.kunci(b)
	end)
	return hasil
end

-- Pola yang hampir benar: satu kelompok kelebihan atau kekurangan satu ketukan.
function Sandi.melenceng(kelompok: { number }, acak: () -> number): { number }
	local salinan = table.clone(kelompok)
	local i = math.min(#salinan, 1 + math.floor(acak() * #salinan))
	salinan[i] += if salinan[i] > 1 and acak() < 0.5 then -1 else 1
	return salinan
end

-- Jeda antar ketukan untuk memainkan sebuah pola.
function Sandi.jeda(kelompok: { number }, dalam: number, antar: number): { number }
	local hasil = {}
	for i, n in kelompok do
		if i > 1 then
			table.insert(hasil, antar)
		end
		for _ = 2, n do
			table.insert(hasil, dalam)
		end
	end
	return hasil
end

return Sandi
