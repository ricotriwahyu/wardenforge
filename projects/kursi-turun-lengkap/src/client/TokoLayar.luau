--!strict
--[[
	Papan donatur di halaman depan, dan secarik kertas kecil saat ada yang gugur. Harganya selalu tertulis di
	tombolnya; membayar selalu lewat jendela Roblox. Yang belum dijual (id 0) tidak pernah ditawarkan.
]]

local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Antarmuka = require(script.Parent:WaitForChild("Antarmuka"))
local Pegang = require(script.Parent:WaitForChild("Pegang"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Produk = require(Shared:WaitForChild("Config")).Produk
local Teks = require(Shared:WaitForChild("Teks")).toko
local Remote = Shared:WaitForChild("Remotes"):WaitForChild("Toko") :: RemoteEvent

local TokoLayar = {}

local ROBUX = utf8.char(0xE002)
local KIRI, KANAN = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
local player = Players.LocalPlayer

local function harga(robux: number): string
	return string.format(Teks.harga, ROBUX, robux)
end

local function papan(x: BasePart)
	local muka = Instance.new("SurfaceGui")
	muka.Face, muka.SizingMode, muka.PixelsPerStud = Enum.NormalId.Front, Enum.SurfaceGuiSizingMode.PixelsPerStud, 100
	muka.LightInfluence, muka.Brightness = 0.4, 1.4
	muka.Parent = x
	Antarmuka.tulis(
		muka,
		UDim2.fromOffset(30, 18),
		UDim2.new(1, -60, 0, 52),
		46,
		Teks.judul,
		Antarmuka.KUNING,
		nil,
		Antarmuka.RESMI
	)
	local kosong = Antarmuka.tulis(muka, UDim2.fromOffset(60, 200), UDim2.new(1, -120, 0, 50), 34, Teks.kosong)
	local baris: { { TextLabel } } = {}
	for i = 1, 10 do
		local kolom, y = (i - 1) // 5, 92 + (i - 1) % 5 * 58
		local x0 = 50 + kolom * 450
		baris[i] = {
			Antarmuka.tulis(muka, UDim2.fromOffset(x0, y), UDim2.fromOffset(290, 44), 32, "", nil, KIRI),
			Antarmuka.tulis(
				muka,
				UDim2.fromOffset(x0 + 290, y),
				UDim2.fromOffset(120, 44),
				30,
				"",
				Antarmuka.KUNING,
				KANAN
			),
		}
	end
	local tingkat = {}
	for _, t in Produk.donasi do
		table.insert(tingkat, harga(t.robux))
	end
	Antarmuka.tulis(
		muka,
		UDim2.fromOffset(30, 410),
		UDim2.new(1, -60, 0, 40),
		28,
		table.concat(tingkat, "     "),
		Antarmuka.REDUP
	)
	local function perbarui()
		local ok, daftar = pcall(HttpService.JSONDecode, HttpService, (x:GetAttribute("Daftar") :: string?) or "[]")
		local isi: { any } = if ok and type(daftar) == "table" then daftar else {}
		kosong.Visible = #isi == 0
		for i, b in baris do
			local d = isi[i]
			b[1].Text = if d then `{i}. {d.nama}` else ""
			b[2].Text = if d then harga(d.robux) else ""
		end
	end
	x:GetAttributeChangedSignal("Daftar"):Connect(perbarui)
	perbarui()
end

local function lembarDonasi(): (boolean) -> ()
	local papanJalan = Pegang.papanJalan("Donasi")
	local kertas, terbuka = papanJalan.lembar, false
	local function tampil(ya: boolean)
		if ya ~= terbuka then
			terbuka = ya
			papanJalan.nyalakan(ya)
		end
	end
	Antarmuka.tulis(
		kertas,
		UDim2.fromOffset(40, 36),
		UDim2.new(1, -80, 0, 44),
		36,
		Teks.ajakan,
		Antarmuka.TINTA,
		nil,
		Antarmuka.RESMI
	)
	Antarmuka.tulis(
		kertas,
		UDim2.fromOffset(60, 92),
		UDim2.new(1, -120, 0, 64),
		25,
		Teks.penjelasan,
		Antarmuka.TINTA_REDUP
	)
	for i, t in Produk.donasi do
		local kolom, baris = (i - 1) % 3, (i - 1) // 3
		local b = papanJalan.tekan(
			Antarmuka.tombol(
				kertas,
				UDim2.fromOffset(70 + kolom * 186, 180 + baris * 88),
				UDim2.fromOffset(168, 70),
				harga(t.robux),
				true
			)
		)
		b.Activated:Connect(function()
			Remote:FireServer("donasi", i)
			tampil(false)
		end)
	end
	local batal =
		papanJalan.tekan(Antarmuka.tombol(kertas, UDim2.fromOffset(250, 380), UDim2.fromOffset(180, 50), Teks.tutup))
	batal.Activated:Connect(function()
		tampil(false)
	end)
	return tampil
end

function TokoLayar.mulai()
	local tampilkan = lembarDonasi()
	for _, x in CollectionService:GetTagged("PapanDonatur") do
		if x:IsA("BasePart") then
			papan(x)
			local p = Instance.new("ProximityPrompt")
			p.ActionText, p.ObjectText = Teks.ajakan, ""
			p.MaxActivationDistance, p.RequiresLineOfSight = 10, false
			p:SetAttribute("Lobi", true)
			p.Parent = x
			p.Triggered:Connect(function()
				tampilkan(true)
				-- Menjauh atau berangkat ke sekolah: lembarnya ikut tertutup.
				while Pegang.sedang() do
					local badan = player.Character
					local jauh = badan and (badan:GetPivot().Position - x.Position).Magnitude or math.huge
					if jauh > 15 or workspace:GetAttribute("Fase") ~= "lobi" then
						tampilkan(false)
						break
					end
					task.wait(0.2)
				end
			end)
		end
	end

	-- Kertas "gugur": untuk diri sendiri, atau teman pertama yang gugur.
	local gui = Instance.new("ScreenGui")
	gui.Name, gui.ResetOnSpawn, gui.DisplayOrder, gui.Enabled = "Gugur", false, 11, false
	local kertas = Antarmuka.kertas(gui, UDim2.new(1, -20, 1, -20), UDim2.fromOffset(300, 150))
	kertas.AnchorPoint = Vector2.new(1, 1)
	local judul = Antarmuka.tulis(
		kertas,
		UDim2.fromOffset(16, 12),
		UDim2.new(1, -32, 0, 28),
		25,
		"",
		Antarmuka.TINTA,
		nil,
		Antarmuka.RESMI
	)
	local kabar =
		Antarmuka.tulis(kertas, UDim2.fromOffset(16, 40), UDim2.new(1, -32, 0, 42), 19, "", Antarmuka.TINTA_REDUP)
	local kunci = Antarmuka.kunci(kertas, UDim2.fromOffset(18, 94), UDim2.fromOffset(40, 36), "G")
	local tombol = Antarmuka.tombol(kertas, UDim2.fromOffset(66, 90), UDim2.fromOffset(216, 44), "", true)
	tombol.Modal = false
	gui.Parent = player:WaitForChild("PlayerGui")

	local konteks = Instance.new("InputContext")
	konteks.Name, konteks.Enabled = "Gugur", false
	local aksi = Instance.new("InputAction")
	aksi.Name, aksi.Type, aksi.Parent = "Hidupkan", Enum.InputActionType.Bool, konteks
	for _, kode in { Enum.KeyCode.G, Enum.KeyCode.DPadUp } do
		local b = Instance.new("InputBinding")
		b.KeyCode, b.Parent = kode, aksi
	end
	local sentuh = Instance.new("InputBinding")
	sentuh.UIButton, sentuh.Parent = tombol, aksi
	konteks.Parent = player:WaitForChild("PlayerScripts")

	local untuk: Player? = nil
	aksi.Pressed:Connect(function()
		if untuk then
			Remote:FireServer("nyawa", untuk.UserId)
		end
	end)

	task.spawn(function()
		local sejak: { [Player]: number } = {}
		while true do
			untuk = nil
			local cadangan = tonumber(player:GetAttribute("Cadangan")) or 0
			local fase = workspace:GetAttribute("Fase")
			if (cadangan > 0 or Produk.nyawa.id ~= 0) and fase ~= "lobi" and fase ~= "akhir" then
				for _, p in Players:GetPlayers() do
					if p:GetAttribute("Status") ~= "gugur" then
						sejak[p] = nil
					else
						sejak[p] = sejak[p] or os.clock()
						-- Jumpscare-nya selesai dulu.
						if os.clock() - sejak[p] > 3 and (untuk == nil or p == player) then
							untuk = p
						end
					end
				end
			end
			gui.Enabled, konteks.Enabled = untuk ~= nil, untuk ~= nil
			local dia = untuk
			if dia then
				local aku = dia == player
				judul.Text = if aku then Teks.gugur else string.format(Teks.temanGugur, dia.DisplayName)
				kabar.Text = if cadangan > 0 then string.format(Teks.pakai, cadangan) elseif aku then Teks.gratis else ""
				local kata = if aku then Teks.hidupLagi else Teks.hidupkan
				tombol.Text = if cadangan > 0 then kata else `{kata}  {harga(Produk.nyawa.robux)}`
				kunci.Visible = UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
			end
			task.wait(0.3)
		end
	end)
end

return TokoLayar
