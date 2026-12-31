--!strict
--[[
	Setelan pemain, di papan jalan yang sama dengan penjelasannya. Tiap baris satu tombol yang berganti nilai.
	Nilainya atribut di pemain, jadi modul lain cukup membaca atributnya:
	  SetMutu 0..3 (0 = otomatis, menurut fps)   SetSilau, SetGuncang, SetButir (boolean)
	Server menyimpannya; nilai yang dimuat tidak menimpa yang sudah diubah di kunjungan ini.
]]

local GuiService = game:GetService("GuiService")
local HttpService = game:GetService("HttpService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Antarmuka = require(script.Parent:WaitForChild("Antarmuka"))
local Bahasa = require(script.Parent:WaitForChild("Bahasa"))
local Pegang = require(script.Parent:WaitForChild("Pegang"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local TeksUmum = require(Shared:WaitForChild("Teks"))
local Teks = TeksUmum.setelan

local Setelan = {}

local player = Players.LocalPlayer
local AWAL: { [string]: any } = { SetMutu = 0, SetSilau = false, SetGuncang = true, SetButir = true }
local terbuka, disentuh = false, false
local papan: Pegang.PapanJalan
local tutup: TextButton

local function simpan()
	disentuh = true
	local kirim = Shared:WaitForChild("Remotes"):WaitForChild("Setelan") :: RemoteEvent
	kirim:FireServer(
		player:GetAttribute("SetMutu"),
		player:GetAttribute("SetSilau"),
		player:GetAttribute("SetGuncang"),
		player:GetAttribute("SetButir"),
		player:GetAttribute("Bahasa") or "id"
	)
end

local function balik(nama: string): () -> ()
	return function()
		player:SetAttribute(nama, not player:GetAttribute(nama))
	end
end
local function yaTidak(nama: string): () -> string
	return function()
		return if player:GetAttribute(nama) then Teks.ya else Teks.tidak
	end
end

type Baris = { ganti: () -> (), isi: () -> string }
local BARIS: { Baris } = {
	{
		ganti = function()
			player:SetAttribute("SetMutu", ((tonumber(player:GetAttribute("SetMutu")) or 0) + 1) % 4)
		end,
		isi = function()
			return Teks.mutu[(tonumber(player:GetAttribute("SetMutu")) or 0) + 1]
		end,
	},
	{ ganti = balik("SetSilau"), isi = yaTidak("SetSilau") },
	{ ganti = balik("SetGuncang"), isi = yaTidak("SetGuncang") },
	{ ganti = balik("SetButir"), isi = yaTidak("SetButir") },
	{
		ganti = Bahasa.ganti,
		isi = function()
			return if player:GetAttribute("Bahasa") == "en" then "English" else "Indonesia"
		end,
	},
}

function Setelan.buka()
	if terbuka then
		return
	end
	terbuka = true
	papan.nyalakan(true)
	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = tutup
	end
end

function Setelan.tutup()
	if not terbuka then
		return
	end
	terbuka = false
	papan.nyalakan(false)
	if GuiService.SelectedObject and UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = nil
	end
end

-- Silau: pendar lampu nyaris hilang dan kontrasnya melunak. Senter dan kilat membaca atributnya sendiri.
local function redam()
	local pendar = Lighting:FindFirstChildOfClass("BloomEffect")
	local asal = if pendar then pendar.Intensity else 0
	local peredam = Instance.new("ColorCorrectionEffect")
	peredam.Name, peredam.Contrast, peredam.Brightness, peredam.Enabled = "Peredam", -0.08, -0.03, false
	peredam.Parent = Lighting
	local function terapkan()
		local ya = player:GetAttribute("SetSilau") == true
		peredam.Enabled = ya
		if pendar then
			pendar.Intensity = if ya then 0.05 else asal
		end
	end
	player:GetAttributeChangedSignal("SetSilau"):Connect(terapkan)
	terapkan()
end

local function muat()
	local json = player:GetAttribute("SetelanTersimpan")
	if type(json) ~= "string" or disentuh then
		return
	end
	local ok, d = pcall(HttpService.JSONDecode, HttpService, json)
	if not ok or type(d) ~= "table" then
		return
	end
	-- Yang memilih "lebih tenang" di layar peringatan tidak dikembalikan ke setelan lamanya.
	local tenang = player:GetAttribute("PilihTenang") == true
	for nama, awal in AWAL do
		if type(d[nama]) == type(awal) and not (tenang and (nama == "SetSilau" or nama == "SetGuncang")) then
			player:SetAttribute(nama, d[nama])
		end
	end
	if d.Bahasa == "id" or d.Bahasa == "en" then
		player:SetAttribute("Bahasa", d.Bahasa)
	end
end

function Setelan.mulai()
	for nama, awal in AWAL do
		if player:GetAttribute(nama) == nil then
			player:SetAttribute(nama, awal)
		end
	end
	player:GetAttributeChangedSignal("SetelanTersimpan"):Connect(muat)
	muat()
	redam()

	papan = Pegang.papanJalan("Setelan")
	local KIRI = Enum.TextXAlignment.Left
	Antarmuka.tulis(
		papan.lembar,
		UDim2.fromOffset(44, 28),
		UDim2.fromOffset(500, 42),
		36,
		Teks.judul,
		Antarmuka.TINTA,
		KIRI,
		Antarmuka.RESMI
	)
	local nilai: { TextButton } = {}
	local function perbarui()
		for i, b in BARIS do
			nilai[i].Text = b.isi()
		end
	end
	for i, b in BARIS do
		local y = 92 + (i - 1) * 58
		Antarmuka.tulis(
			papan.lembar,
			UDim2.fromOffset(44, y),
			UDim2.fromOffset(360, 42),
			29,
			Teks.baris[i],
			Antarmuka.TINTA,
			KIRI
		)
		Antarmuka.kotak(papan.lembar, UDim2.fromOffset(44, y + 49), UDim2.new(1, -88, 0, 1), Antarmuka.GARIS, 0.35)
		nilai[i] = Antarmuka.tombol(papan.lembar, UDim2.fromOffset(436, y), UDim2.fromOffset(200, 42), "")
		papan.tekan(nilai[i]).Activated:Connect(function()
			b.ganti()
			perbarui()
			simpan()
		end)
	end
	nilai[#BARIS]:SetAttribute("SatuBahasa", true)
	tutup = papan.tekan(
		Antarmuka.tombol(papan.lembar, UDim2.fromOffset(250, 396), UDim2.fromOffset(180, 50), TeksUmum.tutup, true)
	)
	tutup.Activated:Connect(Setelan.tutup)
	perbarui()
	player.AttributeChanged:Connect(perbarui)

	-- Layar sentuh: tombol kecil di kiri tombol penjelasan. Di keyboard: P. (O dan I milik kamera bawaan Roblox.)
	local pojok = Instance.new("ScreenGui")
	pojok.Name, pojok.ResetOnSpawn, pojok.DisplayOrder = "TombolSetelan", false, 4
	local sentuhan = Antarmuka.tombol(pojok, UDim2.new(1, -176, 0, 10), UDim2.fromOffset(104, 44), Teks.tombol)
	sentuhan.Modal = false
	pojok.Parent = player:WaitForChild("PlayerGui")
	local konteks = Instance.new("InputContext")
	konteks.Name = "Setelan"
	local aksi = Instance.new("InputAction")
	aksi.Name, aksi.Type, aksi.Parent = "Setelan", Enum.InputActionType.Bool, konteks
	for _, kode in { Enum.KeyCode.P, Enum.KeyCode.DPadDown } do
		local b = Instance.new("InputBinding")
		b.KeyCode, b.Parent = kode, aksi
	end
	local sentuh = Instance.new("InputBinding")
	sentuh.UIButton, sentuh.Parent = sentuhan, aksi
	konteks.Parent = player:WaitForChild("PlayerScripts")
	aksi.Pressed:Connect(function()
		if terbuka then
			Setelan.tutup()
		elseif not Pegang.sedang() then
			Setelan.buka()
		end
	end)
	local alat = Antarmuka.hanyaSentuh(pojok, function()
		return workspace:GetAttribute("Fase") ~= "lobi"
	end)
	workspace:GetAttributeChangedSignal("Fase"):Connect(alat)
end

return Setelan
