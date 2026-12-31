--!strict
--[[
	Tubuh pemain saat monster dekat atau mengincarnya: tepi layar menggelap seirama jantung, pandangan menyempit,
	tangan gemetar. Satu hentakan saat ia mulai diincar, supaya pemain tahu SEKARANG harus lari.

	Takut.mulai({ tag = "Monster", keadaan = function() return hidup, sembunyi, diincar end })
	Takut.nilai()  0..1, untuk senter yang bergetar dan lain-lain
]]

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Suasana = require(script.Parent.Suasana)
local TingkatTakut = require(script.Parent.TingkatTakut)
local Vinyet = require(script.Parent.Vinyet)
local Tenang = require(script.Parent.Tenang)

export type Opsi = {
	tag: string,
	keadaan: () -> (boolean, boolean, boolean), -- hidup, sembunyi, diincar
	diincar: (() -> ())?, -- sekali tiap kali mulai diincar
}

local Takut = {}

local HITAM, MERAH = Color3.fromRGB(0, 0, 0), Color3.fromRGB(52, 2, 4)
local JARAK_HENTAK = 6 -- detik sebelum hentakan boleh terulang

local nilai, sesak, sekarat = 0, 0, 0
local denyutKini = 0

function Takut.nilai(): number
	return nilai
end

-- Tepi layar tambahan dari luar (menahan napas), 0..1. Dipanggil tiap frame selama perlu.
function Takut.sesak(tebal: number)
	sesak = tebal
end

-- Jantung yang nyaris berhenti, 0..1: detaknya tetap kencang dan tepinya merah walau monsternya sudah jauh.
function Takut.sekarat(tingkat: number)
	sekarat = math.clamp(tingkat, 0, 1)
end

-- 0..1 pada tiap ketukan, untuk gambar jantung di layar.
function Takut.denyut(): number
	return denyutKini
end

-- Cadangan kalau Vinyet tidak bisa: empat bidang bergradasi.
local function buatTepi(gui: ScreenGui): { Frame }
	local tepi = {}
	for i, s in
		{
			{ Vector2.new(0, 0), 0 },
			{ Vector2.new(1, 0), 180 },
			{ Vector2.new(0, 0), 90 },
			{ Vector2.new(0, 1), 270 },
		}
	do
		local f = Instance.new("Frame")
		f.AnchorPoint = s[1] :: Vector2
		f.Position = UDim2.fromScale((s[1] :: Vector2).X, (s[1] :: Vector2).Y)
		f.BorderSizePixel = 0
		f.Active = false
		f:SetAttribute("Tegak", i > 2)
		local g = Instance.new("UIGradient")
		g.Rotation = s[2] :: number
		g.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.35, 0.45),
			NumberSequenceKeypoint.new(1, 1),
		})
		g.Parent = f
		f.Parent = gui
		tepi[i] = f
	end
	return tepi
end

local function terdekat(tag: string, dari: Vector3): (number?, BasePart?)
	local jarak: number?, pilih: BasePart? = nil, nil
	for _, m in CollectionService:GetTagged(tag) do
		local akar = m:FindFirstChild("HumanoidRootPart")
		if akar and akar:IsA("BasePart") and m:IsDescendantOf(workspace) then
			local d = (akar.Position - dari).Magnitude
			if not jarak or d < jarak then
				jarak, pilih = d, akar
			end
		end
	end
	return jarak, pilih
end

function Takut.mulai(o: Opsi)
	local gui = Instance.new("ScreenGui")
	gui.Name = "TepiTakut"
	gui.IgnoreGuiInset, gui.ResetOnSpawn, gui.DisplayOrder = true, false, 3
	gui.ScreenInsets = Enum.ScreenInsets.None -- sampai ke belakang poni HP
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	local vinyet = Vinyet.buat(gui)
	local tepi = if vinyet then {} else buatTepi(gui)
	local kabur = Instance.new("BlurEffect")
	kabur.Name, kabur.Size, kabur.Enabled = "KaburTakut", 0, false
	kabur.Parent = Lighting
	local fase, hentak, hentakLagi = 0, 0, 0
	local tadiDiincar, diincarHalus = false, 0
	local sudutDasar: number? = nil
	local terhalang, periksaLagi = false, 0
	local saring = RaycastParams.new()
	saring.FilterType = Enum.RaycastFilterType.Exclude

	RunService:BindToRenderStep("Takut", Enum.RenderPriority.Camera.Value + 1, function(dt)
		local kamera = workspace.CurrentCamera
		if not kamera then
			return
		end
		local now = os.clock()
		local hidup, sembunyi, diincar = o.keadaan()
		local mata = kamera.CFrame.Position
		local jarak, akar = terdekat(o.tag, mata)
		if akar and now >= periksaLagi then
			periksaLagi = now + 0.2
			local abaikan: { Instance } = { akar.Parent :: Instance }
			for _, p in Players:GetPlayers() do
				if p.Character then
					table.insert(abaikan, p.Character)
				end
			end
			saring.FilterDescendantsInstances = abaikan
			terhalang = workspace:Raycast(mata, akar.Position - mata, saring) ~= nil
		end
		local aktif = hidup and kamera.CameraType ~= Enum.CameraType.Scriptable
		local tuju = if aktif
			then TingkatTakut.hitung({ jarak = jarak, diincar = diincar, sembunyi = sembunyi, terhalang = terhalang })
			else 0
		if aktif and sekarat > 0 then
			tuju = math.max(tuju, 0.45 + 0.4 * sekarat)
		end
		-- Takut datang seketika dan pergi pelan-pelan.
		nilai += (tuju - nilai) * (1 - math.exp(-dt * (if tuju > nilai then 5 else 0.8)))
		diincarHalus += ((if diincar and aktif then 1 else 0) - diincarHalus) * (1 - math.exp(-dt * 6))
		Suasana.bahaya(nilai)

		if diincar and aktif and not tadiDiincar and now > hentakLagi then
			hentak, hentakLagi = 1, now + JARAK_HENTAK
			Suasana.kejut(false)
			if o.diincar then
				task.spawn(o.diincar)
			end
		end
		tadiDiincar = diincar
		hentak *= math.exp(-dt * 3.2)

		local diam = Tenang()
		fase += TingkatTakut.detak(nilai) * dt
		-- Dua ketukan berdekatan lalu jeda, seperti jantung sungguhan.
		local f = fase % 1
		local ketuk = math.exp(-((f - 0.12) / 0.07) ^ 2) + 0.6 * math.exp(-((f - 0.36) / 0.08) ^ 2)
		local denyut = if diam then 0.4 else ketuk
		denyutKini = ketuk
		local tebal = nilai * (0.20 + 0.10 * denyut) + hentak * 0.14 + sesak * 0.42
		local warna =
			HITAM:Lerp(MERAH, math.clamp(math.max(diincarHalus, sekarat) * (0.35 + 0.65 * denyut) + hentak, 0, 1))
		local pekat = math.clamp(nilai * 1.3 + hentak + sesak * 1.6, 0, 0.97)
		if vinyet then
			Vinyet.atur(vinyet, math.clamp(tebal * 2.1, 0, 1), warna, 1 - pekat)
		end
		for _, t in tepi do
			t.Visible = tebal > 0.01
			t.BackgroundColor3 = warna
			t.BackgroundTransparency = 1 - pekat
			t.Size = if t:GetAttribute("Tegak") then UDim2.fromScale(1, tebal * 1.25) else UDim2.fromScale(tebal, 1)
		end
		kabur.Size = if diam then 0 else hentak * 14
		kabur.Enabled = kabur.Size > 0.4

		if not aktif then
			return -- adegan dan jumpscare mengatur kameranya sendiri
		end
		local dasar = sudutDasar or kamera.FieldOfView
		sudutDasar = dasar
		if not diam then
			kamera.FieldOfView = dasar
				+ TingkatTakut.sudutPandang(nilai, diincarHalus > 0.5) * (0.85 + 0.15 * denyut)
				+ hentak * 8
			local g = nilai * 0.0035 + diincarHalus * 0.002
			kamera.CFrame *= CFrame.Angles(
				math.noise(now * 9, 1) * g * 2 + denyut * g,
				math.noise(now * 8, 2) * g * 2,
				math.noise(now * 6, 3) * g * 3
			)
		else
			kamera.FieldOfView = dasar
		end
	end)
end

return Takut
