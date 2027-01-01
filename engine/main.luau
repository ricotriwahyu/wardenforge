--[[
	Mesin untuk server MCP: satu permintaan JSON di stdin, satu jawaban JSON di stdout.
	{ "command": "map.build", ... } -> { "ok": true, ... } atau { "ok": false, "error": "..." }
]]
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local stdio = require("@lune/stdio")
local roblox = require("@lune/roblox")

local Audit = require("./geometry/Audit")
local Build = require("./mapgen/Build")
local Emit = require("./mapgen/Emit")
local Fix = require("./geometry/Fix")
local FromInstances = require("./geometry/FromInstances")
local MapAudit = require("./mapgen/MapAudit")
local Materials = require("./mapgen/Materials")
local Nasihat = require("./mapgen/Nasihat")
local Pieces = require("./mapgen/Pieces")
local Relax = require("./mapgen/Relax")
local Scan = require("./lib/Scan")
local Schema = require("./mapgen/Schema")
local Sudut = require("./mapgen/Sudut")

local commands: { [string]: (request: any) -> any } = {}

local function findingsOut(findings: { any }): { any }
	local out = {}
	for _, f in findings do
		table.insert(out, { kind = f.kind, message = f.message, hint = (MapAudit.HINT :: any)[f.kind] })
	end
	return out
end

-- Ukuran model Blender ada di report.json masing-masing; server mengirimnya sebagai { nama = { low, high } }.
local function measure(layout: any, models: any)
	if type(layout) ~= "table" or type(layout.pieces) ~= "table" then
		return
	end
	for _, piece in layout.pieces do
		if type(piece) == "table" and type(piece.type) == "string" and string.match(piece.type, "model$") then
			local size = models and models[piece.model]
			piece.low, piece.high = size and size.low, size and size.high
			if size then
				local scale = if type(piece.scale) == "number" then piece.scale else 1
				piece.width = math.max(0.4, (size.high[1] - size.low[1]) * scale)
				piece.height = math.max(0.4, (size.high[2] - size.low[2]) * scale)
			end
		end
	end
end

local function compile(request: any): any
	local layout = request.layout
	if layout == nil then
		local ok, decoded = pcall(function()
			return serde.decode("json", fs.readFile(request.path))
		end)
		if not ok then
			return { valid = false, errors = { `cannot read {request.path}: {decoded}` } }
		end
		layout = decoded
	end
	measure(layout, request.models)
	local errors = Schema.check(layout)
	if #errors > 0 then
		return { valid = false, errors = errors }
	end
	local builder = Build.run(layout)
	Relax.run(builder)
	local report = MapAudit.run(layout, builder)
	return {
		valid = #report.findings == 0 and #report.problems == 0,
		builder = builder,
		findings = findingsOut(report.findings),
		problems = report.problems,
		advice = Nasihat.run(layout, builder),
		parts = report.parts,
		reachable = report.reachable,
	}
end

commands["map.build"] = function(request)
	local result = compile(request)
	local builder = result.builder
	result.builder = nil
	result.written = false
	if result.valid and request.output then
		local text = serde.encode("json", Emit.tree(builder))
		if not fs.isFile(request.output) or fs.readFile(request.output) ~= text then
			fs.writeFile(request.output, text)
			result.written = true
		end
	end
	return result
end

-- Titik kamera untuk map_photo, dan part-nya untuk map yang belum pernah ditulis.
commands["map.views"] = function(request)
	local layout = serde.decode("json", fs.readFile(request.path))
	measure(layout, request.models)
	local errors = Schema.check(layout)
	if #errors > 0 then
		return { errors = errors }
	end
	local builder = Build.run(layout)
	Relax.run(builder)
	fs.writeFile(request.output, serde.encode("json", Emit.tree(builder)))
	return { views = Sudut.run(layout, builder), mood = layout.mood }
end

-- Titik-titik padatan dari atas, untuk digambar server.
commands["map.preview"] = function(request)
	local result = compile(request)
	if result.builder == nil then
		return result
	end
	local Solid = require("./geometry/Solid")
	local shapes = {}
	for i, piece in result.builder.pieces do
		local covers = piece.record.name == "Ceiling" or string.match(piece.group, "^Bangunan/[^/]+/Atap$")
		if piece.record.transparency < 1 and not covers then
			local solid = Solid.fromRecord(piece.record, i)
			local points = {}
			for _, p in solid.points do
				table.insert(points, { math.round(p.x * 100) / 100, math.round(p.z * 100) / 100 })
			end
			table.insert(shapes, { color = piece.style.color, top = solid.max.y, points = points })
		end
	end
	local targets = {}
	for _, target in result.builder.targets do
		table.insert(targets, { label = target.label, x = target.position.x, z = target.position.z })
	end
	result.builder = nil
	result.shapes = shapes
	result.targets = targets
	return result
end

commands["map.schema"] = function()
	local pieces = {}
	for name, entry in Pieces do
		pieces[name] =
			{ about = entry.about, params = entry.params, needsId = entry.needsId == true, mount = entry.mount }
	end
	return { pieces = pieces, materials = Materials.names }
end

local function open(path: string): (any, { any }, string)
	local extension = string.lower(string.match(path, "%.(%w+)$") or "")
	local content = fs.readFile(path)
	if extension == "rbxl" or extension == "rbxlx" then
		local game = roblox.deserializePlace(content)
		return game, game:GetChildren(), extension
	elseif extension == "rbxm" or extension == "rbxmx" then
		return nil, roblox.deserializeModel(content), extension
	end
	error(`unsupported file type ".{extension}" (use .rbxm, .rbxmx, .rbxl or .rbxlx)`, 0)
end

local function inspect(roots: { any }): (any, { any }, { any })
	local records, instances, scripts = {}, {}, {}
	for _, root in roots do
		local r, i = FromInstances.collect(root)
		table.move(r, 1, #r, #records + 1, records)
		table.move(i, 1, #i, #instances + 1, instances)
		local all = root:GetDescendants()
		table.insert(all, root)
		for _, d in all do
			if d:IsA("LuaSourceContainer") then
				local hits = Scan.source(d.Source or "")
				table.insert(scripts, { path = d:GetFullName(), class = d.ClassName, hits = hits, instance = d })
			end
		end
	end
	local meshes = 0
	local unanchored = 0
	for i, record in records do
		if record.shape == "Mesh" then
			meshes += 1
		end
		if not instances[i].Anchored then
			unanchored += 1
		end
	end
	return { parts = #records, meshesNotChecked = meshes, unanchored = unanchored }, records, { instances, scripts }
end

local function scriptsOut(scripts: { any }): { any }
	local out = {}
	for _, s in scripts do
		table.insert(out, { path = s.path, class = s.class, hits = s.hits })
	end
	return out
end

commands["asset.audit"] = function(request)
	local _, roots = open(request.path)
	local stats, records, extra = inspect(roots)
	local findings = Audit.run(records)
	return {
		stats = stats,
		counts = Audit.countByKind(findings),
		findings = findingsOut(findings),
		scripts = scriptsOut(extra[2]),
	}
end

-- Aset impor sebagai pohon .model.json untuk map_photo. Mesh tidak bisa dibaca di sini, jadi digambar kotaknya.
commands["asset.tree"] = function(request)
	local children, meshes = {}, 0
	local function triple(v: any): { number }
		return { v.X, v.Y, v.Z }
	end
	for _, path in request.paths do
		local _, roots = open(path)
		for _, root in roots do
			local records, instances = FromInstances.collect(root)
			for i, r in records do
				local part = instances[i]
				if r.shape == "Mesh" then
					meshes += 1
				end
				local lights = {}
				for _, light in part:GetChildren() do
					if light:IsA("Light") then
						local properties: { [string]: any } = {
							Color = { light.Color.R, light.Color.G, light.Color.B },
							Brightness = light.Brightness,
							Enabled = light.Enabled,
							Shadows = light.Shadows,
							Range = light.Range,
						}
						if light.ClassName ~= "PointLight" then
							properties.Angle, properties.Face = light.Angle, light.Face.Name
						end
						table.insert(lights, { className = light.ClassName, properties = properties })
					end
				end
				table.insert(children, {
					name = "Impor",
					className = if r.shape == "Wedge"
						then "WedgePart"
						elseif r.shape == "CornerWedge" then "CornerWedgePart"
						else "Part",
					properties = {
						Size = triple(part.Size),
						CFrame = {
							CFrame = {
								position = { r.position.x, r.position.y, r.position.z },
								orientation = {
									{ r.right.x, r.up.x, r.back.x },
									{ r.right.y, r.up.y, r.back.y },
									{ r.right.z, r.up.z, r.back.z },
								},
							},
						},
						Color = { part.Color.R, part.Color.G, part.Color.B },
						Material = part.Material.Name,
						Shape = if r.shape == "Mesh" then "Block" else r.shape,
						Transparency = r.transparency,
						CastShadow = part.CastShadow,
						Reflectance = part.Reflectance,
					},
					children = lights,
				})
			end
		end
	end
	fs.writeFile(request.output, serde.encode("json", { className = "Folder", children = children }))
	return { parts = #children, meshes = meshes }
end

commands["asset.import"] = function(request)
	local _, roots, extension = open(request.path)
	if extension == "rbxl" or extension == "rbxlx" then
		-- Dari file place hanya isi Workspace yang masuk akal diimpor.
		local picked = {}
		for _, root in roots do
			if root.ClassName == "Workspace" then
				for _, child in root:GetChildren() do
					if child.ClassName ~= "Terrain" and child.ClassName ~= "Camera" then
						table.insert(picked, child)
					end
				end
			end
		end
		roots = picked
	end
	local stats, records, extra = inspect(roots)
	local instances, scripts = extra[1], extra[2]
	local before = Audit.countByKind(Audit.run(records))
	local result = Fix.run(records, { checkFloating = false })

	local changed, removed = 0, 0
	for i, instance in instances do
		if result.removed[i] then
			-- Part yang memuat anak lain tidak dibuang; anaknya bisa penting.
			if #instance:GetChildren() == 0 then
				instance:Destroy()
				removed += 1
			end
		elseif result.changed[i] then
			local record = result.records[i]
			local p, s = record.position, record.size
			instance.Size = roblox.Vector3.new(s.x, s.y, s.z)
			instance.CFrame = instance.CFrame - instance.CFrame.Position + roblox.Vector3.new(p.x, p.y, p.z)
			changed += 1
		end
	end
	if request.anchor then
		for i, instance in instances do
			if not result.removed[i] then
				instance.Anchored = true
			end
		end
	end
	local dropped = {}
	for _, s in scripts do
		if request.scripts ~= "keep" then
			table.insert(dropped, s.path)
			s.instance:Destroy()
		end
	end

	local survivors = {}
	for _, root in roots do
		if pcall(function()
			return root.Name
		end) then
			table.insert(survivors, root)
		end
	end
	-- Audit ulang dari berkas yang benar-benar ditulis, bukan dari catatan di memori.
	local bytes = roblox.serializeModel(survivors)
	local _, finalRecords = inspect(roblox.deserializeModel(bytes))
	local after = Audit.run(finalRecords)
	fs.writeFile(request.output, bytes)
	return {
		stats = stats,
		before = before,
		after = Audit.countByKind(after),
		remaining = findingsOut(after),
		partsChanged = changed,
		partsRemoved = removed,
		scriptsRemoved = dropped,
		scripts = scriptsOut(scripts),
		output = request.output,
	}
end

local ok, response = pcall(function()
	local request = serde.decode("json", stdio.readToEnd())
	local command = commands[request.command]
	if not command then
		error(`unknown command {request.command}`, 0)
	end
	return command(request)
end)
stdio.write(
	serde.encode("json", if ok then { ok = true, result = response } else { ok = false, error = tostring(response) })
)
