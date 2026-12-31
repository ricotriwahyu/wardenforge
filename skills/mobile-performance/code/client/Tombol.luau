--!strict
--[[
	Satu aksi, tiga perangkat: keyboard, gamepad, dan tombol sentuh, lewat Input Action System.
	Tombol sentuh hanya tampil saat pemain memakai sentuhan, di busur jempol kanan di atas tombol lompat.
]]

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

export type Aksi = { nama: string, teks: string, tombol: Enum.KeyCode, gamepad: Enum.KeyCode }

local Tombol = {}

-- Pusat tombol dari sudut kanan bawah, dalam piksel. Tombol lompat bawaan menempati sudutnya.
local TEMPAT = { Vector2.new(-150, -62), Vector2.new(-62, -172), Vector2.new(-150, -150) }
local UKURAN = 72 -- di atas 48, ukuran sentuh minimum yang nyaman

function Tombol.mulai(daftar: { Aksi }): { [string]: InputAction }
	assert(#daftar <= #TEMPAT, "lebih dari tiga tombol tidak muat di jempol; pakai ProximityPrompt untuk sisanya")
	local gui = Instance.new("ScreenGui")
	gui.Name = "TombolSentuh"
	gui.ResetOnSpawn = false
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	local konteks = Instance.new("InputContext")
	konteks.Name = "Permainan"
	local hasil: { [string]: InputAction } = {}
	for i, a in daftar do
		local aksi = Instance.new("InputAction")
		aksi.Name = a.nama
		aksi.Type = Enum.InputActionType.Bool
		for _, kode in { a.tombol, a.gamepad } do
			local b = Instance.new("InputBinding")
			b.KeyCode = kode
			b.Parent = aksi
		end
		local t = Instance.new("TextButton")
		t.Name = a.nama
		t.AnchorPoint = Vector2.new(0.5, 0.5)
		t.Position = UDim2.new(1, TEMPAT[i].X, 1, TEMPAT[i].Y)
		t.Size = UDim2.fromOffset(UKURAN, UKURAN)
		t.BackgroundColor3 = Color3.fromRGB(18, 20, 19)
		t.BackgroundTransparency = 0.45
		t.TextColor3 = Color3.fromRGB(228, 222, 205)
		t.Font = Enum.Font.GothamMedium
		t.TextSize = 17
		t.TextWrapped = false
		t.Text = a.teks
		local sudut = Instance.new("UICorner")
		sudut.CornerRadius = UDim.new(1, 0)
		sudut.Parent = t
		t.Parent = gui
		local sentuh = Instance.new("InputBinding")
		sentuh.UIButton = t
		sentuh.Parent = aksi
		aksi.Parent = konteks
		hasil[a.nama] = aksi
	end
	konteks.Parent = Players.LocalPlayer:WaitForChild("PlayerScripts")
	local function tampil()
		gui.Enabled = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	end
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(tampil)
	tampil()
	return hasil
end

return Tombol
