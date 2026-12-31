local PolaDarah = require("../src/shared/PolaDarah")
local T = require("./harness")

local W, H = 240, 135
local pola = PolaDarah.buat(W, H, 7, PolaDarah.WARNA.merah)

local function tertutup(x0: number, y0: number, x1: number, y1: number): number
	local ada, semua = 0, 0
	for y = y0, y1 - 1 do
		for x = x0, x1 - 1 do
			semua += 1
			if buffer.readu8(pola.warna, (y * W + x) * 4 + 3) > 128 then
				ada += 1
			end
		end
	end
	return ada / semua
end

T.it("darah menutup tepi, tengahnya tetap terbaca, apa pun benihnya", function()
	for benih = 1, 20 do
		pola = PolaDarah.buat(W, H, benih, PolaDarah.WARNA.merah)
		local semua, tengah = tertutup(0, 0, W, H), tertutup(W * 0.35 // 1, H * 0.35 // 1, W * 0.65 // 1, H * 0.7 // 1)
		T.truthy(semua > 0.06 and semua < 0.5, `benih {benih}: seluruh layar {semua}`)
		T.truthy(tengah < 0.12, `benih {benih}: tengah layar {tengah}`)
	end
	pola = PolaDarah.buat(W, H, 7, PolaDarah.WARNA.merah)
end)

T.it("menyiprat dulu, lalu menetes sampai beberapa detik", function()
	local awal, total = 0, 0
	for i, daftar in pola.urut do
		total += #daftar
		if i * pola.langkah <= 0.35 then
			awal += #daftar
		end
	end
	T.truthy(awal / total > 0.5, `percikan awal {awal / total}`)
	T.truthy(#pola.urut * pola.langkah > 1, "tetesannya terlalu singkat")
	T.truthy(#pola.urut * pola.langkah < 12, "tetesannya tidak pernah selesai")
end)

T.it("benih yang sama memberi gambar yang sama", function()
	local lagi = PolaDarah.buat(W, H, 7, PolaDarah.WARNA.merah)
	T.equal(buffer.tostring(lagi.warna) == buffer.tostring(pola.warna), true)
end)
