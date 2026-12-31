--!strict
--[[
	Hujan dan petir. Server hanya memberi derasnya (atribut workspace "Hujan", 0..1) dan kapan petir menyambar;
	butir, kilat, dan guntur semuanya di klien.

	Hujannya jatuh per petak 8 x 8 stud di sekitar kamera. Tiap petak menembak lima sinar ke bawah sekali saja dan
	mengambil yang tertinggi, jadi butirnya berhenti di genting dan tidak pernah menetes di dalam ruangan.
]]

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Sinema = require(script.Parent:WaitForChild("Sinema"))
local Sosok = require(script.Parent:WaitForChild("Sosok"))
local Suara = require(script.Parent:WaitForChild("Suara"))
local SuasanaHantu = require(script.Parent:WaitForChild("Hantu"):WaitForChild("Suasana"))
local Tenang = require(script.Parent:WaitForChild("Tenang"))

local Cuaca = {}

local PETAK = 8
local JANGKAU = 4 -- petak ke tiap arah
local TINGGI = 34
local MUTU: { [string]: number } = { rendah = 0.35, sedang = 0.7, tinggi = 1 }
local LAJU = 78
local WARNA = Color3.fromRGB(168, 186, 212)
local KILAT = Color3.fromRGB(206, 222, 255)

type Petak = {
	alas: Part,
	bawah: Part,
	butir: ParticleEmitter,
	percik: ParticleEmitter,
	kabut: ParticleEmitter,
	x: number,
	z: number,
}

local deras = 0
local kabut = Config.Cuaca.kabut.awal
local paksaan: number? = nil
local terang = false -- fajar: hujannya sudah lewat
local dasar: { [string]: number } = {} -- tinggi permukaan yang sudah pernah dihitung
local petak: { Petak } = {}
local sinar = RaycastParams.new()
sinar.FilterType = Enum.RaycastFilterType.Exclude
sinar.RespectCanCollide = true

local function permukaan(x: number, z: number): number
	local kunci = `{x},{z}`
	local ada = dasar[kunci]
	if ada then
		return ada
	end
	local tinggi = 0
	for _, g in { { 0, 0 }, { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
		local dari = Vector3.new(x + g[1] * PETAK * 0.5, TINGGI, z + g[2] * PETAK * 0.5)
		local kena = workspace:Raycast(dari, Vector3.new(0, -TINGGI, 0), sinar)
		if kena then
			tinggi = math.max(tinggi, kena.Position.Y)
		end
	end
	dasar[kunci] = tinggi
	return tinggi
end

local function lapis(): Part
	local p = Instance.new("Part")
	p.Name = "Hujan"
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Transparency = 1
	p.Size = Vector3.new(PETAK, 0.1, PETAK)
	p.Parent = workspace.Terrain
	return p
end

-- Gumpalan kabut yang gepeng dan lebar, merayap pelan.
local function buatUap(ukuran: NumberSequence, bening: number, gelap: number): ParticleEmitter
	local uap = Instance.new("ParticleEmitter")
	uap.Texture = "rbxasset://textures/particles/smoke_main.dds"
	uap.EmissionDirection = Enum.NormalId.Top
	uap.Speed = NumberRange.new(0.2, 0.7)
	uap.SpreadAngle = Vector2.new(80, 80)
	uap.Acceleration = Vector3.new(0.14, 0, 0.05)
	uap.Lifetime = NumberRange.new(7, 11)
	uap.Size, uap.Squash = ukuran, NumberSequence.new(-0.6)
	uap.RotSpeed = NumberRange.new(-3, 3)
	uap.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.3, bening),
		NumberSequenceKeypoint.new(0.7, bening + 0.02),
		NumberSequenceKeypoint.new(1, 1),
	})
	uap.Color = ColorSequence.new(Color3.fromRGB(150, 164, 182))
	uap.LightInfluence = gelap -- di bawah 1: tetap samar terlihat di tempat yang tidak kena cahaya
	uap.Rate = 0
	return uap
end

local function buatPetak(): Petak
	local alas, bawah = lapis(), lapis()
	local butir = Instance.new("ParticleEmitter")
	butir.EmissionDirection = Enum.NormalId.Bottom
	butir.Orientation = Enum.ParticleOrientation.VelocityParallel
	butir.Speed = NumberRange.new(LAJU, LAJU * 1.12)
	butir.SpreadAngle = Vector2.new(1.5, 1.5)
	butir.Size = NumberSequence.new(0.46)
	butir.Squash = NumberSequence.new(-3.4) -- negatif memanjang searah jatuhnya
	butir.Transparency = NumberSequence.new(0.35, 0.6)
	butir.Color = ColorSequence.new(WARNA)
	butir.LightInfluence, butir.LightEmission = 0.75, 0.2
	butir.Rate = 0
	butir.Parent = alas
	-- Percikan di tempat jatuhnya: tanpa ini hujannya terlihat melayang.
	local percik = Instance.new("ParticleEmitter")
	percik.EmissionDirection = Enum.NormalId.Top
	percik.Speed = NumberRange.new(3, 7)
	percik.SpreadAngle = Vector2.new(50, 50)
	percik.Acceleration = Vector3.new(0, -50, 0)
	percik.Lifetime = NumberRange.new(0.12, 0.24)
	percik.Size = NumberSequence.new(0.07)
	percik.Transparency = NumberSequence.new(0.3, 0.8)
	percik.Color = ColorSequence.new(WARNA)
	percik.LightInfluence = 0.8
	percik.Rate = 0
	percik.Parent = bawah
	-- Kabut rendah yang merayap di halaman; tidak pernah di dalam ruangan (lihat ikuti).
	local uap = buatUap(NumberSequence.new(9, 17), 0.8, 0.8)
	uap.Parent = bawah
	return { alas = alas, bawah = bawah, butir = butir, percik = percik, kabut = uap, x = math.huge, z = math.huge }
end

local function letakkan(p: Petak, x: number, z: number)
	p.x, p.z = x, z
	local y = permukaan(x, z)
	p.alas.Position, p.bawah.Position = Vector3.new(x, TINGGI, z), Vector3.new(x, y + 0.1, z)
	p.butir.Lifetime = NumberRange.new(math.max((TINGGI - y) / LAJU * 0.94, 0.05))
	-- Langsung berisi: tanpa ini, sesudah pindah tempat udaranya bening selama delapan detik.
	if not terang and y < 1.4 then
		p.kabut:Emit(3)
	end
end

-- Di dalam gedung kabutnya tipis dan hanya setinggi betis, memenuhi ruangan tempat pemain berdiri.
local lantai = lapis()
local uapLantai = buatUap(NumberSequence.new(4, 8), 0.76, 0.86)
uapLantai.Speed, uapLantai.Acceleration = NumberRange.new(0.1, 0.35), Vector3.new(0.08, -0.01, 0.04)
uapLantai.Parent = lantai

local ruangTadi = ""
local function dalam(kamera: Camera, mutu: number)
	local x, z = kamera.CFrame.X, kamera.CFrame.Z
	local nama = Config.ruangDi(x, z)
	for _, r in Config.Ruang do
		if r.nama == nama and nama ~= "kebun" then
			local b = r.batas
			local x1, x2 = math.max(b[1] + 1.5, x - 24), math.min(b[3] - 1.5, x + 24)
			local z1, z2 = math.max(b[2] + 1.5, z - 24), math.min(b[4] - 1.5, z + 24)
			lantai.Size = Vector3.new(x2 - x1, 0.1, z2 - z1)
			lantai.Position = Vector3.new((x1 + x2) / 2, 0.7, (z1 + z2) / 2)
			local banyak = if terang then 0 else mutu * (0.4 + 0.6 * kabut) * (x2 - x1) * (z2 - z1) / 24
			uapLantai.Rate = banyak
			if nama ~= ruangTadi then
				ruangTadi = nama
				uapLantai:Emit(math.floor(banyak * 4))
			end
			return
		end
	end
	uapLantai.Rate, ruangTadi = 0, nama
end

-- Petak yang keluar jangkauan dipindah ke sisi seberangnya; yang masih di dalam tidak disentuh.
local function ikuti(kamera: Camera)
	local cx, cz = math.round(kamera.CFrame.X / PETAK) * PETAK, math.round(kamera.CFrame.Z / PETAK) * PETAK
	local terisi: { [string]: boolean } = {}
	local bebas: { Petak } = {}
	local batas = JANGKAU * PETAK
	for _, p in petak do
		if math.abs(p.x - cx) <= batas and math.abs(p.z - cz) <= batas then
			terisi[`{p.x},{p.z}`] = true
		else
			table.insert(bebas, p)
		end
	end
	for dx = -batas, batas, PETAK do
		for dz = -batas, batas, PETAK do
			if not terisi[`{cx + dx},{cz + dz}`] then
				local p = table.remove(bebas)
				if p then
					letakkan(p, cx + dx, cz + dz)
				end
			end
		end
	end
	local mutu = MUTU[tostring(workspace:GetAttribute("Mutu"))] or 1
	dalam(kamera, mutu)
	-- Papan di lobi harus terbaca dari tempat datangnya.
	local tipis = if workspace:GetAttribute("Fase") == "lobi" then 0.4 else 1
	for _, p in petak do
		-- Yang dekat rapat, yang jauh cukup terlihat ada.
		local jauh = math.max(math.abs(p.x - cx), math.abs(p.z - cz)) / PETAK
		p.butir.Rate = if terang then 0 else mutu * deras * (if jauh <= 1 then 46 elseif jauh <= 2 then 30 else 17)
		p.kabut.Rate = if terang or p.bawah.Position.Y > 1.4 then 0 else mutu * (0.2 + 0.4 * kabut) * tipis
		p.percik.Rate = if terang or jauh > 2 then 0 else mutu * deras * 40
	end
end

-- ─── Petir ────────────────────────────────────────────────────────────────────

local jendela: { { cahaya: Light, dasar: number, warna: Color3 } } = {}
local menyala = 0

--[[
	Kilatnya cahaya bulan yang mendadak terang: masuk lewat jendela dan membuat bayangan sungguhan. Paling banyak
	dua kedipan per petir (batas aman tiga per detik); "kurangi gerakan" di pengaturan membuatnya satu dan lembut.
]]
local function kilat(kuat: number)
	menyala += 1
	local ini = menyala
	local lembut = Tenang() or Players.LocalPlayer:GetAttribute("SetSilau") == true
	local bentuk = if lembut
		then { { 0.25, 0.35 }, { 0.5, 0 } }
		else { { 0.05, 1 }, { 0.09, 0.12 }, { 0.06, 0.8 }, { 0.5, 0 } }
	local terangAsal, luarAsal = Cuaca.asal.Brightness, Cuaca.asal.OutdoorAmbient
	local kini = 0
	for _, b in bentuk do
		local mulai, dari = os.clock(), kini
		repeat
			local t = math.min((os.clock() - mulai) / b[1], 1)
			kini = dari + (b[2] - dari) * t
			if menyala ~= ini or terang then
				return
			end
			local k = kini * kuat
			Lighting.Brightness = terangAsal + 13 * k
			Lighting.OutdoorAmbient = luarAsal:Lerp(KILAT, 0.8 * k)
			for _, j in jendela do
				j.cahaya.Brightness = j.dasar * (1 + 7 * k)
				j.cahaya.Color = j.warna:Lerp(KILAT, math.min(k * 2, 1))
			end
			task.wait()
		until t >= 1
	end
end

-- Batang petir: garis patah dari awan ke cakrawala, dengan dua cabang.
local function batang(arah: number)
	local kamera = workspace.CurrentCamera
	local pusat = Vector3.new(kamera.CFrame.X, 0, kamera.CFrame.Z)
		+ Vector3.new(math.cos(arah), 0, math.sin(arah)) * 210
	local wadah = Instance.new("Folder")
	wadah.Name = "Petir"
	local function garis(dari: Vector3, ke: Vector3, tebal: number)
		local p = Instance.new("Part")
		p.Material, p.Color = Enum.Material.Neon, KILAT
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Size = Vector3.new(tebal, tebal, (ke - dari).Magnitude + tebal)
		p.CFrame = CFrame.lookAt((dari + ke) / 2, ke)
		p.Parent = wadah
	end
	local function jalur(dari: Vector3, turun: number, ruas: number, tebal: number, cabang: boolean)
		local kini = dari
		for i = 1, ruas do
			local lanjut = kini
				+ Vector3.new(math.random(-16, 16), -turun * (0.7 + math.random() * 0.6), math.random(-16, 16))
			garis(kini, lanjut, tebal * (1 - 0.5 * i / ruas))
			if cabang and (i == 3 or i == 5) then
				jalur(lanjut, turun * 0.7, 4, tebal * 0.45, false)
			end
			kini = lanjut
		end
	end
	jalur(pusat + Vector3.new(0, 175, 0), 19, 9, 1.5, true)
	wadah.Parent = workspace
	task.delay(0.24, wadah.Destroy, wadah)
end

--[[
	Kadang kilat memperlihatkan seseorang berdiri di halaman. Hanya kalau ada titik yang benar-benar terlihat dari
	kamera, dan hanya selama kilatnya.
]]
local function berdiri()
	local kamera = workspace.CurrentCamera
	local terbaik: Vector3? = nil
	for _, titik in CollectionService:GetTagged("TitikSosok") do
		if not titik:IsA("BasePart") then
			continue
		end
		local di = titik.Position - Vector3.new(0, titik.Size.Y / 2, 0)
		local selisih = di + Vector3.new(0, 3, 0) - kamera.CFrame.Position
		if selisih.Magnitude > 22 and selisih.Magnitude < 75 and selisih.Unit:Dot(kamera.CFrame.LookVector) > 0.75 then
			if not workspace:Raycast(kamera.CFrame.Position, selisih, sinar) then
				terbaik = di
			end
		end
	end
	if terbaik then
		Sosok.muncul(terbaik)
		task.delay(0.55, Sosok.hilang)
	end
end

-- jarak 0 = di atas sekolah, 1 = di kejauhan.
function Cuaca.petir(jarak: number, arah: number, denganSosok: boolean?)
	local dekat = jarak < 0.4
	if denganSosok then
		berdiri()
	end
	if dekat then
		batang(arah)
	end
	task.spawn(kilat, if dekat then 1 else 0.42 - 0.22 * jarak)
	-- Kilat dulu, guntur menyusul: makin jauh makin lama.
	task.wait(0.25 + jarak * 3.4)
	Suara.guntur(jarak)
	if dekat then
		SuasanaHantu.guncang(0.6, 1.1)
		SuasanaHantu.padam(0.12) -- listriknya ikut turun sekejap
	end
end

-- Berhenti di fajar, kembali di malam berikutnya.
function Cuaca.fajar(ya: boolean)
	terang = ya
	menyala += 1
end

Cuaca.asal = { Brightness = Lighting.Brightness, OutdoorAmbient = Lighting.OutdoorAmbient }

-- Trailer: kabut setebal yang diminta (0..1), langsung, bukan menunggu tiga menit. nil = kembali seperti biasa.
function Cuaca.paksaKabut(tebal: number?)
	paksaan = tebal
	if tebal then
		kabut = math.max(kabut, tebal)
	end
end

function Cuaca.mulai()
	for _, bulan in CollectionService:GetTagged("BulanJendela") do
		local cahaya = bulan:FindFirstChildWhichIsA("Light")
		if cahaya then
			table.insert(jendela, { cahaya = cahaya, dasar = cahaya.Brightness, warna = cahaya.Color })
		end
	end
	for _ = 1, (JANGKAU * 2 + 1) ^ 2 do
		table.insert(petak, buatPetak())
	end
	local sejak = 1
	local udara = Lighting:FindFirstChildOfClass("Atmosphere")
	local haze = if udara then udara.Haze else 0
	RunService.Heartbeat:Connect(function(dt)
		-- Datang dan pergi pelan-pelan, seperti hujan sungguhan.
		local tujuan = if terang then 0 else (workspace:GetAttribute("Hujan") or 0) :: number
		deras += math.clamp(tujuan - deras, -dt * 0.12, dt * 0.05)
		Suara.hujan(deras)
		-- Kabut menyusul hujannya, jauh lebih pelan. Bedanya baru terasa kalau kamu ingat seperti apa tadi.
		local k = Config.Cuaca.kabut
		local tebal = if terang then 0 else math.max(k.awal, tujuan)
		kabut += math.clamp(tebal - kabut, -dt * 0.05, dt * k.laju)
		-- Adegan difilmkan dari jauh: setebal di permainan, tokohnya tinggal siluet.
		local kini = paksaan or if Sinema.berjalan() then kabut * k.adegan else kabut
		SuasanaHantu.tebalkan(k.tebal * kini)
		if udara and not terang then
			udara.Haze = haze + k.haze * kini
		end
		local kamera = workspace.CurrentCamera
		sejak += dt
		if kamera and sejak > 0.25 then
			sejak = 0
			local badan = Players.LocalPlayer.Character
			sinar.FilterDescendantsInstances = if badan then { badan } else {}
			ikuti(kamera)
		end
	end)
end

return Cuaca
