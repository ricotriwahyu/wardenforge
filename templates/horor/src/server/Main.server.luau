--!strict
--[[
	Pengendali ronda. Semua keputusan ada di sini dan di Logic/; klien hanya dikabari.
	Klien tidak pernah diberi tahu apakah sebuah panggilan asli atau tiruan.
]]

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Irama = require(script.Parent.Logic.Irama)
local Jejak = require(script.Parent.Logic.Jejak)
local Kampung = require(script.Parent.Kampung)
local Malam = require(script.Parent.Logic.Malam)

local Remotes = ReplicatedStorage.Shared:WaitForChild("Remotes") :: any
local Bunyi: RemoteEvent = Remotes.Bunyi
local Kejadian: RemoteEvent = Remotes.Kejadian
local Peniru: UnreliableRemoteEvent = Remotes.Peniru
local Senter: RemoteEvent = Remotes.Senter

type Peronda = {
	irama: Irama.Irama,
	garduId: string?,
	jejak: Jejak.Jejak,
	senterTerakhir: number,
}

local TEMPO = { dalam = Config.Panggilan.jedaDalam, antar = Config.Panggilan.jedaAntar }
local LANGKAH = 0.1

local peronda: { [Player]: Peronda } = {}
local malam: Malam.Malam? = nil
local waktu = 0
local sasaran: Player? = nil
local hadir = false

local function akar(player: Player): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

local function siap(player: Player): boolean
	return player.Presence == Enum.PlayerPresence.Connected and akar(player) ~= nil
end

local function pilihSasaran(utama: Player?)
	if utama and siap(utama) then
		sasaran = utama
		return
	end
	local calon: { Player } = {}
	for _, player in Players:GetPlayers() do
		if siap(player) then
			table.insert(calon, player)
		end
	end
	sasaran = if #calon > 0 then calon[math.random(#calon)] else nil
end

local BURUK = { terjebak = true, terlambat = true, diam = true, alarmPalsu = true, alarmPalsuPadam = true }

local function siarkan(daftar: { Malam.Kejadian }, pelaku: Player?)
	local m = malam
	for _, k in daftar do
		local rumah, panggilan = k.rumah, k.panggilan
		if k.jenis == "panggilan" and panggilan then
			-- `peniru` dan sandinya sengaja tidak ikut dikirim.
			Kejadian:FireAllClients("panggilan", panggilan.rumah.id, panggilan.jeda)
		elseif k.jenis == "hasil" and k.hasil and rumah then
			if k.padam then
				Kampung.kedip(rumah.id, false)
			elseif k.hasil == "aman" then
				Kampung.kedip(rumah.id, true)
			end
			if BURUK[k.hasil] then
				pilihSasaran(pelaku)
			elseif k.usir then
				for _, p in peronda do
					p.jejak:redakan(waktu + Config.Peniru.jedaSetelahUsir, false)
				end
			end
			if k.hasil ~= "tertangkap" then
				Kejadian:FireAllClients("hasil", k.hasil, rumah.id, rumah.nama)
			else
				Kejadian:FireAllClients("hasil", "terjebak", rumah.id, rumah.nama)
			end
		elseif k.jenis == "catatan" then
			if pelaku then
				Kejadian:FireClient(pelaku, "catatan", k.hasil)
			end
		elseif k.jenis == "ancaman" then
			workspace:SetAttribute("Ancaman", k.tingkat)
		elseif k.jenis == "jam" then
			workspace:SetAttribute("Jam", k.label)
			Kejadian:FireAllClients("jam", k.label, k.indeks)
		elseif k.jenis == "selesai" then
			Kejadian:FireAllClients("selesai", k.menang, k.menyala, k.total)
		end
	end
	if m then
		workspace:SetAttribute("RumahMenyala", (m:jumlahMenyala()))
	end
end

local function tangkap(player: Player)
	local m, data = malam, peronda[player]
	if not m or not data then
		return
	end
	data.jejak:redakan(waktu + Config.Peniru.jedaSetelahTangkap, true)
	data.irama:kosongkan()
	Kejadian:FireClient(player, "tertangkap")
	local root = akar(player)
	if root and player.Character then
		player.Character:PivotTo(Kampung.titikMulai())
	end
	siarkan(m:tertangkap(), player)
end

local function diketuk(player: Player, garduId: string, bambu: BasePart)
	local data, root = peronda[player], akar(player)
	if not data or not root then
		return
	end
	if (root.Position - bambu.Position).Magnitude > Config.Gardu.jarakMaksimumServer then
		return
	end
	if data.garduId ~= garduId then
		data.irama:kosongkan()
		data.garduId = garduId
	end
	if not data.irama:ketuk(waktu) then
		return
	end
	-- Pengetuk sudah mendengar bunyinya sendiri secara lokal.
	for _, lain in Players:GetPlayers() do
		if lain ~= player then
			Bunyi:FireClient(lain, garduId)
		end
	end
end

local kirimTerakhir = 0
local terlihat = false

local function gerakkanPeniru(m: Malam.Malam, dt: number)
	local posisiSasaran: vector? = nil
	for player, data in peronda do
		local root = akar(player)
		if root and siap(player) then
			data.jejak:catat(waktu, root.Position :: any)
		end
	end
	local target = sasaran
	if target == nil or peronda[target] == nil or not siap(target) then
		pilihSasaran(nil)
		target = sasaran
	end
	local kena = false
	if target and peronda[target] then
		posisiSasaran, kena = peronda[target].jejak:langkah(waktu, dt, m.ancaman)
	end
	if posisiSasaran and target then
		if waktu - kirimTerakhir >= 1 / Config.Peniru.kirimPerDetik then
			kirimTerakhir = waktu
			Peniru:FireAllClients(posisiSasaran, target.UserId)
		end
		terlihat = true
		if kena then
			tangkap(target)
		end
	elseif terlihat then
		terlihat = false
		-- Lewat jalur andal: kalau paket "hilang" lolos, sosoknya membeku di layar.
		Kejadian:FireAllClients("peniruHilang")
	end
end

local function jalankanMalam()
	local baru = Malam.new(Config.Malam, TEMPO, Kampung.rumah(), function()
		return math.random()
	end)
	Kampung.tulisPapan(Config.Malam.jam, baru.sandi)
	for _, rumah in baru.rumah do
		Kampung.nyalakan(rumah.id, not rumah.kosong)
	end
	workspace:SetAttribute("Fase", "persiapan")
	workspace:SetAttribute("Ancaman", 0)
	Kejadian:FireAllClients("persiapan")
	task.wait(Config.Malam.persiapan)

	waktu = 0
	kirimTerakhir = 0
	for _, data in peronda do
		data.jejak = Jejak.new(Config.Peniru)
		data.irama:kosongkan()
	end
	malam = baru
	workspace:SetAttribute("Fase", "malam")
	while not baru.selesai and hadir do
		local dt = task.wait(LANGKAH)
		waktu += dt
		siarkan(baru:langkah(waktu), nil)
		for player, data in peronda do
			local pola = data.irama:ambil(waktu)
			if pola and data.garduId then
				siarkan(baru:dengar(data.garduId, pola), player)
			end
		end
		if not baru.selesai then
			gerakkanPeniru(baru, dt)
		end
	end
	malam = nil
	if terlihat then
		terlihat = false
		Kejadian:FireAllClients("peniruHilang")
	end
	workspace:SetAttribute("Fase", "selesai")
	workspace:SetAttribute("Ancaman", 0)
	task.wait(Config.Malam.jedaAkhir)
end

local function pasangSenter(character: Model)
	local kepala = character:WaitForChild("Head", 10)
	if kepala and kepala:IsA("BasePart") then
		local lampu = Instance.new("SpotLight")
		lampu.Name = "SenterBadan"
		lampu.Range = 45
		lampu.Angle = 50
		lampu.Brightness = 2
		lampu.Color = Color3.fromRGB(255, 236, 205)
		lampu.Parent = kepala
	end
end

local function masuk(player: Player)
	peronda[player] = {
		irama = Irama.new(Config.Irama),
		garduId = nil,
		jejak = Jejak.new(Config.Peniru),
		senterTerakhir = 0,
	}
	local function karakter(character: Model)
		task.spawn(pasangSenter, character)
		local humanoid = character:WaitForChild("Humanoid", 10)
		if humanoid and humanoid:IsA("Humanoid") then
			humanoid.Died:Once(function()
				-- Reset karakter saat dibuntuti bukan jalan keluar gratis.
				local data = peronda[player]
				if malam and data then
					if terlihat and sasaran == player then
						siarkan((malam :: Malam.Malam):tertangkap(), player)
					end
					data.jejak:redakan(waktu + Config.Peniru.jedaSetelahTangkap, true)
				end
			end)
		end
	end
	player.CharacterAdded:Connect(karakter)
	if player.Character then
		karakter(player.Character)
	end
end

Senter.OnServerEvent:Connect(function(player, nyala)
	local data = peronda[player]
	if type(nyala) ~= "boolean" or not data or os.clock() - data.senterTerakhir < 0.1 then
		return
	end
	data.senterTerakhir = os.clock()
	local character = player.Character
	local kepala = character and character:FindFirstChild("Head")
	local lampu = kepala and kepala:FindFirstChild("SenterBadan")
	if lampu and lampu:IsA("SpotLight") then
		lampu.Enabled = nyala
	end
end)

Players.PlayerAdded:Connect(masuk)
Players.PlayerRemoving:Connect(function(player)
	peronda[player] = nil
	if sasaran == player then
		sasaran = nil
	end
end)
for _, player in Players:GetPlayers() do
	masuk(player)
end
Kampung.pasangKentongan(diketuk)

-- Kaitan playtest untuk AI/pengembang. Tidak pernah ada di server publik.
if RunService:IsStudio() then
	local uji = Instance.new("BindableFunction")
	uji.Name = "UjiRonda"
	uji.OnInvoke = function(perintah: string, nilai: any): any
		local m = malam
		if perintah == "keadaan" then
			return HttpService:JSONEncode({
				fase = workspace:GetAttribute("Fase"),
				waktu = waktu,
				jam = if m then m.jam else 0,
				ancaman = if m then m.ancaman else 0,
				menyala = if m then (m:jumlahMenyala()) else 0,
				sandi = if m then m.sandi[m.jam] else nil,
				panggilan = if m and m.panggilan
					then {
						rumah = m.panggilan.rumah.id,
						gardu = m.panggilan.rumah.garduId,
						peniru = m.panggilan.peniru,
						kelompok = m.panggilan.kelompok,
						sisa = m.panggilan.batas - waktu,
					}
					else nil,
				terlihat = terlihat,
			})
		elseif perintah == "maju" and type(nilai) == "number" then
			waktu += nilai
			return waktu
		elseif perintah == "ancaman" and m and type(nilai) == "number" then
			m.ancaman = nilai
			workspace:SetAttribute("Ancaman", nilai)
			return nilai
		end
		return nil
	end
	uji.Parent = ServerStorage
end

while true do
	hadir = false
	for _, player in Players:GetPlayers() do
		-- Presence baru Connected setelah layar muat (dan iklan pembuka) selesai.
		hadir = hadir or siap(player)
	end
	if hadir then
		local jaga = task.spawn(function()
			while true do
				task.wait(1)
				hadir = #Players:GetPlayers() > 0
			end
		end)
		jalankanMalam()
		task.cancel(jaga)
	else
		task.wait(0.5)
	end
end
