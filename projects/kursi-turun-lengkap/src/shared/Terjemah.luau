--!strict
--[[
	Satu kalimat Indonesia menjadi Inggris, juga yang isinya sudah dirakit ("Bel ke-3", "Terkunci. Butuh Kunci gerbang").
	Murni. nil = tidak ada di kamus: tampilkan apa adanya (nama pemain, angka).
]]

local Kamus = require("./Inggris")

local Terjemah = {}

type Pola = { cari: string, hasil: string, panjang: number }
local pola: { Pola } = {}
for asal, inggris in Kamus :: { [string]: string } do
	if string.find(asal, "%%[sd]") then
		local cari = string.gsub(asal, "[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0")
		cari = string.gsub(cari, "%%%%d", "(%%-?%%d+)")
		cari = string.gsub(cari, "%%%%s", "(.+)")
		table.insert(pola, { cari = `^{cari}$`, hasil = inggris, panjang = #asal })
	end
end
-- Yang paling khusus dulu: "Terkunci. Butuh %s" sebelum "%s ...".
table.sort(pola, function(a: Pola, b: Pola): boolean
	return if a.panjang == b.panjang then a.cari < b.cari else a.panjang > b.panjang
end)

local ingatan: { [string]: string | boolean } = {}
local banyak = 0

local function bagian(teks: string, pisah: string): string?
	if not string.find(teks, pisah, 1, true) then
		return nil
	end
	local ada, hasil = false, {}
	for _, x in string.split(teks, pisah) do
		local t = Terjemah.ke(x)
		ada = ada or t ~= nil
		table.insert(hasil, t or x)
	end
	return if ada then table.concat(hasil, pisah) else nil
end

local function cari(teks: string): string?
	-- Ucapan ditulis di dalam tanda kutip.
	local ucapan = string.match(teks, '^"(.+)"$')
	if ucapan then
		local t = Terjemah.ke(ucapan)
		return if t then `"{t}"` else nil
	end
	-- Nama benda di tengah kalimat: "kunci gerbang" dari "Kunci gerbang".
	local kapital = Kamus[string.upper(string.sub(teks, 1, 1)) .. string.sub(teks, 2)]
	if kapital then
		return string.lower(string.sub(kapital, 1, 1)) .. string.sub(kapital, 2)
	end
	for _, p in pola do
		local isi = { string.match(teks, p.cari) }
		if #isi > 0 then
			local i = 0
			return (
				string.gsub(p.hasil, "%%[sd]", function()
					i += 1
					local x = isi[i] :: string
					return Terjemah.ke(x) or x
				end)
			)
		end
	end
	return bagian(teks, "  ") or bagian(teks, ", ")
end

function Terjemah.ke(teks: string): string?
	local langsung = Kamus[teks]
	if langsung then
		return langsung
	end
	if not string.find(teks, "%a") then
		return nil
	end
	local ingat = ingatan[teks]
	if ingat == nil then
		if banyak > 600 then
			table.clear(ingatan)
			banyak = 0
		end
		ingat = cari(teks) or false
		ingatan[teks] = ingat
		banyak += 1
	end
	return if type(ingat) == "string" then ingat else nil
end

return Terjemah
