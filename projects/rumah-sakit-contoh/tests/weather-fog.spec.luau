local Badai = require("../src/server/Badai")
local T = require("./harness")

local ATURAN = { sela = { 14, 32 }, selaTenang = { 28, 55 }, dekat = 0.5, jedaDekat = 40 }

local function acak(seed: number)
	local s = seed
	return function()
		s = (s * 48271) % 2147483647
		return s / 2147483647
	end
end

local function jalankan(deras: number, seed: number, tahan: ((number) -> boolean)?)
	local b, hasil = Badai.new(ATURAN, acak(seed)), {}
	for i = 0, 6000 do
		local waktu = i / 5
		local p = b:langkah(waktu, deras, tahan ~= nil and tahan(waktu))
		if p then
			table.insert(hasil, { waktu = waktu, jarak = p.jarak })
		end
	end
	return hasil
end

T.it("badai: makin deras makin sering, yang dekat tidak beruntun", function()
	local gerimis, lebat = 0, 0
	for seed = 1, 10 do
		gerimis += #jalankan(0.25, seed * 7919)
		local daftar, lalu = jalankan(1, seed * 7919), -math.huge
		lebat += #daftar
		for _, p in daftar do
			if p.jarak < 0.4 then
				T.truthy(p.waktu - lalu >= ATURAN.jedaDekat, "dua petir dekat beruntun")
				lalu = p.waktu
			end
		end
	end
	T.truthy(lebat > gerimis * 1.4, `{lebat} lawan {gerimis}`)
end)

T.it("badai: diam saat ditahan, dan tidak ada petir tanpa hujan", function()
	local tahan = function(waktu: number): boolean
		return waktu % 60 < 12
	end
	for _, p in jalankan(1, 99, tahan) do
		T.truthy(not tahan(p.waktu), `petir di detik {p.waktu}`)
	end
	T.equal(#jalankan(0, 5), 0)
end)
