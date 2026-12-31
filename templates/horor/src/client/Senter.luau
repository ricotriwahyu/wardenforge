--!strict
-- Senter pemain: Input Action System untuk keyboard, gamepad, dan sentuh.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local Remote: RemoteEvent =
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"):WaitForChild("Senter") :: RemoteEvent

local Senter = {}

local function ikat(aksi: InputAction, tombol: Enum.KeyCode)
	local binding = Instance.new("InputBinding")
	binding.KeyCode = tombol
	binding.Parent = aksi
end

local function tombolSentuh(): TextButton
	local gui = Instance.new("ScreenGui")
	gui.Name = "TombolSenter"
	gui.ResetOnSpawn = false
	local tombol = Instance.new("TextButton")
	tombol.AnchorPoint = Vector2.new(1, 1)
	-- Di atas tombol lompat bawaan.
	tombol.Position = UDim2.new(1, -28, 1, -190)
	tombol.Size = UDim2.fromOffset(74, 74)
	tombol.BackgroundColor3 = Color3.fromRGB(20, 22, 20)
	tombol.BackgroundTransparency = 0.45
	tombol.TextColor3 = Color3.fromRGB(226, 220, 198)
	tombol.Font = Enum.Font.PatrickHand
	tombol.TextSize = 22
	tombol.Text = "Senter"
	local sudut = Instance.new("UICorner")
	sudut.CornerRadius = UDim.new(1, 0)
	sudut.Parent = tombol
	tombol.Parent = gui
	gui.Parent = player:WaitForChild("PlayerGui")

	local function perbarui()
		gui.Enabled = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	end
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(perbarui)
	perbarui()
	return tombol
end

function Senter.mulai()
	local konteks = Instance.new("InputContext")
	konteks.Name = "Ronda"
	local aksi = Instance.new("InputAction")
	aksi.Name = "Senter"
	aksi.Type = Enum.InputActionType.Bool
	aksi.Parent = konteks
	ikat(aksi, Enum.KeyCode.F)
	ikat(aksi, Enum.KeyCode.ButtonY)
	local sentuh = Instance.new("InputBinding")
	sentuh.UIButton = tombolSentuh()
	sentuh.Parent = aksi
	konteks.Parent = player:WaitForChild("PlayerScripts")

	-- Cahaya menempel pada kamera dengan sedikit tertinggal, seperti dipegang tangan.
	local pegangan = Instance.new("Attachment")
	pegangan.Name = "Senter"
	pegangan.Parent = workspace.Terrain
	local lampu = Instance.new("SpotLight")
	lampu.Face = Enum.NormalId.Front
	lampu.Range = 60
	lampu.Angle = 46
	lampu.Brightness = 2.4
	lampu.Color = Color3.fromRGB(255, 236, 205)
	lampu.Shadows = true
	lampu.Parent = pegangan

	local nyala = true
	aksi.Pressed:Connect(function()
		nyala = not nyala
		lampu.Enabled = nyala
		Remote:FireServer(nyala)
	end)

	local arah = CFrame.identity
	RunService.RenderStepped:Connect(function(dt)
		local kamera = workspace.CurrentCamera
		if not kamera then
			return
		end
		arah = arah:Lerp(kamera.CFrame.Rotation, 1 - math.exp(-dt * 14))
		pegangan.WorldCFrame = arah + kamera.CFrame * Vector3.new(0.5, -0.5, 0)
		-- Senter di kepala sendiri hanya untuk dilihat pemain lain.
		local karakter = player.Character
		local kepala = karakter and karakter:FindFirstChild("Head")
		local badan = kepala and kepala:FindFirstChild("SenterBadan")
		if badan and badan:IsA("SpotLight") then
			badan.Enabled = false
		end
	end)
end

return Senter
