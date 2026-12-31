--!strict
-- Jembatan ke map: lampu rumah, kentongan, papan sandi. Map dikenali lewat tag, bukan nama jalur.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Malam = require(script.Parent.Logic.Malam)
local Teks = require(ReplicatedStorage.Shared.Teks)

local Kampung = {}

local JENDELA_NYALA = Color3.fromHex("#b9772e")
local JENDELA_MATI = Color3.fromHex("#1a1c1c")
local LAMPU_NYALA = Color3.fromHex("#ffd9a0")
local LAMPU_MATI = Color3.fromHex("#2b2822")

function Kampung.rumah(): { Malam.Rumah }
	local daftar: { Malam.Rumah } = {}
	for _, model in CollectionService:GetTagged("Rumah") do
		table.insert(daftar, {
			id = model:GetAttribute("RumahId") :: string,
			nama = model:GetAttribute("Nama") :: string,
			garduId = model:GetAttribute("GarduId") :: string,
			kosong = model:GetAttribute("Kosong") == true,
		})
	end
	-- GetTagged tidak menjamin urutan; urutkan supaya seed yang sama memberi malam yang sama.
	table.sort(daftar, function(a: Malam.Rumah, b: Malam.Rumah)
		return a.id < b.id
	end)
	return daftar
end

local function milik(tag: string, id: string): { BasePart }
	local hasil = {}
	for _, part in CollectionService:GetTagged(tag) do
		if part:IsA("BasePart") and part:GetAttribute("RumahId") == id then
			table.insert(hasil, part)
		end
	end
	return hasil
end

function Kampung.nyalakan(id: string, nyala: boolean)
	for _, kaca in milik("Jendela", id) do
		kaca.Color = if nyala then JENDELA_NYALA else JENDELA_MATI
		kaca.Material = if nyala then Enum.Material.Neon else Enum.Material.Glass
	end
	for _, lampu in milik("LampuRumah", id) do
		lampu.Color = if nyala then LAMPU_NYALA else LAMPU_MATI
		lampu.Material = if nyala then Enum.Material.Neon else Enum.Material.SmoothPlastic
		local cahaya = lampu:FindFirstChildWhichIsA("Light")
		if cahaya then
			cahaya.Enabled = nyala
		end
	end
end

-- Isyarat balasan warga: lampu berkedip dua kali lalu kembali ke `akhir`.
function Kampung.kedip(id: string, akhir: boolean)
	task.spawn(function()
		for _ = 1, 2 do
			Kampung.nyalakan(id, not akhir)
			task.wait(0.16)
			Kampung.nyalakan(id, akhir)
			task.wait(0.22)
		end
	end)
end

function Kampung.pasangKentongan(saatDiketuk: (player: Player, garduId: string, bambu: BasePart) -> ())
	local function pasang(bambu: Instance)
		if not bambu:IsA("BasePart") or bambu:FindFirstChildWhichIsA("ProximityPrompt") then
			return
		end
		local garduId = bambu:GetAttribute("GarduId") :: string
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "Ketuk"
		prompt.ObjectText = `Kentongan {if garduId == "0" then "pos" else `gardu {garduId}`}`
		prompt.KeyboardKeyCode = Enum.KeyCode.E
		prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = Config.Gardu.jarakKetuk
		prompt.RequiresLineOfSight = false
		prompt.Parent = bambu
		prompt.Triggered:Connect(function(player)
			saatDiketuk(player, garduId, bambu)
		end)
	end
	for _, bambu in CollectionService:GetTagged("Kentongan") do
		pasang(bambu)
	end
	CollectionService:GetInstanceAddedSignal("Kentongan"):Connect(pasang)
end

-- Baris aturan yang ditulis lebih terang: cara mengusir peniru.
local PENTING = 3

-- `turun`: kalimat boleh turun baris. Sandi tidak boleh, sandi yang terbelah jadi salah baca.
local function baris(induk: Instance, teks: string, ukuran: number, urutan: number, warna: Color3, turun: boolean)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	-- Tinggi mengikuti isi, jadi kalimat panjang turun baris dan tidak keluar papan.
	label.Size = UDim2.fromScale(1, 0)
	label.AutomaticSize = Enum.AutomaticSize.Y
	label.TextWrapped = turun
	label.Font = Enum.Font.PatrickHand
	label.TextSize = ukuran
	label.TextColor3 = warna
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Text = teks
	label.LayoutOrder = urutan
	label.Parent = induk
end

local function titik(kelompok: { number }): string
	local bagian = {}
	for _, n in kelompok do
		table.insert(bagian, string.rep("●", n))
	end
	return table.concat(bagian, "   ")
end

local function kolom(induk: Instance, posisi: number, lebar: number): Frame
	local frame = Instance.new("Frame")
	frame.BackgroundTransparency = 1
	frame.Position = UDim2.fromScale(posisi, 0.05)
	frame.Size = UDim2.fromScale(lebar, 0.9)
	frame.Parent = induk
	local susun = Instance.new("UIListLayout")
	susun.SortOrder = Enum.SortOrder.LayoutOrder
	susun.Padding = UDim.new(0, 5)
	susun.Parent = frame
	return frame
end

function Kampung.tulisPapan(jam: { string }, sandi: { { number } })
	local kapur, redup = Color3.fromRGB(226, 220, 198), Color3.fromRGB(176, 170, 150)
	for _, papan in CollectionService:GetTagged("PapanSandi") do
		local lama = papan:FindFirstChild("Tulisan")
		if lama then
			lama:Destroy()
		end
		local gui = Instance.new("SurfaceGui")
		gui.Name = "Tulisan"
		gui.Face = Enum.NormalId.Front
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 110
		gui.LightInfluence = 0.55
		local kiri = kolom(gui, 0.05, 0.46)
		baris(kiri, "SANDI MALAM INI", 38, 0, kapur, false)
		for i, label in jam do
			baris(kiri, `{label}    {titik(sandi[i])}`, 34, i, kapur, false)
		end
		local kanan = kolom(gui, 0.55, 0.41)
		for i, kalimat in Teks.aturan do
			baris(kanan, kalimat, 27, i, if i == PENTING then kapur else redup, true)
		end
		gui.Parent = papan
	end
end

function Kampung.titikMulai(): CFrame
	local titikMulai = workspace:FindFirstChildWhichIsA("SpawnLocation", true)
	return if titikMulai then titikMulai.CFrame + Vector3.new(0, 3.2, 0) else CFrame.new(0, 5, 0)
end

return Kampung
