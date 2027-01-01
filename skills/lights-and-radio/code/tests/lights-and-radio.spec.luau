local Bekal = require("../src/server/Bekal")
local T = require("./harness")

local ATURAN = { tenaga = 7, pulih = 0.6, jedaPulih = 0.6, bisaLagi = 0.4, baterai = 240 }
local DT = 0.1

T.it("bekal: lari habis sesuai angkanya, lalu harus istirahat dulu", function()
	local b, lama = Bekal.new(ATURAN), 0
	while b:langkah(DT, true, true, false) do
		lama += DT
		T.truthy(lama < 20, "tidak pernah lelah")
	end
	T.truthy(math.abs(lama - ATURAN.tenaga) < 0.3, `lari {lama} detik`)
	T.equal(b:langkah(DT, true, true, false), false)
	local istirahat = 0
	while not b:langkah(DT, false, false, false) and b.lelah do
		istirahat += DT
		T.truthy(istirahat < 30, "tidak pernah pulih")
	end
	T.truthy(b:langkah(DT, true, true, false), "sudah pulih tetapi tidak bisa lari")
end)

T.it("bekal: senter menguras baterai hanya saat menyala, dan baterai penuh tidak terbuang", function()
	local b = Bekal.new(ATURAN)
	for _ = 1, 600 do
		b:langkah(DT, false, false, false)
	end
	T.equal(b.baterai, 1)
	T.equal(b:isi(0.6), false)
	for _ = 1, 600 do
		b:langkah(DT, false, false, true)
	end
	T.truthy(math.abs(b.baterai - 0.75) < 0.01, `baterai {b.baterai}`)
	T.equal(b:isi(0.6), true)
	T.equal(b.baterai, 1)
end)
