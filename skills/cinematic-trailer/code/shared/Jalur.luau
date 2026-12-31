--!strict
-- Matematika kamera trailer: jalur halus, waktu adegan, dan pemeriksaan naskah. Murni, jadi hasilnya selalu sama.

export type Kejadian = { pada: number, jenis: string, [string]: any }
export type Adegan = {
	nama: string,
	lama: number,
	titik: { vector },
	tatap: { vector },
	fov: { number }, -- awal, akhir
	fovTegak: { number }?, -- pengganti untuk 9:16
	halus: boolean?, -- mulai dan berhenti pelan; false = laju tetap
	goyang: number?, -- 0 kamera di rel, 1 dipegang tangan sambil lari
	fokus: { jarak: number, radius: number, kabur: number }?,
	warna: { kontras: number, jenuh: number, terang: number }?,
	kejadian: { Kejadian }?,
}

local Jalur = {}

Jalur.MIN, Jalur.MAX = 45, 60

local function catmull(a: vector, b: vector, c: vector, d: vector, t: number): vector
	return 0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t * t * t)
end

local function mentah(titik: { vector }, u: number): vector
	local n = #titik
	if n == 1 then
		return titik[1]
	end
	local s = math.clamp(u, 0, 1) * (n - 1)
	local i = math.min(math.floor(s), n - 2) + 1
	return catmull(titik[math.max(i - 1, 1)], titik[i], titik[i + 1], titik[math.min(i + 2, n)], s - (i - 1))
end

local BAGIAN = 48
local panjang: { [any]: { number } } = {}

-- u dibagi menurut panjang, bukan jumlah titik: kamera tidak melesat di titik yang berjauhan.
function Jalur.posisi(titik: { vector }, u: number): vector
	if #titik < 3 then
		return mentah(titik, u)
	end
	local tabel = panjang[titik]
	if not tabel then
		tabel = { 0 }
		for i = 1, BAGIAN do
			tabel[i + 1] = tabel[i] + vector.magnitude(mentah(titik, i / BAGIAN) - mentah(titik, (i - 1) / BAGIAN))
		end
		panjang[titik] = tabel
	end
	local cari = math.clamp(u, 0, 1) * tabel[BAGIAN + 1]
	for i = 1, BAGIAN do
		if tabel[i + 1] >= cari then
			local lebar = tabel[i + 1] - tabel[i]
			return mentah(titik, (i - 1 + (if lebar > 0 then (cari - tabel[i]) / lebar else 0)) / BAGIAN)
		end
	end
	return titik[#titik]
end

function Jalur.total(naskah: { Adegan }): number
	local t = 0
	for _, a in naskah do
		t += a.lama
	end
	return t
end

-- Adegan ke berapa, dan 0..1 di dalamnya.
function Jalur.pada(naskah: { Adegan }, t: number): (number, number)
	for i, a in naskah do
		if t < a.lama or i == #naskah then
			local u = math.clamp(t / a.lama, 0, 1)
			return i, if a.halus == false then u else u * u * (3 - 2 * u)
		end
		t -= a.lama
	end
	return 1, 0
end

-- Semua kejadian dengan waktu mutlak, urut. Urutan yang sama untuk naskah yang sama.
function Jalur.jadwal(naskah: { Adegan }): { Kejadian }
	local hasil: { Kejadian } = {}
	local mulai = 0
	for _, a in naskah do
		for _, k in a.kejadian or {} do
			local salin = table.clone(k)
			salin.pada += mulai
			table.insert(hasil, salin)
		end
		mulai += a.lama
	end
	local urutan: { [any]: number } = {}
	for i, k in hasil do
		urutan[k] = i
	end
	table.sort(hasil, function(a: Kejadian, b: Kejadian)
		return if a.pada == b.pada then urutan[a] < urutan[b] else a.pada < b.pada
	end)
	return hasil
end

function Jalur.periksa(naskah: { Adegan }, jenisDikenal: { [string]: any }): { string }
	local masalah = {}
	local total = Jalur.total(naskah)
	if total < Jalur.MIN or total > Jalur.MAX then
		table.insert(masalah, `lamanya {total} detik; harus {Jalur.MIN}-{Jalur.MAX}`)
	end
	for _, a in naskah do
		if #a.titik == 0 or #a.tatap == 0 then
			table.insert(masalah, `{a.nama}: titik dan tatap tidak boleh kosong`)
		end
		if #a.fov ~= 2 or a.fov[1] < 10 or a.fov[2] < 10 or a.fov[1] > 110 or a.fov[2] > 110 then
			table.insert(masalah, `{a.nama}: fov harus dua angka 10-110`)
		end
		for _, k in a.kejadian or {} do
			if k.pada < 0 or k.pada > a.lama then
				table.insert(masalah, `{a.nama}: "{k.jenis}" di detik {k.pada}, adegannya hanya {a.lama} detik`)
			end
			if not jenisDikenal[k.jenis] then
				table.insert(masalah, `{a.nama}: jenis kejadian "{k.jenis}" tidak dikenal`)
			end
		end
	end
	return masalah
end

-- Bidang gambar di dalam layar: { x, y, lebar, tinggi } dalam piksel.
function Jalur.bingkai(lebar: number, tinggi: number, rasio: string): { number }
	local r = if rasio == "9:16" then 9 / 16 else 16 / 9
	local w, h = math.min(lebar, tinggi * r), math.min(tinggi, lebar / r)
	if rasio ~= "9:16" then
		h = w / 2.39 -- letterbox bioskop di dalam 16:9
	end
	return { (lebar - w) / 2, (tinggi - h) / 2, w, h }
end

return Jalur
