local Gerak = require("../src/client/Hantu/Gerak")
local T = require("./harness")

local STATE = { "patroli", "curiga", "investigasi", "cari", "kejar", "kembali" }
local LAJU = { patroli = 9, curiga = 0, investigasi = 11.5, cari = 10, kejar = 17, kembali = 10 }

local function pengacak(seed: number): () -> number
	return function()
		seed = (seed * 48271) % 2147483647
		return seed / 2147483647
	end
end

local function tiapSudut(pose: any, fungsi: (string, number) -> ())
	for nama, p in pose do
		fungsi(`{nama}.x`, p.x)
		fungsi(`{nama}.y`, p.y)
		fungsi(`{nama}.z`, p.z)
	end
end

local function jalankan(g: any, detik: number, fps: number, m: any, tiap: ((any) -> ())?)
	for _ = 1, math.floor(detik * fps + 0.5) do
		local pose = g:langkah(1 / fps, m)
		if tiap then
			tiap(pose)
		end
	end
end

T.it("semua sudut terhingga dan wajar di setiap state, juga saat menoleh dan berbelok tajam", function()
	for i, s in STATE do
		local g = Gerak.new(pengacak(i * 77))
		jalankan(g, 12, 60, { laju = (LAJU :: any)[s], belok = 4, toleh = 1.35, state = s }, function(pose)
			tiapSudut(pose, function(nama, x)
				T.truthy(x == x and math.abs(x) < 2.1, `{s}: {nama} = {x}`)
			end)
			T.truthy(math.abs(g.naik) < 0.4, `{s}: naik {g.naik}`)
			-- Rambut belakang tidak menembus punggung, siku tidak menekuk ke belakang.
			T.truthy(pose.rambutB.x < 0.22, `{s}: rambut menembus punggung {pose.rambutB.x}`)
			T.truthy(pose.sikuN.x > -0.25 and pose.sikuK.x > -0.25, `{s}: siku terbalik`)
		end)
	end
end)

T.it("tidak ada lompatan pose, termasuk saat state berganti mendadak", function()
	local g = Gerak.new(pengacak(5))
	local lama: { [string]: number } = {}
	for putaran = 1, 4 do
		for i in STATE do
			local s = STATE[(i * 5 + putaran) % #STATE + 1]
			local m = { laju = (LAJU :: any)[s], belok = 0, toleh = if i % 2 == 0 then 1.2 else -1.2, state = s }
			jalankan(g, 1.3, 60, m, function(pose)
				tiapSudut(pose, function(nama, x)
					T.truthy(math.abs(x - (lama[nama] or x)) < 0.16, `{s}: {nama} melompat {x - (lama[nama] or x)}`)
					lama[nama] = x
				end)
			end)
		end
	end
end)

T.it("saat berdiri diam pun tidak pernah membeku", function()
	local g = Gerak.new(pengacak(9))
	jalankan(g, 3, 60, { laju = 0, belok = 0, toleh = 0, state = "patroli" })
	for detik = 1, 6 do
		local rendah: any, tinggi: any = {}, {}
		jalankan(g, 1.5, 60, { laju = 0, belok = 0, toleh = 0, state = "patroli" }, function(pose)
			tiapSudut(pose, function(nama, x)
				rendah[nama] = math.min(rendah[nama] or x, x)
				tinggi[nama] = math.max(tinggi[nama] or x, x)
			end)
		end)
		local hidup = 0
		for nama in rendah do
			hidup += if tinggi[nama] - rendah[nama] > 0.01 then 1 else 0
		end
		T.truthy(hidup >= 8, `detik {detik}: hanya {hidup} sendi bergerak`)
	end
end)

T.it("mengejar: kedua tangan terangkat, mencakar bergantian, rambut dan rok tertinggal", function()
	local g = Gerak.new(pengacak(3))
	local m = { laju = 17, belok = 0, toleh = 0, state = "kejar" }
	jalankan(g, 2, 60, m)
	local kananDepan, kiriDepan, jumlah = 0, 0, 0
	jalankan(g, 3, 60, m, function(pose)
		T.truthy(pose.bahuN.x > 0.8 and pose.bahuK.x > 0.7, "tangannya turun")
		kananDepan += if pose.bahuN.x > pose.bahuK.x + 0.15 then 1 else 0
		kiriDepan += if pose.bahuK.x > pose.bahuN.x + 0.05 then 1 else 0
		jumlah += pose.rokB.x + pose.rokB2.x
	end)
	T.truthy(kananDepan > 30 and kiriDepan > 30, `tidak bergantian: {kananDepan}/{kiriDepan}`)
	T.truthy(jumlah / 180 < -0.3, "roknya tidak tertinggal")
end)

T.it("curiga: berhenti lalu kepalanya rebah pelan", function()
	local g = Gerak.new(pengacak(3))
	jalankan(g, 2, 60, { laju = 9, belok = 0, toleh = 0, state = "patroli" })
	jalankan(g, 0.3, 60, { laju = 0, belok = 0, toleh = 0, state = "curiga" })
	local awal = g.pose.kepala.z
	jalankan(g, 1.6, 60, { laju = 0, belok = 0, toleh = 0, state = "curiga" })
	T.truthy(g.pose.kepala.z > 0.5 and awal < 0.45, `awal {awal}, akhir {g.pose.kepala.z}`)
end)

T.it("30 dan 120 fps memberi gerak yang sama", function()
	local a, b = Gerak.new(pengacak(21)), Gerak.new(pengacak(21))
	local m = { laju = 9, belok = 0.5, toleh = 0.4, state = "patroli" }
	jalankan(a, 4, 30, m)
	jalankan(b, 4, 120, m)
	for nama, p in a.pose do
		T.truthy(math.abs(p.x - b.pose[nama].x) < 0.02, `{nama}: {p.x} dan {b.pose[nama].x}`)
	end
end)

-- Ujung jari kanan di ruang dada, dihitung dari sendi dan letak tulang di models/_hantu.py.
local function tangan(pose: any): vector
	local function putar(p: any, w: vector): vector
		local cx, sx, cy, sy, cz, sz =
			math.cos(p.x), math.sin(p.x), math.cos(p.y), math.sin(p.y), math.cos(p.z), math.sin(p.z)
		local a = vector.create(w.x * cz - w.y * sz, w.x * sz + w.y * cz, w.z)
		local b = vector.create(a.x * cy + a.z * sy, a.y, -a.x * sy + a.z * cy)
		return vector.create(b.x, b.y * cx - b.z * sx, b.y * sx + b.z * cx)
	end
	local titik = { { 0.42, 4.5, 0.05 }, { 0.99, 2.95, 0.10 }, { 0.965, 1.62, -0.28 }, { 0.97, 0.85, -0.2 } }
	local sendi = { pose.bahuN, pose.sikuN, pose.tanganN }
	local hasil = vector.zero
	for i = 3, 1, -1 do
		local a, b = titik[i], titik[i + 1]
		hasil = putar(sendi[i], vector.create(b[1] - a[1], b[2] - a[2], b[3] - a[3]) + hasil)
	end
	return hasil + vector.create(0.42, 4.5, 0.05)
end

T.it("menangis: tangannya sampai ke muka, kepalanya tunduk, bahunya terisak", function()
	local g = Gerak.new(pengacak(4))
	local m = { laju = 0, belok = 0, toleh = 1, state = "patroli", rasa = "nangis" }
	jalankan(g, 2.5, 60, m)
	local rendah, tinggi = math.huge, -math.huge
	jalankan(g, 5, 60, m, function(pose)
		local t = tangan(pose)
		T.truthy(math.abs(t.x) < 0.3 and t.y > 5.2 and t.y < 5.8 and t.z < -0.95, `tangannya di {t}`)
		T.truthy(pose.kepala.x < -0.2, "kepalanya tidak tunduk")
		rendah, tinggi = math.min(rendah, pose.bahuN.z), math.max(tinggi, pose.bahuN.z)
	end)
	T.truthy(tinggi - rendah > 0.05, `bahunya diam: {tinggi - rendah}`)
end)

T.it("tertawa: kepala mendongak dan rahang mengikuti suara", function()
	local g = Gerak.new(pengacak(4))
	local m: any = { laju = 0, belok = 0, toleh = 0, state = "kembali", rasa = "tawa", suara = 0 }
	jalankan(g, 2, 60, m)
	local rapat = g.pose.rahang.x
	T.truthy(g.pose.kepala.x > 0.15, `kepala {g.pose.kepala.x}`)
	m.suara = 1
	jalankan(g, 0.5, 60, m)
	T.truthy(g.pose.rahang.x < rapat - 0.2, `rahang {rapat} lalu {g.pose.rahang.x}`)
end)

T.it("perasaan berganti di tengah state apa pun tanpa lompatan", function()
	local g = Gerak.new(pengacak(6))
	local lama: { [string]: number } = {}
	for i = 1, 24 do
		local rasa = ({ "nangis", "tenang", "terkikik", "tawa" })[i % 4 + 1]
		local s = STATE[i % #STATE + 1]
		jalankan(g, 0.8, 60, { laju = (LAJU :: any)[s], belok = 0, toleh = 1, state = s, rasa = rasa }, function(pose)
			tiapSudut(pose, function(nama, x)
				T.truthy(math.abs(x) < 2.1, `{s}/{rasa}: {nama} = {x}`)
				T.truthy(math.abs(x - (lama[nama] or x)) < 0.2, `{s}/{rasa}: {nama} melompat {x - (lama[nama] or x)}`)
				lama[nama] = x
			end)
		end)
	end
end)

T.it("joget dan bingung: sudutnya wajar, halus, dan pinggulnya benar-benar bergoyang", function()
	for _, gaya in { "joget", "bingung" } do
		local g = Gerak.new(pengacak(31))
		local lama: { [string]: number } = {}
		local detik, kiri, kanan = 0, 0, 0
		for _ = 1, 60 * 16 do
			detik += 1 / 60
			local pose = g:langkah(1 / 60, {
				laju = 0,
				belok = 0,
				toleh = 0,
				gaya = gaya,
				irama = if gaya == "joget" then detik * 107 / 60 else detik,
			})
			tiapSudut(pose, function(nama, x)
				T.truthy(x == x and math.abs(x) < 3.3, `{gaya}: {nama} = {x}`)
				T.truthy(math.abs(x - (lama[nama] or x)) < 0.26, `{gaya}: {nama} melompat`)
				lama[nama] = x
			end)
			kiri, kanan = math.min(kiri, pose.pinggul.z), math.max(kanan, pose.pinggul.z)
		end
		if gaya == "joget" then
			T.truthy(kanan - kiri > 0.3, `pinggul hanya bergoyang {kanan - kiri}`)
		end
	end
end)
