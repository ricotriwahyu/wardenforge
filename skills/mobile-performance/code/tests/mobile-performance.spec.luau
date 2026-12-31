local Anggaran = require("../src/shared/Anggaran")
local T = require("./harness")

local function jalan(a: any, detik: number, fps: number)
	for _ = 1, detik * 2 do
		a:langkah(0.5, fps)
	end
end

T.it("fps buruk menurunkan mutu dalam hitungan detik, sampai yang terendah", function()
	local a = Anggaran.new(false)
	jalan(a, 4, 25)
	T.equal(a:kini().nama, "sedang")
	jalan(a, 60, 25)
	T.equal(a:kini().nama, "rendah")
end)

T.it("tersendat sesaat tidak mengubah apa-apa", function()
	local a = Anggaran.new(false)
	for _ = 1, 30 do
		jalan(a, 1, 20)
		jalan(a, 1, 60)
	end
	T.equal(a:kini().nama, "tinggi")
end)

T.it("naik lagi pelan, tapi berhenti mencoba setelah dua kali gagal", function()
	local a = Anggaran.new(false)
	local ganti = 0
	for _ = 1, 40 do
		-- Perangkat yang hanya kuat di "sedang".
		for _ = 1, 40 do
			ganti += if a:langkah(0.5, if a:kini().nama == "tinggi" then 30 else 60) then 1 else 0
		end
	end
	T.equal(a:kini().nama, "sedang")
	T.truthy(ganti <= 4, `berganti {ganti} kali`)
end)

T.it("tiap tingkat memang lebih ringan dari atasnya", function()
	for i = 2, #Anggaran.TINGKAT do
		local a, b = Anggaran.TINGKAT[i - 1], Anggaran.TINGKAT[i]
		T.truthy(a.lampu < b.lampu and a.bayangan < b.bayangan and a.partikel < b.partikel)
	end
	T.equal(Anggaran.TINGKAT[1].bayangan, 0, "tanpa bayangan di HP lemah")
end)
