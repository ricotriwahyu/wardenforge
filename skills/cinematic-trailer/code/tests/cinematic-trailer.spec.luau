local Jalur = require("../src/shared/Jalur")
local T = require("./harness")

local v = vector.create
local function naskah(): any
	return {
		{
			nama = "a",
			lama = 25,
			titik = { v(0, 0, 0), v(1, 0, 0), v(40, 0, 0) },
			tatap = { v(0, 0, 9) },
			fov = { 60, 50 },
			halus = false,
			kejadian = { { pada = 5, jenis = "x" }, { pada = 2, jenis = "y" } },
		},
		{
			nama = "b",
			lama = 25,
			titik = { v(0, 5, 0) },
			tatap = { v(0, 5, 9) },
			fov = { 60, 60 },
			kejadian = { { pada = 0, jenis = "x" } },
		},
	}
end

T.it("kamera melaju rata walau titiknya tidak berjarak sama", function()
	local titik = naskah()[1].titik
	local langkah = {}
	for i = 1, 20 do
		table.insert(langkah, vector.magnitude(Jalur.posisi(titik, i / 20) - Jalur.posisi(titik, (i - 1) / 20)))
	end
	T.truthy(math.max(table.unpack(langkah)) / math.min(table.unpack(langkah)) < 1.3, "laju tidak rata")
	T.near(vector.magnitude(Jalur.posisi(titik, 1) - titik[3]), 0, 0.01)
end)

T.it("adegan dan jadwal mengikuti jam, urut, dan selalu sama", function()
	local n = naskah()
	T.equal((Jalur.pada(n, 24.9)), 1)
	T.equal((Jalur.pada(n, 25.1)), 2)
	T.equal((Jalur.pada(n, 999)), 2)
	local function teks()
		local t = {}
		for _, k in Jalur.jadwal(naskah()) do
			table.insert(t, k.pada .. k.jenis)
		end
		return table.concat(t, " ")
	end
	T.equal(teks(), "2y 5x 25x")
	T.equal(teks(), teks())
end)

T.it("naskah cacat disebut letaknya", function()
	local n = naskah()
	T.equal(#Jalur.periksa(n, { x = 1, y = 1 }), 0)
	n[1].kejadian[1].pada = 30
	n[2].lama = 90
	local m = table.concat(Jalur.periksa(n, { x = 1 }), "\n")
	T.truthy(string.find(m, "45-60", 1, true) and string.find(m, "detik 30") and string.find(m, '"y" tidak dikenal'), m)
end)

T.it("bingkai 16:9 dan 9:16 pas di layar apa pun", function()
	for _, layar in { { 1920, 1080 }, { 823, 823 }, { 1080, 1920 }, { 2400, 1080 } } do
		for _, rasio in { "16:9", "9:16" } do
			local b = Jalur.bingkai(layar[1], layar[2], rasio)
			T.truthy(b[1] >= -0.01 and b[2] >= -0.01 and b[1] * 2 + b[3] <= layar[1] + 0.01, "keluar layar")
			T.near(b[3] / b[4], if rasio == "9:16" then 9 / 16 else 2.39, 0.001)
		end
	end
end)
