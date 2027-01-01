--!strict
--[[
	Hujan, kabut, asap, dan petir di layar pemain. Berdiri sendiri: tidak tergantung game mana pun.
	Cuaca.mulai({ ruang = { { x1, z1, x2, z2 } } }) sekali, lalu Cuaca.atur(hujan 0..1, kabut 0..1, langsung?).
	Hujan jatuh per petak 8 x 8 di sekitar kamera; tiap petak menembak lima sinar ke bawah dan mengambil yang
	tertinggi, jadi butirnya berhenti di atap. Petaknya diukur ulang bergiliran: atap yang baru muncul karena
	streaming ikut terbaca dalam beberapa detik.
]]
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local Cuaca = {}

export type Ruang = { number } -- x1, z1, x2, z2
type Petak = {
	alas: Part,
	bawah: Part,
	butir: ParticleEmitter,
	percik: ParticleEmitter,
	kabut: ParticleEmitter,
	x: number,
	z: number,
}

local PETAK, JANGKAU, TINGGI, LAJU = 8, 4, 60, 78
local WARNA, KILAT = Color3.fromRGB(168, 186, 212), Color3.fromRGB(206, 222, 255)
local ASAP = "rbxasset://textures/particles/smoke_main.dds"
local SUARA_HUJAN = "rbxassetid://9118029218"
local GUNTUR = { "rbxassetid://9120021818", "rbxassetid://9120022060", "rbxassetid://9120016037" }

local tujuHujan, tujuKabut, hujan, kabut = 0, 0, 0, 0
local ruang: { Ruang } = {}
local petak: { Petak } = {}
local giliran = 0
local saring = RaycastParams.new()
saring.FilterType = Enum.RaycastFilterType.Exclude
local menyala = 0

local function permukaan(x: number, z: number): number
	local tinggi = 0
	for _, g in { { 0, 0 }, { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
		local dari = Vector3.new(x + g[1] * PETAK / 2, TINGGI, z + g[2] * PETAK / 2)
		local kena = workspace:Raycast(dari, Vector3.new(0, -TINGGI, 0), saring)
		tinggi = if kena then math.max(tinggi, kena.Position.Y) else tinggi
	end
	return tinggi
end

local function letakkan(p: Petak, x: number, z: number)
	local y = permukaan(x, z)
	p.x, p.z = x, z
	p.alas.Position, p.bawah.Position = Vector3.new(x, TINGGI, z), Vector3.new(x, y + 0.1, z)
	p.butir.Lifetime = NumberRange.new(math.max((TINGGI - y) / LAJU * 0.94, 0.05))
end

local function lapis(): Part
	local p = Instance.new("Part")
	p.Name = "Cuaca"
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Transparency, p.Size = 1, Vector3.new(PETAK, 0.1, PETAK)
	p.Parent = workspace.Terrain
	return p
end

local function uap(ukuran: NumberSequence, bening: number, cahaya: number, induk: Instance): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.EmissionDirection = ASAP, Enum.NormalId.Top
	e.Speed, e.SpreadAngle = NumberRange.new(0.2, 0.7), Vector2.new(80, 80)
	e.Acceleration, e.Lifetime = Vector3.new(0.14, 0, 0.05), NumberRange.new(7, 11)
	e.Size, e.Squash, e.RotSpeed = ukuran, NumberSequence.new(-0.6), NumberRange.new(-3, 3)
	e.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.3, bening),
		NumberSequenceKeypoint.new(0.7, bening + 0.02),
		NumberSequenceKeypoint.new(1, 1),
	})
	e.Color, e.LightInfluence, e.Rate = ColorSequence.new(Color3.fromRGB(150, 164, 182)), cahaya, 0
	e.Parent = induk
	return e
end

local function buatPetak(): Petak
	local alas, bawah = lapis(), lapis()
	local butir = Instance.new("ParticleEmitter")
	butir.EmissionDirection, butir.Orientation = Enum.NormalId.Bottom, Enum.ParticleOrientation.VelocityParallel
	butir.Speed, butir.SpreadAngle = NumberRange.new(LAJU, LAJU * 1.12), Vector2.new(1.5, 1.5)
	butir.Size, butir.Squash = NumberSequence.new(0.62), NumberSequence.new(-3.2)
	butir.Transparency, butir.Color = NumberSequence.new(0.2, 0.45), ColorSequence.new(WARNA)
	butir.LightInfluence, butir.LightEmission, butir.Rate = 0.35, 0.35, 0
	butir.Parent = alas
	local percik = Instance.new("ParticleEmitter")
	percik.EmissionDirection, percik.SpreadAngle = Enum.NormalId.Top, Vector2.new(50, 50)
	percik.Speed, percik.Acceleration = NumberRange.new(3, 7), Vector3.new(0, -50, 0)
	percik.Lifetime, percik.Size = NumberRange.new(0.12, 0.24), NumberSequence.new(0.11)
	percik.Transparency, percik.Color = NumberSequence.new(0.3, 0.8), ColorSequence.new(WARNA)
	percik.LightInfluence, percik.Rate = 0.8, 0
	percik.Parent = bawah
	local awan = uap(NumberSequence.new(9, 17), 0.8, 0.8, bawah)
	return { alas = alas, bawah = bawah, butir = butir, percik = percik, kabut = awan, x = math.huge, z = math.huge }
end

local lantai: Part, uapLantai: ParticleEmitter = nil :: any, nil :: any
local ruangTadi: Ruang? = nil
local function dalam(di: Vector3)
	for _, b in ruang do
		if di.X > b[1] and di.X < b[3] and di.Z > b[2] and di.Z < b[4] then
			local x1, x2 = math.max(b[1] + 1.5, di.X - 24), math.min(b[3] - 1.5, di.X + 24)
			local z1, z2 = math.max(b[2] + 1.5, di.Z - 24), math.min(b[4] - 1.5, di.Z + 24)
			lantai.Size, lantai.Position =
				Vector3.new(x2 - x1, 0.1, z2 - z1), Vector3.new((x1 + x2) / 2, 0.7, (z1 + z2) / 2)
			uapLantai.Rate = kabut * (x2 - x1) * (z2 - z1) / 24
			if b ~= ruangTadi and kabut > 0 then
				ruangTadi = b
				uapLantai:Emit(math.floor(uapLantai.Rate * 4))
			end
			return
		end
	end
	uapLantai.Rate, ruangTadi = 0, nil
end

local function ikuti(di: Vector3)
	local pemain = {}
	for _, orang in Players:GetPlayers() do
		if orang.Character then
			table.insert(pemain, orang.Character)
		end
	end
	saring.FilterDescendantsInstances = pemain
	local cx, cz, batas = math.round(di.X / PETAK) * PETAK, math.round(di.Z / PETAK) * PETAK, JANGKAU * PETAK
	local terisi: { [string]: boolean } = {}
	local bebas: { Petak } = {}
	for _, p in petak do
		if math.abs(p.x - cx) <= batas and math.abs(p.z - cz) <= batas then
			terisi[`{p.x},{p.z}`] = true
		else
			table.insert(bebas, p)
		end
	end
	for x = cx - batas, cx + batas, PETAK do
		for z = cz - batas, cz + batas, PETAK do
			local p = if terisi[`{x},{z}`] then nil else table.remove(bebas)
			if p then
				letakkan(p, x, z)
				if kabut > 0 and p.bawah.Position.Y < 1.4 then
					p.kabut:Emit(3) -- tanpa ini udaranya bening beberapa detik sesudah pindah tempat
				end
			end
		end
	end
	for _ = 1, 8 do
		giliran = giliran % #petak + 1
		letakkan(petak[giliran], petak[giliran].x, petak[giliran].z)
	end
	for _, p in petak do
		local jauh = math.max(math.abs(p.x - cx), math.abs(p.z - cz)) / PETAK
		p.butir.Rate = hujan * (if jauh <= 1 then 95 elseif jauh <= 2 then 60 else 32)
		p.percik.Rate = if jauh > 2 then 0 else hujan * 40
		p.kabut.Rate = if p.bawah.Position.Y > 1.4 then 0 else kabut * 0.6
	end
	dalam(di)
end

-- Asap yang mengepul dari satu titik (puing terbakar, cerobong, pipa bocor).
function Cuaca.asap(posisi: Vector3, besar: number)
	local p = lapis()
	p.Size, p.Position = Vector3.new(besar, 0.1, besar), posisi
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.EmissionDirection = ASAP, Enum.NormalId.Top
	e.Speed, e.SpreadAngle = NumberRange.new(1.5, 3), Vector2.new(12, 12)
	e.Acceleration, e.Lifetime = Vector3.new(0.5, 0.4, 0.2), NumberRange.new(4, 7)
	e.Size = NumberSequence.new(besar * 0.6, besar * 3)
	e.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.15, 0.6),
		NumberSequenceKeypoint.new(1, 1),
	})
	e.Color, e.LightInfluence = ColorSequence.new(Color3.fromRGB(92, 94, 98)), 0.85
	e.RotSpeed, e.Rotation, e.Rate = NumberRange.new(-12, 12), NumberRange.new(0, 360), 7
	e.Parent = p
	e:Emit(20)
end

-- Paling banyak dua kedipan per petir: di bawah batas aman tiga per detik.
local silau = Instance.new("ColorCorrectionEffect")
silau.Name = "Kilat"
silau.Parent = Lighting
local tulisTerang, tulisLuar: Color3? = nil :: number?, nil -- yang ditulis kilat yang sedang berjalan
local function kilat(kuat: number, terang: number, luar: Color3)
	menyala += 1
	local ini, kini = menyala, 0
	for _, b in { { 0.05, 1 }, { 0.09, 0.12 }, { 0.06, 0.8 }, { 0.5, 0 } } do
		local mulai, dari = os.clock(), kini
		repeat
			local t = math.min((os.clock() - mulai) / b[1], 1)
			kini = dari + (b[2] - dari) * t
			if menyala ~= ini then
				return
			end
			Lighting.Brightness = terang + 9 * kini * kuat
			Lighting.OutdoorAmbient = luar:Lerp(KILAT, 0.7 * kini * kuat)
			tulisTerang, tulisLuar = Lighting.Brightness, Lighting.OutdoorAmbient
			silau.Brightness = 0.16 * kini * kuat -- langitnya ikut terang, bukan cuma tanahnya
			task.wait()
		until t >= 1
	end
	tulisTerang, tulisLuar = nil, nil
end

local function batang(arah: number)
	local di = workspace.CurrentCamera.CFrame.Position
	local wadah = Instance.new("Folder")
	local function jalur(dari: Vector3, turun: number, ruas: number, tebal: number, cabang: boolean)
		for i = 1, ruas do
			local ke = dari
				+ Vector3.new(math.random(-10, 10), -turun * (0.7 + math.random() * 0.6), math.random(-10, 10))
			local p = Instance.new("Part")
			p.Material, p.Color = Enum.Material.Neon, KILAT
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
			p.Size = Vector3.new(tebal, tebal, (ke - dari).Magnitude + tebal)
				* Vector3.new(1 - 0.5 * i / ruas, 1 - 0.5 * i / ruas, 1)
			p.CFrame = CFrame.lookAt((dari + ke) / 2, ke)
			p.Parent = wadah
			if cabang and (i == 3 or i == 5) then
				jalur(ke, turun * 0.7, 4, tebal * 0.45, false)
			end
			dari = ke
		end
	end
	jalur(Vector3.new(di.X + math.cos(arah) * 120, 130, di.Z + math.sin(arah) * 120), 13, 9, 1.3, true)
	wadah.Parent = workspace
	task.delay(0.3, wadah.Destroy, wadah)
end

-- jarak 0 = tepat di atas, 1 = di kejauhan; arah radian di bidang X-Z. Guntur menyusul kilatnya.
local terangAsal, luarAsal = 1, Color3.new()
function Cuaca.petir(jarak: number, arah: number)
	if jarak < 0.4 then
		batang(arah)
	end
	task.spawn(kilat, if jarak < 0.4 then 1 else 0.42 - 0.22 * jarak, terangAsal, luarAsal)
	task.delay(0.25 + jarak * 3.4, function()
		local s = Instance.new("Sound")
		s.SoundId, s.Volume = GUNTUR[math.random(#GUNTUR)], 1.5 - 0.9 * jarak
		s.PlayOnRemove = false
		s.Parent = SoundService
		s:Play()
		s.Ended:Once(function()
			s:Destroy()
		end)
	end)
end

-- Panggil sesudah waktu malam/senja diatur, supaya kilat kembali ke terang yang benar.
function Cuaca.ingat()
	menyala += 1
	-- Di tengah kilat, nilai yang masih milik kilat bukan terang yang harus diingat.
	if tulisTerang and Lighting.Brightness == tulisTerang then
		Lighting.Brightness = terangAsal
	end
	if tulisLuar and Lighting.OutdoorAmbient == tulisLuar then
		Lighting.OutdoorAmbient = luarAsal
	end
	tulisTerang, tulisLuar = nil, nil
	silau.Brightness = 0
	terangAsal, luarAsal = Lighting.Brightness, Lighting.OutdoorAmbient
end

function Cuaca.atur(h: number, k: number, langsung: boolean?)
	tujuHujan, tujuKabut = h, k
	if langsung then
		hujan, kabut = h, k
		for _, p in petak do
			p.butir:Clear()
			p.kabut:Clear()
			p.x, p.z = math.huge, math.huge
		end
		uapLantai:Clear()
		ruangTadi = nil
	end
end

function Cuaca.mulai(atur: { ruang: { Ruang } })
	ruang = atur.ruang
	lantai = lapis()
	uapLantai = uap(NumberSequence.new(4, 8), 0.78, 0.86, lantai)
	uapLantai.Speed, uapLantai.Acceleration = NumberRange.new(0.1, 0.35), Vector3.new(0.08, -0.01, 0.04)
	for _ = 1, (JANGKAU * 2 + 1) ^ 2 do
		table.insert(petak, buatPetak())
	end
	local udara = Instance.new("Atmosphere")
	udara.Density, udara.Haze, udara.Glare = 0, 0, 0
	udara.Color, udara.Decay = Color3.new(0.36, 0.41, 0.48), Color3.new(0.16, 0.19, 0.24)
	udara.Parent = Lighting
	local bunyi = Instance.new("Sound")
	bunyi.SoundId, bunyi.Looped, bunyi.Volume = SUARA_HUJAN, true, 0
	bunyi.Parent = SoundService
	bunyi:Play()
	local sejak = 1
	RunService.Heartbeat:Connect(function(dt)
		hujan += math.clamp(tujuHujan - hujan, -dt * 0.3, dt * 0.3)
		kabut += math.clamp(tujuKabut - kabut, -dt * 0.3, dt * 0.3)
		udara.Density, udara.Haze = 0.34 * kabut, 2.8 * kabut
		bunyi.Volume = hujan * (if ruangTadi then 0.35 else 0.9)
		sejak += dt
		if sejak > 0.25 and workspace.CurrentCamera then
			sejak = 0
			ikuti(workspace.CurrentCamera.CFrame.Position)
		end
	end)
end

return Cuaca
