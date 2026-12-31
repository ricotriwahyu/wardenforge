--!strict
-- "Ngapain aja": empat langkah dan tombolnya, sesuai alat yang dipakai. Muncul sekali di malam pertama; H membukanya lagi.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Antarmuka = require(script.Parent:WaitForChild("Antarmuka"))
local Sinema = require(script.Parent:WaitForChild("Sinema"))
local Pegang = require(script.Parent:WaitForChild("Pegang"))
local Teks = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Teks")).panduan

local Panduan = {}

local KIRI = Enum.TextXAlignment.Left
local terbuka = false
local nyalakan: (boolean) -> ()
local tutup: TextButton
local kunci: { TextLabel } = {}

local function lajur(): number
	local x = UserInputService.PreferredInput
	return if x == Enum.PreferredInput.Touch then 4 elseif x == Enum.PreferredInput.Gamepad then 3 else 2
end

local function perbarui()
	for i, l in kunci do
		l.Text = Teks.tombol[i][lajur()]
	end
end

function Panduan.terbuka(): boolean
	return terbuka
end

function Panduan.buka()
	perbarui()
	terbuka = true
	nyalakan(true)
	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = tutup
	end
end

function Panduan.tutup()
	terbuka = false
	nyalakan(false)
	if GuiService.SelectedObject == tutup then
		GuiService.SelectedObject = nil
	end
end

function Panduan.mulai()
	-- Halaman buku piket di papan jalan: nomor di luar garis tepi, tulisannya duduk di garis.
	local JARAK, AWAL, TEPI = 44, 108, 76
	local GARIS: Antarmuka.Garis = { mulai = AWAL, jarak = JARAK, jumlah = 5, tepi = TEPI }
	local papan = Pegang.papanJalan("Panduan", GARIS)
	local lembar = papan.lembar
	nyalakan = papan.nyalakan
	local judul = UDim2.fromOffset(TEPI + 16, 24)
	Antarmuka.tulis(lembar, judul, UDim2.new(1, -120, 0, 34), 30, Teks.judul, Antarmuka.TINTA, KIRI, Antarmuka.RESMI)
	for i, isi in Teks.langkah do
		local y = AWAL + (i - 1) * JARAK + 6
		Antarmuka.tulis(
			lembar,
			UDim2.fromOffset(24, y),
			UDim2.fromOffset(40, 38),
			32,
			tostring(i),
			Antarmuka.PENA_MERAH
		)
		Antarmuka.tulis(
			lembar,
			UDim2.fromOffset(TEPI + 16, y),
			UDim2.new(1, -TEPI - 36, 0, 38),
			25,
			isi,
			Antarmuka.TINTA,
			KIRI
		)
	end
	for i, b in Teks.tombol do
		local x, y = TEPI + 16 + ((i - 1) % 2) * 292, 308 + (i - 1) // 2 * 44
		kunci[i] = Antarmuka.kunci(lembar, UDim2.fromOffset(x, y), UDim2.fromOffset(78, 32), b[2])
		Antarmuka.tulis(lembar, UDim2.fromOffset(x + 88, y), UDim2.fromOffset(192, 32), 21, b[1], Antarmuka.TINTA, KIRI)
	end
	tutup = papan.tekan(
		Antarmuka.tombol(lembar, UDim2.fromOffset(TEPI + 16 + 292, 404), UDim2.fromOffset(180, 48), Teks.mulai, true)
	)
	tutup.Activated:Connect(Panduan.tutup)

	-- Tombol kecil di pojok untuk layar sentuh.
	local pojok = Instance.new("ScreenGui")
	pojok.Name, pojok.ResetOnSpawn, pojok.DisplayOrder = "TombolPanduan", false, 4
	local tanya = Antarmuka.tombol(pojok, UDim2.new(1, -62, 0, 10), UDim2.fromOffset(44, 44), "?")
	tanya.Modal = false
	pojok.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	local konteks = Instance.new("InputContext")
	konteks.Name = "Panduan"
	local aksi = Instance.new("InputAction")
	aksi.Name, aksi.Type, aksi.Parent = "Panduan", Enum.InputActionType.Bool, konteks
	for _, kode in { Enum.KeyCode.H, Enum.KeyCode.DPadLeft } do
		local b = Instance.new("InputBinding")
		b.KeyCode, b.Parent = kode, aksi
	end
	local sentuh = Instance.new("InputBinding")
	sentuh.UIButton, sentuh.Parent = tanya, aksi
	konteks.Parent = Players.LocalPlayer:WaitForChild("PlayerScripts")
	aksi.Pressed:Connect(function()
		if terbuka then
			Panduan.tutup()
		elseif not Sinema.berjalan() and not Pegang.sedang() then
			Panduan.buka()
		end
	end)
	Antarmuka.hanyaSentuh(pojok)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(perbarui)
	perbarui()
end

return Panduan
