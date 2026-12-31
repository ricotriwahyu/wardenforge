--!strict
--[[
	Benda yang diperiksa dari dekat: model Blender ditaruh di depan kamera, di dunia yang sama, jadi bahannya kena
	cahaya sungguhan. Tulisan dan tombolnya mengikuti benda itu.

	local p = Pegang.buat("Gembok", 4.2, 5.4)            -- lebar dan tinggi yang harus muat, satuan model
	local badan = p.model("gembok", CFrame.identity)     -- nil kalau modelnya tidak ada: pakai pengganti
	local t = p.tombol(CFrame.new(0, 0.4, -0.7), Vector2.new(1.7, 0.5))   -- daerah yang bisa ditekan
	local kanvas = p.tulisan(CFrame.new(0, 2, -0.1), Vector2.new(4, 2), 100)
	p.buka() p.tutup()

	Sumbunya milik model: muka depan -Z, jadi kiri menurut yang melihat adalah +X. (0, 0, 0) = tengah layar.
]]

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Antarmuka = require(script.Parent:WaitForChild("Antarmuka"))
local RupaBenda = require(script.Parent:WaitForChild("RupaBenda"))
local Tenang = require(script.Parent:WaitForChild("Tenang"))

local Pegang = {}

local SKALA = 0.24 -- satuan model ke stud: cukup kecil supaya tidak menembus tembok di depan pemain

export type Benda = { part: BasePart, cf: CFrame, tengah: CFrame }
export type Pegangan = {
	gui: ScreenGui,
	model: (nama: string, cf: CFrame) -> Benda?,
	bagian: (part: BasePart, cf: CFrame) -> Benda,
	tombol: (cf: CFrame, ukuran: Vector2) -> TextButton,
	tulisan: (cf: CFrame, ukuran: Vector2, piksel: number) -> (SurfaceGui, Frame),
	tiap: ((dt: number) -> ())?, -- sebelum bendanya diletakkan: putar roda, gerakkan tuas
	buka: () -> (),
	tutup: () -> (),
	terbuka: () -> boolean,
}

local terbukaKini = 0

-- Ada benda yang sedang dipegang? Senter di tangan menyingkir selama itu.
function Pegang.sedang(): boolean
	return terbukaKini > 0
end

function Pegang.buat(nama: string, lebar: number, tinggi: number): Pegangan
	local layar = Players.LocalPlayer:WaitForChild("PlayerGui")
	local gui = Instance.new("ScreenGui")
	gui.Name = nama
	gui.ResetOnSpawn, gui.IgnoreGuiInset, gui.DisplayOrder, gui.Enabled = false, true, 12, false
	gui.Parent = layar
	local wadah = Instance.new("Model")
	wadah.Name = "Dipegang" .. nama
	local benda: { Benda } = {}
	local daerah: { { t: TextButton, cf: CFrame, ukuran: Vector2 } } = {}
	local permukaan: { SurfaceGui } = {}

	-- Satu lampu utama dari kiri atas, satu pengisi yang dingin dari kanan.
	local lampu: { { titik: Attachment, cahaya: PointLight, di: Vector3 } } = {}
	for _, s in
		{
			{ Vector3.new(-0.75, 0.75, -0.35), Color3.fromRGB(255, 224, 184), 1.5 },
			{ Vector3.new(0.9, -0.2, -0.3), Color3.fromRGB(150, 178, 214), 0.5 },
		} :: { any }
	do
		local titik = Instance.new("Attachment")
		titik.Name = "LampuPegang"
		local cahaya = Instance.new("PointLight")
		cahaya.Color, cahaya.Brightness, cahaya.Range, cahaya.Enabled = s[2], s[3], 3, false
		cahaya:AddTag("LampuPenting")
		cahaya.Parent = titik
		titik.Parent = workspace.Terrain
		table.insert(lampu, { titik = titik, cahaya = cahaya, di = s[1] })
	end
	local fokus = Instance.new("DepthOfFieldEffect")
	fokus.Enabled, fokus.NearIntensity, fokus.FarIntensity, fokus.InFocusRadius = false, 0, 0.75, 1.2
	fokus.Parent = Lighting

	local p: any = { gui = gui }

	function p.bagian(part: BasePart, cf: CFrame): Benda
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
		part.Parent = wadah
		local b = { part = part, cf = cf, tengah = CFrame.identity }
		table.insert(benda, b)
		return b
	end

	function p.model(namaModel: string, cf: CFrame): Benda?
		local mesh = RupaBenda.ambil(namaModel)
		if not mesh then
			return nil
		end
		mesh.Size *= SKALA
		local b = p.bagian(mesh, cf)
		b.tengah = CFrame.new((mesh:GetAttribute("Tengah") :: Vector3) * SKALA)
		return b
	end

	function p.tombol(cf: CFrame, ukuran: Vector2): TextButton
		local t = Instance.new("TextButton")
		t.BackgroundTransparency, t.TextTransparency, t.Modal = 1, 1, true
		t.TextScaled = true -- tanpa tulisan: yang terlihat bendanya
		t.Text = ""
		t.AnchorPoint = Vector2.new(0.5, 0.5)
		t.Parent = gui
		table.insert(daerah, { t = t, cf = cf, ukuran = ukuran })
		return t
	end

	function p.tulisan(cf: CFrame, ukuran: Vector2, piksel: number): (SurfaceGui, Frame)
		local alas = Instance.new("Part")
		alas.Transparency = 1
		alas.Size = Vector3.new(ukuran.X * SKALA, ukuran.Y * SKALA, 0.001)
		p.bagian(alas, cf)
		local s = Instance.new("SurfaceGui")
		s.Name = nama .. "Tulisan"
		s.Face, s.Adornee = Enum.NormalId.Front, alas
		s.SizingMode, s.CanvasSize = Enum.SurfaceGuiSizingMode.FixedSize, ukuran * piksel
		s.LightInfluence, s.ResetOnSpawn, s.Enabled = 0.85, false, false
		s.Parent = layar
		table.insert(permukaan, s)
		return s, Antarmuka.kotak(s, UDim2.new(), UDim2.fromScale(1, 1), Color3.new(), 1)
	end

	local buka, sejak = false, 0
	local function atur(dt: number)
		local tiap = p.tiap :: ((number) -> ())?
		if tiap then
			tiap(dt)
		end
		local kamera = workspace.CurrentCamera
		local v = kamera.ViewportSize
		local tanV = math.tan(math.rad(kamera.FieldOfView) / 2)
		local jarak = math.max(tinggi / (2 * tanV) / 0.9, lebar / (2 * tanV * v.X / v.Y) / 0.94) * SKALA
		local w = os.clock()
		-- Diangkat dari bawah, lalu bergoyang sedikit seperti dipegang.
		local masuk = if Tenang() then 1 else math.min(1, (w - sejak) / 0.35)
		masuk = 1 - (1 - masuk) ^ 3
		local g = if Tenang() then 0 else 1
		local pusat = kamera.CFrame
			* CFrame.new(0, -(1 - masuk) * tinggi * SKALA, -jarak)
			* CFrame.Angles(math.sin(w * 0.9) * 0.012 * g, math.pi + math.sin(w * 0.7) * 0.022 * g, 0)
		local part, letak = {}, {}
		for i, b in benda do
			part[i] = b.part
			letak[i] = pusat * (b.cf.Rotation + b.cf.Position * SKALA) * b.tengah
		end
		workspace:BulkMoveTo(part, letak, Enum.BulkMoveMode.FireCFrameChanged)
		for _, l in lampu do
			l.titik.WorldPosition = (kamera.CFrame * CFrame.new(0, 0, -jarak) * CFrame.new(l.di.X, l.di.Y, -l.di.Z)).Position
		end
		fokus.FocusDistance = jarak
		for _, d in daerah do
			local a = kamera:WorldToViewportPoint((pusat * CFrame.new(d.cf.Position * SKALA)).Position)
			local piksel = v.Y / (2 * tanV * math.max(a.Z, 0.1)) * SKALA
			d.t.Position, d.t.Size =
				UDim2.fromOffset(a.X, a.Y), UDim2.fromOffset(d.ukuran.X * piksel, d.ukuran.Y * piksel)
		end
	end

	local function nyala(ya: boolean)
		buka = ya
		gui.Enabled, fokus.Enabled = ya, ya
		for _, l in lampu do
			l.cahaya.Enabled = ya
		end
		for _, s in permukaan do
			s.Enabled = ya
		end
		wadah.Parent = if ya then workspace else nil
		terbukaKini += if ya then 1 else -1
		Players.LocalPlayer:SetAttribute("Memegang", if terbukaKini > 0 then true else nil)
	end

	function p.buka()
		if not buka then
			sejak = os.clock()
			nyala(true)
			RunService:BindToRenderStep("Pegang" .. nama, Enum.RenderPriority.Last.Value, atur)
		end
	end

	function p.tutup()
		if buka then
			RunService:UnbindFromRenderStep("Pegang" .. nama)
			nyala(false)
		end
	end

	function p.terbuka(): boolean
		return buka
	end

	return p
end

--[[
	Papan jalan dengan selembar kertas 680 x 478 piksel. Gambar tombolnya di kertas; `tekan` memberi daerah yang
	sungguh ditekan di atasnya, supaya kursor, sentuh, dan gamepad bekerja biasa. Tanpa modelnya: kertas datar.
]]
export type PapanJalan = {
	lembar: Frame,
	nyalakan: (boolean) -> (),
	tekan: (TextButton) -> TextButton,
}
function Pegang.papanJalan(nama: string, garis: Antarmuka.Garis?): PapanJalan
	local p = Pegang.buat(nama, 7.6, 5.9)
	if p.model("papan_jalan", CFrame.new(0, -2.85, 0)) then
		local _, kanvas = p.tulisan(CFrame.new(0, -0.11, -0.1), Vector2.new(6.8, 4.78), 100)
		if garis then
			Antarmuka.garisi(kanvas, garis)
		end
		return {
			lembar = kanvas,
			nyalakan = function(ya)
				if ya then
					p.buka()
				else
					p.tutup()
				end
			end,
			tekan = function(t)
				local x, y = t.Position.X.Offset + t.Size.X.Offset / 2, t.Position.Y.Offset + t.Size.Y.Offset / 2
				local ukuran = Vector2.new(t.Size.X.Offset, t.Size.Y.Offset) / 100
				return p.tombol(CFrame.new(3.4 - x / 100, 2.28 - y / 100, -0.1), ukuran)
			end,
		}
	end
	local layar, papan = Antarmuka.papan(nama .. "Datar", 680, 478)
	layar.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	return {
		lembar = Antarmuka.kertas(papan, UDim2.new(), UDim2.fromScale(1, 1), garis),
		nyalakan = function(ya)
			layar.Enabled = ya
		end,
		tekan = function(t)
			return t
		end,
	}
end

-- Secarik kertas bertulisan yang bisa ditekan: "Tutup", catatan.
function Pegang.secarik(
	p: Pegangan,
	cf: CFrame,
	lebar: number,
	isi: string,
	besar: number,
	huruf: Enum.Font?
): TextButton
	local skala = lebar / 3.2
	local b = p.model("secarik", cf * CFrame.new(0, -0.5 * skala, 0))
	if b then
		b.part.Size *= skala
		b.tengah = CFrame.new(b.tengah.Position * skala)
	end
	local _, kanvas = p.tulisan(cf * CFrame.new(0, 0, -0.09), Vector2.new(lebar * 0.92, skala * 0.86), 100)
	Antarmuka.tulis(kanvas, UDim2.new(), UDim2.fromScale(1, 1), besar, isi, Antarmuka.TINTA, nil, huruf)
	return p.tombol(cf, Vector2.new(lebar, skala))
end

return Pegang
