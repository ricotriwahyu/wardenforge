-- Setiap kalimat yang bisa dibaca pemain punya versi Inggris. Menambah teks tanpa terjemahan menggagalkan ini.
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local Cerita = require("../src/shared/Cerita")
local Kamus = require("../src/shared/Inggris")
local Pencapaian = require("../src/shared/Pencapaian")
local TekaTeki = require("../src/shared/TekaTeki")
local Teks = require("../src/shared/Teks")
local Terjemah = require("../src/shared/Terjemah")
local T = require("./harness")

-- Bukan kalimat: nama tombol, tanda baca, harga, dan yang memang tidak diterjemahkan.
local BIARKAN = { "F", "Y", "E", "X", "H", "L3", "Shift", "P", "L", "%s %d", "-" }
local ID = { "id", "ruang", "dari", "ke", "butuh", "selesai", "perlu", "terbaca", "buka_", "diMana_", "abjad" }

local function kalimat(x: any, f: (string, string) -> (), jalur: string)
	if type(x) == "string" then
		if string.find(x, "%a") and not table.find(BIARKAN, x) then
			f(x, jalur)
		end
	elseif type(x) == "table" then
		for k, v in x do
			if not table.find(ID, k) then
				kalimat(v, f, `{jalur}.{k}`)
			end
		end
	end
end

local function periksa(x: any, nama: string)
	kalimat(x, function(teks, jalur)
		T.truthy(Kamus[teks] or Terjemah.ke(teks), `{jalur} belum ada terjemahannya: "{teks}"`)
	end, nama)
end

T.it("bahasa: semua kalimat di data punya pasangan Inggris", function()
	periksa(Teks, "Teks")
	periksa(Pencapaian.daftar, "Pencapaian")
	periksa({ Cerita.pembuka, Cerita.akhir, Cerita.adegan }, "Cerita")
	for _, b in Cerita.babak do
		periksa({ b.buka, b.beres }, "Cerita.babak")
	end
	for _, b in TekaTeki.benda do
		periksa({ b.nama, b.petunjuk }, "TekaTeki.benda")
	end
	for _, t in TekaTeki.tujuan do
		periksa({ t.teks }, "TekaTeki.tujuan")
	end
end)

T.it("bahasa: tombol yang ditulis langsung di kode dan di map juga", function()
	for _, berkas in { "Main.server", "Interaksi", "Utak", "Lobi", "Sekolah" } do
		local isi = string.gsub(fs.readFile(`src/server/{berkas}.luau`), "bertag%b()", "")
		isi = string.gsub(isi, "GetAttribute%b()", "")
		for potong in string.gmatch(isi, "[^%w]prompt(%b())") do
			for teks in string.gmatch(potong, '"([^"]+)"') do
				periksa(teks, berkas)
			end
		end
		for baris in string.gmatch(isi, "ActionText[^\n]+") do
			for teks in string.gmatch(baris, '"([^"]+)"') do
				periksa(teks, berkas)
			end
		end
	end
	for _, p in serde.decode("json", fs.readFile("maps/map.json")).parts do
		local a = p.attributes
		if a and a.TempatId then
			periksa(a.Nama, "map")
		elseif a and a.Teks then
			periksa(a.Teks, "map")
		end
	end
end)

-- Kalimat yang dirakit dengan backtick tidak ada di Teks, jadi tidak terlihat oleh pemeriksaan di atas.
T.it("bahasa: tidak ada kalimat yang dirakit langsung di kode klien", function()
	for _, berkas in fs.readDir("src/client") do
		if string.find(berkas, "%.luau$") and berkas ~= "DebugMonster.luau" then
			for baris in string.gmatch(fs.readFile(`src/client/{berkas}`), "[^\n]+") do
				if not string.find(baris, "warn%(") and not string.find(baris, "^%s*%-%-") then
					for isi in string.gmatch(baris, "`([^`]+)`") do
						local kata = string.gsub(string.gsub(isi, "%b<>", ""), "%b{}", "")
						T.truthy(not string.find(kata, "%a%a%a+ %a%a%a+"), `{berkas}: {isi}`)
					end
				end
			end
		end
	end
end)

T.it("bahasa: kalimat rakitan, dan tempat isinya sama jumlahnya", function()
	T.equal(Terjemah.ke("Bel ke-3"), "Bell 3")
	T.equal(Terjemah.ke("Terkunci. Butuh Kunci gerbang, Buku absen"), "Locked. You need Gate key, Register")
	T.equal(
		Terjemah.ke("Sari pulang. Namanya kamu coret di denah."),
		"Sari went home. You cross the name off the plan."
	)
	T.equal(
		Terjemah.ke("Belum waktunya. Baca buku piket di ruang penjaga."),
		"Not yet. Read the duty book in the caretaker's room."
	)
	T.equal(Terjemah.ke("BUKU KENAKALAN  3/22"), "MISCHIEF BOOK  3/22")
	T.equal(Terjemah.ke("Hidup lagi  R$ 25"), "Come back  R$ 25")
	T.equal(Terjemah.ke("Sari_01 menemukan kunci gerbang."), "Sari_01 found: gate key.")
	T.equal(Terjemah.ke("Sari menemukan pita Bu Sekar."), "Sari found: miss Sekar's ribbon.")
	T.truthy(Terjemah.ke(`"{Teks.intip.tahu[1]}"`) ~= nil, "bisikannya")
	T.equal(Terjemah.ke("Pemain_123"), nil)
	T.equal(Terjemah.ke("12:07"), nil)
	for asal, inggris in Kamus do
		local function urutan(x: string): string
			local s = ""
			for t in string.gmatch(x, "%%[sd]") do
				s ..= t
			end
			return s
		end
		T.equal(urutan(inggris), urutan(asal), asal)
	end
end)
