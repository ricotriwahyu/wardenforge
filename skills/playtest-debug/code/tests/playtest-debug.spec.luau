local PenilaiUji = require("../src/server/PenilaiUji")
local T = require("./harness")

local v = vector.create
local SEHAT = { hidup = true, adaBadan = true, y = 3, darah = 100, laju = 9, beku = false }

local function dengan(ubah: any): any
	local a = table.clone(SEHAT)
	for k, x in ubah do
		a[k] = x
	end
	return a
end

T.it("permainan sehat: laporannya bersih", function()
	local p = PenilaiUji.new()
	for i = 0, 200 do
		p:amatiMonster(i / 2, "m", v(i, 0, 0), true)
		p:amatiPemain(i / 2, "a", SEHAT)
		p:amatiJalan(i / 2, "kunci", true)
	end
	T.equal(p:laporan(), "BERSIH: 0 temuan")
end)

T.it("monster yang ingin bergerak tapi diam ketahuan; yang memang diam tidak", function()
	local p = PenilaiUji.new()
	for i = 0, 60 do
		p:amatiMonster(i / 2, "macet", v(4, 0, 4), true)
		p:amatiMonster(i / 2, "menunggu", v(9, 0, 9), false)
	end
	T.equal(#p.temuan, 1)
	T.truthy(string.find(p:laporan(), "macet diam di"), p:laporan())
end)

T.it("lima macam respawn rusak dilaporkan, kedipan sesaat tidak", function()
	for _, ubah in { { adaBadan = false }, { y = -200 }, { darah = 0 }, { beku = true }, { laju = 0 } } do
		local p = PenilaiUji.new()
		p:amatiPemain(0, "a", dengan(ubah))
		p:amatiPemain(1, "a", SEHAT)
		T.equal(#p.temuan, 0, "sesaat")
		for i = 2, 12 do
			p:amatiPemain(i, "a", dengan(ubah))
		end
		T.equal(#p.temuan, 1)
	end
	local mati = PenilaiUji.new()
	for i = 0, 20 do
		mati:amatiPemain(i, "a", dengan({ hidup = false, adaBadan = false }))
	end
	T.equal(#mati.temuan, 0, "mati dan menunggu itu wajar")
end)

T.it("softlock baru dilaporkan setelah dua kali berturut-turut", function()
	local p = PenilaiUji.new()
	p:amatiJalan(0, "kunci", false)
	p:amatiJalan(6, "kunci", true)
	p:amatiJalan(12, "kunci", false)
	T.equal(#p.temuan, 0)
	p:amatiJalan(18, "kunci", false)
	T.equal(#p.temuan, 1)
end)
