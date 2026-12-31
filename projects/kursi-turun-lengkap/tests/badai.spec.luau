local fs = require("@lune/fs")
local luau = require("@lune/luau")

local Badai = require("../src/server/Badai")
local T = require("./harness")

-- Config memakai Vector3, yang tidak ada di luar Roblox; bagian ini dibaca dari sumbernya.
local isi = string.match(fs.readFile("src/shared/Config.luau"), "Config%.Cuaca = (%b{})") or error("Config.Cuaca")
local CUACA = luau.load(`return {isi}`, { debugName = "Config.Cuaca" })()

local function acak(seed: number)
	local s = seed
	return function()
		s = (s * 48271) % 2147483647
		return s / 2147483647
	end
end

local function jalankan(deras: number, seed: number, tahan: ((number) -> boolean)?)
	local b = Badai.new(CUACA.petir, acak(seed))
	local hasil = {}
	for i = 0, 6000 do
		local waktu = i / 5
		local p = b:langkah(waktu, deras, tahan ~= nil and tahan(waktu))
		if p then
			table.insert(hasil, { waktu = waktu, jarak = p.jarak })
		end
	end
	return hasil
end

T.it("badai: makin deras makin sering dan makin dekat, yang dekat tidak beruntun", function()
	local function dekat(daftar)
		local n, lalu = 0, -math.huge
		for _, p in daftar do
			if p.jarak < 0.4 then
				n += 1
				T.truthy(p.waktu - lalu >= CUACA.petir.jedaDekat, "dua petir dekat beruntun")
				lalu = p.waktu
			end
		end
		return n
	end
	local gerimis, lebat, dekatGerimis, dekatLebat = 0, 0, 0, 0
	for seed = 1, 10 do
		local a, b = jalankan(0.25, seed * 7919), jalankan(1, seed * 7919)
		gerimis += #a
		lebat += #b
		dekatGerimis += dekat(a)
		dekatLebat += dekat(b)
	end
	T.truthy(lebat > gerimis * 1.4, `{lebat} lawan {gerimis}`)
	T.truthy(dekatLebat > dekatGerimis * 2, `{dekatLebat} lawan {dekatGerimis}`)
end)

T.it("badai: diam saat pemain harus mendengarkan kursi, dan tidak ada petir tanpa hujan", function()
	for _, p in
		jalankan(1, 99, function(waktu)
			return waktu % 60 < 12
		end)
	do
		T.truthy(p.waktu % 60 >= 12)
	end
	T.equal(#jalankan(0, 3), 0)
end)

T.it("badai: tiap babak punya derasnya, dan tidak pernah mereda di tengah cerita", function()
	local Cerita = require("../src/shared/Cerita")
	T.equal(#CUACA.deras, #Cerita.babak)
	for i = 2, #CUACA.deras do
		T.truthy(CUACA.deras[i] > CUACA.deras[i - 1])
	end
end)
