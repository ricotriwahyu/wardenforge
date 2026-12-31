local Gangguan = require("../src/server/Gangguan")
local T = require("./harness")

local function acak(seed: number)
	local s = seed
	return function()
		s = (s * 48271) % 2147483647
		return s / 2147483647
	end
end

local ATURAN = { sela = { 16, 34 }, awal = 20 }
local SUMBER = {
	{
		id = "anjing",
		bunyi = { "a", "b" },
		tempat = { vector.create(100, 0, 0), vector.create(500, 0, 0) },
		jarak = { 40, 160 },
		jeda = 60,
	},
	{ id = "semak", bunyi = { "s" }, tempat = { vector.create(20, 0, 0) }, jarak = { 10, 45 }, jeda = 30 },
	{ id = "jatuh", bunyi = { "j" }, jarak = { 8, 35 }, jeda = 70 },
}
local NOL = { vector.create(0, 0, 0) }

T.it("gangguan: jarang, tidak berulang, dan jenis yang sama menunggu jedanya", function()
	for seed = 1, 20 do
		local g = Gangguan.new(ATURAN, SUMBER, acak(seed * 7919))
		local lalu, terakhir, id = nil, {}, nil
		local n = 0
		for i = 0, 4800 do
			local waktu = i / 4
			local k = g:langkah(waktu, NOL, false)
			if k then
				n += 1
				T.truthy(waktu >= ATURAN.awal)
				T.truthy(lalu == nil or waktu - lalu >= ATURAN.sela[1], "terlalu rapat")
				T.truthy(k.id ~= id, "dua kali berturut-turut")
				local jeda = if k.id == "anjing" then 60 elseif k.id == "semak" then 30 else 70
				T.truthy(terakhir[k.id] == nil or waktu - terakhir[k.id] >= jeda)
				T.truthy(k.id ~= "anjing" or (k.posisi :: any).x == 100, "tempatnya di luar jangkauan")
				T.truthy(k.id ~= "jatuh" or k.posisi == nil)
				lalu, terakhir[k.id], id = waktu, waktu, k.id
			end
		end
		T.truthy(n >= 15 and n <= 75, `{n} kejadian dalam 20 menit`)
	end
end)

T.it("gangguan: diam selama ada yang dikejar, dan sebentar sesudahnya", function()
	local g = Gangguan.new(ATURAN, SUMBER, acak(5))
	for i = 0, 1200 do
		local waktu = i / 4
		local k = g:langkah(waktu, NOL, waktu < 200)
		T.truthy(k == nil or waktu >= 200 + ATURAN.sela[1] - 0.5, `muncul di {waktu}`)
	end
	T.equal(g:langkah(9999, {}, false), nil)
end)
