--!strict
--[[
	Pemain yang ditinggal pergi. Murni. Klien melapor tiap beberapa detik selama tidak ada masukan; satu laporan
	"kembali" atau badannya bergeser menghapus hitungannya. Malam baru berakhir kalau SEMUA yang hidup bengong.
]]

export type Aturan = {
	detik: number, -- sampai Bu Sekar menyerah dan joget
	tegur: number, -- ia memanggil sekali
	abaikan: number, -- sejak ini ia tidak menangkap: mengejar yang tidak lari tidak ada gunanya
}

local GESER = 1.5 -- stud; lebih dari ini berarti ada yang memegang kendalinya

local Bengong = {}
Bengong.__index = Bengong

type Data = { sejak: number, posisi: Vector3?, ditegur: boolean }
export type Bengong = typeof(setmetatable({} :: { aturan: Aturan, data: { [number]: Data } }, Bengong))

function Bengong.new(aturan: Aturan): Bengong
	return setmetatable({ aturan = aturan, data = {} }, Bengong)
end

-- `sudah` = detik tanpa masukan menurut kliennya, saat laporan pertama.
function Bengong.lapor(self: Bengong, id: number, diam: boolean, now: number, sudah: number)
	if not diam then
		self.data[id] = nil
	elseif not self.data[id] then
		self.data[id] = { sejak = now - sudah, posisi = nil, ditegur = false }
	end
end

function Bengong.lama(self: Bengong, id: number, now: number): number
	local d = self.data[id]
	return if d then now - d.sejak else 0
end

function Bengong.diabaikan(self: Bengong, id: number, now: number): boolean
	return self:lama(id, now) >= self.aturan.abaikan
end

-- `hidup` = semua yang masih hidup. Mengembalikan yang perlu ditegur, dan true kalau malamnya selesai.
function Bengong.langkah(self: Bengong, hidup: { { id: number, posisi: any } }, now: number): ({ number }, boolean)
	local tegur, semua = {}, #hidup > 0
	for _, p in hidup do
		local d = self.data[p.id]
		if d and d.posisi and ((p.posisi :: any) - d.posisi).Magnitude > GESER then
			self.data[p.id] = nil
			d = nil :: any
		end
		if d then
			d.posisi = d.posisi or p.posisi
			if not d.ditegur and now - d.sejak >= self.aturan.tegur then
				d.ditegur = true
				table.insert(tegur, p.id)
			end
		end
		semua = semua and d ~= nil and now - d.sejak >= self.aturan.detik
	end
	return tegur, semua
end

return Bengong
