--!strict
-- Mengubah pengamatan mentah menjadi temuan. Murni; Pengawas yang mengamati.

export type Temuan = { jenis: string, pesan: string, kali: number, pertama: number }
export type AmatanPemain = { hidup: boolean, adaBadan: boolean, y: number, darah: number, laju: number, beku: boolean }

local PenilaiUji = {}
PenilaiUji.__index = PenilaiUji

export type PenilaiUji = typeof(setmetatable(
	{} :: {
		temuan: { Temuan },
		monster: { [string]: { posisi: vector, sejak: number } },
		rusak: { [string]: number },
		buntu: { [string]: number },
	},
	PenilaiUji
))

local DIAM = 5 -- detik ingin bergerak tanpa pindah
local LAMA_RUSAK = 3
local JATUH = -50

function PenilaiUji.new(): PenilaiUji
	return setmetatable({ temuan = {}, monster = {}, rusak = {}, buntu = {} }, PenilaiUji)
end

function PenilaiUji.catat(self: PenilaiUji, waktu: number, jenis: string, pesan: string)
	for _, t in self.temuan do
		if t.jenis == jenis and t.pesan == pesan then
			t.kali += 1
			return
		end
	end
	table.insert(self.temuan, { jenis = jenis, pesan = pesan, kali = 1, pertama = math.floor(waktu * 10) / 10 })
end

function PenilaiUji.amatiMonster(self: PenilaiUji, waktu: number, nama: string, posisi: vector, ingin: boolean)
	local lama = self.monster[nama]
	if not lama or not ingin or vector.magnitude(posisi - lama.posisi) > 2 then
		self.monster[nama] = { posisi = posisi, sejak = waktu }
	elseif waktu - lama.sejak > DIAM then
		self:catat(
			waktu,
			"monster-nyangkut",
			string.format("%s diam di (%d, %d, %d) padahal ingin bergerak", nama, posisi.x, posisi.y, posisi.z)
		)
		lama.sejak = waktu
	end
end

-- Yang dinyatakan hidup harus punya badan yang utuh, di atas lantai, dan bisa bergerak.
function PenilaiUji.amatiPemain(self: PenilaiUji, waktu: number, nama: string, a: AmatanPemain)
	local salah: string? = nil
	if a.hidup then
		if not a.adaBadan then
			salah = "dinyatakan hidup tapi tidak punya karakter"
		elseif a.y < JATUH then
			salah = "jatuh keluar dari map"
		elseif a.darah <= 0 then
			salah = "dinyatakan hidup tapi darahnya 0"
		elseif a.beku then
			salah = "badannya masih terkunci setelah hidup lagi"
		elseif a.laju <= 0 then
			salah = "tidak bisa berjalan setelah hidup lagi"
		end
	end
	if not salah then
		self.rusak[nama] = nil
		return
	end
	local sejak = self.rusak[nama]
	if not sejak then
		self.rusak[nama] = waktu
	elseif waktu - sejak > LAMA_RUSAK then
		self:catat(waktu, "respawn", `{nama}: {salah}`)
		self.rusak[nama] = waktu
	end
end

-- Sekali gagal bisa karena pintu sedang bergerak; dua kali berturut-turut berarti jalannya memang tidak ada.
function PenilaiUji.amatiJalan(self: PenilaiUji, waktu: number, tujuan: string, bisa: boolean)
	local n = if bisa then 0 else (self.buntu[tujuan] or 0) + 1
	self.buntu[tujuan] = n
	if n == 2 then
		self:catat(waktu, "softlock", `tidak ada jalan ke "{tujuan}"`)
	end
end

function PenilaiUji.laporan(self: PenilaiUji): string
	if #self.temuan == 0 then
		return "BERSIH: 0 temuan"
	end
	local t = { `{#self.temuan} TEMUAN` }
	for _, x in self.temuan do
		table.insert(t, `[{x.jenis}] {x.pesan} (x{x.kali}, pertama di detik {x.pertama})`)
	end
	return table.concat(t, "\n")
end

return PenilaiUji
