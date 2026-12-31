local Gaya = require("../src/server/Gaya")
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
