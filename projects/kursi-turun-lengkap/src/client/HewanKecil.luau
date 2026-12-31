--!strict
--[[
	Yang masih tinggal di sekolah kosong: kunang-kunang di rumput, tikus di kaki tembok, cicak di dinding,
	kelelawar yang terbang dari pohon. Semuanya di klien, tanpa pengaruh ke permainan, dan hanya di dekat pemain.
]]

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local AdeganTakut = require(script.Parent:WaitForChild("Hantu"):WaitForChild("AdeganTakut"))
local SuasanaHantu = require(script.Parent:WaitForChild("Hantu"):WaitForChild("Suasana"))
local RupaBenda = require(script.Parent:WaitForChild("RupaBenda"))
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local HewanKecil = {}

local LANTAI = 0.3
local acak = Random.new()
local wadah = Instance.new("Folder")
wadah.Name = "HewanKecil"

local function mata(): Vector3
	return workspace.CurrentCamera.CFrame.Position
end

local function tengah(mesh: MeshPart): CFrame
	return CFrame.new(mesh:GetAttribute("Tengah") :: Vector3)
end

-- Beberapa gerombol kunang-kunang yang berpindah mengikuti pemain, selalu di tempat terbuka.
local function kunang()
	local kelompok = {}
	for i = 1, 5 do
		local p = Instance.new("Part")
		p.Name, p.Size = "Kunang", Vector3.new(16, 4, 16)
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Transparency = true, false, false, false, 1
		local e = Instance.new("ParticleEmitter")
		e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		e.Color = ColorSequence.new(Color3.fromRGB(196, 232, 96))
		e.Rate, e.Lifetime, e.Speed = 3.2, NumberRange.new(4, 7), NumberRange.new(0.3, 1)
		e.SpreadAngle, e.Drag = Vector2.new(180, 180), 0.1
		e.Acceleration = Vector3.new(0.1, 0.05, 0)
		e.LightEmission, e.LightInfluence, e.Brightness = 1, 0, 4
		-- Menyala dan padam dua kali seumur hidupnya.
		local k = NumberSequenceKeypoint.new
		e.Transparency =
			NumberSequence.new({ k(0, 1), k(0.15, 0), k(0.35, 1), k(0.55, 1), k(0.7, 0), k(0.9, 1), k(1, 1) })
		e.Size = NumberSequence.new(0.16)
		e.Shape, e.ShapeStyle = Enum.ParticleEmitterShape.Box, Enum.ParticleEmitterShapeStyle.Volume
		e.Parent = p
		p.Position = Vector3.new(0, -60, 0)
		p.Parent = wadah
		kelompok[i] = p
	end
	task.spawn(function()
		while true do
			local di = mata()
			for _, p in kelompok do
				if ((p.Position - di) * Vector3.new(1, 0, 1)).Magnitude > 60 then
					local sudut, jauh = acak:NextNumber(0, math.pi * 2), acak:NextNumber(18, 50)
					local ke = Vector3.new(di.X + math.cos(sudut) * jauh, 2.6, di.Z + math.sin(sudut) * jauh)
					local ruang = Config.ruangDi(ke.X, ke.Z)
					-- Di dalam gedung tidak ada kunang-kunang.
					if ruang == "luar" or ruang == "kebun" then
						p.Position = ke
					end
				end
			end
			task.wait(1.5)
		end
	end)
end

-- Ada di depan mata dan tidak terhalang. Yang lewat di balik tembok atau di belakang punggung percuma.
local function tampak(di: Vector3): boolean
	local kamera = workspace.CurrentCamera
	local ke = di - kamera.CFrame.Position
	return ke.Unit:Dot(kamera.CFrame.LookVector) > 0.72 and AdeganTakut.sinar(kamera.CFrame.Position, ke * 0.96) == nil
end

-- Seekor tikus berlari di sepanjang kaki tembok ruangan yang dekat, sampai terhalang perabot.
local function tikus()
	local di = mata()
	local pilihan: { { Vector3 } } = {}
	for _, r in Config.Ruang do
		local b = r.batas
		if r.nama ~= "kebun" then
			for _, t in
				{
					{ b[1] + 0.8, b[2] + 0.45, b[3] - 0.8, b[2] + 0.45 },
					{ b[1] + 0.8, b[4] - 0.45, b[3] - 0.8, b[4] - 0.45 },
					{ b[1] + 0.45, b[2] + 0.8, b[1] + 0.45, b[4] - 0.8 },
					{ b[3] - 0.45, b[2] + 0.8, b[3] - 0.45, b[4] - 0.8 },
				}
			do
				local a = Vector3.new(t[1], LANTAI, t[2])
				local c = Vector3.new(t[3], LANTAI, t[4])
				-- Potongan enam belas stud yang seluruhnya terlihat.
				local panjang = (c - a).Magnitude
				local potong = math.min(16, panjang)
				for s = 0, panjang - potong, 6 do
					local p, q = a:Lerp(c, s / panjang), a:Lerp(c, (s + potong) / panjang)
					local naik = Vector3.new(0, 0.4, 0)
					local dekat = ((p + q) / 2 - di).Magnitude
					if dekat > 8 and dekat < 34 and tampak(p + naik) and tampak(q + naik) then
						table.insert(pilihan, { p, q })
					end
				end
			end
		end
	end
	local mesh = #pilihan > 0 and RupaBenda.ambil("tikus")
	if not mesh then
		return
	end
	local jalur = pilihan[acak:NextInteger(1, #pilihan)]
	local a: Vector3, c: Vector3 = jalur[1], jalur[2]
	if acak:NextNumber() < 0.5 then
		a, c = c, a
	end
	local arah = (c - a).Unit
	local k = AdeganTakut.sinar(a + Vector3.new(0, 0.3, 0), arah * (c - a).Magnitude)
	local jauh = if k then k.Distance - 0.8 else (c - a).Magnitude
	if jauh < 5 then
		return
	end
	local geser = tengah(mesh)
	mesh.Parent = wadah
	SuasanaHantu.bunyi(if acak:NextNumber() < 0.5 then "tikus1" else "tikus2", a)
	local maju, diam = 0, 0
	local berhentiDi = acak:NextNumber(0.3, 0.7) * jauh
	local sambungan: RBXScriptConnection
	sambungan = RunService.PreRender:Connect(function(dt)
		if maju >= berhentiDi and diam < 0.8 then
			diam += dt -- mengendus sebentar
		else
			maju += dt * 13
		end
		local w = os.clock()
		local lari = diam <= 0 or diam >= 0.8
		mesh.CFrame = CFrame.lookAt(a + arah * maju, a + arah * (maju + 1))
			* CFrame.new(0, if lari then math.abs(math.sin(w * 26)) * 0.05 else 0, 0)
			* CFrame.Angles(if lari then math.sin(w * 26) * 0.08 else math.sin(w * 14) * 0.05, 0, 0)
			* geser
		if maju >= jauh then
			sambungan:Disconnect()
			mesh:Destroy()
		end
	end)
end

-- Cicak menempel di tembok yang dekat; kabur kalau disorot dari dekat.
local cicakAda = 0
local function cicak()
	if cicakAda >= 3 then
		return
	end
	local dari = mata()
	local sudut = acak:NextNumber(0, math.pi * 2)
	local arah = Vector3.new(math.cos(sudut), acak:NextNumber(0, 0.25), math.sin(sudut))
	local k = AdeganTakut.sinar(dari, arah * 26)
	if not k or k.Distance < 6 or math.abs(k.Normal.Y) > 0.01 or k.Position.Y < 2 or k.Position.Y > 9.5 then
		return
	end
	-- Hanya di permukaan yang lebar: tembok, bukan kaki meja.
	if math.max(k.Instance.Size.X, k.Instance.Size.Z) < 3 or k.Instance.Size.Y < 3 then
		return
	end
	local mesh = RupaBenda.ambil("cicak")
	if not mesh then
		return
	end
	cicakAda += 1
	local geser = tengah(mesh)
	local dasar = CFrame.lookAt(k.Position + k.Normal * 0.01, k.Position + k.Normal)
	local miring, naik, x, y = acak:NextNumber(-0.7, 0.7), 0, 0, 0
	mesh.CFrame = dasar * CFrame.Angles(0, 0, miring) * geser
	mesh.Parent = wadah
	local hidup, kabur = 0, false
	local sambungan: RBXScriptConnection
	sambungan = RunService.PreRender:Connect(function(dt)
		hidup += dt
		local jarak = (mesh.Position - mata()).Magnitude
		if not kabur and (jarak < 6 or hidup > 40) then
			kabur = true
		end
		if kabur then
			naik += dt * 9
			x, y = -math.sin(miring) * naik, math.cos(miring) * naik
			mesh.CFrame = dasar
				* CFrame.new(x, y, 0)
				* CFrame.Angles(0, 0, miring + math.sin(hidup * 40) * 0.12)
				* geser
		end
		if jarak > 45 or mesh.Position.Y > 11 or naik > 9 then
			sambungan:Disconnect()
			mesh:Destroy()
			cicakAda -= 1
		end
	end)
end

-- Beberapa kelelawar terbang berhamburan dari pohon atau atap yang dekat.
local function kelelawar()
	local dari = mata()
	local pohon = {}
	for _, x in CollectionService:GetTagged("Model3D") do
		if x:IsA("BasePart") and (x:GetAttribute("Nama") == "pohon" or x:GetAttribute("Nama") == "bambu") then
			local d = (x.Position - dari).Magnitude
			if d > 14 and d < 70 and tampak(x.Position + Vector3.new(0, 11, 0)) then
				table.insert(pohon, x.Position)
			end
		end
	end
	if #pohon == 0 then
		return
	end
	local pusat = pohon[acak:NextInteger(1, #pohon)] + Vector3.new(0, 10, 0)
	SuasanaHantu.bunyi("kelelawar", pusat)
	for _ = 1, acak:NextInteger(3, 5) do
		local badan, kiri, kanan =
			RupaBenda.ambil("kelelawar"), RupaBenda.ambil("kelelawar_sayap"), RupaBenda.ambil("kelelawar_sayap")
		if not badan or not kiri or not kanan then
			return
		end
		local sayap, geserBadan = tengah(kanan), tengah(badan)
		for _, m in { badan, kiri, kanan } do
			m.Parent = wadah
		end
		local menuju = ((dari - pusat) * Vector3.new(1, 0, 1)).Unit
		local arah = (CFrame.Angles(0, acak:NextNumber(-0.7, 0.7), 0) * menuju) + Vector3.new(0, 0.12, 0)
		local mulai, fase = os.clock() + acak:NextNumber(0, 0.5), acak:NextNumber(0, 6)
		local awal = pusat + acak:NextUnitVector() * 2
		local sambungan: RBXScriptConnection
		sambungan = RunService.PreRender:Connect(function()
			local t = os.clock() - mulai
			if t < 0 then
				return
			end
			local di = awal
				+ arah * t * 19
				+ Vector3.new(
					math.sin(t * 5 + fase) * 1.8,
					math.sin(t * 7.3 + fase) * 1.4,
					math.cos(t * 4.1 + fase) * 1.8
				)
			local letak = CFrame.lookAt(di, di + arah) * CFrame.Angles(0, 0, math.sin(t * 5 + fase) * 0.4)
			local kepak = math.sin(t * 34 + fase) * 0.95 + 0.15
			badan.CFrame = letak * geserBadan
			kanan.CFrame = letak * CFrame.new(0.09, 0, 0) * CFrame.Angles(0, 0, kepak) * sayap
			kiri.CFrame = letak * CFrame.new(-0.09, 0, 0) * CFrame.Angles(0, 0, math.pi - kepak) * sayap
			if t > 4.5 then
				sambungan:Disconnect()
				badan:Destroy()
				kiri:Destroy()
				kanan:Destroy()
			end
		end)
	end
end

local function berkala(min: number, max: number, f: () -> ())
	task.spawn(function()
		while true do
			task.wait(acak:NextNumber(min, max))
			-- Adegan sinematik punya kameranya sendiri.
			if workspace.CurrentCamera.CameraType ~= Enum.CameraType.Scriptable then
				f()
			end
		end
	end)
end

function HewanKecil.mulai()
	wadah.Parent = workspace
	kunang()
	berkala(14, 34, tikus)
	berkala(5, 12, cicak)
	berkala(45, 95, kelelawar)
end

HewanKecil.uji = { tikus = tikus, cicak = cicak, kelelawar = kelelawar }

return HewanKecil
