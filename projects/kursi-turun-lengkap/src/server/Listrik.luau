--!strict
--[[
	Lampu ruangan yang padam sendiri. Murni: waktu, letak pemain, dan pengacak datang dari luar; hasilnya nama
	ruangan yang harus padam.

	Dua sebab, dan yang pertama adalah petunjuk: ruangan yang dilewati Bu Sekar sering menjadi gelap, jadi lampu
	yang mati di ujung koridor berarti ia baru lewat situ. Sisanya memang listrik tua.
]]

export type Aturan = {
	sela: { number }, -- detik antara dua lampu tua yang padam
	jarak: number, -- hanya di sekitar pemain; yang tidak terlihat tidak ada gunanya
	jeda: number, -- paling cepat, apa pun sebabnya
	peluangHantu: number, -- tiap kali ia masuk ruangan yang terang
	awalGelap: number, -- bagian ruangan yang gelap saat malam dimulai
	terang: { string }, -- yang selalu menyala saat malam dimulai
	macet: number, -- peluang sakelar perlu ditekan dua kali
}

local Listrik = {}
Listrik.__index = Listrik

export type Listrik = typeof(setmetatable(
	{} :: {
		aturan: Aturan,
		tempat: { [string]: vector },
		urut: { string },
		nyala: (string) -> boolean,
		acak: () -> number,
		lagi: number?,
		terakhir: number,
		ruangHantu: string?,
	},
	Listrik
))

function Listrik.new(
	aturan: Aturan,
	tempat: { [string]: vector },
	nyala: (string) -> boolean,
	acak: () -> number
): Listrik
	local urut: { string } = {}
	for nama in tempat do
		table.insert(urut, nama)
	end
	table.sort(urut)
	return setmetatable({
		aturan = aturan,
		tempat = tempat,
		urut = urut,
		nyala = nyala,
		acak = acak,
		lagi = nil,
		terakhir = -math.huge,
		ruangHantu = nil,
	}, Listrik)
end

-- Ruangan yang sudah gelap sebelum siapa pun masuk.
function Listrik.awal(self: Listrik): { string }
	local daftar: { string } = {}
	for _, nama in self.urut do
		if not table.find(self.aturan.terang, nama) and self.acak() < self.aturan.awalGelap then
			table.insert(daftar, nama)
		end
	end
	return daftar
end

function Listrik.langkah(self: Listrik, waktu: number, pemain: { vector }, ruangHantu: string?, sibuk: boolean): string?
	local a = self.aturan
	local masuk = ruangHantu ~= self.ruangHantu
	self.ruangHantu = ruangHantu
	local lagi = self.lagi or waktu + a.sela[1]
	self.lagi = lagi
	if sibuk or waktu - self.terakhir < a.jeda then
		return nil
	end
	if masuk and ruangHantu and self.tempat[ruangHantu] and self.nyala(ruangHantu) and self.acak() < a.peluangHantu then
		self.terakhir = waktu
		return ruangHantu
	end
	if waktu < lagi then
		return nil
	end
	self.lagi = waktu + a.sela[1] + (a.sela[2] - a.sela[1]) * self.acak()
	local calon: { string } = {}
	for _, nama in self.urut do
		local di = self.tempat[nama]
		for _, p in pemain do
			if self.nyala(nama) and vector.magnitude(vector.create(di.x - p.x, 0, di.z - p.z)) < a.jarak then
				table.insert(calon, nama)
				break
			end
		end
	end
	if #calon == 0 then
		return nil
	end
	self.terakhir = waktu
	return calon[math.min(math.floor(self.acak() * #calon) + 1, #calon)]
end

return Listrik
