-- lune run film/pose-hantu: gerak hantu yang sama dengan di game (client/Hantu/Gerak), dicatat 24 kali per detik untuk Blender.
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local Gerak = require("../src/client/Hantu/Gerak")

local FPS = 24
-- nama, detik, dan apa yang dilihat Gerak
local ADEGAN: { [string]: { detik: number, masuk: { [string]: any } } } = {
	diam = { detik = 12, masuk = { laju = 0, belok = 0, toleh = 0, state = "patroli" } },
	cari = { detik = 14, masuk = { laju = 1.5, belok = 0, toleh = 0, state = "cari" } },
	kejar = { detik = 8, masuk = { laju = 11, belok = 0, toleh = 0, state = "kejar" } },
	menerjang = { detik = 6, masuk = { laju = 0, belok = 0, toleh = 0, state = "kejar" } },
	rangkak = { detik = 8, masuk = { laju = 9, belok = 0, toleh = 0, state = "kejar", gaya = "rangkak" } },
	terbang = { detik = 8, masuk = { laju = 4, belok = 0, toleh = 0, state = "patroli", gaya = "terbang" } },
	joget = { detik = 8, masuk = { laju = 0, belok = 0, toleh = 0, state = "patroli", gaya = "joget" } },
}

local hasil = {}
for nama, a in ADEGAN do
	local benih = 7
	local g = Gerak.new(function()
		benih = (benih * 16807) % 2147483647
		return benih / 2147483647
	end)
	local bingkai = {}
	for i = -FPS * 4, a.detik * FPS do
		if a.masuk.gaya == "joget" then
			a.masuk.irama = i / FPS * 2
		end
		local pose
		for _ = 1, 3 do
			pose = g:langkah(1 / FPS / 3, a.masuk :: any)
		end
		if i >= 0 then
			local p = {}
			for sendi, s in pose :: any do
				p[sendi] = { s.x, s.y, s.z }
			end
			table.insert(bingkai, {
				pose = p,
				naik = g.naik,
				turun = g.turun,
				maju = g.maju,
				rebah = g.rebah,
				oleng = g.oleng,
				samping = g.samping,
			})
		end
	end
	hasil[nama] = bingkai
	print(nama, #bingkai)
end
fs.writeFile("film/pose-hantu.json", serde.encode("json", hasil))
