--!strict
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local NaskahTrailer = require(Shared:WaitForChild("NaskahTrailer"))
local Remotes = Shared:WaitForChild("Remotes") :: any

local AdeganTakut = require(script.Parent.AdeganTakut)
local DarahLayar = require(script.Parent.DarahLayar)
local DebugMonster = require(script.Parent.DebugMonster)
local KepalaMonster = require(script.Parent.KepalaMonster)
local Kualitas = require(script.Parent.Kualitas)
local Layar = require(script.Parent.Layar)
local RupaHantu = require(script.Parent.RupaHantu)
local Senter = require(script.Parent.Senter)
local Suasana = require(script.Parent.Suasana)
local Tombol = require(script.Parent.Tombol)
local Trailer = require(script.Parent.Trailer)

local player = Players.LocalPlayer

if not game:IsLoaded() then
	game.Loaded:Wait()
end
Suasana.mulai({ ruang = Config.Suasana :: any }) -- hantunya melayang: ratapan, bukan langkah kaki
RupaHantu.mulai()
DarahLayar.siapkan(Config.Darah)

local rasio = workspace:GetAttribute("Trailer")
if type(rasio) == "string" then
	Trailer.putar(NaskahTrailer, rasio, { judul = "LORONG", ajakan = "Main sekarang di Roblox" }, {
		terkam = function(k)
			task.spawn(RupaHantu.terkam, k.lama)
		end,
	})
	return -- layar judul dibiarkan; hentikan playtest untuk selesai
end

Layar.mulai()
Kualitas.mulai()
KepalaMonster.mulai(Config.TagMonster)
DebugMonster.mulai(Config.TagMonster, Config.Monster.jarakLihat, Config.Monster.sudutLihat)
AdeganTakut.mulai(Config.TitikPenampakan)

local aksi: { [string]: InputAction } = Tombol.mulai({
	{ nama = "Lari", teks = "Lari", tombol = Enum.KeyCode.LeftShift, gamepad = Enum.KeyCode.ButtonL3 },
	{ nama = "Senter", teks = "Senter", tombol = Enum.KeyCode.F, gamepad = Enum.KeyCode.ButtonY },
})
aksi["Lari"].Pressed:Connect(function()
	Remotes.Lari:FireServer(true)
end)
aksi["Lari"].Released:Connect(function()
	Remotes.Lari:FireServer(false)
end)
local nyalakan, senter = Senter.mulai(), true
local function perbaruiSenter()
	nyalakan(senter and player:GetAttribute("Sembunyi") == nil)
end
aksi["Senter"].Pressed:Connect(function()
	senter = not senter
	perbaruiSenter()
	Remotes.Senter:FireServer(senter)
end)

Remotes.Bunyi.OnClientEvent:Connect(function(nama: string, posisi: Vector3)
	Suasana.bunyi(nama, posisi)
end)

local kabar: { [string]: (any) -> () } = {}
function kabar.tujuan(d)
	Layar.tujuan(d.teks)
end
function kabar.pesan(d)
	Layar.pesan(if d.petunjuk then `{d.teks}\n{d.petunjuk}` else d.teks, if d.petunjuk then 7 else 3)
end
function kabar.adegan(d)
	AdeganTakut.jalankan(d.id)
end
local diterkam = false
function kabar.mati(d)
	if d.sebab == "jatuh" or not Config.TerkamLayar then
		Suasana.kejut(true)
	else
		Layar.pesan("", 0)
		Layar.tujuan("") -- dikirim ulang server saat hidup lagi
		diterkam = true
		RupaHantu.terkam(1.3)
		diterkam = false
	end
	Layar.gelap(true, 0.08)
	Layar.pesan("", 0)
	if d.nyawa > 0 then
		Layar.kartu("", if d.sebab == "ditemukan" then "Ia melihatmu masuk." else `Sisa kesempatan: {d.nyawa}`)
	end
end
function kabar.hidup()
	DarahLayar.hapus(1.6)
	Layar.kartu("", "")
	Layar.gelap(false, 2)
end
function kabar.akhir(d)
	while diterkam do
		task.wait() -- judul penutup jangan menutupi mukanya
	end
	DarahLayar.hapus(5)
	Layar.gelap(true, 1.5)
	Layar.tujuan("")
	Layar.kartu(d.judul, d.teks)
end
Remotes.Kabar.OnClientEvent:Connect(function(jenis: string, data: any)
	kabar[jenis](data)
end)

player:GetAttributeChangedSignal("Bahaya"):Connect(function()
	Suasana.bahaya(tonumber(player:GetAttribute("Bahaya")) or 0)
end)

-- Di dalam lemari: pintunya jadi tembus pandang untuk pemain itu saja, suara luar teredam, promptnya jadi Keluar.
local tersamar: { BasePart } = {}
player:GetAttributeChangedSignal("Sembunyi"):Connect(function()
	local tempat = player:GetAttribute("Sembunyi")
	for _, p in tersamar do
		p.LocalTransparencyModifier = 0
	end
	table.clear(tersamar)
	Suasana.redam(tempat ~= nil)
	perbaruiSenter()
	local lemari = if type(tempat) == "string" then Config.Sembunyi[tempat] else nil
	if lemari then
		task.wait() -- server memindahkan badan di langkah yang sama; putar kamera sesudahnya
		local kamera = workspace.CurrentCamera
		kamera.CFrame = CFrame.lookAt(kamera.CFrame.Position, kamera.CFrame.Position + lemari.hadap)
	end
	for _, x in CollectionService:GetTagged("TempatSembunyi") do
		local di = x:GetAttribute("TempatId") == tempat
		local prompt = x:FindFirstChildWhichIsA("ProximityPrompt", true)
		if prompt then
			prompt.ActionText = if di then "Keluar" else "Sembunyi"
		end
		if di then
			for _, p in x:GetDescendants() do
				if p:IsA("BasePart") then
					p.LocalTransparencyModifier = 0.82
					table.insert(tersamar, p)
				end
			end
		end
	end
end)

local ruang = ""
RunService.Heartbeat:Connect(function()
	local posisi = workspace.CurrentCamera.CFrame.Position
	local kini = Config.ruangDi(posisi.X, posisi.Z)
	if kini ~= ruang then
		ruang = kini
		Suasana.ruang(kini)
	end
end)
