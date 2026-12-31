--!strict
--[[
	Perintah yang boleh dijalankan server MCP di Studio. Daftarnya tertutup: tidak ada
	eksekusi kode bebas. Semua perubahan dicatat sebagai satu langkah undo.
]]

local AssetService = game:GetService("AssetService") :: any
local ChangeHistoryService = game:GetService("ChangeHistoryService")
local CollectionService = game:GetService("CollectionService")
local EncodingService = game:GetService("EncodingService") :: any
local Selection = game:GetService("Selection")
local Workspace = game:GetService("Workspace")

local Audit = require(script.Parent.Geometry.Audit)
local Fix = require(script.Parent.Geometry.Fix)
local FromInstances = require(script.Parent.Geometry.FromInstances)
local Scan = require(script.Parent.Lib.Scan)
local TextAudit = require(script.Parent.TextAudit)
local Solid = require(script.Parent.Geometry.Solid)

-- Di atas ini audit bisa membekukan Studio beberapa detik.
local MAX_PARTS = 20000
local MAX_BUILD = 2000

type Args = { [string]: any }

local Commands: { [string]: (args: Args) -> any } = {}
local checkpoints: { [string]: { path: string, copy: Instance, at: number } } = {}

local function resolve(path: any): Instance
	if type(path) ~= "string" or path == "" then
		error('path is required, for example "Workspace.Map"', 0)
	end
	local names = string.split(path, ".")
	local index = if names[1] == "game" then 2 else 1
	local current: Instance = game
	local first = names[index]
	if first == nil then
		error("path must point below game", 0)
	end
	local ok, service = pcall(function()
		return game:FindService(first)
	end)
	current = if ok and service then service else game:FindFirstChild(first) :: Instance
	if current == nil then
		error(`"{first}" does not exist at the top of the game`, 0)
	end
	for i = index + 1, #names do
		local child = current:FindFirstChild(names[i])
		if child == nil then
			error(`"{names[i]}" does not exist in {current:GetFullName()}`, 0)
		end
		current = child
	end
	return current
end

local function record(name: string, body: () -> ())
	local id = ChangeHistoryService:TryBeginRecording("roblox-mcp: " .. name)
	if id == nil then
		error("Studio is already recording another change; try again in a moment", 0)
	end
	local ok, err = pcall(body)
	ChangeHistoryService:FinishRecording(
		id,
		if ok then Enum.FinishRecordingOperation.Commit else Enum.FinishRecordingOperation.Cancel
	)
	if not ok then
		error(err, 0)
	end
end

local function gather(path: any): (Instance, { Solid.PartRecord }, { any })
	local root = resolve(path)
	local records, instances = FromInstances.collect(root)
	if #records > MAX_PARTS then
		error(`{path} has {#records} parts, the limit is {MAX_PARTS}; audit a smaller branch`, 0)
	end
	return root, records, instances
end

local function describe(findings: { Audit.Finding }, instances: { any }, limit: number): { any }
	local out = {}
	for i, f in findings do
		if i > limit then
			break
		end
		table.insert(out, {
			kind = f.kind,
			a = instances[f.a]:GetFullName(),
			b = if f.b then instances[f.b]:GetFullName() else nil,
			message = f.message,
		})
	end
	return out
end

local function meshes(records: { Solid.PartRecord }): number
	local count = 0
	for _, r in records do
		if r.shape == "Mesh" then
			count += 1
		end
	end
	return count
end

function Commands.audit(args)
	local started = os.clock()
	local _, records, instances = gather(args.path)
	local findings = Audit.run(records, { checkFloating = args.floating ~= false })
	if args.select then
		local parts = {}
		for _, f in findings do
			table.insert(parts, instances[f.a])
		end
		Selection:Set(parts)
	end
	return {
		parts = #records,
		meshesNotChecked = meshes(records),
		counts = Audit.countByKind(findings),
		total = #findings,
		findings = describe(findings, instances, args.limit or 40),
		seconds = os.clock() - started,
	}
end

function Commands.fix(args)
	local _, records, instances = gather(args.path)
	local before = Audit.countByKind(Audit.run(records, { checkFloating = false }))
	local result = Fix.run(records, { checkFloating = false })
	local changed, removed = 0, 0
	local function apply()
		for i, part in instances do
			if result.removed[i] then
				-- Duplikat yang memuat anak dibiarkan: isinya bisa penting.
				if #part:GetChildren() == 0 then
					part.Parent = nil
					removed += 1
				end
			elseif result.changed[i] then
				local r = result.records[i]
				part.Size = Vector3.new(r.size.x, r.size.y, r.size.z)
				part.CFrame = part.CFrame.Rotation + Vector3.new(r.position.x, r.position.y, r.position.z)
				changed += 1
			end
		end
	end
	if args.dryRun then
		for i in result.changed do
			changed += if result.removed[i] then 0 else 1
		end
		for _ in result.removed do
			removed += 1
		end
		return {
			dryRun = true,
			before = before,
			after = Audit.countByKind(result.remaining),
			wouldChange = changed,
			wouldRemove = removed,
		}
	end
	record("fix geometry", apply)
	-- Ukur ulang dari part yang sebenarnya, bukan dari rencana perbaikan.
	local _, finalRecords, finalInstances = gather(args.path)
	local after = Audit.run(finalRecords, { checkFloating = false })
	return {
		before = before,
		after = Audit.countByKind(after),
		partsChanged = changed,
		partsRemoved = removed,
		remaining = describe(after, finalInstances, 20),
		undo = "one Ctrl+Z, or the studio_undo tool",
	}
end

local SHAPE_CLASS: { [string]: string } = { Wedge = "WedgePart", CornerWedge = "CornerWedgePart" }

local function vec(value: any, what: string): Vector3
	if type(value) ~= "table" or #value ~= 3 then
		error(`{what} must be [x, y, z]`, 0)
	end
	for _, n in value do
		if type(n) ~= "number" or n ~= n then
			error(`{what} must contain numbers`, 0)
		end
	end
	return Vector3.new(value[1], value[2], value[3])
end

local function create(spec: any, index: number): BasePart
	local label = `parts[{index}]`
	local shape = spec.shape or "Block"
	local part = Instance.new((SHAPE_CLASS[shape] or "Part") :: any) :: any
	if part:IsA("Part") and shape ~= "Block" then
		local ok = pcall(function()
			part.Shape = (Enum.PartType :: any)[shape]
		end)
		if not ok then
			error(`{label}.shape "{shape}" is unknown`, 0)
		end
	end
	part.Name = if type(spec.name) == "string" then spec.name else "Part"
	part.Anchored = spec.anchored ~= false
	part.Size = vec(spec.size, label .. ".size")
	local r = if spec.rotation then vec(spec.rotation, label .. ".rotation") else Vector3.zero
	part.CFrame = CFrame.new(vec(spec.position, label .. ".position"))
		* CFrame.Angles(math.rad(r.X), math.rad(r.Y), math.rad(r.Z))
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	if spec.color then
		local ok, color = pcall(Color3.fromHex, spec.color)
		if not ok then
			error(`{label}.color must be #rrggbb`, 0)
		end
		part.Color = color
	end
	if spec.material then
		local ok = pcall(function()
			part.Material = (Enum.Material :: any)[spec.material]
		end)
		if not ok then
			error(`{label}.material "{spec.material}" is unknown`, 0)
		end
	end
	part.Transparency = spec.transparency or 0
	part.CanCollide = spec.canCollide ~= false
	part.CastShadow = spec.castShadow ~= false
	for _, tag in spec.tags or {} do
		CollectionService:AddTag(part, tag)
	end
	return part
end

--[[
	Bangun bersama atau tidak sama sekali: part baru diaudit terhadap sekelilingnya
	sebelum masuk ke game. Kalau ada cacat, tidak satu pun yang dipasang.
]]
function Commands.build(args)
	local parent = resolve(args.parent or "Workspace")
	if type(args.parts) ~= "table" or #args.parts == 0 then
		error("parts must be a non-empty array", 0)
	end
	if #args.parts > MAX_BUILD then
		error(`at most {MAX_BUILD} parts per call`, 0)
	end
	local created: { BasePart } = {}
	local low, high = Vector3.one * math.huge, Vector3.one * -math.huge
	for i, spec in args.parts do
		local part = create(spec, i)
		table.insert(created, part)
		local reach = Vector3.one * part.Size.Magnitude / 2
		low = low:Min(part.Position - reach)
		high = high:Max(part.Position + reach)
	end

	local records, instances: { any } = {}, {}
	local ground = {}
	local query = OverlapParams.new()
	query.MaxParts = MAX_PARTS
	for _, near in Workspace:GetPartBoundsInBox(CFrame.new((low + high) / 2), high - low + Vector3.one, query) do
		local r = FromInstances.record(near)
		if r then
			table.insert(records, r)
			table.insert(instances, near)
			table.insert(ground, #records)
		end
	end
	local firstNew = #records + 1
	for _, part in created do
		table.insert(records, FromInstances.record(part) :: Solid.PartRecord)
		table.insert(instances, part)
	end
	-- Tanpa tetangga (tempat kosong) tidak ada "tanah" untuk diuji.
	local findings = {}
	for _, f in Audit.run(records, { ground = ground, checkFloating = #ground > 0 and args.allowFloating ~= true }) do
		if f.a >= firstNew or (f.b ~= nil and f.b >= firstNew) then
			table.insert(findings, f)
		end
	end
	local rejected = #findings > 0 and args.force ~= true
	local report = describe(findings, instances, 40)
	if rejected or args.dryRun then
		for _, part in created do
			part:Destroy()
		end
		return { built = false, rejected = rejected, total = #findings, findings = report }
	end

	record("build " .. (args.name or "parts"), function()
		local holder = parent
		if args.name then
			local model = Instance.new("Model")
			model.Name = args.name
			model.Parent = parent
			holder = model
		end
		for _, part in created do
			part.Parent = holder
		end
	end)
	return { built = true, parts = #created, path = parent:GetFullName(), total = #findings, findings = report }
end

function Commands.inspect(args)
	local root = resolve(args.path or "Workspace")
	local classes: { [string]: number } = {}
	local parts, unanchored, transparent, far, lights, shadowLights = 0, 0, 0, 0, 0, 0
	local textures: { [string]: boolean } = {}
	local scripts = {}
	local all = root:GetDescendants()
	for _, d in all do
		classes[d.ClassName] = (classes[d.ClassName] or 0) + 1
		if d:IsA("BasePart") and not d:IsA("Terrain") then
			parts += 1
			unanchored += if d.Anchored then 0 else 1
			transparent += if d.Transparency > 0 and d.Transparency < 1 then 1 else 0
			far += if d.Position.Magnitude > 10000 then 1 else 0
			if d:IsA("MeshPart") and d.TextureID ~= "" then
				textures[d.TextureID] = true
			end
		elseif d:IsA("Light") then
			lights += 1
			shadowLights += if d.Shadows and d.Enabled then 1 else 0
		elseif d:IsA("Decal") then
			textures[d.Texture] = true
		elseif d:IsA("LuaSourceContainer") then
			local ok, source = pcall(function()
				return (d :: any).Source
			end)
			local hits = if ok then Scan.source(source) else {}
			if #hits > 0 or not ok then
				table.insert(scripts, { path = d:GetFullName(), hits = hits, unreadable = not ok })
			end
		end
	end
	local textureCount = 0
	for _ in textures do
		textureCount += 1
	end
	local top = {}
	for name, count in classes do
		table.insert(top, { class = name, count = count })
	end
	table.sort(top, function(a, b)
		return a.count > b.count
	end)
	while #top > 12 do
		table.remove(top)
	end
	return {
		path = root:GetFullName(),
		instances = #all,
		parts = parts,
		unanchored = unanchored,
		semiTransparent = transparent,
		fartherThan10kStuds = far,
		lights = lights,
		shadowLights = shadowLights,
		textures = textureCount,
		streaming = Workspace.StreamingEnabled,
		topClasses = top,
		suspiciousScripts = scripts,
	}
end

-- Tanpa path: semua tempat teks biasa berada, termasuk GUI pemain saat playtest.
function Commands.text(args)
	local roots: { Instance } = {}
	if args.path then
		table.insert(roots, resolve(args.path))
	else
		table.insert(roots, Workspace)
		table.insert(roots, game:GetService("StarterGui"))
		local player = game:GetService("Players").LocalPlayer
		local gui = player and player:FindFirstChildOfClass("PlayerGui")
		if gui then
			roots[2] = gui
		end
	end
	local findings, checked = {}, 0
	for _, root in roots do
		local found, count = TextAudit.run(root)
		table.move(found, 1, #found, #findings + 1, findings)
		checked += count
	end
	return { checked = checked, total = #findings, findings = findings }
end

function Commands.checkpoint(args)
	if args.action == "save" then
		local target = resolve(args.path)
		if target.Parent == game then
			error("choose something inside a service, for example Workspace.Map", 0)
		end
		local copy = target:Clone()
		if copy == nil then
			error(`{args.path} cannot be cloned (Archivable is off)`, 0)
		end
		checkpoints[args.name] = { path = args.path, copy = copy, at = os.time() }
		return { saved = args.name, instances = #copy:GetDescendants() + 1 }
	elseif args.action == "restore" then
		local saved = checkpoints[args.name]
		if saved == nil then
			error(`no checkpoint named "{args.name}"`, 0)
		end
		local names = string.split(saved.path, ".")
		local last = table.remove(names) :: string
		local parent = resolve(table.concat(names, "."))
		record("restore " .. args.name, function()
			local current = parent:FindFirstChild(last)
			if current then
				current.Parent = nil
			end
			saved.copy:Clone().Parent = parent
		end)
		return { restored = args.name, path = saved.path }
	end
	local list = {}
	for name, saved in checkpoints do
		table.insert(list, { name = name, path = saved.path, savedAt = saved.at })
	end
	return { checkpoints = list, note = "kept in memory until Studio closes" }
end

local function bytes(text: string): buffer
	local packed = EncodingService:Base64Decode(buffer.fromstring(text))
	return EncodingService:DecompressBuffer(packed, Enum.CompressionAlgorithm.Zstd)
end

-- Titiknya dipusatkan: Studio memakai titik asal mesh sebagai pusat part, bukan tengah batasnya.
local function meshFrom(data: buffer, center: Vector3, bones: { any }?): any
	local mesh = AssetService:CreateEditableMesh()
	local vertices, triangles = buffer.readu32(data, 0), buffer.readu32(data, 4)
	local ids, normals, uvs = table.create(vertices), table.create(vertices), table.create(vertices)
	local function f(at: number): number
		return buffer.readf32(data, at)
	end
	for i = 0, vertices - 1 do
		local at = 8 + i * 32
		ids[i] = mesh:AddVertex(Vector3.new(f(at), f(at + 4), f(at + 8)) - center)
		normals[i] = mesh:AddNormal(Vector3.new(f(at + 12), f(at + 16), f(at + 20)))
		uvs[i] = mesh:AddUV(Vector2.new(f(at + 24), f(at + 28)))
	end
	local start = 8 + vertices * 32
	for i = 0, triangles - 1 do
		local at = start + i * 12
		local a, b, c = buffer.readu32(data, at), buffer.readu32(data, at + 4), buffer.readu32(data, at + 8)
		local face = mesh:AddTriangle(ids[a], ids[b], ids[c])
		mesh:SetFaceNormals(face, { normals[a], normals[b], normals[c] })
		mesh:SetFaceUVs(face, { uvs[a], uvs[b], uvs[c] })
	end
	if bones then
		local boneIds, byName = {}, {}
		for i, bone in bones do
			local at = vec(bone.at, "bone.at") - center
			local info: any = { Name = bone.name, CFrame = CFrame.new(at), Virtual = false }
			if bone.parent then
				info.ParentId = byName[bone.parent]
			end
			boneIds[i] = mesh:AddBone(info)
			byName[bone.name] = boneIds[i]
		end
		local tail = start + triangles * 12
		for i = 0, vertices - 1 do
			local who, much = {}, {}
			for k = 0, 3 do
				local weight = buffer.readu8(data, tail + i * 8 + 4 + k)
				if weight > 0 then
					table.insert(who, boneIds[buffer.readu8(data, tail + i * 8 + k) + 1])
					table.insert(much, weight / 255)
				end
			end
			mesh:SetVertexBones(ids[i], who)
			mesh:SetVertexBoneWeights(ids[i], much)
		end
	end
	return mesh
end

--[[
	Model Blender sebagai pratinjau: mesh dan teksturnya dibuat dari data, tidak ada yang diunggah.
	Tidak ikut tersimpan di place. `over` memasangnya di atas benda part yang digantikannya; part itu
	disembunyikan lewat sifat yang juga tidak tersimpan, jadi place tidak pernah kehilangan bendanya.
]]
local covered: { [BasePart]: boolean } = {}

local function previews(make: boolean): any
	local folder = Workspace:FindFirstChild("PratinjauModel")
	if not folder and make then
		folder = Instance.new("Folder")
		folder.Name = "PratinjauModel"
		folder.Archivable = false
		folder.Parent = Workspace
	end
	return folder
end

function Commands.model(args)
	if args.clear then
		local folder = previews(false)
		local removed = if folder then #folder:GetChildren() else 0
		if folder then
			folder:Destroy()
		end
		for part in covered do
			part.LocalTransparencyModifier = 0
		end
		table.clear(covered)
		return { removed = removed }
	end
	local size = args.texture
	local raw = bytes(args.textures)
	local maps = {}
	for i = 0, 3 do
		local image = AssetService:CreateEditableImage({ Size = Vector2.new(size, size) })
		local piece = buffer.create(size * size * 4)
		buffer.copy(piece, 0, raw, i * size * size * 4, size * size * 4)
		image:WritePixelsBuffer(Vector2.zero, Vector2.new(size, size), piece)
		maps[i + 1] = Content.fromObject(image)
	end
	local low, high = vec(args.low, "low"), vec(args.high, "high")
	local center = (low + high) / 2
	local part = AssetService:CreateMeshPartAsync(Content.fromObject(meshFrom(bytes(args.mesh), center, args.bones)))
	local look = AssetService:CreateSurfaceAppearanceAsync({
		ColorMap = maps[1],
		RoughnessMap = maps[2],
		MetalnessMap = maps[3],
		NormalMap = maps[4],
	})
	look.Parent = part
	part.Name = args.name
	part.Anchored = true
	part.CanCollide = false
	part.Archivable = true
	local middle = CFrame.new(center)
	local places: { CFrame } = {}
	local hidden: { BasePart } = {}
	if args.over then
		local offset = CFrame.new(vec(args.over.at, "over.at")):Inverse()
		for _, d in resolve(args.path or "Workspace"):GetDescendants() do
			if not d:IsA("BasePart") or d.Name ~= args.over.part then
				continue
			end
			-- Nama yang sama dipakai benda lain yang lebih besar: jangan tertukar.
			local extra = d.Size - (high - low)
			if math.max(extra.X, extra.Y, extra.Z) > 0.2 then
				continue
			end
			table.insert(places, d.CFrame * offset)
			for _, sibling in (d.Parent :: Instance):GetChildren() do
				if sibling:IsA("BasePart") then
					table.insert(hidden, sibling)
				end
			end
		end
		if #places == 0 then
			error(`no part named "{args.over.part}" that this model could stand in for`, 0)
		end
	else
		table.insert(
			places,
			CFrame.new(vec(args.at or { 0, 0, 0 }, "at")) * CFrame.Angles(0, math.rad(args.yaw or 0), 0)
		)
	end
	local folder = previews(true)
	for _, old in folder:GetChildren() do
		if old.Name == args.name and args.over then
			old:Destroy()
		end
	end
	for _, place in places do
		local copy = part:Clone()
		copy.CFrame = place * middle
		copy.Parent = folder
	end
	for _, other in hidden do
		other.LocalTransparencyModifier = 1
		covered[other] = true
	end
	return {
		placed = #places,
		partsHidden = #hidden,
		size = { part.Size.X, part.Size.Y, part.Size.Z },
		note = "preview only: nothing was uploaded, nothing here is saved with the place; call again with clear to remove it",
	}
end

function Commands.undo()
	local can, name = ChangeHistoryService:GetCanUndo()
	-- Hanya batalkan langkah milik alat ini, bukan pekerjaan orangnya.
	if not can or not string.find(tostring(name), "roblox-mcp", 1, true) then
		return { undone = false, reason = `the last change was not made by roblox-mcp ({name or "nothing to undo"})` }
	end
	ChangeHistoryService:Undo()
	return { undone = true, change = name }
end

return Commands
