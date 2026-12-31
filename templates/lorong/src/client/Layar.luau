--!strict
-- Tulisan di layar: tujuan, pesan sebentar, layar hitam, dan kartu akhir.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Layar = {}

local gui = Instance.new("ScreenGui")
gui.Name = "Layar"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 10

local function teks(ukuran: number, tengah: UDim2, lebar: UDim2, z: number): TextLabel
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Position, t.Size = tengah, lebar
	t.Font = Enum.Font.Gotham
	t.TextColor3 = Color3.fromRGB(226, 221, 206)
	t.TextStrokeTransparency = 0.6
	t.TextScaled, t.TextWrapped = true, true
	t.ZIndex = z
	t.Text = ""
	local b = Instance.new("UITextSizeConstraint")
	b.MaxTextSize = ukuran
	b.Parent = t
	t.Parent = gui
	return t
end

local hitam = Instance.new("Frame")
hitam.Size = UDim2.fromScale(1, 1)
hitam.BackgroundColor3 = Color3.new()
hitam.ZIndex = 5
hitam.Parent = gui

local tujuan = teks(20, UDim2.new(0.5, 0, 0, 76), UDim2.new(0.6, 0, 0, 30), 2)
-- Tepat di bawah tujuan: bagian bawah layar milik kedua jempol.
local pesan = teks(22, UDim2.new(0.5, 0, 0, 144), UDim2.new(0.76, 0, 0, 92), 2)
pesan.TextYAlignment = Enum.TextYAlignment.Top
local batasPesan = Instance.new("UISizeConstraint")
batasPesan.MaxSize = Vector2.new(480, 92)
batasPesan.Parent = pesan
local judul = teks(64, UDim2.fromScale(0.5, 0.42), UDim2.fromScale(0.86, 0.2), 6)
local kalimat = teks(24, UDim2.fromScale(0.5, 0.58), UDim2.fromScale(0.8, 0.1), 6)

local giliran = 0

function Layar.mulai()
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

function Layar.gelap(nyala: boolean, detik: number)
	TweenService:Create(hitam, TweenInfo.new(detik), { BackgroundTransparency = if nyala then 0 else 1 }):Play()
end

function Layar.tujuan(isi: string)
	tujuan.Text = isi
end

function Layar.pesan(isi: string, detik: number)
	giliran += 1
	local saya = giliran
	pesan.Text = isi
	task.delay(detik, function()
		if giliran == saya then
			pesan.Text = ""
		end
	end)
end

function Layar.kartu(a: string, b: string)
	judul.Text, kalimat.Text = a, b
end

return Layar
