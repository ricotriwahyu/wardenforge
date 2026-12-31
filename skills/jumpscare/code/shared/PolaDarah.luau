--!strict
--!native
--[[
	Menggambar percikan darah sebagai piksel: gumpalan di tepi layar, percikan memanjang ke arah lemparan,
	dan tetesan yang turun. Tiap piksel punya waktu tiba, jadi animasinya cukup menyalin piksel yang
	sudah waktunya. Hitungan murni: bisa diuji tanpa Studio, dan benih yang sama selalu memberi gambar sama.
]]

export type Pola = {
	lebar: number,
	tinggi: number,
	warna: buffer, -- RGBA jadi, seluruh pola
	urut: { { number } }, -- urut[i] = indeks piksel yang muncul pada langkah ke-i
	langkah: number, -- detik per langkah
}

local PolaDarah = {}

PolaDarah.WARNA = {
	merah = { 0.36, 0.008, 0.006 },
	hitam = { 0.035, 0.032, 0.045 }, -- warna tidak alami: "unrealistic blood" di kuesioner rating Roblox
} :: { [string]: { number } }

local AMBANG = 0.22
local LANGKAH = 1 / 30

function PolaDarah.buat(lebar: number, tinggi: number, benih: number, warna: { number }): Pola
	local keadaan = benih % 2147483646 + 1
	local function acak(dari: number, sampai: number): number
		keadaan = keadaan * 48271 % 2147483647
		return dari + (sampai - dari) * keadaan / 2147483647
	end
	local function bulat(dari: number, sampai: number): number
		return math.floor(acak(dari, sampai + 0.9999))
	end
	local n = lebar * tinggi
	local tebal, tiba = table.create(n, 0), table.create(n, math.huge)
	local satuan = math.min(lebar, tinggi)

	-- Setetes lonjong ke peta tebal; tetes yang berdekatan menyatu seperti cairan. `pada` = detik kedatangannya.
	local function gumpal(x: number, y: number, r: number, panjang: number, sudut: number, pada: number)
		local ca, sa = math.cos(sudut), math.sin(sudut)
		local jauh = r * panjang * 1.3
		local fase = acak(0, 100)
		for iy = math.max(0, math.floor(y - jauh)), math.min(tinggi - 1, math.ceil(y + jauh)) do
			for ix = math.max(0, math.floor(x - jauh)), math.min(lebar - 1, math.ceil(x + jauh)) do
				local dx, dy = ix - x, iy - y
				local u, v = (dx * ca + dy * sa) / panjang, -dx * sa + dy * ca
				local d = math.sqrt(u * u + v * v) / r
				d *= 1 + 0.32 * math.noise(dx / r * 1.1 + fase, dy / r * 1.1)
				if d < 1 then
					local i = iy * lebar + ix + 1
					tebal[i] += (1 - d * d) ^ 2
					tiba[i] = math.min(tiba[i], pada + 0.06 * d)
				end
			end
		end
	end

	local function tetes(x: number, y: number, r: number, panjang: number, pada: number)
		local kini, laju = pada, satuan * acak(0.25, 0.6)
		local fase = acak(0, 100)
		local ujung = math.min(tinggi - 1, y + panjang)
		for iy = math.max(0, math.floor(y)), math.floor(ujung) do
			local t = (iy - y) / panjang
			-- Tetesan tersendat: laju tiap tetes berubah-ubah.
			kini += 1 / (laju * (1.25 + math.noise(iy * 0.05, fase)) * (1 - 0.7 * t))
			local geser = math.noise(iy * 0.03, fase, 5) * r * 2.2
			-- Lebar di pangkal, menipis, lalu bulat di ujungnya.
			local bulatan = math.sqrt(math.max(0, 1 - ((t - 0.95) / 0.05) ^ 2))
			local rr = r * math.max(0.95 * (1 - t) ^ 3 + 0.38, if t > 0.9 then 0.85 * bulatan else 0) + 0.4
			if t > 0.95 then
				rr = r * 0.85 * bulatan + 0.2
			end
			for ix = math.max(0, math.floor(x + geser - rr)), math.min(lebar - 1, math.ceil(x + geser + rr)) do
				local d = ((ix - x - geser) / rr) ^ 2
				if d < 1 then
					local i = iy * lebar + ix + 1
					tebal[i] += (1 - d) * 0.6
					tiba[i] = math.min(tiba[i], kini)
				end
			end
		end
	end

	-- Sumbernya kira-kira muka monster; semakin ke tepi semakin besar, tengahnya dibiarkan terbaca.
	local tengahX, tengahY = lebar * acak(0.42, 0.58), tinggi * acak(0.38, 0.5)
	for k = 1, 19 do
		local sudut = (k + acak(-0.4, 0.4)) / 19 * math.pi * 2
		local jarak = acak(0.74, 1.08)
		local x, y = tengahX + math.cos(sudut) * lebar * 0.5 * jarak, tengahY + math.sin(sudut) * tinggi * 0.52 * jarak
		local r = satuan * acak(0.03, 0.1)
		local pada = acak(0, 0.12)
		-- Intinya beberapa genangan yang menyatu, dikelilingi lidah dan tetes yang terlempar menjauh.
		for _ = 1, 6 do
			local s2, j2 = acak(0, math.pi * 2), r * acak(0, 0.75)
			gumpal(x + math.cos(s2) * j2, y + math.sin(s2) * j2, r * acak(0.45, 0.95), acak(1, 1.4), sudut, pada)
		end
		for _ = 1, bulat(9, 18) do
			local s2 = sudut + acak(-1, 1) * acak(0.1, 0.9)
			local j2 = r * acak(0.8, 3.2)
			local kecil = r * acak(0.05, 0.2) * (1.5 - j2 / r * 0.3) + 0.6
			gumpal(x + math.cos(s2) * j2, y + math.sin(s2) * j2, kecil, acak(1.2, 3.6), s2, pada + 0.02 * j2 / r)
		end
		for _ = 1, bulat(1, 3) do
			local tx, panjang = x + acak(-0.6, 0.6) * r, satuan * acak(0.2, 0.85)
			if math.abs(tx / lebar - 0.5) < 0.18 and y < tinggi * 0.5 then
				panjang = math.min(panjang, tinggi * acak(0.2, 0.33) - y) -- jangan menetes menutupi mukanya
			end
			if panjang > r then
				tetes(tx, y + r * 0.2, satuan * acak(0.007, 0.017), panjang, pada + 0.12)
			end
		end
	end
	for _ = 1, 130 do -- kabut percikan halus
		local sudut, jarak = acak(0, 1) * math.pi * 2, acak(0.25, 1.1)
		local x, y = tengahX + math.cos(sudut) * lebar * 0.5 * jarak, tengahY + math.sin(sudut) * tinggi * 0.5 * jarak
		gumpal(x, y, satuan * acak(0.002, 0.008), acak(1, 2.2), sudut, acak(0, 0.15))
	end

	-- Peta tebal dijadikan permukaan basah: tepinya gelap, punggungnya memantulkan cahaya dari kiri atas.
	local piksel = buffer.create(n * 4)
	local urut: { { number } } = {}
	local function t(ix: number, iy: number): number
		local h = tebal[math.clamp(iy, 0, tinggi - 1) * lebar + math.clamp(ix, 0, lebar - 1) + 1]
		-- Datar di tengah, melengkung di tepi: tegangan permukaan.
		return 1 - math.exp(-3.2 * math.max(0, h - AMBANG * 0.5))
	end
	local function bait(v: number): number
		return math.floor(math.clamp(v, 0, 1) * 255 + 0.5)
	end
	for iy = 0, tinggi - 1 do
		for ix = 0, lebar - 1 do
			local i = iy * lebar + ix
			local h = tebal[i + 1]
			if h > AMBANG * 0.6 then
				local nx, ny = (t(ix - 1, iy) - t(ix + 1, iy)) * 5, (t(ix, iy - 1) - t(ix, iy + 1)) * 5
				local panjang = math.sqrt(nx * nx + ny * ny + 1)
				local sinar = math.max(0, (-0.48 * nx - 0.62 * ny + 0.62) / panjang)
				local kilat = sinar ^ 26 * 0.55
				local isi = 0.30 + 0.70 * sinar - 0.30 * math.min(1, h * 0.5)
				buffer.writeu8(piksel, i * 4, bait(warna[1] * isi + kilat))
				buffer.writeu8(piksel, i * 4 + 1, bait(warna[2] * isi + kilat * 0.8))
				buffer.writeu8(piksel, i * 4 + 2, bait(warna[3] * isi + kilat * 0.8))
				buffer.writeu8(piksel, i * 4 + 3, bait((h - AMBANG * 0.6) / (AMBANG * 0.7) * 0.97))
				local ke = math.floor(tiba[i + 1] / LANGKAH) + 1
				while #urut < ke do
					local kosong: { number } = {}
					table.insert(urut, kosong)
				end
				table.insert(urut[ke], i)
			end
		end
	end
	return { lebar = lebar, tinggi = tinggi, warna = piksel, urut = urut, langkah = LANGKAH }
end

return PolaDarah
