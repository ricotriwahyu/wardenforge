--!strict
--[[
	Memasang bentuk asli model Blender di map. `map_build` menaruh kotak tak terlihat bertag "ModelBlender" dengan
	atribut Model; modul ini menaruh mesh-nya tepat di kotak itu. Kotaknya tetap yang ditabrak pemain.
]]
local CollectionService = game:GetService("CollectionService")

local ModelBlender = require(script.Parent.ModelBlender)

local ModelMap = {}

local function pasang(kotak: Instance)
	local nama = kotak:GetAttribute("Model")
	if not kotak:IsA("BasePart") or type(nama) ~= "string" or kotak:FindFirstChild("Bentuk") then
		return
	end
	local bentuk = ModelBlender.ambil(nama)
	if not bentuk or not kotak.Parent then
		return
	end
	bentuk.Name = "Bentuk"
	bentuk.Size *= kotak.Size.Y / bentuk.Size.Y
	bentuk.CFrame = kotak.CFrame
	bentuk.Anchored = true
	bentuk.CanCollide = false
	bentuk.Parent = kotak
end

function ModelMap.mulai()
	CollectionService:GetInstanceAddedSignal("ModelBlender"):Connect(function(kotak)
		task.spawn(pasang, kotak)
	end)
	for _, kotak in CollectionService:GetTagged("ModelBlender") do
		task.spawn(pasang, kotak)
	end
end

return ModelMap
