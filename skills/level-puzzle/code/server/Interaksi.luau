--!strict
--[[
	Menghubungkan Misi ke benda di map lewat tag. Semua keputusan di server:
	  Benda            atribut BendaId
	  Pintu            atribut PintuId, Engsel (1 atau -1)
	  TempatSembunyi   atribut TempatId; pemain dipindah ke dalamnya
	  Checkpoint       atribut CheckpointId
	  JalanKeluar      atribut Ruang
	Interaksi.ulang(misiBaru) mengembalikan pintu dan benda ke awal untuk ronde berikutnya.
	Interaksi.mulai(misi, kait, { tutup = true }) membuat pintu bisa ditutup lagi: alat kabur saat dikejar.
	Pintu di map ditulis canCollide=false supaya audit jangkauan bisa lewat; di sini baru dipadatkan.
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Jangkau = require(Shared:WaitForChild("Jangkau"))
local Misi = require(Shared:WaitForChild("Misi"))

export type Kait = {
	hidup: (Player) -> boolean,
	kejadian: (Player, Misi.Kejadian) -> (),
	pesan: (Player, string) -> (),
	bunyi: (posisi: Vector3, keras: number, nama: string) -> (),
	sembunyi: (Player, string?) -> (),
	penghuni: (string) -> Player?,
}

local Interaksi = {}

local misi: Misi.Misi
local diambil: { [Instance]: Instance } = {} -- benda yang sedang dibawa, dan induk asalnya
local asal: { [BasePart]: { letak: CFrame, terkunci: boolean } } = {}

local bisaTutup = false

local SUDUT = math.rad(88)
local JARAK = 9

local function pusat(x: Instance): CFrame
	if x:IsA("Model") then
		return x:GetPivot()
	end
	return (x :: BasePart).CFrame
end

local function wadah(x: Instance): BasePart
	if x:IsA("BasePart") then
		return x
	end
	return ((x :: Model).PrimaryPart or x:FindFirstChildWhichIsA("BasePart", true)) :: BasePart
end

local function prompt(x: Instance, aksi: string, benda: string, tahan: number): ProximityPrompt
	local p = Instance.new("ProximityPrompt")
	p.ActionText, p.ObjectText = aksi, benda
	p.HoldDuration = tahan
	p.MaxActivationDistance = JARAK
	p.RequiresLineOfSight = false
	p.Parent = wadah(x)
	return p
end

-- Yang menentukan boleh tidaknya sama dengan yang dipakai klien untuk menampilkan promptnya.
local function bolehDari(player: Player, akar: BasePart, x: Instance): boolean
	local dari = akar.Position + Vector3.new(0, 1.5, 0)
	if CollectionService:HasTag(x, "Pintu") and x:IsA("BasePart") then
		return Jangkau.pintu(dari, x, { player.Character :: Instance })
	end
	local titik = x:FindFirstChildWhichIsA("Attachment", true)
	local lemari = CollectionService:HasTag(x, "TempatSembunyi") and titik ~= nil and titik.Name == "Muka"
	if lemari and not Jangkau.diDepan((titik :: Attachment).Parent :: BasePart, akar.Position) then
		return false
	end
	local ke = if lemari then (titik :: Attachment).WorldPosition else pusat(x).Position
	return not Jangkau.terhalang(dari, ke, { player.Character :: Instance, x })
end

-- Jarak diperiksa lagi di server: prompt bisa dipicu klien curang dari mana saja.
local function sah(kait: Kait, player: Player, x: Instance): boolean
	local akar = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not akar or not akar:IsA("BasePart") or not kait.hidup(player) then
		return false
	end
	if (akar.Position - pusat(x).Position).Magnitude > JARAK + 5 then
		return false
	end
	return player:GetAttribute("Sembunyi") ~= nil or bolehDari(player, akar, x)
end

local function lewat(pintu: BasePart, bisa: boolean)
	local lama = pintu:FindFirstChildOfClass("PathfindingModifier")
	if bisa and not lama then
		local m = Instance.new("PathfindingModifier")
		m.PassThrough = true
		m.Parent = pintu
	elseif not bisa and lama then
		lama:Destroy()
	end
end

-- Dipakai pemain dan monster. Daun pintu berputar di engselnya dan berhenti menghalangi.
function Interaksi.bukaPintu(kait: Kait, pintu: BasePart, dari: Vector3?)
	if pintu:GetAttribute("Terbuka") then
		return
	end
	pintu:SetAttribute("Terbuka", true)
	pintu:SetAttribute("Terkunci", nil)
	pintu.CanCollide = false
	local p = pintu:FindFirstChildOfClass("ProximityPrompt")
	if p then
		p.Enabled, p.ActionText = bisaTutup, "Tutup"
	end
	-- Di posisi terbukanya daun menyentuh kusen; penanda lewat di sana membuat jalur memotong tembok.
	lewat(pintu, false)
	local sisi = tonumber(pintu:GetAttribute("Engsel")) or 1
	local lebar = math.max(pintu.Size.X, pintu.Size.Z)
	local geser = if pintu.Size.X > pintu.Size.Z
		then Vector3.new(lebar / 2 * sisi, 0, 0)
		else Vector3.new(0, 0, lebar / 2 * sisi)
	local engsel = pintu.CFrame * CFrame.new(geser)
	local function putar(sudut: number): CFrame
		return engsel * CFrame.Angles(0, sudut, 0) * CFrame.new(-geser)
	end
	-- Mengayun menjauhi yang membuka, jadi tidak menampar muka dan tidak menutup lorong.
	local akhir, lain = putar(SUDUT), putar(-SUDUT)
	if dari and (lain.Position - dari).Magnitude > (akhir.Position - dari).Magnitude then
		akhir = lain
	end
	TweenService:Create(pintu, TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { CFrame = akhir })
		:Play()
	kait.bunyi(pintu.Position, 34, "pintu")
end

local function tutupPintu(kait: Kait, pintu: BasePart)
	local a = asal[pintu]
	pintu:SetAttribute("Terbuka", nil)
	local p = pintu:FindFirstChildOfClass("ProximityPrompt")
	if p then
		p.ActionText = "Buka"
	end
	TweenService
		:Create(pintu, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = a.letak })
		:Play()
	kait.bunyi(pintu.Position, 20, "pintu")
	task.delay(0.45, function()
		if not pintu:GetAttribute("Terbuka") then
			pintu.CFrame = a.letak
			pintu.CanCollide = true
			lewat(pintu, true)
		end
	end)
end

-- Pintu tertutup yang tidak terkunci di jarak itu, atau nil.
function Interaksi.pintuDekat(dari: Vector3, min: number, max: number, acak: () -> number): BasePart?
	local ada: { BasePart } = {}
	for pintu in asal do
		local d = (pintu.Position - dari).Magnitude
		if d >= min and d <= max and not pintu:GetAttribute("Terbuka") and not pintu:GetAttribute("Terkunci") then
			table.insert(ada, pintu)
		end
	end
	if #ada == 0 then
		return nil
	end
	return ada[math.min(math.floor(acak() * #ada) + 1, #ada)]
end

-- Membuka sendiri, lalu terbanting. Hanya bunyi untuk pemain: monsternya tidak datang karena ini.
function Interaksi.usil(pintu: BasePart, diam: number, bunyi: (Vector3, string) -> (), aman: () -> boolean)
	if pintu:GetAttribute("Terbuka") or not aman() then
		return
	end
	Interaksi.bukaPintu(
		{
			bunyi = function(posisi, _, nama)
				bunyi(posisi, nama)
			end,
		} :: any,
		pintu
	)
	task.delay(diam, function()
		if pintu:GetAttribute("Terbuka") and aman() then
			tutupPintu(
				{
					bunyi = function(posisi)
						bunyi(posisi, "banting")
					end,
				} :: any,
				pintu
			)
		end
	end)
end

local function pemilik(bagian: BasePart): Player?
	local badan = bagian:FindFirstAncestorWhichIsA("Model")
	return if badan then Players:GetPlayerFromCharacter(badan) else nil
end

function Interaksi.ulang(baru: Misi.Misi)
	misi = baru
	for x, induk in diambil do
		x.Parent = induk
	end
	table.clear(diambil)
	for pintu, a in asal do
		pintu.CFrame = a.letak
		pintu.CanCollide = true
		pintu:SetAttribute("Terbuka", nil)
		pintu:SetAttribute("Terkunci", if a.terkunci then true else nil)
		lewat(pintu, not a.terkunci)
		local p = pintu:FindFirstChildOfClass("ProximityPrompt")
		if p then
			p.Enabled, p.ActionText = true, "Buka"
		end
	end
end

function Interaksi.mulai(awal: Misi.Misi, kait: Kait, opsi: { tutup: boolean? }?)
	misi = awal
	bisaTutup = opsi ~= nil and opsi.tutup == true
	local function teruskan(player: Player, hasil: Misi.Hasil): boolean
		if not hasil.ok then
			if hasil.alasan then
				kait.pesan(player, hasil.alasan)
			end
			return false
		end
		for _, k in hasil.kejadian do
			kait.kejadian(player, k)
		end
		return true
	end

	for _, pintu in CollectionService:GetTagged("Pintu") do
		local id = tostring(pintu:GetAttribute("PintuId"))
		local butuh = false
		for _, p in misi.r.pintu do
			butuh = butuh or (p.id == id and p.butuh ~= nil and #p.butuh > 0)
		end
		local daun = pintu :: BasePart
		daun.CanCollide = true
		asal[daun] = { letak = daun.CFrame, terkunci = butuh }
		daun:SetAttribute("Terkunci", if butuh then true else nil)
		lewat(daun, not butuh)
		local terakhir = 0
		prompt(daun, "Buka", "Pintu", 0).Triggered:Connect(function(player)
			if not sah(kait, player, daun) or os.clock() - terakhir < 0.9 then
				return
			end
			terakhir = os.clock()
			if daun:GetAttribute("Terbuka") then
				tutupPintu(kait, daun)
				return
			end
			if teruskan(player, misi:buka(id)) then
				local badan = player.Character
				Interaksi.bukaPintu(kait, daun, if badan then badan:GetPivot().Position else nil)
			else
				kait.bunyi(daun.Position, 16, "terkunci")
			end
		end)
	end

	for _, x in CollectionService:GetTagged("Benda") do
		local id = tostring(x:GetAttribute("BendaId"))
		local nama = id
		for _, b in misi.r.benda do
			nama = if b.id == id then b.nama else nama
		end
		local p = prompt(x, "Ambil", nama, 0.3)
		p.Triggered:Connect(function(player)
			if sah(kait, player, x) and teruskan(player, misi:ambil(id)) then
				diambil[x] = x.Parent :: Instance
				x.Parent = nil
			end
		end)
	end

	for _, x in CollectionService:GetTagged("TempatSembunyi") do
		local id = tostring(x:GetAttribute("TempatId"))
		local p = prompt(x, "Sembunyi", tostring(x:GetAttribute("Nama") or "Lemari"), 0.2)
		-- Prompt hanya hidup kalau terlihat kamera. Di muka depan (-Z) ia terlihat dari luar DAN dari dalam;
		-- di tengah lemari, pemain yang bersembunyi tidak akan pernah menemukan "Keluar".
		local badan = p.Parent :: BasePart
		local muka = Instance.new("Attachment")
		muka.Name = "Muka"
		muka.Position = Vector3.new(0, if badan.Size.Y > 4 then 1 else 0, -badan.Size.Z / 2 - 0.6)
		muka.Parent = badan
		p.Parent = muka
		p.Triggered:Connect(function(player)
			local siapa = kait.penghuni(id)
			if sah(kait, player, x) and (siapa == nil or siapa == player) then
				kait.sembunyi(player, if siapa == player then nil else id)
			end
		end)
	end

	for _, x in CollectionService:GetTagged("Checkpoint") do
		local zona = x :: BasePart
		zona.Touched:Connect(function(kena)
			local player = pemilik(kena)
			if player and sah(kait, player, zona) then
				teruskan(player, misi:simpan(tostring(zona:GetAttribute("CheckpointId"))))
			end
		end)
	end

	for _, x in CollectionService:GetTagged("JalanKeluar") do
		local zona = x :: BasePart
		zona.Touched:Connect(function(kena)
			local player = pemilik(kena)
			if player and sah(kait, player, zona) and not misi.akhir then
				teruskan(player, misi:keluar(tostring(zona:GetAttribute("Ruang"))))
			end
		end)
	end
end

return Interaksi
