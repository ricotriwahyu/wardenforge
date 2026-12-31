--!strict
-- Antarmuka seminimal mungkin: satu kalimat di bawah, kartu jam, dan titik ketukan.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local KAPUR = Color3.fromRGB(226, 220, 198)

local Layar = {}

local gui = Instance.new("ScreenGui")
gui.Name = "Ronda"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 5

local function label(posisi: UDim2, ukuran: UDim2, teks: number): TextLabel
	local l = Instance.new("TextLabel")
	l.AnchorPoint = Vector2.new(0.5, 0.5)
	l.Position = posisi
	l.Size = ukuran
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.PatrickHand
	l.TextSize = teks
	l.TextColor3 = KAPUR
	l.TextStrokeTransparency = 1
	l.TextTransparency = 1
	l.TextWrapped = true
	l.Text = ""
	l.Parent = gui
	return l
end

local hitam = Instance.new("Frame")
hitam.Size = UDim2.fromScale(1, 1)
hitam.BackgroundColor3 = Color3.new()
hitam.BackgroundTransparency = 1
hitam.BorderSizePixel = 0
hitam.ZIndex = 5
hitam.Parent = gui

local kalimat = label(UDim2.fromScale(0.5, 0.86), UDim2.new(0.86, 0, 0, 64), 27)
local takarir = label(UDim2.fromScale(0.5, 0.79), UDim2.new(0.86, 0, 0, 36), 22)
local jam = label(UDim2.fromScale(0.5, 0.2), UDim2.new(0.8, 0, 0, 90), 64)
local ketukan = label(UDim2.fromScale(0.5, 0.64), UDim2.new(0.8, 0, 0, 50), 34)
kalimat.ZIndex = 6

local versi: { [TextLabel]: number } = {}

local function tampil(l: TextLabel, teks: string, detik: number)
	versi[l] = (versi[l] or 0) + 1
	local ini = versi[l]
	l.Text = teks
	TweenService:Create(l, TweenInfo.new(0.35), { TextTransparency = 0, TextStrokeTransparency = 0.75 }):Play()
	task.delay(detik, function()
		-- Jangan memudarkan teks yang lebih baru.
		if versi[l] == ini then
			TweenService:Create(l, TweenInfo.new(0.9), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		end
	end)
end

function Layar.mulai()
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

function Layar.kalimat(teks: string, detik: number?)
	tampil(kalimat, teks, detik or 5)
end

function Layar.jam(teks: string)
	tampil(jam, teks, 3.5)
end

-- Takarir untuk pemain tanpa suara: iramanya tertulis, arahnya tetap harus dicari.
function Layar.takarir(jeda: { number })
	local kelompok = { "tok" }
	for _, j in jeda do
		if j <= Config.Irama.jedaKelompok then
			kelompok[#kelompok] ..= "-tok"
		else
			table.insert(kelompok, "tok")
		end
	end
	tampil(takarir, `[ {table.concat(kelompok, "   ")} ]`, 3)
end

local waktuKetuk: { number } = {}
function Layar.ketuk(now: number)
	local terakhir = waktuKetuk[#waktuKetuk]
	if terakhir and now - terakhir >= Config.Irama.jedaSelesai then
		waktuKetuk = {}
	end
	table.insert(waktuKetuk, now)
	local teks = "●"
	for i = 2, #waktuKetuk do
		teks ..= if waktuKetuk[i] - waktuKetuk[i - 1] <= Config.Irama.jedaKelompok then "●" else "   ●"
	end
	tampil(ketukan, teks, Config.Irama.jedaSelesai)
end

function Layar.gelap(detik: number)
	hitam.BackgroundTransparency = 0
	task.delay(detik, function()
		TweenService:Create(hitam, TweenInfo.new(1.6), { BackgroundTransparency = 1 }):Play()
	end)
end

return Layar
