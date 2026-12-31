--!strict
--[[
	Leher dan pinggang monster mengikuti atribut Tatap dengan halus. Harus di klien, setelah animasi
	dan sebelum fisika: satu-satunya saat pose sendi boleh ditimpa.
]]

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local KepalaMonster = {}

local halus: { [Model]: number } = {}

local function sendi(model: Model, nama: string): any
	for _, d in model:GetDescendants() do
		if d.Name == nama and (d:IsA("AnimationConstraint") or d:IsA("Motor6D")) then
			return d
		end
	end
	return nil
end

function KepalaMonster.mulai(tag: string): RBXScriptConnection
	return RunService.PreSimulation:Connect(function(dt)
		for _, model in CollectionService:GetTagged(tag) do
			local akar = model:FindFirstChild("HumanoidRootPart")
			local tatap = model:GetAttribute("Tatap")
			if not model:IsA("Model") or not akar or not akar:IsA("BasePart") or typeof(tatap) ~= "Vector3" then
				continue
			end
			local lokal = akar.CFrame:PointToObjectSpace(tatap)
			local ingin = math.clamp(math.atan2(-lokal.X, -lokal.Z), -1.35, 1.35)
			local kini = halus[model] or 0
			kini += (ingin - kini) * (1 - math.exp(-dt * 7))
			halus[model] = kini
			local leher, pinggang = sendi(model, "Neck"), sendi(model, "Waist")
			if leher then
				leher.Transform *= CFrame.Angles(0, kini * 0.72, 0)
			end
			if pinggang then
				pinggang.Transform *= CFrame.Angles(0, kini * 0.28, 0)
			end
		end
		for model in halus do
			if not model.Parent then
				halus[model] = nil
			end
		end
	end)
end

return KepalaMonster
