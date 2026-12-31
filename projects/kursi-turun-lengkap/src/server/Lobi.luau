--!strict
--[[
	Halaman depan sekolah: pemain berkumpul di lingkaran, menyatakan siap, lalu malamnya dimulai.

	  Server umum      hanya halaman depan. Tiap regu dipindah ke server sendiri (ReservedServerId baru).
	  Server malam     server pesanan itu: menunggu anggotanya datang, main, lalu semua dipulangkan ke server umum.
	  Studio / uji     keduanya di satu server: Lobi.tunggu selesai begitu ada regu yang berangkat.

	Teleport hanya bekerja di game yang sudah diterbitkan.
]]

local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Teks = require(Shared:WaitForChild("Teks")).lobi
local Gerbang = require(script.Parent.Gerbang)
local Regu = require(script.Parent.Regu)

export type Kait = {
	pemain: () -> { Player }, -- yang sudah selesai memuat
	pesan: (Player, string) -> (),
}

local Lobi = {}

local BISA_PINDAH = not RunService:IsStudio() and game.PlaceId ~= 0
Lobi.serverMalam = BISA_PINDAH and game.PrivateServerId ~= "" and game.PrivateServerOwnerId == 0

local kait: Kait
local regu = Regu.new(Config.Lobi.regu, Config.Lobi.hitung)
local buka = false
local mulaiLokal = false
Lobi.mode = "normal"
local modeRegu: { [number]: string } = {}
local sedangPindah: { [Player]: number } = {}

local function akar(player: Player): BasePart?
	local x = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	return if x and x:IsA("BasePart") then x else nil
end

local function papan(nomor: number): BasePart?
	for _, x in CollectionService:GetTagged("PapanRegu") do
		if x:GetAttribute("Regu") == nomor and x:IsA("BasePart") then
			return x
		end
	end
	return nil
end

-- `keMalam`: server baru khusus mereka. Tanpa itu: kembali ke server umum mana pun.
local function pindahkan(daftar: { Player }, keMalam: boolean): boolean
	local opsi = Instance.new("TeleportOptions")
	if keMalam then
		opsi.ReservedServerId = HttpService:GenerateGUID(false)
		opsi:SetTeleportData({ jumlah = #daftar, mode = Lobi.mode })
	end
	for kali = 1, 3 do
		local ok, salah = pcall(function()
			TeleportService:TeleportAsync(game.PlaceId, daftar, opsi)
		end)
		if ok then
			return true
		end
		warn(`pindah server gagal ({kali}): {salah}`)
		task.wait(kali)
	end
	return false
end

local function modeSah(x: any): string
	return if type(x) == "string" and Config.Mode[x] then x else "normal"
end

local function berangkat(daftar: { Player })
	Lobi.mode = modeSah(daftar[1] and daftar[1]:GetAttribute("Mode"))
	for _, p in daftar do
		p:SetAttribute("Regu", nil)
		p:SetAttribute("Siap", nil)
		kait.pesan(p, Teks.berangkat)
	end
	if not BISA_PINDAH then
		mulaiLokal = true
		return
	end
	for _, p in daftar do
		sedangPindah[p] = os.clock() + 20
	end
	if not pindahkan(daftar, true) then
		for _, p in daftar do
			sedangPindah[p] = nil
			if p.Parent then
				kait.pesan(p, Teks.gagal)
			end
		end
	end
end

-- Satu regu satu mode: yang datang belakangan mengikuti, dan siapa pun di dalamnya boleh menggantinya.
local function aturMode(player: Player, mode: string)
	local nomor = regu.di[player.UserId]
	if nomor then
		modeRegu[nomor] = mode
		for _, p in Players:GetPlayers() do
			if regu.di[p.UserId] == nomor then
				p:SetAttribute("Mode", mode)
			end
		end
	else
		player:SetAttribute("Mode", mode)
	end
end

local function lingkaranDi(posisi: Vector3): number?
	for _, x in CollectionService:GetTagged("LingkarRegu") do
		if x:IsA("BasePart") then
			local d = (x.Position - posisi) * Vector3.new(1, 0, 1)
			if d.Magnitude < x.Size.Y / 2 then
				return tonumber(x:GetAttribute("Regu"))
			end
		end
	end
	return nil
end

local function langkah()
	local now = os.clock()
	local ada: { [number]: Player } = {}
	for _, p in kait.pemain() do
		ada[p.UserId] = p
		local badan = akar(p)
		local di = if badan and not (sedangPindah[p] and sedangPindah[p] > now)
			then lingkaranDi(badan.Position)
			else nil
		local lama = regu.di[p.UserId]
		if not regu:pindah(p.UserId, di) then
			if p:GetAttribute("Regu") ~= 0 then
				kait.pesan(p, Teks.penuh)
			end
			p:SetAttribute("Regu", 0) -- 0 = berdiri di lingkaran yang penuh
		else
			p:SetAttribute("Regu", di)
			if di and lama ~= di then
				if regu:baca(di, now).jumlah <= 1 then
					modeRegu[di] = modeSah(p:GetAttribute("Mode"))
				else
					p:SetAttribute("Mode", modeSah(modeRegu[di]))
				end
			end
		end
		p:SetAttribute("Siap", regu.sudahSiap[p.UserId])
	end
	for id in regu.di do
		if not ada[id] then
			regu:pindah(id, nil)
		end
	end
	for _, anggota in regu:langkah(now) do
		local daftar = {}
		for _, id in anggota do
			table.insert(daftar, ada[id])
		end
		task.spawn(berangkat, daftar)
	end
	for n = 1, 4 do
		local x = papan(n)
		if x then
			local k = regu:baca(n, now)
			x:SetAttribute("Jumlah", k.jumlah)
			x:SetAttribute("Siap", k.siap)
			x:SetAttribute("Sisa", if k.sisa then math.ceil(k.sisa) else nil)
		end
	end
end

function Lobi.mulai(k: Kait)
	kait = k
	local remote = Shared:WaitForChild("Remotes"):WaitForChild("Siap") :: RemoteEvent
	Gerbang.terima(remote, { "boolean" }, { perDetik = 4, puncak = 6 }, function()
		return buka
	end, function(player, ya)
		regu:siap(player.UserId, ya)
	end)
	Gerbang.terima((Shared:WaitForChild("Remotes") :: any).Mode, { "string" }, { perDetik = 4, puncak = 6 }, function()
		return buka
	end, function(player, mode)
		aturMode(player, modeSah(mode))
	end)
	Players.PlayerRemoving:Connect(function(player)
		regu:pindah(player.UserId, nil)
		sedangPindah[player] = nil
	end)
	TeleportService.TeleportInitFailed:Connect(function(player)
		sedangPindah[player] = nil
		if player.Parent then
			kait.pesan(player, Teks.gagal)
		end
	end)
	local solo = papan(0)
	if solo then
		local p = Instance.new("ProximityPrompt")
		p.ActionText, p.ObjectText = "Main sendiri", "Gerbang sekolah"
		p.HoldDuration, p.MaxActivationDistance, p.RequiresLineOfSight = 0.6, 11, false
		p:SetAttribute("Lobi", true)
		p.Parent = solo
		p.Triggered:Connect(function(player)
			local badan = akar(player)
			if not buka or not badan or (badan.Position - solo.Position).Magnitude > 16 then
				return
			end
			if not BISA_PINDAH and #kait.pemain() > 1 then
				kait.pesan(player, Teks.soloRamai)
			elseif not (sedangPindah[player] and sedangPindah[player] > os.clock()) then
				berangkat({ player })
			end
		end)
	end
end

-- Untuk alat uji di Studio.
function Lobi.lewati(mode: string?)
	Lobi.mode = modeSah(mode)
	mulaiLokal = true
end

-- Menunggu sampai ada regu yang berangkat di server ini. Di server umum tidak pernah selesai: itu memang tugasnya.
function Lobi.tunggu()
	buka, mulaiLokal = true, false
	while not mulaiLokal do
		langkah()
		task.wait(0.2)
	end
	buka = false
	for _, p in Players:GetPlayers() do
		regu:pindah(p.UserId, nil)
		p:SetAttribute("Regu", nil)
		p:SetAttribute("Siap", nil)
	end
end

-- Server malam: teman yang berangkat bersama tidak selalu selesai memuat bersamaan.
function Lobi.tungguRombongan()
	local sampai = os.clock() + Config.Lobi.tunggu
	while os.clock() < sampai do
		local harap = 1
		for _, p in Players:GetPlayers() do
			-- Data ini lewat klien, jadi hanya dipakai untuk lamanya menunggu dan dibatasi.
			local data: any = p:GetJoinData().TeleportData
			local n = if type(data) == "table" then tonumber(data.jumlah) else nil
			if type(data) == "table" and Config.Mode[data.mode] then
				Lobi.mode = data.mode
			end
			harap = math.max(harap, math.clamp(n or 1, 1, Config.Lobi.regu))
		end
		local ada = kait.pemain()
		if #ada >= harap then
			return
		end
		for _, p in ada do
			kait.pesan(p, string.format(Teks.tunggu, #ada, harap))
		end
		task.wait(1)
	end
end

-- true = semuanya sudah pergi ke server umum.
function Lobi.pulangkan(): boolean
	local daftar = Players:GetPlayers()
	if not BISA_PINDAH or #daftar == 0 or not pindahkan(daftar, false) then
		return false
	end
	local sampai = os.clock() + 25
	while #Players:GetPlayers() > 0 and os.clock() < sampai do
		task.wait(0.5)
	end
	return #Players:GetPlayers() == 0
end

return Lobi
