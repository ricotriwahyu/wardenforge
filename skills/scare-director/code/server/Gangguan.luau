--!strict
--[[
	Suara dan kejadian lingkungan: anjing jauh, teriakan di kebun, semak bergerak, barang jatuh. Murni: waktu, letak
	pemain, dan pengacak datang dari luar. Diputuskan server, jadi semua pemain bisa saling bertanya "dengar itu?".

	Bedanya dari Sutradara: ini milik tempatnya, bukan untuk satu pemain, dan tidak pernah berupa penampakan.
	Diam saat ada yang dikejar: di situ hanya suara monster yang penting.
]]

export type Sumber = {
	id: string,
	bunyi: { string },
	tempat: { vector }?, -- kosong = pelaksananya yang mencari tempat (barang jatuh)
	jarak: { number }, -- { min, max } stud dari pemain yang dipilih
	jeda: number, -- detik sebelum jenis yang sama boleh terulang
	bobot: number?,
}
export type Aturan = { sela: { number }, awal: number }
export type Kejadian = { id: string, bunyi: string, posisi: vector?, dekat: vector }

local Gangguan = {}
Gangguan.__index = Gangguan

export type Gangguan = typeof(setmetatable(
	{} :: {
		aturan: Aturan,
		sumber: { Sumber },
		acak: () -> number,
		lagi: number?,
		terakhir: { [string]: number },
		sebelumnya: string?,
	},
	Gangguan
))

function Gangguan.new(aturan: Aturan, sumber: { Sumber }, acak: () -> number): Gangguan
	return setmetatable(
		{ aturan = aturan, sumber = sumber, acak = acak, lagi = nil, terakhir = {}, sebelumnya = nil },
		Gangguan
	)
end

local function salahSatu<T>(self: Gangguan, daftar: { T }): T
	return daftar[math.min(math.floor(self.acak() * #daftar) + 1, #daftar)]
end

local function tempatPas(self: Gangguan, s: Sumber, dekat: vector): vector?
	local pas = {}
	for _, t in s.tempat or {} do
		local d = vector.magnitude(vector.create(t.x - dekat.x, 0, t.z - dekat.z))
		if d >= s.jarak[1] and d <= s.jarak[2] then
			table.insert(pas, t)
		end
	end
	return if #pas > 0 then salahSatu(self, pas) else nil
end

function Gangguan.langkah(self: Gangguan, waktu: number, pemain: { vector }, sibuk: boolean): Kejadian?
	local r = self.aturan.sela
	local lagi = self.lagi or waktu + self.aturan.awal
	self.lagi = lagi
	if sibuk then
		-- Sesudah kejaran, sunyi dulu.
		self.lagi = math.max(lagi, waktu + r[1])
		return nil
	end
	if waktu < lagi or #pemain == 0 then
		return nil
	end
	self.lagi = waktu + r[1] + (r[2] - r[1]) * self.acak()
	local dekat = salahSatu(self, pemain)
	local calon: { { s: Sumber, posisi: vector? } } = {}
	local total = 0
	for _, s in self.sumber do
		local lalu = self.terakhir[s.id]
		if s.id ~= self.sebelumnya and (not lalu or waktu - lalu >= s.jeda) then
			local posisi = tempatPas(self, s, dekat)
			if posisi or not s.tempat then
				table.insert(calon, { s = s, posisi = posisi })
				total += s.bobot or 1
			end
		end
	end
	local n = self.acak() * total
	for _, c in calon do
		n -= c.s.bobot or 1
		if n <= 0 then
			self.terakhir[c.s.id], self.sebelumnya = waktu, c.s.id
			return { id = c.s.id, bunyi = salahSatu(self, c.s.bunyi), posisi = c.posisi, dekat = dekat }
		end
	end
	return nil
end

return Gangguan
