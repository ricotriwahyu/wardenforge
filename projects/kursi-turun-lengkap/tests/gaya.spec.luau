local Gaya = require("../src/server/Logic/Gaya")
local Gerak = require("../src/client/Hantu/Gerak")
local T = require("./harness")

local ATURAN = {
	lama = { 8, 16 },
	peluang = {
		patroli = { jalan = 5, rangkak = 2, terbang = 3 },
		kejar = { jalan = 4, rangkak = 4, terbang = 2 },
		cari = { jalan = 3, tiarap = 4, rangkak = 3 },
	},
}
local function acak(seed: number): () -> number
	return function()
		seed = (seed * 48271) % 2147483647
		return seed / 2147483647
	end
end

T.it("gaya: semua cara muncul, tidak berganti tiap langkah, dan tegak saat mengintip", function()
	local g = Gaya.new(ATURAN, acak(9))
	local lihat, ganti, lama = {}, 0, "jalan"
	for i = 1, 20000 do
		local state = ({ "patroli", "kejar", "cari", "kembali" })[(i // 300) % 4 + 1]
		local kini = g:langkah(i * 0.1, state, false)
		lihat[kini] = true
		ganti += if kini ~= lama then 1 else 0
		lama = kini
		if state == "patroli" then
			T.truthy(kini ~= "tiarap" or g.state ~= "patroli")
		end
	end
	T.truthy(lihat.jalan and lihat.rangkak and lihat.tiarap and lihat.terbang)
	T.truthy(ganti > 30 and ganti < 300, `berganti {ganti} kali`)
	T.equal(g:langkah(99999, "kejar", true), "jalan")
end)

T.it("gaya: badannya rebah, melayang, dan kembali tegak tanpa melompat", function()
	local g = Gerak.new(acak(3))
	local tadiRebah, tadiTurun = 0, 0
	local function jalankan(gaya: string, detik: number)
		for _ = 1, detik * 60 do
			g:langkah(1 / 60, { laju = 12, belok = 0, toleh = 0.2, state = "kejar", gaya = gaya })
			T.truthy(math.abs(g.rebah - tadiRebah) < 0.12, "badannya melompat")
			T.truthy(math.abs(g.turun - tadiTurun) < 0.25, "tingginya melompat")
			tadiRebah, tadiTurun = g.rebah, g.turun
			for nama, p in g.pose do
				T.truthy(p.x == p.x and math.abs(p.x) < 3.3, `{gaya} {nama} {p.x}`)
			end
		end
	end
	jalankan("rangkak", 3)
	T.truthy(g.rebah > 0.9 and g.turun > 1.2, "tidak merangkak")
	jalankan("tiarap", 3)
	T.truthy(g.rebah > 1.3 and g.turun > 2.2, "tidak tiarap")
	jalankan("terbang", 3)
	T.truthy(g.turun < -0.5, "tidak melayang")
	jalankan("jalan", 3)
	T.truthy(math.abs(g.rebah) < 0.05 and math.abs(g.turun) < 0.05, "tidak tegak lagi")
end)
