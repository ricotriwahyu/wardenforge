--!strict
--[[
	Siapa yang ikut, hidup, mati, atau pergi, dan kapan ronde berakhir. Murni.
	  menunggu -> hidup -> mati -> hidup ... -> gugur (nyawa habis)
	Ditarik keluar dari tempat sembunyi = sekarat: masih hidup, tapi yang berikutnya mematikan. Reda sendiri.
	Yang keluar dihapus; kalau tidak ada lagi yang bisa bermain, ronde berakhir.
]]

export type Status = "menunggu" | "hidup" | "mati" | "gugur"
export type Aturan = { nyawa: number, jedaHidup: number, sekarat: number?, tungguGugur: number? }
export type Kejadian =
	{ jenis: "hidupkan", id: number }
	| { jenis: "gugur", id: number }
	| { jenis: "kalah" }
	| { jenis: "kosong" }

type Data = { status: Status, nyawa: number, hidupPada: number, sembunyi: string?, sekaratSampai: number? }

local Peserta = {}
Peserta.__index = Peserta

export type Peserta = typeof(setmetatable(
	{} :: { aturan: Aturan, data: { [number]: Data }, berjalan: boolean, pernah: boolean, gugurSejak: number? },
	Peserta
))

function Peserta.new(aturan: Aturan): Peserta
	return setmetatable({ aturan = aturan, data = {}, berjalan = true, pernah = false, gugurSejak = nil }, Peserta)
end

-- Dipanggil saat perangkatnya benar-benar siap, bukan saat PlayerAdded.
function Peserta.masuk(self: Peserta, id: number, waktu: number)
	if not self.data[id] and self.berjalan then
		self.data[id] = { status = "menunggu", nyawa = self.aturan.nyawa, hidupPada = waktu, sembunyi = nil }
		self.pernah = true
	end
end

function Peserta.keluar(self: Peserta, id: number)
	self.data[id] = nil
end

function Peserta.hidup(self: Peserta, id: number): boolean
	local d = self.data[id]
	return d ~= nil and d.status == "hidup"
end

-- Sisa sekarat, 1 (baru saja) sampai 0 (sudah reda).
function Peserta.sekarat(self: Peserta, id: number, waktu: number): number
	local d = self.data[id]
	local lama = self.aturan.sekarat or 0
	if not d or d.status ~= "hidup" or not d.sekaratSampai or lama <= 0 then
		return 0
	end
	return math.clamp((d.sekaratSampai - waktu) / lama, 0, 1)
end

-- Ditarik keluar. true = selamat dan jadi sekarat; false = sudah sekarat, jadi yang ini mematikan.
function Peserta.tarik(self: Peserta, id: number, waktu: number): boolean
	local d = self.data[id]
	if not d or d.status ~= "hidup" or self:sekarat(id, waktu) > 0 or (self.aturan.sekarat or 0) <= 0 then
		return false
	end
	d.sembunyi = nil
	d.sekaratSampai = waktu + (self.aturan.sekarat :: number)
	return true
end

-- Aman dipanggil berkali-kali untuk kematian yang sama (tertangkap + Humanoid.Died).
function Peserta.mati(self: Peserta, id: number, waktu: number): boolean
	local d = self.data[id]
	if not d or d.status ~= "hidup" then
		return false
	end
	d.nyawa -= 1
	d.sembunyi, d.sekaratSampai = nil, nil
	d.status = if d.nyawa > 0 then "mati" else "gugur"
	d.hidupPada = waktu + self.aturan.jedaHidup
	return true
end

-- Teman yang gugur ikut lagi, misalnya setelah tim menyelesaikan satu babak.
function Peserta.pulihkan(self: Peserta, id: number, waktu: number): boolean
	local d = self.data[id]
	if not self.berjalan or not d or d.status ~= "gugur" then
		return false
	end
	d.status, d.nyawa, d.hidupPada = "mati", 1, waktu + self.aturan.jedaHidup
	return true
end

function Peserta.sembunyi(self: Peserta, id: number, tempat: string?): boolean
	local d = self.data[id]
	if not d or d.status ~= "hidup" or (tempat and self:penghuni(tempat)) then
		return false
	end
	d.sembunyi = tempat
	return true
end

function Peserta.penghuni(self: Peserta, tempat: string): number?
	for id, d in self.data do
		if d.sembunyi == tempat then
			return id
		end
	end
	return nil
end

function Peserta.langkah(self: Peserta, waktu: number): { Kejadian }
	local kejadian: { Kejadian } = {}
	if not self.berjalan then
		return kejadian
	end
	local bisa, jumlah = false, 0
	for id, d in self.data do
		jumlah += 1
		if (d.status == "menunggu" or d.status == "mati") and waktu >= d.hidupPada then
			d.status = "hidup"
			table.insert(kejadian, { jenis = "hidupkan" :: "hidupkan", id = id })
		end
		bisa = bisa or d.status ~= "gugur"
	end
	if bisa or jumlah == 0 then
		self.gugurSejak = nil
	else
		self.gugurSejak = self.gugurSejak or waktu
		if waktu - (self.gugurSejak :: number) < (self.aturan.tungguGugur or 0) then
			return kejadian -- masih bisa dihidupkan nyawa cadangan
		end
	end
	if self.pernah and not bisa then
		self.berjalan = false
		table.insert(kejadian, if jumlah == 0 then { jenis = "kosong" :: "kosong" } else { jenis = "kalah" :: "kalah" })
	end
	return kejadian
end

return Peserta
