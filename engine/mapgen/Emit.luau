--!strict
-- Daftar part -> pohon .model.json yang disajikan Rojo ke Studio.

local Builder = require("./Builder")

local Emit = {}

local function round(n: number): number
	local r = math.round(n * 1e5) / 1e5
	return if r == 0 then 0 else r -- buang -0
end

local function color(hex: string): { number }
	local function channel(from: number): number
		return round(tonumber(string.sub(hex, from, from + 1), 16) :: number / 255)
	end
	return { channel(2), channel(4), channel(6) }
end

local CLASS = { Wedge = "WedgePart", CornerWedge = "CornerWedgePart" }

local function instance(piece: Builder.Piece): any
	local r, s = piece.record, piece.style
	local class = s.className or (CLASS :: any)[r.shape] or "Part"
	local properties: { [string]: any } = {
		Anchored = true,
		Size = { round(r.size.x), round(r.size.y), round(r.size.z) },
		CFrame = {
			CFrame = {
				position = { round(r.position.x), round(r.position.y), round(r.position.z) },
				orientation = {
					{ round(r.right.x), round(r.up.x), round(r.back.x) },
					{ round(r.right.y), round(r.up.y), round(r.back.y) },
					{ round(r.right.z), round(r.up.z), round(r.back.z) },
				},
			},
		},
		Color = color(s.color),
		Material = s.material,
		TopSurface = "Smooth",
		BottomSurface = "Smooth",
	}
	if class == "Part" and r.shape ~= "Block" then
		properties.Shape = r.shape
	end
	if r.transparency > 0 then
		properties.Transparency = r.transparency
	end
	if not r.canCollide then
		properties.CanCollide = false
	end
	if s.castShadow == false then
		properties.CastShadow = false
	end
	if s.reflectance then
		properties.Reflectance = s.reflectance
	end
	for key, value in s.extra or {} do
		properties[key] = value
	end
	if s.tags then
		properties.Tags = s.tags
	end
	return {
		name = r.name,
		className = class,
		properties = properties,
		attributes = s.attributes,
		children = s.children,
	}
end

function Emit.tree(builder: Builder.Builder): any
	local root: any = { className = "Folder", children = {} }
	local nodes: { [string]: any } = { [""] = root }
	local function node(group: string): any
		local existing = nodes[group]
		if existing then
			return existing
		end
		local parentPath, name = string.match(group, "^(.*)/([^/]+)$")
		local meta = builder.groups[group]
		local created = {
			name = name or group,
			className = if parentPath then "Model" else "Folder",
			properties = if meta and meta.tags then { Tags = meta.tags } else nil,
			attributes = if meta then meta.attributes else nil,
			children = {},
		}
		nodes[group] = created
		table.insert(node(parentPath or "").children, created)
		return created
	end
	for _, piece in builder.pieces do
		table.insert(node(piece.group).children, instance(piece))
	end
	return root
end

return Emit
