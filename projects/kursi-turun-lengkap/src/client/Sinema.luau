--!strict
--[[
	Mesin adegan: serangkaian gambar dengan kamera yang bergerak pelan, garis hitam atas bawah, dan satu kalimat.
	Dipakai pembuka dan semua ending. Hanya di klien pemain itu; server tidak menunggu.

	Sinema.main({ gambar }, { judul = "...", tahanHitam = true }) -> true kalau dilewati
]]

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local AdeganTakut = require(script.Parent:WaitForChild("Hantu"):WaitForChild("AdeganTakut"))
local Antarmuka = require(script.Parent:WaitForChild("Antarmuka"))
local EfekAdegan = require(script.Parent:WaitForChild("EfekAdegan"))
local SuasanaHantu = require(script.Parent.Hantu:WaitForChild("Suasana"))
local Teks = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Teks"))
local Tenang = require(script.Parent:WaitForChild("Tenang"))

local Sinema = {}

export type Gambar = {
	teks: string?,
	lama: number,
	dari: Vector3,
	ke: Vector3,
	lihat: Vector3,
	lihatKe: Vector3?,
	sudut: number?, -- FOV
	miring: number?, -- derajat
	getar: number?, -- 1 = biasa
	cahaya: { any }?, -- { posisi, warna, jangkauan, terang }
	bunyi: { { any } }?, -- { { nama, posisi atau nil, tunda } }
	hantu: { Vector3 }?, -- { berdiri di, menghadap }; hantu kedua di 3 dan 4
	rupa: EfekAdegan.Rupa?, -- warna, kabur, dan gelap di tepi; bergeser ke rupaKe
	rupaKe: EfekAdegan.Rupa?,
	redupkan: number?, -- detik saat `cahaya` mati
	mulai: ((wadah: Instance) -> ())?,
	tiap: ((t: number) -> ())?, -- 0..1 sepanjang gambar
	sampai: (() -> boolean)?, -- gambarnya bertahan sampai ini benar; selama itu tidak bisa dilewati
}
export type Opsi = {
	judul: string?,
	tahanHitam: boolean?,
	potong: boolean?, -- potongan langsung antargambar, tanpa tombol lewati (trailer)
	lebar: number?, -- ditambahkan ke tiap FOV (layar tegak)
}

local berjalan, dilewati, bertahan = false, false, false

function Sinema.berjalan(): boolean
	return berjalan
end

function Sinema.lewati()
	dilewati = not bertahan
end

local hitamKini: Frame? = nil

-- Gelap sekejap, seperti mata berkedip. Yang dipindah selama itu tidak terlihat pindahnya.
function Sinema.kedip(detik: number)
	local h = hitamKini
	if h and not Tenang() then
		h.BackgroundTransparency = 0
		task.wait(detik)
		h.BackgroundTransparency = 1
	end
end

local function tunggu(detik: number)
	local sampai = os.clock() + detik
	while os.clock() < sampai and not dilewati do
		task.wait()
	end
end

local function pudar(x: Instance, sifat: string, nilai: number, detik: number)
	TweenService:Create(x, TweenInfo.new(detik), { [sifat] = nilai } :: any):Play()
end

function Sinema.main(gambar: { Gambar }, opsi: Opsi): boolean
	if berjalan or #gambar == 0 then
		return false
	end
	berjalan, dilewati = true, false
	local player = Players.LocalPlayer
	local layar = player:WaitForChild("PlayerGui")
	-- Badan pemain masih berdiri di dekat sesuatu: tanpa ini, tombol "Periksa" muncul di tengah adegan.
	local promptTadi = ProximityPromptService.Enabled
	ProximityPromptService.Enabled = false
	-- Layar permainan menyingkir dulu, lalu kembali persis seperti semula.
	local tadi: { [ScreenGui]: boolean } = {}
	local gui = Instance.new("ScreenGui")
	local function singkirkan()
		for _, g in layar:GetChildren() do
			if g:IsA("ScreenGui") and g ~= gui and (g.Enabled or tadi[g] == nil) then
				tadi[g] = g.Enabled
				g.Enabled = false
			end
		end
	end
	singkirkan()
	gui.Name, gui.IgnoreGuiInset, gui.ResetOnSpawn, gui.DisplayOrder = "Sinema", true, false, 20
	local hitam = Antarmuka.penuh(gui, 0, 1, Color3.new(), 0)
	hitamKini = hitam
	for _, y in { 0, 0.88 } do
		Antarmuka.penuh(gui, y, 0.12, Color3.new(), 0).ZIndex = 2
	end
	local kalimat = Antarmuka.tulis(
		gui,
		UDim2.fromScale(0.14, 0.73),
		UDim2.fromScale(0.72, 0.13),
		if (opsi.lebar or 0) > 0 then 72 else 42,
		""
	)
	kalimat.ZIndex, kalimat.TextTransparency, kalimat.TextStrokeTransparency = 3, 1, 1
	if opsi.potong then
		-- Di pita hitamnya: selalu terbaca, seterang apa pun gambarnya.
		kalimat.Position, kalimat.Size = UDim2.fromScale(0.05, 0.89), UDim2.fromScale(0.9, 0.09)
	end
	local judul = Antarmuka.tulis(
		gui,
		UDim2.fromScale(0.1, 0.4),
		UDim2.fromScale(0.8, 0.2),
		96,
		opsi.judul or "",
		nil,
		nil,
		Antarmuka.RESMI
	)
	judul.ZIndex, judul.TextTransparency = 4, 1
	local alat = UserInputService.PreferredInput
	local kataLewati = if alat == Enum.PreferredInput.Touch
		then Teks.lewatiSentuh
		elseif alat == Enum.PreferredInput.Gamepad then Teks.lewatiGamepad
		else Teks.lewati
	local lewati = Antarmuka.tombol(gui, UDim2.new(1, -196, 0.94, -19), UDim2.fromOffset(176, 38), kataLewati)
	lewati.ZIndex, lewati.BackgroundTransparency, lewati.TextColor3 = 5, 1, Antarmuka.REDUP
	for _, garis in lewati:GetChildren() do
		if garis:IsA("UIStroke") then
			garis:Destroy()
		end
	end
	lewati.Activated:Connect(Sinema.lewati)
	lewati.Visible = not opsi.potong
	gui.Parent = layar
	local tekan = UserInputService.InputBegan:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.ButtonA then
			Sinema.lewati()
		end
	end)

	local kini, mulai = gambar[1], os.clock()
	local sudutAwal = workspace.CurrentCamera.FieldOfView
	RunService:BindToRenderStep("Sinema", Enum.RenderPriority.Last.Value, function()
		local kamera, w = workspace.CurrentCamera, os.clock()
		local t = math.clamp((w - mulai) / (kini.lama + 1), 0, 1)
		local s = TweenService:GetValue(t, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
		local g = if Tenang() then 0 else kini.getar or 1
		-- Badan pemain bukan bagian dari cerita; ia hanya kebetulan berdiri di sana.
		for _, p in Players:GetPlayers() do
			for _, x in if p.Character then p.Character:GetDescendants() else {} do
				if x:IsA("BasePart") then
					x.LocalTransparencyModifier = 1
				end
			end
		end
		singkirkan() -- ada yang baru dibuat atau dinyalakan di tengah adegan
		kamera.CameraType = Enum.CameraType.Scriptable
		kamera.FieldOfView = (kini.sudut or 60) + (opsi.lebar or 0)
		-- Napas kamera yang dipegang tangan.
		kamera.CFrame = CFrame.lookAt(kini.dari:Lerp(kini.ke, s), kini.lihat:Lerp(kini.lihatKe or kini.lihat, s))
			* CFrame.Angles(
				math.noise(w * 0.5 * (1 + g), 1) * 0.012 * g,
				math.noise(w * 0.45 * (1 + g), 2) * 0.012 * g,
				math.noise(w * 0.3, 3) * 0.006 * g + math.rad(kini.miring or 0)
			)
		if kini.tiap then
			kini.tiap(t)
		end
	end)

	tunggu(0.9)
	for urut, b in gambar do
		if dilewati then
			break
		end
		kini, mulai = b, os.clock()
		local wadah = Instance.new("Folder")
		wadah.Name = "AdeganSinema"
		wadah.Parent = workspace
		if b.hantu then
			for i = 1, #b.hantu, 2 do
				local h = AdeganTakut.sosokDi(b.hantu[i], b.hantu[i + 1])
				if h then
					h.Parent = wadah
				end
			end
		end
		if b.cahaya then
			local titik = Instance.new("Attachment")
			titik.Parent = workspace.Terrain
			titik.WorldPosition = b.cahaya[1]
			local l = Instance.new("PointLight")
			l.Color, l.Range, l.Brightness = b.cahaya[2], b.cahaya[3], b.cahaya[4]
			l:AddTag("LampuPenting")
			l.Parent = titik
			if b.redupkan then
				task.delay(b.redupkan, function()
					l.Enabled = false
				end)
			end
			wadah.Destroying:Once(function()
				titik:Destroy()
			end)
		end
		for _, s in b.bunyi or {} do
			task.delay(s[3] or 0, function()
				if wadah.Parent then
					SuasanaHantu.bunyi(s[1], s[2])
				end
			end)
		end
		if b.rupa then
			EfekAdegan.rupa(wadah, gui, b.rupa, b.rupaKe, b.lama)
		end
		if b.mulai then
			task.spawn(b.mulai, wadah)
		end
		kalimat.Text = b.teks or ""
		pudar(hitam, "BackgroundTransparency", 1, if opsi.potong and urut > 1 then 0 else 0.9)
		local muncul = if opsi.potong then 0.25 else 0.8
		pudar(kalimat, "TextTransparency", 0, muncul)
		pudar(kalimat, "TextStrokeTransparency", 0.25, muncul)
		bertahan = b.sampai ~= nil
		lewati.Visible = not bertahan and not opsi.potong
		tunggu(b.lama)
		while b.sampai and not b.sampai() do
			task.wait()
		end
		bertahan = false
		lewati.Visible = not opsi.potong
		if opsi.potong and urut < #gambar then
			kalimat.TextTransparency, kalimat.TextStrokeTransparency = 1, 1
			wadah:Destroy()
			continue
		end
		pudar(hitam, "BackgroundTransparency", 0, 0.6)
		pudar(kalimat, "TextTransparency", 1, 0.5)
		pudar(kalimat, "TextStrokeTransparency", 1, 0.5)
		tunggu(0.7)
		wadah:Destroy()
	end
	if opsi.judul and not dilewati then
		SuasanaHantu.bunyi("stingerBesar")
		judul.TextTransparency = 0
		tunggu(2.4)
		pudar(judul, "TextTransparency", 1, 0.8)
		tunggu(0.9)
	end
	hitam.BackgroundTransparency = 0
	tekan:Disconnect()
	RunService:UnbindFromRenderStep("Sinema")
	for _, p in Players:GetPlayers() do
		for _, x in if p ~= player and p.Character then p.Character:GetDescendants() else {} do
			if x:IsA("BasePart") then
				x.LocalTransparencyModifier = 0
			end
		end
	end
	local kamera = workspace.CurrentCamera
	kamera.CameraType = Enum.CameraType.Custom
	kamera.FieldOfView = sudutAwal
	for g, nyala in tadi do
		if g.Parent then
			g.Enabled = nyala
		end
	end
	ProximityPromptService.Enabled = promptTadi
	hitamKini = nil
	berjalan = false
	for _, x in gui:GetChildren() do
		if x ~= hitam and x:IsA("GuiObject") then
			x.Visible = false
		end
	end
	if not opsi.tahanHitam then
		pudar(hitam, "BackgroundTransparency", 1, 1.2)
	end
	task.delay(1.4, function()
		gui:Destroy() -- `tahanHitam`: pemanggil sudah menutup layarnya sendiri sebelum ini hilang
	end)
	return dilewati
end

return Sinema
