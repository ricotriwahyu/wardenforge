--!strict
--[[
	Regu di halaman depan: siapa berdiri di lingkaran mana, siapa yang sudah siap, dan kapan berangkat.
	Murni: waktu datang dari luar. Keluar lingkaran membatalkan siapnya, dan satu orang yang belum siap
	menghentikan hitungan untuk semua.
]]

export type Keadaan = { jumlah: number, siap: number, sisa: number? }

local Regu = {}
Regu.__index = Regu

export type Regu = typeof(setmetatable(
	{} :: {
		maks: number,
		hitung: number,
		di: { [number]: number }, -- id pemain -> lingkaran
		sudahSiap: { [number]: boolean },
		berangkat: { [number]: number }, -- lingkaran -> jam berangkat
	},
	Regu
))

function Regu.new(maks: number, hitung: number): Regu
	return setmetatable({ maks = maks, hitung = hitung, di = {}, sudahSiap = {}, berangkat = {} }, Regu)
end

function Regu.baca(self: Regu, lingkaran: number, waktu: number): Keadaan
	local jumlah, siap = 0, 0
	for id, n in self.di do
		if n == lingkaran then
			jumlah += 1
			siap += if self.sudahSiap[id] then 1 else 0
		end
	end
	local jam = self.berangkat[lingkaran]
	return { jumlah = jumlah, siap = siap, sisa = if jam then math.max(0, jam - waktu) else nil }
end

-- false = lingkarannya penuh; ia dianggap di luar.
function Regu.pindah(self: Regu, id: number, lingkaran: number?): boolean
	if self.di[id] == lingkaran then
		return true
	end
	self.di[id], self.sudahSiap[id] = nil, nil
	if lingkaran == nil then
		return true
	end
	if self:baca(lingkaran, 0).jumlah >= self.maks then
		return false
	end
	self.di[id] = lingkaran
	return true
end

function Regu.siap(self: Regu, id: number, ya: boolean)
	if self.di[id] then
		self.sudahSiap[id] = if ya then true else nil
	end
end

-- Regu yang hitungannya habis, beserta anggotanya; mereka dikeluarkan dari lingkarannya.
function Regu.langkah(self: Regu, waktu: number): { { number } }
	local ada: { [number]: { number } } = {}
	for id, n in self.di do
		ada[n] = ada[n] or {}
		table.insert(ada[n], id)
	end
	for n in self.berangkat do
		if not ada[n] then
			self.berangkat[n] = nil
		end
	end
	local pergi = {}
	for n, anggota in ada do
		local semua = true
		for _, id in anggota do
			semua = semua and self.sudahSiap[id] == true
		end
		if not semua then
			self.berangkat[n] = nil
		elseif not self.berangkat[n] then
			self.berangkat[n] = waktu + self.hitung
		elseif waktu >= self.berangkat[n] then
			table.sort(anggota)
			table.insert(pergi, anggota)
			self.berangkat[n] = nil
			for _, id in anggota do
				self:pindah(id, nil)
			end
		end
	end
	return pergi
end

return Regu
