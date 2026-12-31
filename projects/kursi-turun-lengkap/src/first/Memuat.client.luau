--!strict
--[[
	Layar pemuatan. Berjalan sebelum apa pun, jadi tidak memakai modul lain. Batangnya kemajuan sungguhan: atribut
	Dimuat (0..1) di pemain, ditulis Main.client sesudah tiap model selesai dibuka.
]]

local ContentProvider = game:GetService("ContentProvider")
local GuiService = game:GetService("GuiService")
local LocalizationService = game:GetService("LocalizationService")
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local TeleportService = game:GetService("TeleportService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local PALING_CEPAT, PALING_LAMA = 3, 45
local KAPUR, REDUP = Color3.fromRGB(232, 226, 204), Color3.fromRGB(130, 126, 112)
local PESAN = {
	"Kursi yang turun sedang diduduki.",
	"Matikan senter kalau ia lewat.",
	"Pintu yang kamu tutup menahannya sebentar.",
	"Yang sudah pulang tidak pernah kembali.",
	"Pakai headphone. Kamu perlu tahu ia di sebelah mana.",
}

local ENGLISH = {
	"A chair that is down is occupied.",
	"Turn off your torch when she walks past.",
	"A door you shut slows her down for a moment.",
	"Those who went home never come back.",
	"Wear headphones. You need to know which side she is on.",
}
local lokal = string.lower(string.sub(LocalizationService.RobloxLocaleId, 1, 2))
local _, pilihan = pcall(function()
	return TeleportService:GetTeleportSetting("Bahasa")
end)
local inggris = if pilihan == "id" or pilihan == "en" then pilihan == "en" else lokal ~= "id" and lokal ~= "ms"
local pesanKini = if inggris then ENGLISH else PESAN

local player = Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.DisplayOrder = "Memuat", false, 100
gui.ScreenInsets = Enum.ScreenInsets.None -- hitamnya sampai ke belakang poni HP
local alas: GuiObject & any = Instance.new("CanvasGroup")
alas.Size, alas.BackgroundColor3, alas.BorderSizePixel = UDim2.fromScale(1, 1), Color3.fromRGB(6, 7, 7), 0
alas.Parent = gui

local function tulis(y: number, tinggi: number, besar: number, isi: string, warna: Color3, huruf: Enum.Font): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency, l.AnchorPoint = 1, Vector2.new(0.5, 0.5)
	l.Position, l.Size = UDim2.fromScale(0.5, y), UDim2.fromScale(0.84, tinggi)
	l.Font, l.TextColor3, l.TextScaled, l.Text = huruf, warna, true, isi
	local batas = Instance.new("UITextSizeConstraint")
	batas.MaxTextSize = besar
	batas.Parent = l
	l.Parent = alas
	return l
end
tulis(0.4, 0.2, 92, if inggris then "LAST ROLL CALL" else "ABSEN TERAKHIR", KAPUR, Enum.Font.SpecialElite)
local pesan = tulis(0.56, 0.07, 26, pesanKini[math.random(#pesanKini)], REDUP, Enum.Font.PatrickHand)
local jalur = Instance.new("Frame")
jalur.AnchorPoint, jalur.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.7)
jalur.Size, jalur.BorderSizePixel = UDim2.new(0.3, 60, 0, 3), 0
jalur.BackgroundColor3, jalur.BackgroundTransparency = REDUP, 0.7
jalur.Parent = alas
local isi = Instance.new("Frame")
isi.Size, isi.BackgroundColor3, isi.BorderSizePixel = UDim2.fromScale(0, 1), KAPUR, 0
isi.Parent = jalur
local angka = tulis(0.755, 0.05, 24, "", REDUP, Enum.Font.SpecialElite)
gui.Parent = player:WaitForChild("PlayerGui")
ReplicatedFirst:RemoveDefaultLoadingScreen()

-- 0..1. Sepuluh persen pertama untuk isi place, sisanya untuk modelnya.
local function kemajuan(): number
	return if game:IsLoaded() then 0.1 + 0.9 * (tonumber(player:GetAttribute("Dimuat")) or 0) else 0.03
end

-- ─── Peringatan ───────────────────────────────────────────────────────────────
-- Dibaca dulu, sementara pemuatannya sudah berjalan. Yang baru berpindah dari lobi sudah membacanya.

local PERINGATAN = if inggris
	then {
		judul = "WARNING",
		isi = {
			"This is a horror game: sudden scares, screaming, loud noises and fire.",
			"It has lightning, flickering lights and glare. If you have photosensitive epilepsy, a heart condition, or panic easily, please do not continue.",
			"Stop at any time if you feel dizzy or unwell.",
		},
		lanjut = "Continue",
		tenang = "Continue with less glare and shaking",
		keluar = "Leave",
		pamit = "See you another time.",
		memuat = "Loading",
		siap = "Ready",
	}
	else {
		judul = "PERINGATAN",
		isi = {
			"Ini game horor: ada kaget mendadak, teriakan, suara keras, dan api.",
			"Ada petir, lampu berkedip, dan cahaya silau. Kalau kamu punya epilepsi fotosensitif, sakit jantung, atau mudah panik, jangan dilanjutkan.",
			"Berhenti kapan saja kalau kamu pusing atau merasa tidak enak badan.",
		},
		lanjut = "Lanjut",
		tenang = "Lanjut, kurangi silau dan guncangan",
		keluar = "Keluar",
		pamit = "Sampai ketemu lain kali.",
		memuat = "Memuat",
		siap = "Siap",
	}
local function setelan(nama: string): any
	local ok, nilai = pcall(function()
		return TeleportService:GetTeleportSetting(nama)
	end)
	return if ok then nilai else nil
end
if setelan("SudahDiperingatkan") ~= true then
	-- Layar tersendiri di atas segalanya. Judul dan batang pemuatannya disembunyikan sampai peringatannya dijawab:
	-- urutan gambar di dalam satu kanvas berbeda antarperangkat.
	local layar = Instance.new("ScreenGui")
	layar.Name, layar.ScreenInsets, layar.ResetOnSpawn = "Peringatan", Enum.ScreenInsets.None, false
	layar.DisplayOrder, layar.ZIndexBehavior = 200, Enum.ZIndexBehavior.Sibling
	for _, x in (alas :: Instance):GetChildren() do
		if x:IsA("GuiObject") then
			x.Visible = false
		end
	end
	local lembar = Instance.new("Frame")
	lembar.Size, lembar.BackgroundColor3, lembar.BorderSizePixel = UDim2.fromScale(1, 1), alas.BackgroundColor3, 0
	lembar.Parent = layar
	local asal = alas
	alas = lembar :: any -- `tulis` menaruh labelnya di sini
	tulis(0.115, 0.13, 64, PERINGATAN.judul, Color3.fromRGB(186, 44, 34), Enum.Font.SpecialElite)
	tulis(0.245, 0.09, 28, PERINGATAN.isi[1], KAPUR, Enum.Font.PatrickHand)
	tulis(0.365, 0.15, 28, PERINGATAN.isi[2], KAPUR, Enum.Font.PatrickHand)
	tulis(0.485, 0.08, 28, PERINGATAN.isi[3], KAPUR, Enum.Font.PatrickHand)
	for _, l in lembar:GetChildren() do
		if l:IsA("TextLabel") then
			local lebar = Instance.new("UISizeConstraint")
			lebar.MaxSize = Vector2.new(860, math.huge)
			lebar.Parent = l
		end
	end
	alas = asal
	layar.Parent = player:WaitForChild("PlayerGui")

	local selesai = Instance.new("BindableEvent")
	local function tombol(y: number, tinggi: number, kata: string, utama: boolean): TextButton
		local t = Instance.new("TextButton")
		t.AnchorPoint, t.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, y)
		t.Size = UDim2.new(0.5, 80, tinggi, 0)
		t.BackgroundColor3 = if utama then KAPUR else Color3.fromRGB(24, 25, 24)
		t.TextColor3, t.BorderSizePixel = if utama then Color3.fromRGB(18, 17, 16) else KAPUR, 0
		t.Font, t.TextScaled, t.Text, t.Modal = Enum.Font.SpecialElite, true, kata, true
		local batas = Instance.new("UITextSizeConstraint")
		batas.MaxTextSize = 26
		batas.Parent = t
		local lebar = Instance.new("UISizeConstraint")
		lebar.MaxSize = Vector2.new(560, 60)
		lebar.Parent = t
		local tepi = Instance.new("UIPadding")
		tepi.PaddingLeft, tepi.PaddingRight = UDim.new(0, 14), UDim.new(0, 14)
		tepi.PaddingTop, tepi.PaddingBottom = UDim.new(0.18, 0), UDim.new(0.18, 0)
		tepi.Parent = t
		t.Parent = lembar
		return t
	end
	local lanjut = tombol(0.6, 0.105, PERINGATAN.lanjut, true)
	lanjut.Activated:Connect(function()
		selesai:Fire()
	end)
	tombol(0.725, 0.105, PERINGATAN.tenang, false).Activated:Connect(function()
		player:SetAttribute("SetSilau", true)
		player:SetAttribute("SetGuncang", false)
		player:SetAttribute("PilihTenang", true)
		selesai:Fire()
	end)
	tombol(0.85, 0.105, PERINGATAN.keluar, false).Activated:Connect(function()
		player:Kick(PERINGATAN.pamit)
	end)
	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = lanjut
	end
	-- Enter juga melanjutkan.
	local konteks = Instance.new("InputContext")
	konteks.Name = "Peringatan"
	local aksi = Instance.new("InputAction")
	aksi.Name, aksi.Type, aksi.Parent = "Lanjut", Enum.InputActionType.Bool, konteks
	local enter = Instance.new("InputBinding")
	enter.KeyCode, enter.Parent = Enum.KeyCode.Return, aksi
	konteks.Parent = layar
	aksi.Pressed:Connect(function()
		selesai:Fire()
	end)
	-- Pemuatannya tetap terlihat, kecil di bawah tombol.
	local alur = Instance.new("Frame")
	alur.AnchorPoint, alur.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.965)
	alur.Size, alur.BorderSizePixel = UDim2.new(0.16, 60, 0, 2), 0
	alur.BackgroundColor3, alur.BackgroundTransparency = REDUP, 0.7
	alur.Parent = lembar
	local kecil = Instance.new("Frame")
	kecil.Size, kecil.BackgroundColor3, kecil.BorderSizePixel = UDim2.fromScale(0, 1), REDUP, 0
	kecil.Parent = alur
	alas = lembar :: any
	local persen = tulis(0.944, 0.028, 16, "", REDUP, Enum.Font.PatrickHand)
	alas = asal
	task.spawn(function()
		while layar.Parent do
			local n = kemajuan()
			TweenService:Create(kecil, TweenInfo.new(0.3), { Size = UDim2.fromScale(n, 1) }):Play()
			persen.Text = if n >= 0.999
				then PERINGATAN.siap
				else string.format("%s %d%%", PERINGATAN.memuat, math.floor(n * 100))
			task.wait(0.2)
		end
	end)
	selesai.Event:Wait()
	GuiService.SelectedObject = nil
	layar:Destroy()
	for _, x in (alas :: Instance):GetChildren() do
		if x:IsA("GuiObject") then
			x.Visible = true
		end
	end
	pcall(function()
		TeleportService:SetTeleportSetting("SudahDiperingatkan", true)
	end)
end

local mulai, ganti = os.clock(), os.clock()
local tampil = 0
local function tulisPersen(n: number)
	angka.Text = string.format("%s %d%%", if inggris then "Loading" else "Memuat", math.floor(n * 100 + 0.5))
end
while true do
	local lama = os.clock() - mulai
	local nilai = kemajuan()
	-- Mengejar kemajuan sungguhan sedikit demi sedikit: angkanya selalu bergerak, tidak pernah mendahului atau mundur.
	tampil += (nilai - tampil) * 0.35
	if nilai - tampil < 0.01 then
		tampil = nilai
	end
	isi.Size = UDim2.fromScale(tampil, 1)
	tulisPersen(tampil)
	if (nilai >= 0.999 and lama > PALING_CEPAT and ContentProvider.RequestQueueSize < 20) or lama > PALING_LAMA then
		break
	end
	if os.clock() - ganti > 5 then
		ganti = os.clock()
		pesan.Text = pesanKini[math.random(#pesanKini)]
	end
	task.wait(0.05)
end
isi.Size = UDim2.fromScale(1, 1)
tulisPersen(1)
player:SetAttribute("SelesaiMemuat", true)
local pudar = TweenService:Create(alas, TweenInfo.new(1.1), { GroupTransparency = 1 })
pudar:Play()
pudar.Completed:Wait()
gui:Destroy()
