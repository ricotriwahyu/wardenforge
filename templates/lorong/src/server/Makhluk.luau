--!strict
-- Badan yang berjalan dan ditabrak: rig R15 bawaan. Yang terlihat adalah model Blender dari RupaHantu di klien;
-- rig gelap ini hanya tampil kalau modelnya tidak ada.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")

local Makhluk = {}

function Makhluk.buat(): Model
	local d = Instance.new("HumanoidDescription")
	d.HeightScale, d.WidthScale, d.DepthScale, d.HeadScale = 1.05, 0.7, 0.75, 0.95
	d.BodyTypeScale, d.ProportionScale = 1, 1
	local kulit = Color3.fromRGB(34, 32, 30)
	d.HeadColor, d.TorsoColor = kulit, Color3.fromRGB(22, 21, 22)
	d.LeftArmColor, d.RightArmColor = kulit, kulit
	d.LeftLegColor, d.RightLegColor = Color3.fromRGB(18, 18, 19), Color3.fromRGB(18, 18, 19)
	local model = Players:CreateHumanoidModelFromDescriptionAsync(d, Enum.HumanoidRigType.R15)
	model.Name = "Monster"
	for _, x in model:GetDescendants() do
		if x:IsA("LuaSourceContainer") or x:IsA("Decal") then
			x:Destroy() -- skrip pemain dan wajah tersenyum
		elseif x:IsA("BasePart") then
			x.Material = Enum.Material.Fabric
		end
	end
	CollectionService:AddTag(model, "RupaHantu")
	return model
end

return Makhluk
