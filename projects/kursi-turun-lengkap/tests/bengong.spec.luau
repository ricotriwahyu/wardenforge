local Bengong = require("../src/server/Logic/Bengong")
local T = require("./harness")

local ATURAN = { detik = 180, tegur = 120, abaikan = 60 }

-- Vector3 tidak ada di luar Roblox; yang dipakai modul hanya selisih dan panjangnya.
local function titik(x: number): any
	return setmetatable({ x = x }, {
		__sub = function(a: any, b: any)
			return { Magnitude = math.abs(a.x - b.x) }
		end,
	})
end

T.it("satu orang yang ditinggal: ditegur sekali, lalu malamnya selesai", function()
	local b = Bengong.new(ATURAN)
	b:lapor(1, true, 30, 30)
	local di, tegur, selesai = titik(0), 0, nil
	for now = 30, 200 do
		b:lapor(1, true, now, 30) -- laporan ulang tidak menggeser hitungannya
		local daftar, habis = b:langkah({ { id = 1, posisi = di } }, now)
		tegur += #daftar
		if habis then
			selesai = now
			break
		end
	end
	T.equal(tegur, 1)
	T.equal(selesai, 180)
end)

T.it("satu saja yang masih bermain, malamnya jalan terus", function()
	local b = Bengong.new(ATURAN)
	b:lapor(1, true, 0, 0)
	local _, habis = b:langkah({ { id = 1, posisi = titik(0) }, { id = 2, posisi = titik(9) } }, 1000)
	T.equal(habis, false)
	b:lapor(2, true, 1000, 0)
	_, habis = b:langkah({ { id = 1, posisi = titik(0) }, { id = 2, posisi = titik(9) } }, 1180)
	T.equal(habis, true)
end)

T.it("menyentuh kendali atau bergeser menghapus hitungannya", function()
	local b = Bengong.new(ATURAN)
	b:lapor(1, true, 0, 0)
	b:langkah({ { id = 1, posisi = titik(0) } }, 100)
	T.equal(b:diabaikan(1, 100), true)
	b:lapor(1, false, 101, 0)
	T.equal(b:diabaikan(1, 101), false)
	b:lapor(1, true, 200, 0)
	b:langkah({ { id = 1, posisi = titik(0) } }, 210)
	local _, habis = b:langkah({ { id = 1, posisi = titik(5) } }, 900)
	T.equal(habis, false)
	T.equal(b:lama(1, 900), 0)
end)

T.it("tidak ada yang hidup bukan berarti semua bengong", function()
	local _, habis = Bengong.new(ATURAN):langkah({}, 999)
	T.equal(habis, false)
end)
