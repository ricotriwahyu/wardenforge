--!strict
--[[
	Seluruh malam terlihat lewat kamera genggam lama: warnanya luntur kehijauan, butir pita bergerak, garis baris,
	lensa yang menggelap di sudut, dan sesekali pitanya meleset. Makin dekat hantunya, makin rusak gambarnya;
	itu juga petunjuk, jadi angkanya mengikuti Takut.nilai().

	Butir dan garisnya gambar unggahan (shared/GambarEfek). Tanpa itu dihitung dengan EditableImage, yang hanya jalan
	kalau izinnya dinyalakan; tanpa keduanya tinggal warna dan tulisannya.
]]

local AssetService = game:GetService("AssetService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Hantu = script.Parent:WaitForChild("Hantu")
local Takut = require(Hantu:WaitForChild("Takut"))
local Vinyet = require(Hantu:WaitForChild("Vinyet"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config")).KameraJadul
local GambarEfek = require(Shared:WaitForChild("GambarEfek"))
local Tenang = require(script.Parent:WaitForChild("Tenang"))

local KameraJadul = {}

local BUTIR = if GambarEfek.butir.gambar ~= "" then GambarEfek.butir.sisi else 160
local GANTI = 1 / 14 -- butirnya berganti secepat film lama, bukan secepat layar
local TULISAN = Color3.fromRGB(226, 226, 206)
local MULAI = (os.time({ year = 2026, month = 12, day = 19, hour = 23, min = 12, sec = 7 }) or 0) :: number
local BULAN = { "JAN", "FEB", "MAR", "APR", "MEI", "JUN", "JUL", "AGU", "SEP", "OKT", "NOV", "DES" }

local function gambar(lebar: number, tinggi: number, warna: (x: number, y: number) -> (number, number)): Content?
	local ok, isi = pcall(function()
		return AssetService:CreateEditableImage({ Size = Vector2.new(lebar, tinggi) })
	end)
	if not ok or not isi then
		return nil
	end
	local titik = buffer.create(lebar * tinggi * 4)
	for y = 0, tinggi - 1 do
		for x = 0, lebar - 1 do
			local terang, tampak = warna(x, y)
			local c = math.floor(terang * 255)
			buffer.writeu32(
				titik,
				(y * lebar + x) * 4,
				c + c * 256 + c * 65536 + bit32.lshift(math.floor(math.clamp(tampak, 0, 1) * 255), 24)
			)
		end
	end
	if not pcall(isi.WritePixelsBuffer, isi, Vector2.zero, Vector2.new(lebar, tinggi), titik) then
		return nil
	end
	return Content.fromObject(isi)
end

local function lapis(induk: Instance, isi: Content, ubin: Vector2, urutan: number): ImageLabel
	local l = Instance.new("ImageLabel")
	l.BackgroundTransparency, l.Active, l.ZIndex = 1, false, urutan
	l.ScaleType, l.TileSize = Enum.ScaleType.Tile, UDim2.fromOffset(ubin.X, ubin.Y)
	l.ImageContent = isi
	l.Parent = induk
	return l
end

local function tulis(induk: Instance, sudut: Vector2, letak: UDim2, isi: string): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency, l.AnchorPoint, l.Position = 1, sudut, letak
	l.Size, l.AutomaticSize = UDim2.new(), Enum.AutomaticSize.XY
	l.Font, l.TextSize, l.TextColor3, l.Text = Enum.Font.Code, 18, TULISAN, isi
	l.TextTransparency, l.TextStrokeTransparency, l.ZIndex = 0.25, 0.75, 5
	l.Parent = induk
	return l
end

function KameraJadul.mulai()
	if not Config.nyala then
		return
	end
	local warna = Instance.new("ColorCorrectionEffect")
	warna.Name = "KameraJadul"
	warna.Parent = Lighting

	local gui = Instance.new("ScreenGui")
	gui.Name, gui.IgnoreGuiInset, gui.ResetOnSpawn, gui.DisplayOrder = "KameraJadul", true, false, 2
	gui.ClipToDeviceSafeArea = false
	local vinyet = Vinyet.buat(gui)
	if vinyet then
		Vinyet.atur(vinyet, 0.3, Color3.fromRGB(4, 6, 5), 0.12)
	end

	-- Butir: gelap dan terang, jadi rata-ratanya tidak menggelapkan gambar.
	local acak = Random.new(7)
	local isiButir = if GambarEfek.butir.gambar ~= ""
		then Content.fromUri(GambarEfek.butir.gambar)
		else gambar(BUTIR, BUTIR, function()
			local n = acak:NextNumber()
			return if n > 0.5 then 1 else 0, math.abs(n - 0.5) ^ 1.6 * 1.5
		end)
	local butir = if isiButir then lapis(gui, isiButir, Vector2.new(BUTIR * 2, BUTIR * 2), 2) else nil
	local jadi = GambarEfek.garis.gambar ~= ""
	local isiGaris = if jadi
		then Content.fromUri(GambarEfek.garis.gambar)
		else gambar(4, 4, function(_, y)
			return 0, if y < 2 then 0.75 else 0
		end)
	local ubin = if jadi then GambarEfek.garis.sisi else 4
	local garis = if isiGaris then lapis(gui, isiGaris, Vector2.new(ubin, ubin), 3) else nil
	if garis then
		garis.Size, garis.ImageTransparency = UDim2.fromScale(1, 1), 1 - Config.garis
	end
	-- Pita yang meleset: satu jalur berbutir kasar yang turun melewati layar.
	local pita = if isiButir then lapis(gui, isiButir, Vector2.new(BUTIR * 5, BUTIR * 0.7), 4) else nil
	if pita then
		pita.BackgroundColor3 = Color3.fromRGB(190, 200, 196)
		pita.Visible = false
	end

	local rekam = tulis(gui, Vector2.new(1, 0), UDim2.new(1, -26, 0, 20), "REC")
	local titik = Instance.new("Frame")
	titik.Size, titik.AnchorPoint = UDim2.fromOffset(11, 11), Vector2.new(1, 0.5)
	titik.Position, titik.BorderSizePixel = UDim2.new(0, -7, 0.5, 0), 0
	titik.BackgroundColor3, titik.ZIndex = Color3.fromRGB(214, 44, 34), 5
	local bulat = Instance.new("UICorner")
	bulat.CornerRadius, bulat.Parent = UDim.new(1, 0), titik
	titik.Parent = rekam
	local tanggal = tulis(gui, Vector2.new(0, 1), UDim2.new(0, 26, 1, -18), "")
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	local function pakai()
		gui.Enabled = Players.LocalPlayer:GetAttribute("SetButir") ~= false
	end
	Players.LocalPlayer:GetAttributeChangedSignal("SetButir"):Connect(pakai)
	pakai()

	local mulai, gantiLagi = os.clock(), 0
	local pitaMulai: number, pitaLama: number, pitaLagi: number = 0, 0, os.clock() + 9
	RunService.PreRender:Connect(function()
		local now = os.clock()
		local takut = Takut.nilai()
		local diam = Tenang() or not gui.Enabled
		if now >= gantiLagi then
			gantiLagi = now + (if diam then 1 else GANTI)
			local kedip = if diam then 0 else (acak:NextNumber() - 0.5) * (0.012 + 0.03 * takut)
			warna.Brightness = 0.012 + kedip
			warna.Saturation, warna.Contrast = -0.2 - 0.35 * takut, 0.02 + 0.1 * takut
			warna.TintColor = Color3.fromRGB(244, 250, 230)
			if butir then
				-- Ubinnya digeser acak; lebih besar dari layar supaya tepinya tidak pernah masuk.
				butir.Position = UDim2.fromOffset(-acak:NextInteger(0, BUTIR * 2), -acak:NextInteger(0, BUTIR * 2))
				butir.Size = UDim2.new(1, BUTIR * 2, 1, BUTIR * 2)
				butir.ImageTransparency = 1 - math.clamp(Config.butir * (1 + 1.4 * takut), 0, 0.85)
			end
			local detik = MULAI + math.floor(now - mulai)
			local t = os.date("!*t", detik) :: any
			tanggal.Text =
				string.format("%02d %s %d  %02d:%02d:%02d", t.day, BULAN[t.month], t.year, t.hour, t.min, t.sec)
			tanggal.Visible = gui.AbsoluteSize.X > 640 -- di layar sempit tempatnya dipakai baterai senter
			titik.Visible = (now - mulai) % 1.2 < 0.75
		end
		if not pita or diam then
			return
		end
		if now >= pitaLagi then
			pitaMulai, pitaLama = now, acak:NextNumber(0.35, 0.8) :: number
			pitaLagi = now + pitaLama + acak:NextNumber(7, 20) * (1 - 0.82 * takut)
		end
		local u = (now - pitaMulai) / math.max(pitaLama, 0.01)
		pita.Visible = u < 1
		if u < 1 then
			local tinggi = 0.05 + 0.08 * takut
			pita.Position = UDim2.fromScale(math.noise(now * 30, 2) * 0.03 - 0.03, -tinggi + (1 + tinggi) * u)
			pita.Size = UDim2.fromScale(1.06, tinggi)
			pita.ImageTransparency, pita.BackgroundTransparency = 0.35, 0.9
		end
	end)
end

return KameraJadul
