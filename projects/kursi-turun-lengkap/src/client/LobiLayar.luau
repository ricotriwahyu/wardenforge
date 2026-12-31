--!strict
--[[
	Halaman depan: tulisan kapur di papan regu, dan tombol siap selama berdiri di lingkaran.
	Semua angkanya dari atribut yang ditulis server (Lobi.luau).
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Antarmuka = require(script.Parent:WaitForChild("Antarmuka"))
local Bahasa = require(script.Parent:WaitForChild("Bahasa"))
local Setelan = require(script.Parent:WaitForChild("Setelan"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Pencapaian = require(Shared:WaitForChild("Pencapaian"))
local TeksUmum = require(Shared:WaitForChild("Teks"))
local Teks = TeksUmum.lobi

local LobiLayar = {}

local player = Players.LocalPlayer

local function papan(x: Instance)
	if not x:IsA("BasePart") then
		return
	end
	local nomor = tonumber(x:GetAttribute("Regu")) or 0
	local muka = Instance.new("SurfaceGui")
	muka.Face, muka.SizingMode, muka.PixelsPerStud = Enum.NormalId.Front, Enum.SurfaceGuiSizingMode.PixelsPerStud, 60
	muka.LightInfluence, muka.Brightness = 0.4, 1.4
	muka.Parent = x
	Antarmuka.tulis(
		muka,
		UDim2.fromScale(0.06, 0.12),
		UDim2.fromScale(0.88, 0.4),
		46,
		if nomor == 0 then Teks.solo else string.format(Teks.regu, nomor),
		nil,
		nil,
		Antarmuka.RESMI
	)
	local isi = Antarmuka.tulis(muka, UDim2.fromScale(0.06, 0.56), UDim2.fromScale(0.88, 0.3), 32, Teks.soloIsi)
	if nomor == 0 then
		return
	end
	local function perbarui()
		local jumlah = tonumber(x:GetAttribute("Jumlah")) or 0
		local sisa = tonumber(x:GetAttribute("Sisa"))
		isi.TextColor3 = if sisa then Antarmuka.KUNING else Antarmuka.KAPUR
		isi.Text = if sisa
			then string.format(Teks.reguMulai, sisa)
			elseif jumlah == 0 then Teks.reguKosong
			else string.format(Teks.reguIsi, jumlah, Config.Lobi.regu, tonumber(x:GetAttribute("Siap")) or 0)
	end
	x.AttributeChanged:Connect(perbarui)
	perbarui()
end

-- Yang sudah didapat ditulis kapur; sisanya hanya tanda tanya dan petunjuknya.
local function papanCapai(x: BasePart)
	local muka = Instance.new("SurfaceGui")
	muka.Face, muka.SizingMode, muka.PixelsPerStud = Enum.NormalId.Front, Enum.SurfaceGuiSizingMode.PixelsPerStud, 100
	muka.LightInfluence, muka.Brightness = 0.4, 1.4
	muka.Parent = x
	local kepala =
		Antarmuka.tulis(muka, UDim2.fromOffset(30, 14), UDim2.new(1, -60, 0, 44), 38, "", nil, nil, Antarmuka.RESMI)
	local daftar: { [string]: TextLabel } = {}
	-- Papannya 9,6 x 5 stud; tiga kolom, jarak barisnya mengikuti jumlah pencapaian.
	local perKolom = math.ceil(#Pencapaian.daftar / 3)
	local jarak = math.min(60, (x.Size.Y * 100 - 74) // perKolom)
	for i, p in Pencapaian.daftar do
		local kolom, baris = (i - 1) // perKolom, (i - 1) % perKolom
		local di = UDim2.fromOffset(28 + kolom * 304, 66 + baris * jarak)
		daftar[p.id] =
			Antarmuka.tulis(muka, di, UDim2.fromOffset(288, jarak * 0.52), 25, "", nil, Enum.TextXAlignment.Left)
		Antarmuka.tulis(
			muka,
			di + UDim2.fromOffset(0, jarak * 0.5),
			UDim2.fromOffset(288, jarak * 0.4),
			18,
			p.isi,
			Antarmuka.REDUP,
			Enum.TextXAlignment.Left
		)
	end
	local function perbarui()
		local punya = string.split(tostring(player:GetAttribute("Capai") or ""), ",")
		local n = 0
		for _, p in Pencapaian.daftar do
			local ada = table.find(punya, p.id) ~= nil
			n += if ada then 1 else 0
			daftar[p.id].Text = if ada then p.judul else TeksUmum.belumCapai
			daftar[p.id].TextColor3 = if ada then Antarmuka.KUNING else Antarmuka.KAPUR
		end
		kepala.Text = `{TeksUmum.papanCapai}  {n}/{#Pencapaian.daftar}`
	end
	player:GetAttributeChangedSignal("Capai"):Connect(perbarui)
	perbarui()
end

-- Papan lobi bukan bagian dari malamnya: hilang begitu regunya berangkat.
local function tampakkan(di: boolean)
	for _, tag in { "PapanRegu", "PapanCapai", "PapanDonatur" } do
		for _, x in CollectionService:GetTagged(tag) do
			if x:IsA("BasePart") then
				x.LocalTransparencyModifier = if di then 0 else 1
				local muka = x:FindFirstChildWhichIsA("SurfaceGui")
				if muka then
					muka.Enabled = di
				end
			end
		end
	end
end

function LobiLayar.mulai()
	for _, x in CollectionService:GetTagged("PapanCapai") do
		if x:IsA("BasePart") then
			papanCapai(x)
		end
	end
	for _, x in CollectionService:GetTagged("PapanRegu") do
		papan(x)
	end
	local remote = Shared:WaitForChild("Remotes"):WaitForChild("Siap") :: RemoteEvent

	local gui = Instance.new("ScreenGui")
	gui.Name, gui.ResetOnSpawn, gui.DisplayOrder, gui.Enabled = "Lobi", false, 5, false
	local ajakan = Antarmuka.tulis(gui, UDim2.new(0.5, 0, 0, 66), UDim2.new(0.86, 0, 0, 52), 24, Teks.ajakan)
	ajakan.AnchorPoint, ajakan.TextStrokeTransparency = Vector2.new(0.5, 0), 0.6

	local lembar = Antarmuka.kertas(gui, UDim2.new(0.5, 0, 1, -26), UDim2.fromOffset(330, 128))
	lembar.AnchorPoint = Vector2.new(0.5, 1)
	local judul = Antarmuka.tulis(
		lembar,
		UDim2.fromOffset(18, 12),
		UDim2.new(1, -36, 0, 30),
		26,
		"",
		Antarmuka.TINTA,
		nil,
		Antarmuka.RESMI
	)
	local kabar =
		Antarmuka.tulis(lembar, UDim2.fromOffset(18, 42), UDim2.new(1, -36, 0, 26), 22, "", Antarmuka.TINTA_REDUP)
	local tombol = Antarmuka.tombol(lembar, UDim2.new(0.5, 20, 0, 74), UDim2.fromOffset(180, 42), Teks.siap, true)
	tombol.AnchorPoint, tombol.Modal = Vector2.new(0.5, 0), false
	local kunci = Antarmuka.kunci(lembar, UDim2.new(0.5, -122, 0, 78), UDim2.fromOffset(44, 34), "E")

	-- Mode malam ini: selalu terlihat di lobi, berubah untuk seluruh regu.
	local kartuMode = Antarmuka.kertas(gui, UDim2.new(0, 20, 1, -20), UDim2.fromOffset(300, 142))
	kartuMode.AnchorPoint = Vector2.new(0, 1)
	local namaMode = Antarmuka.tulis(
		kartuMode,
		UDim2.fromOffset(16, 10),
		UDim2.new(1, -32, 0, 28),
		25,
		"",
		Antarmuka.PENA_MERAH,
		nil,
		Antarmuka.RESMI
	)
	local isiMode =
		Antarmuka.tulis(kartuMode, UDim2.fromOffset(16, 40), UDim2.new(1, -32, 0, 48), 19, "", Antarmuka.TINTA_REDUP)
	local gantiMode =
		Antarmuka.tombol(kartuMode, UDim2.new(0.5, -40, 0, 94), UDim2.fromOffset(130, 38), TeksUmum.ganti, true)
	gantiMode.Modal = false
	local kunciMode = Antarmuka.kunci(kartuMode, UDim2.new(0.5, -90, 0, 96), UDim2.fromOffset(40, 34), "Q")
	local alasMode = kunciMode.Parent :: Frame

	-- Ditulis dalam bahasa yang akan didapat, supaya yang tidak bisa membaca bahasa sekarang tetap menemukannya.
	local tombolBahasa = Antarmuka.tombol(gui, UDim2.new(1, -20, 1, -20), UDim2.fromOffset(262, 40), "")
	tombolBahasa.AnchorPoint, tombolBahasa.Modal = Vector2.new(1, 1), false
	tombolBahasa:SetAttribute("SatuBahasa", true)
	tombolBahasa.Activated:Connect(Bahasa.ganti)
	local tombolSetelan =
		Antarmuka.tombol(gui, UDim2.new(1, -20, 1, -68), UDim2.fromOffset(262, 40), TeksUmum.setelan.tombol)
	tombolSetelan.AnchorPoint, tombolSetelan.Modal = Vector2.new(1, 1), false
	tombolSetelan.Activated:Connect(Setelan.buka)
	local kunciSetelan = Antarmuka.kunci(gui, UDim2.new(1, -290, 1, -68), UDim2.fromOffset(40, 40), "P")
	local kunciBahasa = Antarmuka.kunci(gui, UDim2.new(1, -290, 1, -20), UDim2.fromOffset(40, 40), "L")
	local alasKunci = { kunciSetelan.Parent :: Frame, kunciBahasa.Parent :: Frame }
	local function kunciTampak()
		for _, alas in alasKunci do
			alas.AnchorPoint = Vector2.new(1, 1)
			alas.Visible = UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
		end
	end
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(kunciTampak)
	kunciTampak()
	-- Di layar sentuh kedua pojok bawah milik jempol: berjalan di kiri, lompat dan lari di kanan.
	local kecilkan = Instance.new("UIScale")
	kecilkan.Parent = kartuMode
	local function tata()
		local sentuh = UserInputService.PreferredInput == Enum.PreferredInput.Touch
		kecilkan.Scale = if sentuh then 0.74 else 1
		kartuMode.AnchorPoint = Vector2.new(0, if sentuh then 0 else 1)
		kartuMode.Position = if sentuh then UDim2.fromOffset(10, 4) else UDim2.new(0, 20, 1, -20)
		gantiMode.Position = UDim2.new(0.5, if sentuh then -65 else -40, 0, 94)
		for i, b in { tombolSetelan, tombolBahasa } do
			b.AnchorPoint = if sentuh then Vector2.zero else Vector2.new(1, 1)
			b.Size = UDim2.fromOffset(if sentuh then 210 else 262, if sentuh then 44 else 40)
			b.Position = if sentuh
				then UDim2.fromOffset(246, 4 + (i - 1) * 52)
				else UDim2.new(1, -20, 1, if i == 1 then -68 else -20)
		end
		ajakan.Position = UDim2.new(0.5, 0, 0, if sentuh then 118 else 66)
	end
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(tata)
	tata()
	local function tulisBahasa()
		tombolBahasa.Text = if player:GetAttribute("Bahasa") == "en" then "Bahasa Indonesia" else "English"
	end
	player:GetAttributeChangedSignal("Bahasa"):Connect(tulisBahasa)
	tulisBahasa()
	gui.Parent = player:WaitForChild("PlayerGui")
	-- Kursornya terkunci di kamera orang pertama, jadi tiap tombol di layar ini juga punya tombol keyboard.
	local konteksMode = Instance.new("InputContext")
	konteksMode.Name, konteksMode.Enabled = "ModeLobi", false
	local aksiBahasa = Instance.new("InputAction")
	aksiBahasa.Name, aksiBahasa.Type, aksiBahasa.Parent = "GantiBahasa", Enum.InputActionType.Bool, konteksMode
	local tekanBahasa = Instance.new("InputBinding")
	tekanBahasa.KeyCode, tekanBahasa.Parent = Enum.KeyCode.L, aksiBahasa
	aksiBahasa.Pressed:Connect(Bahasa.ganti)
	local aksiMode = Instance.new("InputAction")
	aksiMode.Name, aksiMode.Type, aksiMode.Parent = "GantiMode", Enum.InputActionType.Bool, konteksMode
	for _, kode in { Enum.KeyCode.Q, Enum.KeyCode.ButtonY } do
		local b = Instance.new("InputBinding")
		b.KeyCode, b.Parent = kode, aksiMode
	end
	local sentuhMode = Instance.new("InputBinding")
	sentuhMode.UIButton, sentuhMode.Parent = gantiMode, aksiMode
	konteksMode.Parent = player:WaitForChild("PlayerScripts")
	local function modeKini(): string
		local m = player:GetAttribute("Mode")
		return if type(m) == "string" and Config.Mode[m] then m else "normal"
	end
	aksiMode.Pressed:Connect(function()
		local i = table.find(Config.UrutanMode, modeKini()) or 1
		local kirim = Shared:WaitForChild("Remotes"):WaitForChild("Mode") :: RemoteEvent
		kirim:FireServer(Config.UrutanMode[i % #Config.UrutanMode + 1])
	end)

	local konteks = Instance.new("InputContext")
	konteks.Name, konteks.Enabled = "Lobi", false
	local aksi = Instance.new("InputAction")
	aksi.Name, aksi.Type, aksi.Parent = "Siap", Enum.InputActionType.Bool, konteks
	for _, kode in { Enum.KeyCode.E, Enum.KeyCode.ButtonX } do
		local b = Instance.new("InputBinding")
		b.KeyCode, b.Parent = kode, aksi
	end
	local sentuh = Instance.new("InputBinding")
	sentuh.UIButton, sentuh.Parent = tombol, aksi
	konteks.Parent = player:WaitForChild("PlayerScripts")
	aksi.Pressed:Connect(function()
		remote:FireServer(player:GetAttribute("Siap") ~= true)
	end)

	local function perbarui()
		local di = workspace:GetAttribute("Fase") == "lobi"
		local nomor = tonumber(player:GetAttribute("Regu")) or 0
		gui.Enabled = di and not player:GetAttribute("Memegang")
		tampakkan(di)
		konteksMode.Enabled = di
		local m = TeksUmum.mode[modeKini()]
		namaMode.Text, isiMode.Text = m[1], m[2]
		alasMode.Visible = UserInputService.PreferredInput ~= Enum.PreferredInput.Touch
		kunciMode.Text = if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then "Y" else "Q"
		konteks.Enabled = di and nomor > 0
		lembar.Visible = nomor > 0
		ajakan.Visible = nomor == 0
		if nomor > 0 then
			judul.Text = string.format(Teks.regu, nomor)
			for _, x in CollectionService:GetTagged("PapanRegu") do
				if x:GetAttribute("Regu") == nomor then
					local sisa = tonumber(x:GetAttribute("Sisa"))
					local jumlah = tonumber(x:GetAttribute("Jumlah")) or 1
					local siap = tonumber(x:GetAttribute("Siap")) or 0
					kabar.Text = if sisa
						then string.format(Teks.reguMulai, sisa)
						else string.format(Teks.reguIsi, math.max(1, jumlah), Config.Lobi.regu, siap)
				end
			end
		end
		tombol.Text = if player:GetAttribute("Siap") then Teks.batal else Teks.siap
		local alat = UserInputService.PreferredInput
		kunci.Text = if alat == Enum.PreferredInput.Gamepad then "X" else "E"
		(kunci.Parent == lembar and kunci or kunci.Parent :: any).Visible = alat ~= Enum.PreferredInput.Touch
	end
	workspace:GetAttributeChangedSignal("Fase"):Connect(perbarui)
	player:GetAttributeChangedSignal("Regu"):Connect(perbarui)
	player:GetAttributeChangedSignal("Siap"):Connect(perbarui)
	player:GetAttributeChangedSignal("Memegang"):Connect(perbarui)
	player:GetAttributeChangedSignal("Mode"):Connect(perbarui)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(perbarui)
	for _, x in CollectionService:GetTagged("PapanRegu") do
		x.AttributeChanged:Connect(perbarui)
	end
	perbarui()
end

return LobiLayar
