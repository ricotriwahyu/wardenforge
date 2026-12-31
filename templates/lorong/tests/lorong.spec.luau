local fs = require("@lune/fs")
local serde = require("@lune/serde")
local Jalur = require("../src/shared/Jalur")
local Naskah = require("../src/shared/NaskahTrailer")
local Rancangan = require("../src/shared/Rancangan")
local T = require("./harness")
local TekaTeki = require("../src/shared/TekaTeki")

local peta = serde.decode("json", fs.readFile("maps/map.json"))

local function tag(nama: string, atribut: string): { [string]: boolean }
	local ada = {}
	for _, daftar in { peta.parts, peta.pieces } do
		for _, x in daftar do
			if x.tags and table.find(x.tags, nama) then
				ada[x.attributes[atribut]] = true
			end
		end
	end
	return ada
end

T.it("teka-teki tidak bisa softlock dan semua ending tercapai", function()
	T.equal(table.concat(Rancangan.periksa(TekaTeki), "\n"), "")
end)

T.it("setiap pintu dan benda di teka-teki ada di map, dan sebaliknya", function()
	local pintu, benda = tag("Pintu", "PintuId"), tag("Benda", "BendaId")
	for _, p in TekaTeki.pintu do
		T.truthy(pintu[p.id], `pintu {p.id} tidak ada di map`)
		pintu[p.id] = nil
	end
	for _, b in TekaTeki.benda do
		T.truthy(benda[b.id], `benda {b.id} tidak ada di map`)
		benda[b.id] = nil
	end
	T.equal(next(pintu), nil)
	T.equal(next(benda), nil)
end)

T.it("naskah trailer sah untuk 16:9 dan 9:16", function()
	local jenis = {}
	for nama in string.gmatch(fs.readFile("src/client/Trailer.luau"), "function jenis%.(%w+)") do
		jenis[nama] = true
	end
	for nama in string.gmatch(fs.readFile("src/client/Main.client.luau"), "\n\t\t(%w+) = function%(k%)") do
		jenis[nama] = true
	end
	T.equal(table.concat(Jalur.periksa(Naskah, jenis), "\n"), "")
end)

-- Pernah terjadi: rute patroli lewat titik lahir, dan pemain yang diam kehabisan nyawa dalam 40 detik.
T.it("monster tidak berjaga di tempat pemain lahir", function()
	local sumber = fs.readFile("src/shared/Config.luau")
	local function titik(blok: string): { { number } }
		local isi = string.match(sumber, `Config%.{blok} = (.-)\nConfig`) or error(blok)
		local hasil = {}
		for x, z in string.gmatch(isi, "Vector3%.new%((%-?[%d.]+), [%d.]+, (%-?[%d.]+)%)") do
			table.insert(hasil, { tonumber(x) :: number, tonumber(z) :: number })
		end
		return hasil
	end
	local lahir = titik("Mulai")
	table.move(titik("Checkpoint"), 1, 9, #lahir + 1, lahir)
	T.equal(#lahir, 2)
	for _, l in lahir do
		for _, p in titik("Patroli") do
			T.truthy(math.sqrt((l[1] - p[1]) ^ 2 + (l[2] - p[2]) ^ 2) >= 13, `patroli {p[1]},{p[2]} dekat titik lahir`)
		end
	end
end)

T.it("batas ruang di Config sama dengan map", function()
	local sumber = fs.readFile("src/shared/Config.luau")
	for _, r in peta.buildings[1].rooms do
		local b = r.rect
		local baris = `\{ nama = "{r.name}", batas = \{ {b[1]}, {b[2]}, {b[3]}, {b[4]} \} \}`
		T.truthy(string.find(sumber, baris, 1, true), `Config.Ruang tidak memuat {baris}`)
	end
end)
