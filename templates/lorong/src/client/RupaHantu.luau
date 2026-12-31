--!strict
--[[
	Tubuh hantu wanita (models/hantu_*.py) untuk setiap model bertag RupaHantu. Rig R15 di bawahnya tetap
	yang berjalan, dilihat server, dan ditabrak; di layar ia disembunyikan dan digantikan mesh ini.
	Tanpa modelnya, rig itu sendiri yang tampil, jadi game tetap bisa dimainkan.

	RupaHantu.mulai()        sekali
	RupaHantu.terkam(detik)  jumpscare; kembali setelah selesai
]]

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local ModelBlender = require(script.Parent.ModelBlender)
local Suasana = require(script.Parent.Suasana)
local Terkam = require(script.Parent.Terkam)

local RupaHantu = {}

local TAG = "RupaHantu"
local MUKA_BIASA, MUKA_TERKAM = "hantu_muka", "hantu_terkam"
local BADAN = { "hantu_tubuh", "hantu_rambut", "hantu_kanan", "hantu_kiri" }

-- Titik di ruang model (lantai Y 0, menghadap -Z).
local LEHER = Vector3.new(0, 5.2, -0.28)
local WAJAH = Vector3.new(0, 5.5, -0.85)
local MATA = Vector3.new(-0.146, 5.772, -0.765)
local UBUN = Vector3.new(0, 6.3, -0.4)
local BAHU: { [string]: Vector3 } = {
	hantu_kanan = Vector3.new(0.42, 4.45, 0.05),
	hantu_kiri = Vector3.new(-0.42, 4.45, 0.05),
}

local PATAH = 1 / 11 -- detik antar pose: badannya meluncur halus, sendinya patah-patah
local SELA_RATAP = { 7, 13 }

type Pose = { condong: number, toleh: number, miring: number, ayun: number, kanan: number, kiri: number }
type Bagian = { [string]: MeshPart }
type Tubuh = {
	part: Bagian,
	kilat: Part,
	pose: Pose,
	tahan: Pose,
	patah: number,
	posisi: Vector3?,
	laju: number,
	fase: number,
	kejang: number,
	ratapLagi: number,
	mengejar: boolean,
}

local siap = false
local menerkam = false
local tubuh: { [Model]: Tubuh } = {}

local function rakit(muka: string): Bagian?
	local part: Bagian = {}
	for _, nama in { muka, table.unpack(BADAN) } do
		local p = ModelBlender.ambil(nama)
		if not p then
			return nil
		end
		part[nama] = p
	end
	return part
end

local function putarDi(titik: Vector3, putar: CFrame): CFrame
	return CFrame.new(titik) * putar * CFrame.new(-titik)
end

local function pasang(part: Bagian, lantai: CFrame, pose: Pose): CFrame
	local badan = lantai * CFrame.Angles(-pose.condong, 0, 0)
	local toleh = CFrame.Angles(pose.condong * 0.7, pose.toleh, 0) * CFrame.Angles(0, 0, pose.miring)
	local kepala = badan * putarDi(LEHER, toleh)
	local letak: { [string]: CFrame } = {
		hantu_tubuh = badan,
		[MUKA_BIASA] = kepala,
		[MUKA_TERKAM] = kepala,
		-- Rambut tertinggal sedikit di belakang kepalanya.
		hantu_rambut = kepala * putarDi(UBUN, CFrame.Angles(pose.ayun, 0, -pose.miring * 0.35)),
	}
	for nama, bahu in BAHU do
		local kanan = nama == "hantu_kanan"
		local angkat = if kanan then pose.kanan else pose.kiri
		-- Lengan terangkat ke depan dan sedikit merapat, seperti hendak meraih.
		local rapat = (if kanan then 0.2 else -0.2) * math.clamp(angkat, 0, 1)
		letak[nama] = badan * putarDi(bahu, CFrame.Angles(angkat, rapat, 0))
	end
	for nama, p in part do
		p.CFrame = letak[nama] * CFrame.new(p:GetAttribute("Tengah") :: Vector3)
	end
	return kepala
end

-- Setitik pantulan di matanya: dari ujung lorong yang gelap, itu yang pertama terlihat.
local function buatKilat(): Part
	local p = Instance.new("Part")
	p.Shape, p.Size = Enum.PartType.Ball, Vector3.one * 0.05
	p.Material, p.Color = Enum.Material.Neon, Color3.fromRGB(196, 202, 178)
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Parent = workspace
	return p
end

local function buat(model: Model): Tubuh?
	local part = rakit(MUKA_BIASA)
	if not part then
		return nil
	end
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.LocalTransparencyModifier = 1
		end
	end
	for _, p in part do
		p.Parent = workspace
	end
	local awal: Pose = { condong = 0, toleh = 0, miring = 0.12, ayun = 0, kanan = 0, kiri = 0 }
	local t: Tubuh = {
		part = part,
		kilat = buatKilat(),
		pose = awal,
		tahan = table.clone(awal),
		patah = 0,
		laju = 0,
		fase = math.random() * 10,
		kejang = os.clock() + 2,
		ratapLagi = os.clock() + 3,
		mengejar = false,
	}
	tubuh[model] = t
	model.AncestryChanged:Connect(function()
		if not model:IsDescendantOf(workspace) and tubuh[model] then
			for _, p in t.part do
				p:Destroy()
			end
			t.kilat:Destroy()
			tubuh[model] = nil
		end
	end)
	return t
end

local function suara(model: Model, akar: BasePart, t: Tubuh, now: number)
	if model:GetAttribute("State") == nil then
		return -- salinan untuk trailer dan penampakan diam saja
	end
	local mengejar = model:GetAttribute("State") == "kejar"
	if mengejar and not t.mengejar then
		Suasana.bunyi("jeritJauh", akar)
		t.ratapLagi = now + 9
	elseif now > t.ratapLagi then
		t.ratapLagi = now + math.random(SELA_RATAP[1], SELA_RATAP[2])
		Suasana.bunyi("ratap", akar)
	end
	t.mengejar = mengejar
end

local function langkah(model: Model, akar: BasePart, t: Tubuh, dt: number)
	local now = os.clock()
	local kini = akar.Position
	local geser = if t.posisi then (kini - t.posisi) * Vector3.new(1, 0, 1) else Vector3.zero
	t.posisi = kini
	local ukur = if geser.Magnitude > 6 or dt <= 0 then 0 else geser.Magnitude / dt
	t.laju += (ukur - t.laju) * (1 - math.exp(-dt * 6))
	suara(model, akar, t, now)

	local mengejar = model:GetAttribute("State") == "kejar" or t.laju > 10
	local toleh = 0
	local tatap = model:GetAttribute("Tatap")
	if typeof(tatap) == "Vector3" then
		local lokal = akar.CFrame:PointToObjectSpace(tatap)
		toleh = math.clamp(math.atan2(-lokal.X, -lokal.Z), -1.35, 1.35)
	end
	if now > t.kejang + 0.22 then
		t.kejang = now + 1.5 + math.random() * 4
	end
	local kejang = now > t.kejang
	local napas = now + t.fase
	local buru = math.clamp(t.laju / 18, 0, 1)
	local tuju: Pose = {
		condong = buru * 0.3,
		toleh = toleh,
		miring = if kejang then -0.42 else 0.12 + math.sin(napas * 0.6) * 0.05,
		ayun = buru * 0.16 + math.sin(napas * 0.9) * 0.02,
		kanan = (if mengejar then 1.42 else 0.07) + math.sin(napas * 1.9) * 0.06,
		kiri = (if mengejar then 1.22 else 0.02) + math.sin(napas * 1.6 + 1) * 0.06,
	}
	local halus, cepat = 1 - math.exp(-dt * 6), 1 - math.exp(-dt * (if kejang then 40 else 9))
	local p = t.pose
	p.condong += (tuju.condong - p.condong) * halus
	p.toleh += (tuju.toleh - p.toleh) * halus
	p.miring += (tuju.miring - p.miring) * cepat
	p.ayun += (tuju.ayun - p.ayun) * halus
	p.kanan += (tuju.kanan - p.kanan) * halus
	p.kiri += (tuju.kiri - p.kiri) * halus
	if now >= t.patah then
		t.patah = now + PATAH
		t.tahan = table.clone(p)
		t.tahan.miring += (math.random() - 0.5) * 0.05
	end

	local humanoid = model:FindFirstChildWhichIsA("Humanoid")
	local kaki = akar.Size.Y / 2 + (if humanoid then humanoid.HipHeight else 2)
	local hadap = akar.CFrame.LookVector
	local lantai = kini - Vector3.new(0, kaki - 0.12 - math.sin(napas * 1.4) * 0.09, 0)
	local kepala = pasang(t.part, CFrame.lookAlong(lantai, Vector3.new(hadap.X, 0, hadap.Z)), t.tahan)
	-- Saat menerkam ia ada di depan mata pemain, jadi tidak boleh sekaligus berdiri di lorong.
	for _, bagian in t.part do
		bagian.LocalTransparencyModifier = if menerkam then 1 else 0
	end
	t.kilat.CFrame = kepala * CFrame.new(MATA)
	local jarak = (workspace.CurrentCamera.CFrame.Position - t.kilat.Position).Magnitude
	t.kilat.Transparency = if menerkam then 1 else math.clamp((16 - jarak) / 6, 0, 1)
end

function RupaHantu.mulai()
	task.spawn(function()
		-- Merakit pratinjau butuh waktu; lakukan sekarang, bukan saat hantunya muncul.
		siap = rakit(MUKA_BIASA) ~= nil
		ModelBlender.ambil(MUKA_TERKAM)
	end)
	RunService.PreRender:Connect(function(dt)
		if not siap then
			return
		end
		for _, model in CollectionService:GetTagged(TAG) do
			local akar = model:FindFirstChild("HumanoidRootPart")
			if model:IsA("Model") and model:IsDescendantOf(workspace) and akar and akar:IsA("BasePart") then
				local t = tubuh[model] or buat(model)
				if t then
					langkah(model, akar, t, dt)
				end
			end
		end
	end)
end

function RupaHantu.terkam(detik: number)
	-- Rahang yang copot disimpan untuk saat ini saja: pemain belum pernah melihat muka yang ini.
	local part: Bagian = if siap then rakit(MUKA_TERKAM) or {} else {}
	for _, p in part do
		p.Parent = workspace
	end
	menerkam = true
	Terkam.putar({
		detik = detik,
		pasang = function(muka, t, dekat)
			pasang(part, muka * CFrame.new(-WAJAH), {
				condong = 0,
				toleh = math.noise(t * 20, 9) * 0.22,
				miring = 0.12 + math.noise(t * 27, 3) * 0.55 * dekat,
				ayun = -0.18 * dekat,
				kanan = 1.9 - 0.5 * dekat,
				kiri = 1.8 - 0.5 * dekat,
			})
		end,
	})
	menerkam = false
	for _, p in part do
		p:Destroy()
	end
end

return RupaHantu
