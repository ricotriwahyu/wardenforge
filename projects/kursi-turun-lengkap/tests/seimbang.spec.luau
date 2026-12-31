-- Angka penyetelan diuji sebagai permainan: bisa lolos dari kejaran, tapi tidak dengan lari saja.
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local Bekal = require("../src/server/Logic/Bekal")
local T = require("./harness")

local KONFIG = fs.readFile("src/shared/Config.luau")
local peta = serde.decode("json", fs.readFile("maps/map.json"))

local function blok(nama: string): string
	return string.match(KONFIG, `Config%.{nama} =%s*%(?(%b\{\})`) or error(nama)
end
local function angka(dari: string, nama: string): number
	return tonumber(string.match(dari, `{nama} = ([%d.]+)`)) or error(nama)
end

local GERAK, MONSTER, SENTER = blok("Gerak"), blok("Monster"), blok("Senter")
local JALAN, LARI = angka(GERAK, "jalan"), angka(GERAK, "lari")
local BEKAL: any = {}
for nama, n in string.gmatch(blok("Bekal"), "(%w+) = ([%d.]+)") do
	BEKAL[nama] = tonumber(n)
end
local KEJAR = {}
for n in string.gmatch(blok("Jumlah"), "kejar = ([%d.]+)") do
	table.insert(KEJAR, angka(MONSTER, "kejar") * (tonumber(n) :: number))
end

T.it("napas di lemari melewati pencarian hantu, tapi tidak bisa ditinggali", function()
	local Napas = require("../src/server/Logic/Napas")
	local a: any = {}
	for nama, n in string.gmatch(blok("Napas"), "(%w+) = ([%d.]+)") do
		a[nama] = tonumber(n)
	end
	T.truthy(a.tahan / a.panik > angka(MONSTER, "waktuCari") + 4, "habis sebelum hantunya pergi")
	T.truthy(a.tahan <= 45, "terlalu nyaman")
	-- Yang napasnya baru terdengar saat diintip harus sempat ditarik, bukan keluar sendiri ke pelukannya.
	T.truthy(a.tahan / a.panik * a.terdengar > angka(MONSTER, "waktuIntip"), "napas habis di tengah diintip")
	local n = Napas.new(a)
	local lama, habis = 0, 0
	for _ = 1, 600 do
		lama += if habis == 0 then 0.1 else 0
		habis += if n:langkah(0.1, true, false) then 1 else 0
	end
	T.near(lama, a.tahan, 0.3)
	T.equal(habis, 1, "keluar sekali saja")
	T.truthy(not n:bisaMasuk(), "langsung masuk lagi")
	for _ = 1, a.pulih * a.bisaMasuk * 10 + 1 do
		n:langkah(0.1, false, false)
	end
	T.truthy(n:bisaMasuk())
end)

-- Jarak pemain dan hantu setelah `detik` lurus, mulai dari `awal` stud.
local function kejaran(laju: number, awal: number, detik: number): number
	local b = Bekal.new(BEKAL)
	local jarak = awal
	for _ = 1, detik * 10 do
		local boleh = b:langkah(0.1, true, true, true)
		jarak += ((if boleh then LARI else JALAN) - laju) * 0.1
	end
	return jarak
end

T.it("1 sampai 4 pemain: lari menang selama tenaganya ada, dan jalan kaki selalu kalah", function()
	T.equal(#KEJAR, 4)
	for i, laju in KEJAR do
		T.truthy(laju > JALAN + 2, `{i} pemain: hantu bisa ditinggal sambil jalan`)
		T.truthy(LARI > laju, `{i} pemain: lari kalah cepat`)
		-- Terlihat dari 20 stud: enam detik lari harus cukup untuk sampai ke pintu atau tikungan.
		T.truthy(kejaran(laju, 20, 6) > 20, `{i} pemain: jaraknya tidak bertambah`)
	end
end)

T.it("lari lurus saja akhirnya tertangkap: harus memutus pandangan", function()
	local tangkap = angka(MONSTER, "jarakTangkap")
	for i, laju in KEJAR do
		T.truthy(kejaran(laju, 20, 60) < tangkap, `{i} pemain: lari lurus 60 detik lolos`)
	end
end)

T.it("dari kejauhan 15 stud selalu ada lemari atau pintu dalam satu napas lari", function()
	local napas = LARI * BEKAL.tenaga
	local aman = {}
	for _, x in peta.pieces do
		if x.tags and table.find(x.tags, "TempatSembunyi") then
			table.insert(aman, x.at)
		end
	end
	for _, x in peta.parts do
		if x.tags and table.find(x.tags, "Pintu") then
			table.insert(aman, { x.position[1], x.position[3] })
		end
	end
	local isi = string.match(KONFIG, "Config%.Patroli = (%b{})") :: string
	for x, z in string.gmatch(isi, "Vector3%.new%((%-?[%d.]+), [%d.]+, (%-?[%d.]+)%)") do
		local terdekat = math.huge
		for _, p in aman do
			terdekat = math.min(terdekat, math.sqrt((p[1] - tonumber(x)) ^ 2 + (p[2] - tonumber(z)) ^ 2))
		end
		-- Jalan memutar rata-rata 1,4 kali garis lurus.
		T.truthy(terdekat * 1.4 < napas, `di {x},{z} tempat aman terdekat {math.floor(terdekat)} stud`)
	end
end)

T.it("yang kehabisan napas harus menunggu, bukan lari sepotong-sepotong", function()
	local b = Bekal.new(BEKAL)
	while not b.lelah do
		b:langkah(0.1, true, true, false)
	end
	T.equal(b:langkah(0.1, true, true, false), false)
	local tunggu = 0
	while not b:langkah(0.1, true, false, false) do
		tunggu += 0.1
	end
	T.truthy(tunggu > 3 and tunggu < 7, `menunggu {tunggu} detik`)
end)

T.it("baterai terasa berharga sendirian dan tetap cukup untuk berempat", function()
	local jumlah = 0
	for _, x in peta.parts do
		if x.tags and table.find(x.tags, "Baterai") then
			jumlah += 1
		end
	end
	T.truthy(jumlah >= 8)
	T.truthy(BEKAL.baterai < 60 * 6, "satu baterai cukup untuk semalam: tidak perlu dicari")
	-- Pasokan paling cepat dibanding pemakaian empat senter yang tidak pernah dimatikan.
	local pasokan = jumlah * angka(SENTER, "isi") / angka(SENTER, "munculLagi")
	T.truthy(pasokan > 2 * 4 / BEKAL.baterai, "berempat kehabisan baterai")
	local b = Bekal.new(BEKAL)
	T.equal(b:isi(0.6), false)
	b.baterai = 0.1
	T.equal(b:isi(0.6), true)
end)

T.it("lari terdengar lebih jauh dari jalan, dan senter mati menyembunyikan", function()
	T.truthy(angka(GERAK, "bunyiLari") > 4 * angka(GERAK, "bunyiJalan"))
	T.truthy(angka(SENTER, "tampakMati") < 0.8)
end)

T.it("satu tangisan cukup untuk menyeberangi ruangan sambil jalan, tidak cukup untuk santai", function()
	local rasa = blok("Perasaan")
	local pendek, panjang = string.match(rasa, "lamaNangis = { ([%d.]+), ([%d.]+) }")
	local singkat, lama = tonumber(pendek) or 0, tonumber(panjang) or 99
	T.truthy(singkat * JALAN > 60, "tangisnya terlalu singkat untuk dimanfaatkan")
	T.truthy(lama < 15, "terlalu lama diam: tidak lagi menakutkan")
	-- Berjalan di pinggir ruangan aman, lewat di depannya tidak.
	local lihat = angka(MONSTER, "jarakLihat") * angka(rasa, "lihatSaatNangis")
	T.truthy(lihat > 7 and lihat < 14, `terlihat dari {lihat} stud`)
end)

T.it("mode: di semua mode dan jumlah pemain, hantunya tidak secepat pemain yang berlari", function()
	local MODE = string.match(KONFIG, "Config%.Mode = %(?%s*(%b{})") or error("Mode")
	local selisih = tonumber(string.match(KONFIG, "Config%.SelisihLari = ([%d.]+)")) :: number
	T.truthy(selisih >= 0.5)
	local n = 0
	for m in string.gmatch(MODE, "kejar = ([%d.]+)") do
		n += 1
		for _, laju in KEJAR do
			local nyata = math.min(laju * (tonumber(m) :: number), LARI - selisih)
			T.truthy(kejaran(nyata, 12, 5) > 4, `mode {n}: tertangkap dalam lima detik lari`)
		end
	end
	T.equal(n, 3)
end)
