--!strict
--[[
	Darah di layar pemain.
	  DarahLayar.siapkan("merah" | "hitam" | "mati")  sekali di awal; gambarnya dibuat sebelum dibutuhkan
	  DarahLayar.muncrat()                            menyiprat lalu menetes
	  DarahLayar.hapus(detik)                         memudar

	Gambarnya dihitung di klien dengan EditableImage, yang mati di game yang baru terbit. Isi `DarahLayar.unggahan`
	dengan pasangan { cipratan pertama, sesudah menetes } yang sudah diunggah, atau nyalakan izinnya di
	Experience Settings > Security. Tanpa keduanya yang tampil hanya pinggiran merah.
	Pemain yang tidak mau melihat darah: beri atribut TanpaDarah = true di Player-nya.
]]

local AssetService = game:GetService("AssetService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local PolaDarah = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PolaDarah"))

local DarahLayar = {}

DarahLayar.unggahan = {} :: { { string } }

local SISI = 720 -- piksel sisi panjang; satu gambar, sekitar 1 MB
local VARIAN = 2

local gui: ScreenGui
local gambar: ImageLabel
local tetesan: ImageLabel? = nil -- gambar kedua, terbuka dari atas ke bawah
local sapuan: UIGradient? = nil
local tepi: { Frame } = {}
local kanvas: EditableImage? = nil
local pola: { PolaDarah.Pola } = {}
local giliran = 0
local putaran = 0
local nyala = false

local function pinggiran(warna: Color3)
	for i, sisi in { "atas", "bawah", "kiri", "kanan" } do
		local f = Instance.new("Frame")
		f.Name = sisi
		f.BorderSizePixel = 0
		f.BackgroundColor3 = warna
		f.BackgroundTransparency = 1
		f.Size = if i <= 2 then UDim2.fromScale(1, 0.32) else UDim2.fromScale(0.24, 1)
		f.Position = if sisi == "bawah"
			then UDim2.fromScale(0, 0.68)
			elseif sisi == "kanan" then UDim2.fromScale(0.76, 0)
			else UDim2.new()
		local g = Instance.new("UIGradient")
		g.Rotation = ({ 90, 270, 0, 180 })[i]
		g.Transparency = NumberSequence.new(0.1, 1)
		g.Parent = f
		f.Parent = gui
		tepi[i] = f
	end
end

function DarahLayar.siapkan(jenis: string)
	if jenis == "mati" then
		return
	end
	local warna = PolaDarah.WARNA[jenis]
	assert(warna, `warna darah "{jenis}" tidak dikenal: pakai merah, hitam, atau mati`)
	nyala = true
	gui = Instance.new("ScreenGui")
	gui.Name = "DarahLayar"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 60 -- di atas layar hitam: darahnya terus menetes setelah gelap
	gui.ScreenInsets = Enum.ScreenInsets.None
	gui.Enabled = false
	pinggiran(Color3.new(warna[1] * 0.7, warna[2], warna[3]))
	gambar = Instance.new("ImageLabel")
	gambar.Size = UDim2.fromScale(1, 1)
	gambar.BackgroundTransparency = 1
	gambar.ZIndex = 2
	gambar.ScaleType = Enum.ScaleType.Crop -- layar diputar atau diubah ukurannya: jangan melar
	gambar.Parent = gui
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	if #DarahLayar.unggahan > 0 then
		if jenis == "hitam" then
			gambar.ImageColor3 = Color3.fromRGB(52, 44, 44)
		end
		local kedua = gambar:Clone()
		kedua.ZIndex = 3
		local g = Instance.new("UIGradient")
		g.Rotation = 90
		g.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.42, 0),
			NumberSequenceKeypoint.new(0.58, 1),
			NumberSequenceKeypoint.new(1, 1),
		})
		g.Parent = kedua
		kedua.Parent = gui
		tetesan, sapuan = kedua, g
		return
	end

	task.spawn(function()
		local layar = workspace.CurrentCamera.ViewportSize
		local skala = SISI / math.max(layar.X, layar.Y, 1)
		local w, h = math.max(64, math.floor(layar.X * skala)), math.max(64, math.floor(layar.Y * skala))
		local ok, hasil = pcall(AssetService.CreateEditableImage, AssetService, { Size = Vector2.new(w, h) })
		if not ok or not hasil then
			return -- API gambar belum dinyalakan atau memorinya habis: pinggiran saja
		end
		-- Di tempat yang melarangnya, membuat bisa berhasil dan menulis yang gagal.
		if not pcall(hasil.WritePixelsBuffer, hasil, Vector2.zero, Vector2.one, buffer.create(4)) then
			return
		end
		kanvas = hasil
		gambar.ImageContent = Content.fromObject(hasil)
		for i = 1, VARIAN do
			pola[i] = PolaDarah.buat(w, h, 1000 + i * 77, warna)
			task.wait(0.2)
		end
	end)
end

function DarahLayar.muncrat()
	if not nyala or Players.LocalPlayer:GetAttribute("TanpaDarah") then
		return
	end
	putaran += 1
	local ini = putaran
	gui.Enabled = true
	gambar.ImageTransparency = 0
	for _, f in tepi do
		f.BackgroundTransparency = 0
		TweenService:Create(f, TweenInfo.new(1.2), { BackgroundTransparency = 0.45 }):Play()
	end
	local kedua, g = tetesan, sapuan
	if kedua and g then
		giliran = giliran % #DarahLayar.unggahan + 1
		local pasangan = DarahLayar.unggahan[giliran]
		gambar.Image, kedua.Image, kedua.ImageTransparency = pasangan[1], pasangan[2], 0
		g.Offset = Vector2.new(0, -0.6)
		TweenService:Create(
			g,
			TweenInfo.new(3.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Offset = Vector2.new(0, 0.6) }
		):Play()
		return
	end
	giliran = giliran % math.max(1, #pola) + 1
	local p, img = pola[giliran], kanvas
	if not p or not img then
		return
	end
	local isi = buffer.create(p.lebar * p.tinggi * 4)
	local ukuran = Vector2.new(p.lebar, p.tinggi)
	img:WritePixelsBuffer(Vector2.zero, ukuran, isi)
	local mulai, sampai = os.clock(), 0
	local c: RBXScriptConnection
	c = RunService.PreRender:Connect(function()
		if ini ~= putaran or sampai >= #p.urut then
			c:Disconnect()
			return
		end
		local kini = math.min(#p.urut, math.floor((os.clock() - mulai) / p.langkah) + 1)
		if kini > sampai then
			for k = sampai + 1, kini do
				for _, i in p.urut[k] do
					buffer.copy(isi, i * 4, p.warna, i * 4, 4)
				end
			end
			sampai = kini
			img:WritePixelsBuffer(Vector2.zero, ukuran, isi)
		end
	end)
end

function DarahLayar.hapus(detik: number)
	if not nyala or not gui.Enabled then
		return
	end
	local ini = putaran
	local info = TweenInfo.new(detik)
	for _, f in tepi do
		TweenService:Create(f, info, { BackgroundTransparency = 1 }):Play()
	end
	if tetesan then
		TweenService:Create(tetesan, info, { ImageTransparency = 1 }):Play()
	end
	local t = TweenService:Create(gambar, info, { ImageTransparency = 1 })
	t.Completed:Once(function()
		if ini == putaran then
			gui.Enabled = false
		end
	end)
	t:Play()
end

return DarahLayar
