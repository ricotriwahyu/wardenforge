--!strict
-- Instance -> PartRecord. Jalan di Studio (Instance asli) maupun Lune (@lune/roblox).

local Solid = require("./Solid")

local FromInstances = {}

function FromInstances.record(part: any): Solid.PartRecord?
	local class = part.ClassName
	local shape: string
	local meshId: string? = nil
	if class == "Part" or class == "SpawnLocation" or class == "Seat" then
		-- SpecialMesh mengganti bentuk yang terlihat.
		if part:FindFirstChildWhichIsA("DataModelMesh") then
			shape = "Mesh"
		else
			shape = part.Shape.Name
		end
	elseif class == "WedgePart" then
		shape = "Wedge"
	elseif class == "CornerWedgePart" then
		shape = "CornerWedge"
	elseif class == "TrussPart" or class == "VehicleSeat" then
		shape = "Block"
	elseif class == "MeshPart" then
		shape = "Mesh"
		meshId = tostring(part.MeshId)
	elseif part:IsA("BasePart") and class ~= "Terrain" then
		shape = "Mesh"
	else
		return nil
	end

	local cf = part.CFrame
	local x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22 = cf:GetComponents()
	return {
		name = part.Name,
		shape = shape,
		position = vector.create(x, y, z),
		right = vector.create(r00, r10, r20),
		up = vector.create(r01, r11, r21),
		back = vector.create(r02, r12, r22),
		size = vector.create(part.Size.X, part.Size.Y, part.Size.Z),
		transparency = part.Transparency,
		canCollide = part.CanCollide,
		meshId = meshId,
	}
end

function FromInstances.collect(root: any): ({ Solid.PartRecord }, { any })
	local records, instances = {}, {}
	local function visit(instance: any)
		local record = FromInstances.record(instance)
		if record then
			table.insert(records, record)
			table.insert(instances, instance)
		end
	end
	visit(root)
	for _, descendant in root:GetDescendants() do
		visit(descendant)
	end
	return records, instances
end

return FromInstances
