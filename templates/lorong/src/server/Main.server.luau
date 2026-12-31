--!strict
-- Merakit kedelapan skill di satu lorong. Tiap modul hanya tahu urusannya sendiri; sambungannya di sini.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local TekaTeki = require(Shared.TekaTeki)
local Remotes = Shared:WaitForChild("Remotes") :: any

local Gerbang = require(script.Parent.Gerbang)
local Interaksi = require(script.Parent.Interaksi)
local Makhluk = require(script.Parent.Makhluk)
local Misi = require(Shared.Misi)
local Monster = require(script.Parent.Monster)
local Pengawas = require(script.Parent.Pengawas)
local PanggungTrailer = require(script.Parent.PanggungTrailer)
local Peserta = require(script.Parent.Peserta)
local Sutradara = require(script.Parent.Sutradara)

-- Klien memakai salinan ini untuk trailer dan penampakan.
local contoh = Makhluk.buat()
contoh.Name = "ModelMonster"
contoh.Parent = ReplicatedStorage

if workspace:GetAttribute("Trailer") then
	local awal = require(Shared.NaskahTrailer)[1].titik[1]
	PanggungTrailer.mulai(Vector3.new(awal.x, awal.y, awal.z))
	return -- klien memutar trailer; tidak ada ronde, tidak ada karakter
end

local acak = Random.new()
local function angka(): number
	return acak:NextNumber()
end

local misi = Misi.new(TekaTeki)
local peserta = Peserta.new({ nyawa = Config.Peserta.nyawa, jedaHidup = Config.Peserta.jedaHidup })
local sutradara = Sutradara.new(Config.Sutradara, Config.Adegan :: any, angka)
local lari: { [Player]: boolean } = {}
local tenaga: { [Player]: number } = {}
local monster: Monster.Monster
local selesai = false
local baruHidup: { [Player]: Vector3 } = {} -- belum melangkah dari titik hidupnya

local function akar(player: Player): BasePart?
	local x = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	return if x and x:IsA("BasePart") then x else nil
end

local function hidup(player: Player): boolean
	return peserta:hidup(player.UserId)
end

local function kabari(jenis: string, data: { [string]: any })
	Remotes.Kabar:FireAllClients(jenis, data)
end

local function kirimTujuan(player: Player?)
	local t = misi:tujuanKini()
	local data = { teks = if t then t.teks else "Keluar lewat serambi" }
	if player then
		Remotes.Kabar:FireClient(player, "tujuan", data)
	else
		kabari("tujuan", data)
	end
end

local function bunyi(posisi: Vector3, keras: number, nama: string?)
	monster:dengar(posisi, keras)
	if nama then
		Remotes.Bunyi:FireAllClients(nama, posisi)
	end
end

local function sembunyi(player: Player, tempat: string?)
	local badan = akar(player)
	local lama = player:GetAttribute("Sembunyi")
	if not badan or not peserta:sembunyi(player.UserId, tempat) then
		return
	end
	player:SetAttribute("Sembunyi", tempat)
	if tempat then
		local t = Config.Sembunyi[tempat]
		badan.Anchored = true
		badan.CFrame = CFrame.lookAt(t.dalam, t.dalam + t.hadap)
	elseif type(lama) == "string" then
		local t = Config.Sembunyi[lama]
		badan.CFrame = CFrame.lookAt(t.depan + Vector3.new(0, 0.5, 0), t.depan + t.hadap * 5)
		badan.Anchored = false
	end
end

local function tempatHidup(): Vector3
	return if misi.checkpoint then Config.Checkpoint[misi.checkpoint] else Config.Mulai
end

local function mati(player: Player, sebab: string)
	if not peserta:mati(player.UserId, os.clock()) then
		return
	end
	player:SetAttribute("Sembunyi", nil)
	player:SetAttribute("Bahaya", 0)
	lari[player] = nil
	monster:lupakan(player.UserId, tempatHidup())
	Remotes.Kabar:FireClient(player, "mati", { sebab = sebab, nyawa = peserta.data[player.UserId].nyawa })
end

local function hidupkan(player: Player)
	player:LoadCharacterAsync()
	local badan = player.Character
	local humanoid = badan and badan:FindFirstChildWhichIsA("Humanoid")
	if not badan or not humanoid or not badan:WaitForChild("HumanoidRootPart", 5) then
		return
	end
	local posisi = tempatHidup()
	badan:PivotTo(CFrame.lookAt(posisi, posisi + Vector3.xAxis))
	baruHidup[player] = posisi
	humanoid.WalkSpeed = Config.Gerak.jalan
	tenaga[player] = Config.Gerak.tenaga
	humanoid.Died:Once(function()
		mati(player, "jatuh")
	end)
	Remotes.Kabar:FireClient(player, "hidup", {})
	kirimTujuan(player)
end

-- Yang masih berdiri di titik hidupnya tidak terlihat hantu: ia mungkin sedang membaca tujuan. Tanpa ini
-- pemain yang diam mati berulang sampai nyawanya habis. Sekali melangkah pergi, perlindungannya hilang.
local function terlindung(player: Player, posisi: Vector3): boolean
	local titik = baruHidup[player]
	if titik and ((posisi - titik) * Vector3.new(1, 0, 1)).Magnitude > Config.LangkahAman then
		baruHidup[player] = nil
	end
	return baruHidup[player] ~= nil
end

local function daftarPemain(): { any }
	local daftar = {}
	for _, player in Players:GetPlayers() do
		local badan = akar(player)
		if badan and hidup(player) and not terlindung(player, badan.Position) then
			table.insert(daftar, {
				id = player.UserId,
				posisi = badan.Position :: any,
				sembunyi = player:GetAttribute("Sembunyi"),
			})
		end
	end
	return daftar
end

local model = contoh:Clone()
model.Name = "Monster"
model:PivotTo(CFrame.new(Config.LahirMonster))
model.Parent = workspace
local depan: { [string]: Vector3 } = {}
for id, t in Config.Sembunyi do
	depan[id] = t.depan
end

local kait: Interaksi.Kait = {
	hidup = hidup,
	bunyi = bunyi,
	sembunyi = sembunyi,
	penghuni = function(tempat)
		local id = peserta:penghuni(tempat)
		return if id then Players:GetPlayerByUserId(id) else nil
	end,
	pesan = function(player, teks)
		Remotes.Kabar:FireClient(player, "pesan", { teks = teks })
	end,
	kejadian = function(player, k)
		if k.jenis == "benda" then
			for _, b in TekaTeki.benda do
				if b.id == k.id then
					kabari("pesan", { teks = `{player.DisplayName} menemukan {b.nama}`, petunjuk = b.petunjuk })
				end
			end
		elseif k.jenis == "tujuan" then
			kirimTujuan(nil)
		elseif k.jenis == "checkpoint" then
			kabari("pesan", { teks = "Tersimpan" })
		elseif k.jenis == "akhir" then
			selesai = true
			monster:berhenti()
			for _, a in TekaTeki.akhir do
				if a.id == k.id then
					kabari("akhir", { judul = a.judul, teks = a.teks })
				end
			end
		end
	end,
}

monster = Monster.new({
	model = model,
	aturan = Config.Monster :: any,
	titik = Config.Patroli,
	sembunyi = depan,
	acak = angka,
	pemain = daftarPemain,
	bukaPintu = function(pintu)
		Interaksi.bukaPintu(kait, pintu, monster.akar.Position)
	end,
	tangkap = function(id, lewat)
		local player = Players:GetPlayerByUserId(id)
		if player then
			mati(player, if lewat then "ditemukan" else "tertangkap")
		end
	end,
})
CollectionService:AddTag(model, Config.TagMonster)
Interaksi.mulai(misi, kait)
monster:mulai()

local function siap(player: Player)
	-- Iklan pembuka dan pemuatan bisa lama; ronde menunggu perangkatnya benar-benar siap.
	while player.Parent and player.Presence ~= Enum.PlayerPresence.Connected do
		player:GetPropertyChangedSignal("Presence"):Wait()
	end
	if player.Parent then
		peserta:masuk(player.UserId, os.clock())
	end
end
Players.PlayerAdded:Connect(siap)
for _, player in Players:GetPlayers() do
	task.spawn(siap, player)
end
Players.PlayerRemoving:Connect(function(player)
	peserta:keluar(player.UserId)
	sutradara:keluar(player.UserId)
	monster:lupakan(player.UserId)
	lari[player], tenaga[player], baruHidup[player] = nil, nil, nil
end)

Gerbang.terima(Remotes.Lari, { "boolean" }, { perDetik = 6, puncak = 10 }, hidup, function(player, nyala)
	lari[player] = nyala or nil
end)
Gerbang.terima(Remotes.Senter, { "boolean" }, { perDetik = 5, puncak = 8 }, hidup, function(player, nyala)
	player:SetAttribute("Senter", nyala)
end)

-- Laju, tenaga, dan bunyi langkah dihitung server dari gerak sungguhan, bukan dari kata klien.
local function gerak(player: Player, dt: number)
	local badan = akar(player)
	local humanoid = player.Character and player.Character:FindFirstChildWhichIsA("Humanoid")
	if not badan or not humanoid or not hidup(player) then
		return
	end
	local g = Config.Gerak
	local laju = (badan.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude
	local sisa = tenaga[player] or g.tenaga
	local berlari = lari[player] == true and sisa > 0 and laju > 1
	sisa = math.clamp(sisa + (if berlari then -dt else dt * g.pulih), 0, g.tenaga)
	if sisa <= 0 then
		lari[player] = nil -- harus dilepas dan ditekan lagi
	end
	tenaga[player] = sisa
	player:SetAttribute("Tenaga", math.floor(sisa / g.tenaga * 20) / 20)
	humanoid.WalkSpeed = if berlari or (lari[player] and sisa > 0) then g.lari else g.jalan
	if laju > 1 and not player:GetAttribute("Sembunyi") then
		monster:dengar(badan.Position, if laju > g.jalan + 2 then g.bunyiLari else g.bunyiJalan)
	end
end

local tunggu = 0
RunService.Heartbeat:Connect(function(dt)
	tunggu += dt
	if tunggu < 0.2 or selesai then
		return
	end
	local langkah = tunggu
	tunggu = 0
	local now = os.clock()
	for _, k in peserta:langkah(now) do
		if k.jenis == "hidupkan" then
			local player = Players:GetPlayerByUserId(k.id)
			if player then
				task.spawn(hidupkan, player)
			end
		elseif k.jenis == "kalah" then
			selesai = true
			monster:berhenti()
			kabari("akhir", { judul = "TIDAK ADA YANG KEMBALI", teks = "Lorongnya sunyi lagi." })
		end
	end
	local penonton = {}
	for _, player in Players:GetPlayers() do
		gerak(player, langkah)
		local badan = akar(player)
		if badan and hidup(player) then
			local dikejar = monster.otak.state == "kejar" and monster.otak.sasaran == player.UserId
			local jarak = (badan.Position - monster.akar.Position).Magnitude
			local dekat = math.clamp(1 - jarak / 40, 0, 1) * 0.4
			player:SetAttribute("Bahaya", math.floor((if dikejar then 1 else dekat) * 10) / 10)
			table.insert(penonton, {
				id = player.UserId,
				zona = Config.ruangDi(badan.Position.X, badan.Position.Z),
				progres = misi:progres(),
				dikejar = dikejar,
				aman = player:GetAttribute("Sembunyi") ~= nil,
			})
		end
	end
	for _, k in sutradara:langkah(now, penonton) do
		local player = Players:GetPlayerByUserId(k.pemain)
		if player then
			Remotes.Kabar:FireClient(player, "adegan", { id = k.adegan })
		end
	end
end)

Pengawas.mulai({
	tagMonster = Config.TagMonster,
	hidup = function(player)
		local d = peserta.data[player.UserId]
		return not selesai and d ~= nil and d.status == "hidup"
	end,
	bersembunyi = function(player)
		return player:GetAttribute("Sembunyi") ~= nil
	end,
	tujuan = function()
		local t = misi:tujuanKini()
		if not t then
			return "serambi", Vector3.new(56, 1, -8)
		end
		for _, x in CollectionService:GetTagged("Benda") do
			if x:GetAttribute("BendaId") == t.selesai[1] and x:IsA("BasePart") then
				return t.id, x.Position
			end
		end
		return nil, nil
	end,
})
