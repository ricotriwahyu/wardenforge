--!strict
--[[
	Satu-satunya tempat suara, lampu, kabut, dan guncangan kamera diatur. Modul lain memanggil ini,
	tidak pernah membuat AudioPlayer atau mengubah Lighting sendiri.

	Suasana.mulai{...}            sekali, di awal
	Suasana.ruang(nama)           latar dan kabut ruangan; berganti halus
	Suasana.bahaya(0..1)          jantung, napas, warna
	Suasana.bunyi(nama, di?)      di = titik atau part yang diikuti (3D); tanpa itu = di kepala pemain.
	                              Mengembalikan AudioPlayer-nya, untuk diputus atau diukur
	Suasana.kejut(besar)          stinger + guncangan
	Suasana.padam(detik)          semua lampu map mati, lalu menyala dengan kedip
	Suasana.redam(nyala)          suara luar tertutup dinding
	Suasana.guncang(kuat, detik)
]]

local CollectionService = game:GetService("CollectionService")
local ContentProvider = game:GetService("ContentProvider")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local Katalog = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("KatalogSuara"))

export type Ruang = { latar: { [string]: number }, kabut: number? }
export type Opsi = {
	ruang: { [string]: Ruang }, -- harus memuat "bawaan"
	tagMonster: string?, -- monster yang berjalan kaki; kosongkan kalau ia melayang
}

local Suasana = {}

local LANGKAH_KAKI = 5.4 -- stud per langkah
local LANGKAH_LARI = 7.2
local JARAK_LANGKAH = 70

local gudang = Instance.new("Folder")
gudang.Name = "Suasana"

local opsi: Opsi? = nil
local ruangKini = "bawaan"
local tingkatBahaya, bahayaHalus = 0, 0
local padamSampai, kedipSampai = 0, 0
local kuatGuncang, guncangSampai, lamaGuncang = 0, 0, 1
local penyaring: AudioFilter
local latar: { [string]: AudioPlayer } = {}
local lampu: { [Light]: { dasar: number, fase: number, kedip: boolean, bahan: Enum.Material? } } = {}

local function kawat(dari: Instance, ke: Instance)
	local w = Instance.new("Wire")
	w.SourceInstance, w.TargetInstance = dari, ke
	w.Parent = dari
end

local function pemutar(aset: string, volume: number, kecepatan: number?): AudioPlayer
	local p = Instance.new("AudioPlayer")
	p.Asset = aset
	p.Volume = volume
	p.PlaybackSpeed = kecepatan or 1
	return p
end

local function redaman(jangkau: number): { [number]: number }
	return { [0] = 1, [jangkau * 0.08] = 0.9, [jangkau * 0.35] = 0.4, [jangkau * 0.7] = 0.12, [jangkau] = 0 }
end

-- Attachment dibuang sendiri setelah suaranya habis, atau setelah 20 detik kalau asetnya gagal dimuat.
local function tigaDimensi(p: AudioPlayer, di: Vector3 | BasePart, jangkau: number, potong: number?, gema: boolean?)
	local titik = Instance.new("Attachment")
	titik.Name = "Bunyi"
	if typeof(di) == "Vector3" then
		titik.Parent = workspace.Terrain
		titik.WorldPosition = di
	else
		titik.Parent = di
	end
	local pemancar = Instance.new("AudioEmitter")
	pemancar:SetDistanceAttenuation(redaman(jangkau))
	pemancar.Parent = titik
	-- pemutar -> (nada tinggi dipotong) -> (gema) -> pemancar
	local ujung: Instance = p
	if potong then
		local f = Instance.new("AudioFilter")
		f.FilterType = Enum.AudioFilterType.Lowpass12dB
		f.Frequency = potong
		f.Parent = titik
		kawat(ujung, f)
		ujung = f
	end
	if gema then
		local ruang = Instance.new("AudioReverb")
		ruang.DecayTime, ruang.WetLevel, ruang.DryLevel = 2.6, -7, 0
		ruang.Parent = titik
		kawat(ujung, ruang)
		ujung = ruang
	end
	kawat(ujung, pemancar)
	p.Parent = titik
	p.Ended:Once(function()
		titik:Destroy()
	end)
	task.delay(20, function()
		titik:Destroy()
	end)
	p:Play()
end

local keluaran: AudioLimiter -- jeritan + stinger bersamaan tidak boleh pecah atau menyakiti telinga

function Suasana.bunyi(nama: string, di: (Vector3 | BasePart)?, volume: number?): AudioPlayer
	local b = Katalog.sekali[nama]
	assert(b, `suara "{nama}" tidak ada di KatalogSuara`)
	local p = pemutar(b.aset, b.volume * (volume or 1), b.kecepatan)
	p.TimePosition = b.mulai or 0
	if b.lama then
		task.delay(b.lama, function()
			p:Stop()
		end)
	end
	if di then
		tigaDimensi(p, di, b.jangkau or 60, b.potong, b.gema)
		return p
	end
	p.Parent = gudang
	kawat(p, keluaran)
	p.Ended:Once(function()
		p:Destroy()
	end)
	task.delay(30, function()
		p:Destroy()
	end)
	p:Play()
	return p
end

function Suasana.ruang(nama: string)
	ruangKini = if opsi and opsi.ruang[nama] then nama else "bawaan"
end

function Suasana.bahaya(tingkat: number)
	tingkatBahaya = math.clamp(tingkat, 0, 1)
end

function Suasana.redam(nyala: boolean)
	penyaring.Frequency = if nyala then 650 else 20000
end

function Suasana.guncang(kuat: number, detik: number)
	kuatGuncang, lamaGuncang, guncangSampai = kuat, detik, os.clock() + detik
end

function Suasana.padam(detik: number)
	padamSampai = os.clock() + detik
	kedipSampai = padamSampai + 0.7
end

function Suasana.kejut(besar: boolean)
	Suasana.bunyi(if besar then "stingerBesar" else "stinger")
	Suasana.guncang(if besar then 1 else 0.45, if besar then 0.9 else 0.5)
end

local function daftarkanLampu(d: Instance)
	if not d:IsA("Light") or lampu[d] then
		return
	end
	if CollectionService:HasTag(d, "LampuPenting") then
		return -- senter dan lampu adegan tidak ikut listrik bangunan
	end
	local induk = d.Parent
	local neon = induk and induk:IsA("BasePart") and induk.Material == Enum.Material.Neon
	lampu[d] = {
		dasar = d.Brightness,
		fase = math.random() * 100,
		kedip = induk ~= nil and CollectionService:HasTag(induk, "FlickerLight"),
		bahan = if neon then Enum.Material.Neon else nil,
	}
	d.Destroying:Once(function()
		lampu[d] = nil
	end)
end

local function nyalakanLampu(now: number)
	for l, data in lampu do
		local terang = 1
		if now < padamSampai then
			terang = 0
		elseif now < kedipSampai then
			terang = if math.noise(now * 22, data.fase) > 0.05 then 1 else 0.1
		elseif data.kedip then
			-- Kebanyakan menyala; sesekali jatuh sebentar.
			local n = math.noise(now * 1.7, data.fase)
			terang = if n > 0.28 then 0.35 + 0.65 * math.abs(math.noise(now * 19, data.fase)) else 1
		end
		l.Brightness = data.dasar * terang
		local induk = l.Parent
		if data.bahan and l.Enabled and induk and induk:IsA("BasePart") then
			induk.Material = if terang > 0.3 then data.bahan else Enum.Material.Glass
		end
	end
end

local jejak: { [BasePart]: { posisi: Vector3, jarak: number } } = {}

local function langkahKaki(akar: BasePart, kabaikan: Instance, keras: number)
	local kini = akar.Position
	local data = jejak[akar]
	if not data then
		data = { posisi = kini, jarak = 0 }
		jejak[akar] = data
		akar.Destroying:Once(function()
			jejak[akar] = nil
		end)
	end
	local geser = (kini - data.posisi) * Vector3.new(1, 0, 1)
	data.posisi = kini
	if geser.Magnitude > 6 then
		return -- teleport, bukan langkah
	end
	data.jarak += geser.Magnitude
	local laju = akar.AssemblyLinearVelocity.Magnitude
	if data.jarak < (if laju > 12 then LANGKAH_LARI else LANGKAH_KAKI) then
		return
	end
	data.jarak = 0
	local kamera = workspace.CurrentCamera
	if not kamera or (kamera.CFrame.Position - kini).Magnitude > JARAK_LANGKAH then
		return
	end
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { kabaikan }
	local lantai = workspace:Raycast(kini, Vector3.new(0, -5, 0), params)
	if not lantai then
		return
	end
	local l = Katalog.langkah[lantai.Material.Name] or Katalog.langkah.bawaan
	local kuat = l.volume * keras * (if laju > 12 then 1.35 else 0.8)
	local p = pemutar(Katalog.asetLangkah, kuat, l.kecepatan * (0.93 + math.random() * 0.14))
	tigaDimensi(p, lantai.Position, JARAK_LANGKAH, l.potong)
end

function Suasana.mulai(o: Opsi)
	assert(opsi == nil, "Suasana.mulai dipanggil dua kali")
	assert(o.ruang.bawaan, 'ruang "bawaan" wajib ada')
	opsi = o
	gudang.Parent = SoundService
	local alat = Instance.new("AudioDeviceOutput")
	alat.Parent = gudang
	keluaran = Instance.new("AudioLimiter")
	keluaran.MaxLevel = -2
	keluaran.Parent = gudang
	kawat(keluaran, alat)
	penyaring = Instance.new("AudioFilter")
	penyaring.FilterType = Enum.AudioFilterType.Lowpass12dB
	penyaring.Frequency = 20000
	penyaring.Parent = gudang
	kawat(penyaring, keluaran)

	-- Kejutan yang terlambat karena asetnya baru diunduh bukan kejutan.
	task.spawn(function()
		local semua: { Instance } = {}
		for _, b in Katalog.sekali do
			table.insert(semua, pemutar(b.aset, 0))
		end
		ContentProvider:PreloadAsync(semua)
	end)

	for nama, b in Katalog.latar do
		local p = pemutar(b.aset, 0, 1)
		p.Name = nama
		p.Looping = true
		p.Parent = gudang
		-- Jantung ada di dalam tubuh: tidak ikut teredam.
		kawat(p, if nama == "jantung" then keluaran else penyaring)
		p:Play()
		latar[nama] = p
	end

	for _, d in workspace:GetDescendants() do
		daftarkanLampu(d)
	end
	workspace.DescendantAdded:Connect(daftarkanLampu)

	local udara = Lighting:FindFirstChildOfClass("Atmosphere")
	local kabutDasar = if udara then udara.Density else 0
	local warna = Instance.new("ColorCorrectionEffect")
	warna.Name = "WarnaBahaya"
	warna.Parent = Lighting

	local napasLagi = 0
	RunService.Heartbeat:Connect(function(dt)
		local now = os.clock()
		local halus = 1 - math.exp(-dt * 1.5)
		bahayaHalus += (tingkatBahaya - bahayaHalus) * (1 - math.exp(
			-dt * (if tingkatBahaya > bahayaHalus then 4 else 0.6)
		))
		local r = o.ruang[ruangKini]
		for nama, p in latar do
			local tujuan = if nama == "jantung"
				then bahayaHalus * Katalog.latar.jantung.volume
				else (r.latar[nama] or 0) * Katalog.latar[nama].volume
			p.Volume += (tujuan - p.Volume) * halus
		end
		latar.jantung.PlaybackSpeed = 0.85 + bahayaHalus * 0.45
		if bahayaHalus > 0.45 and now > napasLagi then
			napasLagi = now + 3.4 - bahayaHalus * 1.5
			Suasana.bunyi("napas", nil, bahayaHalus)
		end
		if udara then
			udara.Density += ((r.kabut or kabutDasar) - udara.Density) * halus
		end
		warna.Saturation = -0.35 * bahayaHalus
		warna.Contrast = 0.12 * bahayaHalus
		nyalakanLampu(now)

		for _, player in Players:GetPlayers() do
			local karakter = player.Character
			local akar = karakter and karakter:FindFirstChild("HumanoidRootPart")
			if karakter and akar and akar:IsA("BasePart") then
				local bawaan = akar:FindFirstChild("Running")
				if bawaan and bawaan:IsA("Sound") then
					bawaan.Volume = 0
				end
				langkahKaki(akar, karakter, 1)
			end
		end
		for _, model in if o.tagMonster then CollectionService:GetTagged(o.tagMonster) else {} do
			local akar = model:FindFirstChild("HumanoidRootPart")
			if akar and akar:IsA("BasePart") then
				langkahKaki(akar, model, 1.5)
			end
		end
	end)

	RunService:BindToRenderStep("SuasanaGuncang", Enum.RenderPriority.Camera.Value + 2, function()
		local sisa = guncangSampai - os.clock()
		local kamera = workspace.CurrentCamera
		if sisa <= 0 or not kamera then
			return
		end
		local kuat = kuatGuncang * (sisa / lamaGuncang) ^ 2 * (if GuiService.ReducedMotionEnabled then 0.2 else 1)
		local t = os.clock() * 13
		kamera.CFrame *= CFrame.Angles(
			math.noise(t, 1) * 0.07 * kuat,
			math.noise(t, 2) * 0.07 * kuat,
			math.noise(t, 3) * 0.1 * kuat
		)
	end)
end

return Suasana
