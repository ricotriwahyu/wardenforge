--!strict
--[[
	Indonesia atau Inggris, menurut bahasa akun Roblox; bisa diganti di halaman depan.

	Seluruh kode menulis kalimat Indonesia. Modul ini mengawasi semua tulisan di layar dan di papan, dan
	menampilkannya dalam bahasa yang dipilih, jadi tidak ada modul lain yang perlu tahu soal bahasa.
	Tulisan beratribut SatuBahasa dilewati.
]]

local LocalizationService = game:GetService("LocalizationService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")

local Terjemah = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Terjemah"))

local Bahasa = {}

local player = Players.LocalPlayer
local awasi: { [Instance]: () -> () } = {}

local function inggris(): boolean
	return player:GetAttribute("Bahasa") == "en"
end

local function pasang(x: Instance)
	if not (x:IsA("TextLabel") or x:IsA("TextButton")) or awasi[x] or x:GetAttribute("SatuBahasa") then
		return
	end
	local l = x :: TextLabel
	local asal, tampil = l.Text, l.Text
	local function tulis()
		tampil = if inggris() then Terjemah.ke(asal) or asal else asal
		if l.Text ~= tampil then
			l.Text = tampil
		end
	end
	awasi[x] = tulis
	l:GetPropertyChangedSignal("Text"):Connect(function()
		if l.Text ~= tampil then
			asal = l.Text
			tulis()
		end
	end)
	l.Destroying:Once(function()
		awasi[x] = nil
	end)
	tulis()
end

local function awal(): string
	local ok, pilihan = pcall(function()
		return TeleportService:GetTeleportSetting("Bahasa")
	end)
	if ok and (pilihan == "id" or pilihan == "en") then
		return pilihan
	end
	-- Penutur Melayu membaca bahasa Indonesia lebih mudah daripada Inggris.
	local lokal = string.lower(string.sub(LocalizationService.RobloxLocaleId, 1, 2))
	return if lokal == "id" or lokal == "ms" then "id" else "en"
end

function Bahasa.ganti()
	local baru = if inggris() then "id" else "en"
	player:SetAttribute("Bahasa", baru)
	-- Pilihannya ikut pindah server.
	pcall(function()
		TeleportService:SetTeleportSetting("Bahasa", baru)
	end)
end

function Bahasa.mulai()
	if player:GetAttribute("Bahasa") == nil then
		player:SetAttribute("Bahasa", awal())
	end
	for _, wadah in { player:WaitForChild("PlayerGui") :: Instance, workspace } do
		wadah.DescendantAdded:Connect(pasang)
		for _, x in wadah:GetDescendants() do
			pasang(x)
		end
	end
	player:GetAttributeChangedSignal("Bahasa"):Connect(function()
		for _, tulis in awasi do
			tulis()
		end
	end)
end

return Bahasa
