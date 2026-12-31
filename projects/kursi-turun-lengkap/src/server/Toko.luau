--!strict
--[[
	Satu-satunya tempat pembelian Robux. Donasi dan nyawa cadangan.

	Nota disimpan dulu, baru Roblox diberi tahu "sudah" (PurchaseGranted). Kalau penyimpanannya gagal atau
	produknya tidak dikenal, jawabannya "belum", dan Roblox mengirim nota yang sama lagi nanti: tidak ada uang
	pemain yang hilang, dan tidak ada yang dihitung dua kali.
]]

local CollectionService = game:GetService("CollectionService")
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Produk = require(Shared.Config).Produk
local Teks = require(Shared.Teks)
local Nota = require(script.Parent.Logic.Nota)
local Gerbang = require(script.Parent.Gerbang)

export type Kait = {
	ikut: (Player) -> boolean,
	pesan: (Player, string) -> (),
	gugur: (Player) -> boolean, -- sedang bisa dihidupkan
	hidupkan: (siapa: Player, oleh: Player) -> boolean,
}

local Toko = {}

local kait: Kait
local toko: DataStore? = nil
local peringkat: OrderedDataStore? = nil
local sementara: { [number]: any } = {} -- hanya Studio tanpa akses DataStore
local incaran: { [Player]: Player } = {}
local memakai: { [Player]: boolean } = {}
local menunggu: { [Player]: number } = {} -- jendela pembelian yang sedang terbuka

local function kunci(id: number): string
	return `pemain_{id}`
end

local function ubah(id: number, f: (any) -> any): (boolean, Nota.Data?)
	local t = toko
	if not t then
		if not RunService:IsStudio() then
			return false, nil
		end
		sementara[id] = f(sementara[id])
		return true, sementara[id]
	end
	local ok, hasil = pcall(function()
		return t:UpdateAsync(kunci(id), function(lama)
			return f(lama), { id }
		end)
	end)
	if not ok then
		warn(`pembelian tidak tersimpan: {hasil}`)
	end
	return ok, if ok then hasil else nil
end

local function kabarkan(player: Player, d: Nota.Data)
	player:SetAttribute("Cadangan", d.cadangan)
end

local function naikkanPeringkat(id: number, total: number)
	local p = peringkat
	if p and total > 0 then
		local ok, salah = pcall(function()
			p:SetAsync(tostring(id), total, { id })
		end)
		if not ok then
			warn(`papan donatur belum ikut berubah: {salah}`) -- totalnya aman; disamakan lagi saat ia masuk
		end
	end
end

-- Memakai satu nyawa cadangan. Dikembalikan kalau ternyata orangnya sudah tidak perlu dihidupkan.
local function pakai(player: Player, untuk: Player)
	if memakai[player] or not kait.gugur(untuk) then
		return
	end
	memakai[player] = true
	local terpakai = false
	local ok, d = ubah(player.UserId, function(lama)
		local baru
		baru, terpakai = Nota.pakai(lama)
		return baru
	end)
	if ok and terpakai and not kait.hidupkan(untuk, player) then
		ok, d = ubah(player.UserId, Nota.kembalikan)
	end
	if ok and d then
		kabarkan(player, d)
	end
	memakai[player] = nil
end

local function kenali(produk: number): (Nota.Jenis?, number)
	if produk ~= 0 then
		if produk == Produk.nyawa.id then
			return "nyawa", Produk.nyawa.robux
		end
		for _, x in Produk.donasi do
			if x.id == produk then
				return "donasi", x.robux
			end
		end
	end
	return nil, 0
end

local function terimaNota(nota: any): Enum.ProductPurchaseDecision
	local jenis, robux = kenali(nota.ProductId)
	if not jenis then
		warn(`produk {nota.ProductId} tidak ada di Config.Produk; notanya ditahan`)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local baru = false
	local ok, d = ubah(nota.PlayerId, function(lama)
		local data
		data, baru = Nota.catat(lama, nota.PurchaseId, jenis, robux)
		return data
	end)
	if not ok or not d then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local player = Players:GetPlayerByUserId(nota.PlayerId)
	if jenis == "donasi" then
		task.spawn(naikkanPeringkat, nota.PlayerId, d.total)
	end
	if player then
		menunggu[player] = nil
		kabarkan(player, d)
		if baru then
			kait.pesan(player, if jenis == "donasi" then Teks.toko.terimaKasih else Teks.toko.nyawaMasuk)
			local untuk = incaran[player]
			if jenis == "nyawa" and untuk and untuk.Parent then
				task.spawn(pakai, player, untuk)
			end
		end
	end
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

local function tawarkan(player: Player, produk: number)
	if produk == 0 then
		kait.pesan(player, Teks.toko.belumBuka)
		return
	end
	menunggu[player] = os.clock() + 60
	MarketplaceService:PromptProductPurchase(player, produk)
end

local nama: { [number]: string } = {}
local function namaDari(id: number): string
	if not nama[id] then
		local ok, hasil = pcall(function()
			return Players:GetNameFromUserIdAsync(id)
		end)
		if not ok then
			return "?"
		end
		nama[id] = hasil
	end
	return nama[id]
end

local function perbaruiPapan()
	local p = peringkat
	if not p then
		return
	end
	local ok, hasil = pcall(function()
		return p:GetSortedAsync(false, 10):GetCurrentPage()
	end)
	if not ok then
		return
	end
	local daftar = {}
	for _, x in hasil do
		table.insert(daftar, { nama = namaDari(tonumber(x.key) or 0), robux = x.value })
	end
	local isi = HttpService:JSONEncode(daftar)
	for _, papan in CollectionService:GetTagged("PapanDonatur") do
		papan:SetAttribute("Daftar", isi)
	end
end

function Toko.masuk(player: Player)
	local d
	if toko then
		local ok, hasil = pcall(function()
			return (toko :: DataStore):GetAsync(kunci(player.UserId))
		end)
		d = if ok then hasil else nil
	else
		d = sementara[player.UserId]
	end
	local data = Nota.baca(d)
	kabarkan(player, data)
	naikkanPeringkat(player.UserId, data.total)
end

function Toko.keluar(player: Player)
	incaran[player], memakai[player], menunggu[player] = nil, nil, nil
	for siapa, untuk in incaran do
		if untuk == player then
			incaran[siapa] = nil
		end
	end
end

-- Masih ada yang mungkin dihidupkan: malamnya jangan ditutup dulu.
function Toko.adaHarapan(): boolean
	if Produk.nyawa.id ~= 0 then
		return true
	end
	for _, player in Players:GetPlayers() do
		if (tonumber(player:GetAttribute("Cadangan")) or 0) > 0 then
			return true
		end
	end
	return false
end

function Toko.sedangMembeli(): boolean
	for _, sampai in menunggu do
		if sampai > os.clock() then
			return true
		end
	end
	return false
end

-- Alat uji Studio.
function Toko.ujiCadangan(player: Player)
	sementara[player.UserId] = Nota.kembalikan(sementara[player.UserId])
	kabarkan(player, sementara[player.UserId])
end

function Toko.mulai(k: Kait)
	kait = k
	local ok = pcall(function()
		toko = DataStoreService:GetDataStore("Pembelian")
		peringkat = DataStoreService:GetOrderedDataStore("Donatur")
		if RunService:IsStudio() then
			(toko :: DataStore):GetAsync("periksa")
		end
	end)
	if RunService:IsStudio() and not (ok and game.PlaceId ~= 0) then -- tempat baru, atau akses API-nya belum dinyalakan
		toko, peringkat = nil, nil
	end
	MarketplaceService.ProcessReceipt = terimaNota
	-- Hanya untuk tahu jendelanya sudah ditutup. Barangnya selalu dari ProcessReceipt.
	MarketplaceService.PromptProductPurchaseFinished:Connect(function(id, _, dibeli)
		local player = Players:GetPlayerByUserId(id)
		if player then
			menunggu[player] = if dibeli then os.clock() + 15 else nil
		end
	end)
	local remote = (Shared:WaitForChild("Remotes") :: any).Toko
	Gerbang.terima(remote, { "string", "number" }, { perDetik = 1, puncak = 3 }, kait.ikut, function(player, apa, n)
		if apa == "donasi" then
			local x = Produk.donasi[n]
			if x then
				tawarkan(player, x.id)
			end
		elseif apa == "nyawa" then
			local untuk = Players:GetPlayerByUserId(n)
			if not untuk or not kait.gugur(untuk) then
				return
			end
			incaran[player] = untuk
			if (tonumber(player:GetAttribute("Cadangan")) or 0) > 0 then
				pakai(player, untuk)
			else
				tawarkan(player, Produk.nyawa.id)
			end
		end
	end)
	task.spawn(function()
		while true do
			perbaruiPapan()
			task.wait(Produk.papan)
		end
	end)
end

return Toko
