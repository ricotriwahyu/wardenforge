--!strict
--[[
	Daftar murid yang hanya bisa dibaca sekali: dijepit di papan jalan di depan mata, lalu terbakar dari bawah.
	Isinya datang dari server saat dibaca; tidak ada salinannya di dunia. Di dinding tinggal sisa hangusnya,
	hanya untuk yang sudah membacanya.

	DaftarTerbakar.buka(papan, murid, gaib, detik, sisa)   sisa = berapa kali lagi boleh dibaca
	DaftarTerbakar.tutup()      ending, kematian
	DaftarTerbakar.pulihkan()   ronde baru: kertasnya utuh lagi
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Antarmuka = require(script.Parent:WaitForChild("Antarmuka"))
local Pegang = require(script.Parent:WaitForChild("Pegang"))
local RupaBenda = require(script.Parent:WaitForChild("RupaBenda"))
local SuasanaHantu = require(script.Parent:WaitForChild("Hantu"):WaitForChild("Suasana"))
local Teks = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Teks"))

local DaftarTerbakar = {}

local LEBAR, TINGGI, KOLOM = 680, 478, 85 -- kertasnya dimakan api per kolom selebar 8 piksel
local TERBAKAR, ABU = 2.4, 0.9 -- detik
local LIDAH = 7

type Kolom = { potong: Frame, hangus: Frame, bara: Frame, waktu: Frame, tunda: number }

local pegangan: Pegang.Pegangan? = nil
local kanvas: Frame? = nil
local kolom: { Kolom } = {}
local lidah: { { benda: Pegang.Benda, semburan: { ParticleEmitter } } } = {}
local cahaya: PointLight? = nil
local suara: AudioPlayer? = nil
local abu: { [BasePart]: { utuh: MeshPart?, sisa: MeshPart? } } = {}

local function siapkan(): Pegang.Pegangan
	local ada = pegangan
	if ada then
		return ada
	end
	local p = Pegang.buat("Daftar", 7.6, 5.9)
	p.model("papan_kosong", CFrame.new(0, -2.85, 0))
	local _, k = p.tulisan(CFrame.new(0, -0.11, -0.1), Vector2.new(LEBAR, TINGGI) / 100, 100)
	kanvas = k
	for i = 1, LIDAH do
		local part = Instance.new("Part")
		part.Size, part.Transparency = Vector3.new(0.2, 0.02, 0.02), 1
		local b = p.bagian(part, CFrame.new(0, 0, -0.2))
		local semburan = {}
		for _, s in
			{
				{ "fire_main", 46, 0.34, 0.5, 0.95, Color3.fromRGB(255, 138, 44), 0.25 },
				{ "sparkles_main", 14, 0.03, 0.9, 1, Color3.fromRGB(255, 160, 70), 0 },
				{ "smoke_main", 7, 0.4, 0.5, 0, Color3.fromRGB(30, 26, 23), 0.72 },
			} :: { any }
		do
			local e = Instance.new("ParticleEmitter")
			e.Texture = `rbxasset://textures/particles/{s[1]}.dds`
			e.Enabled, e.LockedToPart = false, true
			e.Rate, e.Speed = s[2], NumberRange.new(s[4] * 0.7, s[4] * 1.3)
			e.Lifetime = if s[1] == "fire_main" then NumberRange.new(0.2, 0.42) else NumberRange.new(0.6, 1.3)
			e.Size = if s[1] == "smoke_main"
				then NumberSequence.new(s[3] * 0.4, s[3] * 1.6)
				else NumberSequence.new(s[3], s[3] * 0.15)
			e.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.2, s[7]),
				NumberSequenceKeypoint.new(1, 1),
			})
			e.Color, e.LightEmission, e.LightInfluence =
				ColorSequence.new(s[6] :: Color3), s[5], if s[5] > 0 then 0 else 1
			e.EmissionDirection, e.SpreadAngle = Enum.NormalId.Top, Vector2.new(12, 12)
			e.Rotation, e.RotSpeed = NumberRange.new(-180, 180), NumberRange.new(-80, 80)
			e.ZOffset = 0.1
			e.Parent = part
			table.insert(semburan, e)
		end
		if i == (LIDAH + 1) // 2 then
			local l = Instance.new("PointLight")
			l.Color, l.Range, l.Brightness, l.Enabled = Color3.fromRGB(255, 140, 56), 7, 0, false
			l:AddTag("LampuPenting")
			l.Parent = part
			cahaya = l
		end
		table.insert(lidah, { benda = b, semburan = semburan })
	end
	pegangan = p
	return p
end

-- Isi lembarnya digambar di tiap kolom, dan kolom memotong bagiannya sendiri. Yang jatuh di luar kolom dibuang.
local function gambar(induk: Frame, kelas: string, murid: { string }, gaib: { string }, dari: number, sampai: number)
	local KIRI = Enum.TextXAlignment.Left
	local judul = string.format(Teks.terdaftar, kelas)
	Antarmuka.tulis(
		induk,
		UDim2.fromOffset(40, 26),
		UDim2.fromOffset(600, 46),
		38,
		judul,
		Antarmuka.TINTA,
		KIRI,
		Antarmuka.RESMI
	)
	Antarmuka.kotak(induk, UDim2.fromOffset(40, 78), UDim2.fromOffset(600, 2), Antarmuka.TINTA, 0.3)
	for i, n in murid do
		local x, y = 48 + (i - 1) // 4 * 176, 96 + (i - 1) % 4 * 66
		Antarmuka.tulis(induk, UDim2.fromOffset(x, y), UDim2.fromOffset(168, 52), 40, n, Antarmuka.TINTA, KIRI)
	end
	Antarmuka.kotak(induk, UDim2.fromOffset(418, 96), UDim2.fromOffset(2, 262), Antarmuka.PENA_MERAH, 0.45)
	Antarmuka.tulis(
		induk,
		UDim2.fromOffset(436, 92),
		UDim2.fromOffset(212, 32),
		24,
		Teks.takTerdaftar,
		Antarmuka.PENA_MERAH,
		KIRI,
		Antarmuka.RESMI
	)
	for i, n in gaib do
		Antarmuka.tulis(
			induk,
			UDim2.fromOffset(436, 136 + (i - 1) * 62),
			UDim2.fromOffset(212, 50),
			40,
			n,
			Antarmuka.PENA_MERAH,
			KIRI
		)
	end
	Antarmuka.tulis(
		induk,
		UDim2.fromOffset(40, 394),
		UDim2.fromOffset(600, 34),
		26,
		Teks.daftarHafalkan,
		Antarmuka.TINTA_REDUP
	)
	for _, x in induk:GetChildren() do
		if x:IsA("GuiObject") then
			local kiri = x.Position.X.Offset
			if kiri > sampai or kiri + x.Size.X.Offset < dari then
				x:Destroy()
			end
		end
	end
end

local function susun(kelas: string, murid: { string }, gaib: { string })
	local k = kanvas :: Frame
	k:ClearAllChildren()
	table.clear(kolom)
	local lebar, benih = LEBAR / KOLOM, math.random() * 100
	for i = 1, KOLOM do
		local x = (i - 1) * lebar
		local potong = Antarmuka.kotak(k, UDim2.fromOffset(x, 0), UDim2.fromOffset(lebar, TINGGI), Antarmuka.KERTAS, 0)
		potong.ClipsDescendants = true
		local tua = Instance.new("UIGradient")
		tua.Rotation, tua.Color = 90, ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(214, 202, 176))
		tua.Parent = potong
		local isi = Antarmuka.kotak(potong, UDim2.fromOffset(-x, 0), UDim2.fromOffset(LEBAR, TINGGI), Color3.new(), 1)
		gambar(isi, kelas, murid, gaib, x, x + lebar)
		local waktu = Antarmuka.kotak(potong, UDim2.fromOffset(0, 440), UDim2.new(1, 0, 0, 5), Antarmuka.PENA_MERAH, 0)
		waktu.Visible = i > 5 and i < KOLOM - 4
		-- Tepi yang terbakar: hangus melebar ke atas, bara tipis tepat di ujungnya.
		local hangus = Antarmuka.kotak(potong, UDim2.fromScale(0, 1), UDim2.new(1, 0, 0, 62), Color3.new(1, 1, 1), 0)
		hangus.AnchorPoint, hangus.Visible = Vector2.new(0, 1), false
		local warna = Instance.new("UIGradient")
		warna.Rotation = 90
		warna.Color = ColorSequence.new(Color3.fromRGB(92, 52, 22), Color3.fromRGB(6, 4, 3))
		warna.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.55, 0.45),
			NumberSequenceKeypoint.new(0.85, 0),
			NumberSequenceKeypoint.new(1, 0),
		})
		warna.Parent = hangus
		local bara =
			Antarmuka.kotak(potong, UDim2.fromScale(0, 1), UDim2.new(1, 0, 0, 5), Color3.fromRGB(255, 122, 30), 0)
		bara.AnchorPoint, bara.Visible = Vector2.new(0, 1), false
		local u = i / KOLOM
		kolom[i] = {
			potong = potong,
			hangus = hangus,
			bara = bara,
			waktu = waktu,
			tunda = math.abs(u - 0.3) * 0.42
				+ (math.noise(u * 9, benih) + 0.5) * 0.2
				+ math.noise(u * 27, benih) * 0.07,
		}
	end
end

local function nyalakanApi(ya: boolean)
	for _, l in lidah do
		for _, e in l.semburan do
			e.Enabled = ya
			if not ya then
				e:Clear()
			end
		end
	end
	if cahaya then
		cahaya.Enabled = ya
	end
	if not ya and suara then
		suara:Stop()
		suara = nil
	end
end

local function hanguskan(papan: BasePart)
	if abu[papan] then
		return
	end
	papan:SetAttribute("Hangus", true)
	local tulisan = papan:FindFirstChild("Tulisan")
	if tulisan and tulisan:IsA("SurfaceGui") then
		tulisan.Enabled = false
	end
	local utuh: MeshPart? = nil
	for _, x in workspace:GetChildren() do
		if x.Name == "daftar_murid" and x:IsA("MeshPart") and (x.Position - papan.Position).Magnitude < 3 then
			utuh = x
		end
	end
	local sisa = if utuh then RupaBenda.ambil("daftar_abu") else nil
	if utuh and sisa then
		local lama, baru = utuh:GetAttribute("Tengah") :: Vector3, sisa:GetAttribute("Tengah") :: Vector3
		sisa.CFrame = utuh.CFrame * CFrame.new(baru - lama)
		sisa.Parent = workspace
		utuh.Transparency = 1
	end
	abu[papan] = { utuh = utuh, sisa = sisa }
end

function DaftarTerbakar.tutup()
	local p = pegangan
	if p and p.terbuka() then
		nyalakanApi(false)
		p.tutup()
	end
end

function DaftarTerbakar.pulihkan()
	DaftarTerbakar.tutup()
	for _, papan in CollectionService:GetTagged("DaftarMurid") do
		papan:SetAttribute("Hangus", nil)
		local tulisan = papan:FindFirstChild("Tulisan")
		if tulisan and tulisan:IsA("SurfaceGui") then
			tulisan.Enabled = true
		end
	end
	for _, x in abu do
		if x.sisa then
			x.sisa:Destroy()
		end
		if x.utuh then
			x.utuh.Transparency = 0
		end
	end
	table.clear(abu)
end

function DaftarTerbakar.buka(papan: BasePart, murid: { string }, gaib: { string }, detik: number, sisa: number)
	DaftarTerbakar.tutup()
	local p = siapkan()
	susun(papan:GetAttribute("Kelas") :: string, murid, gaib)
	local umur, menyala = 0, false
	p.tiap = function(dt: number)
		umur += dt
		-- Ditinggal pergi, misalnya karena dikejar: terbakar saat itu juga, supaya tangannya bebas lagi.
		local badan = Players.LocalPlayer.Character
		if umur < detik and badan and (badan:GetPivot().Position - papan.Position).Magnitude > 12 then
			umur = detik
		end
		if umur < detik then
			local tersisa = 1 - umur / detik
			for i, k in kolom do
				k.waktu.Visible = i > 5 and i < KOLOM - 4 and (i - 5) / (KOLOM - 10) <= tersisa
			end
			return
		end
		if not menyala then
			menyala = true
			nyalakanApi(true)
			suara = SuasanaHantu.bunyi("api", nil, 0.7)
			for _, k in kolom do
				k.hangus.Visible, k.bara.Visible, k.waktu.Visible = true, true, false
			end
		end
		local t = (umur - detik) / TERBAKAR
		local w = os.clock()
		for i, k in kolom do
			local tinggal = math.clamp(1 - (t * 1.62 - k.tunda) + math.noise(i * 0.21, w * 1.3) * 0.02, 0, 1)
			k.potong.Size = UDim2.fromOffset(LEBAR / KOLOM, TINGGI * tinggal)
			k.potong.Visible = tinggal > 0.005
			k.bara.BackgroundColor3 = Color3.fromRGB(255, 96 + 70 * math.abs(math.noise(i * 0.7, w * 6)) * 2, 26)
		end
		for i, l in lidah do
			local k = kolom[math.clamp(math.round((i - 0.5) / LIDAH * KOLOM), 1, KOLOM)]
			local x, y = k.potong.Position.X.Offset + 4, k.potong.Size.Y.Offset
			l.benda.cf = CFrame.new(LEBAR / 200 - x / 100, TINGGI / 200 - 0.11 - y / 100, -0.22)
			local hidup = k.potong.Visible and y < TINGGI - 1
			l.semburan[1].Enabled, l.semburan[2].Enabled = hidup, hidup
		end
		if cahaya then
			cahaya.Brightness = math.max(0, 1 - math.max(0, t - 0.8) * 5) * (2.2 + math.noise(w * 9) * 1.4)
		end
		if umur > detik + TERBAKAR + ABU then
			DaftarTerbakar.tutup()
			if sisa <= 0 then
				hanguskan(papan)
			end
		end
	end
	p.buka()
	for _, l in lidah do
		for _, e in l.semburan do
			e.Enabled = false
		end
	end
	SuasanaHantu.bunyi("semakJalan", nil, 0.3)
end

return DaftarTerbakar
