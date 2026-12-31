--!strict
--[[
	Ketukan mentah -> pola. "tok tok, tok" = kelompok {2, 1}.
	Murni: waktu selalu diberikan pemanggil, jadi bisa diuji tanpa Studio.
]]

export type Aturan = {
	jedaKelompok: number,
	jedaSelesai: number,
	titir: number,
	jedaMinimum: number,
	maksimumKetukan: number,
}

export type Pola = {
	kelompok: { number },
	-- Jeda asli antar ketukan. Peniru memutar ulang ini, lengkap dengan ragu-ragumu.
	jeda: { number },
	titir: boolean,
}

local Irama = {}
Irama.__index = Irama

export type Irama = typeof(setmetatable({} :: { aturan: Aturan, waktu: { number } }, Irama))

function Irama.new(aturan: Aturan): Irama
	return setmetatable({ aturan = aturan, waktu = {} }, Irama)
end

function Irama.kunci(kelompok: { number }): string
	return table.concat(kelompok, "-")
end

function Irama.urai(waktu: { number }, aturan: Aturan): Pola
	local kelompok, jeda = { 1 }, {}
	local terpanjang = 1
	for i = 2, #waktu do
		local selisih = waktu[i] - waktu[i - 1]
		table.insert(jeda, selisih)
		if selisih <= aturan.jedaKelompok then
			kelompok[#kelompok] += 1
		else
			table.insert(kelompok, 1)
		end
		terpanjang = math.max(terpanjang, kelompok[#kelompok])
	end
	return { kelompok = kelompok, jeda = jeda, titir = terpanjang >= aturan.titir }
end

-- true kalau ketukan diterima.
function Irama.ketuk(self: Irama, now: number): boolean
	local terakhir = self.waktu[#self.waktu]
	if terakhir and now - terakhir < self.aturan.jedaMinimum then
		return false
	end
	if #self.waktu >= self.aturan.maksimumKetukan then
		return false
	end
	table.insert(self.waktu, now)
	return true
end

-- Pola yang sudah selesai, atau nil kalau pemain masih mengetuk. Titir selesai seketika.
function Irama.ambil(self: Irama, now: number): Pola?
	local jumlah = #self.waktu
	if jumlah == 0 then
		return nil
	end
	local pola = Irama.urai(self.waktu, self.aturan)
	if pola.titir or now - self.waktu[jumlah] >= self.aturan.jedaSelesai then
		self.waktu = {}
		return pola
	end
	return nil
end

function Irama.kosongkan(self: Irama)
	self.waktu = {}
end

return Irama
