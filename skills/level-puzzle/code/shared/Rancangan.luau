--!strict
--[[
	Bentuk teka-teki sebagai data, dan pemeriksanya. `periksa` mencoba SEMUA urutan yang mungkin:
	kunci di balik pintunya sendiri, benda yang tak terjangkau, ending yang mustahil, dan jalan buntu
	(pemain sudah tidak bisa mencapai ending mana pun) ketahuan sebelum gamenya dijalankan.
	Aturan yang membuat ini mungkin: benda tidak pernah habis dipakai.
]]

export type Pintu = { id: string, dari: string, ke: string, butuh: { string }? }
export type Benda = { id: string, ruang: string, nama: string, butuh: { string }?, petunjuk: string? }
export type Tujuan = { id: string, teks: string, selesai: { string }, posisi: string? }
export type Akhir = { id: string, ruang: string, judul: string, teks: string, butuh: { string }?, tanpa: { string }? }
export type Rancangan = {
	mulai: string,
	pintu: { Pintu },
	benda: { Benda },
	tujuan: { Tujuan },
	akhir: { Akhir },
}

local Rancangan = {}

local MAX_KEADAAN = 20000

function Rancangan.punya(milik: { [string]: boolean }, butuh: { string }?): boolean
	for _, id in butuh or {} do
		if not milik[id] then
			return false
		end
	end
	return true
end

-- Ruang yang bisa didatangi dengan benda yang dimiliki. Pintu bisa dilewati dua arah.
function Rancangan.ruang(r: Rancangan, milik: { [string]: boolean }): { [string]: boolean }
	local bisa = { [r.mulai] = true }
	repeat
		local bertambah = false
		for _, p in r.pintu do
			if bisa[p.dari] ~= bisa[p.ke] and Rancangan.punya(milik, p.butuh) then
				bisa[p.dari], bisa[p.ke] = true, true
				bertambah = true
			end
		end
	until not bertambah
	return bisa
end

function Rancangan.akhirTerpenuhi(a: Akhir, milik: { [string]: boolean }): boolean
	for _, id in a.tanpa or {} do
		if milik[id] then
			return false
		end
	end
	return Rancangan.punya(milik, a.butuh)
end

function Rancangan.periksa(r: Rancangan): { string }
	local masalah: { string } = {}
	local ada: { [string]: boolean } = {}
	for _, b in r.benda do
		if ada[b.id] then
			table.insert(masalah, `benda "{b.id}" ditulis dua kali`)
		end
		ada[b.id] = true
	end
	local function kenal(daftar: { string }?, siapa: string)
		for _, id in daftar or {} do
			if not ada[id] then
				table.insert(masalah, `{siapa} butuh "{id}", yang tidak ada di daftar benda`)
			end
		end
	end
	for _, p in r.pintu do
		kenal(p.butuh, `pintu "{p.id}"`)
	end
	for _, b in r.benda do
		kenal(b.butuh, `benda "{b.id}"`)
	end
	for _, t in r.tujuan do
		kenal(t.selesai, `tujuan "{t.id}"`)
	end
	for _, a in r.akhir do
		kenal(a.butuh, `akhir "{a.id}"`)
		kenal(a.tanpa, `akhir "{a.id}"`)
	end
	if #r.akhir == 0 then
		table.insert(masalah, "tidak ada ending")
	end
	if #masalah > 0 then
		return masalah
	end

	local pernah: { [string]: boolean } = {}
	local tercapai: { [string]: boolean } = {}
	local buntu: string? = nil
	local jumlah = 0

	-- true kalau dari keadaan ini masih ada ending yang bisa dicapai.
	local ingat: { [string]: boolean } = {}
	local function telusur(milik: { [string]: boolean }): boolean
		local daftar = {}
		for id in milik do
			table.insert(daftar, id)
		end
		table.sort(daftar)
		local kunci = table.concat(daftar, "+")
		if ingat[kunci] ~= nil then
			return ingat[kunci]
		end
		jumlah += 1
		if jumlah > MAX_KEADAAN then
			return true
		end
		local bisa = Rancangan.ruang(r, milik)
		local selamat = false
		for _, a in r.akhir do
			if bisa[a.ruang] and Rancangan.akhirTerpenuhi(a, milik) then
				tercapai[a.id] = true
				selamat = true
			end
		end
		for _, b in r.benda do
			if not milik[b.id] and bisa[b.ruang] and Rancangan.punya(milik, b.butuh) then
				pernah[b.id] = true
				local lanjut = table.clone(milik)
				lanjut[b.id] = true
				if telusur(lanjut) then
					selamat = true
				end
			end
		end
		ingat[kunci] = selamat
		if not selamat and buntu == nil then
			buntu = if kunci == "" then "sejak awal" else `setelah membawa {kunci}`
		end
		return selamat
	end
	telusur({})

	if jumlah > MAX_KEADAAN then
		table.insert(
			masalah,
			`terlalu banyak kemungkinan untuk dibuktikan (lebih dari {MAX_KEADAAN}); pecah jadi beberapa babak`
		)
	end
	for _, b in r.benda do
		if not pernah[b.id] then
			table.insert(masalah, `benda "{b.id}" tidak pernah bisa diambil`)
		end
	end
	for _, a in r.akhir do
		if not tercapai[a.id] then
			table.insert(masalah, `akhir "{a.id}" tidak pernah bisa dicapai`)
		end
	end
	if buntu then
		table.insert(masalah, `softlock {buntu}: tidak ada ending yang bisa dicapai lagi`)
	end
	return masalah
end

return Rancangan
