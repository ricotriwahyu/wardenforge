--!strict
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local Senter = {}

function Senter.mulai(): (boolean) -> ()
	local pegangan = Instance.new("Attachment")
	pegangan.Name = "Senter"
	pegangan.Parent = workspace.Terrain
	local lampu = Instance.new("SpotLight")
	lampu.Face = Enum.NormalId.Front
	lampu.Range, lampu.Angle, lampu.Brightness = 55, 48, 2
	lampu.Color = Color3.fromRGB(255, 236, 205)
	lampu.Shadows = true
	-- Kualitas dan Suasana tidak boleh mematikan senter pemain.
	CollectionService:AddTag(lampu, "LampuPenting")
	lampu.Parent = pegangan
	local arah = CFrame.identity
	RunService.RenderStepped:Connect(function(dt)
		local kamera = workspace.CurrentCamera
		arah = arah:Lerp(kamera.CFrame.Rotation, 1 - math.exp(-dt * 14))
		pegangan.WorldCFrame = arah + kamera.CFrame * Vector3.new(0.5, -0.5, 0)
	end)
	return function(nyala)
		lampu.Enabled = nyala
	end
end

return Senter
