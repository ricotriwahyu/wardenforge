--!strict
--[[
	Pemutar trailer. Semua gerak dihitung dari satu jam (t sejak mulai), bukan dari jumlah frame,
	jadi urutannya sama di setiap pemutaran dan di setiap komputer.
	Perubahan di dunia (pintu, sosok) hanya terjadi di klien ini.

	Atribut workspace:
	  Trailer          "16:9" atau "9:16": putar otomatis saat Play
	  TrailerTahan     true: layar tetap hitam sampai dihapus, supaya perekam menyala lebih dulu
	  TrailerDetik     waktu berjalan, untuk memotret adegan tertentu
	  TrailerCatatan   kejadian yang sudah dijalankan; dua pemutaran harus menghasilkan teks yang sama
]]

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Jalur = require(Shared:WaitForChild("Jalur"))
local Suasana = require(script.Parent.Suasana)

export type Teks = { judul: string, ajakan: string }
type Gerak = { mulai: number, lama: number, tiap: (number) -> (), akhir: (() -> ())? }

local Trailer = {}

local ANIMASI = { jalan = "rbxassetid://507777826", lari = "rbxassetid://507767714", diam = "rbxassetid://507766388" }

local v3 = function(v: any): Vector3
	return Vector3.new(v.x, v.y, v.z)
end

local function layar(rasio: string): (ScreenGui, { [string]: any })
	local gui = Instance.new("ScreenGui")
	gui.Name = "Trailer"
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 100
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.None
	local tepi = {}
	for i = 1, 4 do
		local f = Instance.new("Frame")
		f.BackgroundColor3 = Color3.new()
		f.BorderSizePixel = 0
		f.ZIndex = 5
		f.Parent = gui
		tepi[i] = f
	end
	local hitam = Instance.new("Frame")
	hitam.Size = UDim2.fromScale(1, 1)
	hitam.BackgroundColor3 = Color3.new()
	hitam.BackgroundTransparency = 1
	hitam.ZIndex = 3
	hitam.Parent = gui
	local function tulisan(ukuran: number, font: Enum.Font): TextLabel
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.AnchorPoint = Vector2.new(0.5, 0.5)
		t.TextColor3 = Color3.fromRGB(226, 220, 205)
		t.TextTransparency = 1
		t.Font = font
		t.TextScaled = true
		t.TextWrapped = true
		t.ZIndex = 6
		local batas = Instance.new("UITextSizeConstraint")
		batas.MaxTextSize = ukuran
		batas.Parent = t
		t.Parent = gui
		return t
	end
	local judul, ajakan = tulisan(96, Enum.Font.Antique), tulisan(34, Enum.Font.Gotham)
	local function besar(label: TextLabel, piksel: number)
		local batas = label:FindFirstChildWhichIsA("UITextSizeConstraint")
		if batas then
			batas.MaxTextSize = math.max(12, math.floor(piksel))
		end
	end

	local function susun()
		local u = gui.AbsoluteSize
		if u.X < 1 or u.Y < 1 then
			return
		end
		local b = Jalur.bingkai(u.X, u.Y, rasio)
		local x, y, w, h = b[1], b[2], b[3], b[4]
		tepi[1].Position, tepi[1].Size = UDim2.fromOffset(0, 0), UDim2.fromOffset(u.X, math.ceil(y))
		tepi[2].Position, tepi[2].Size =
			UDim2.fromOffset(0, math.floor(y + h)), UDim2.fromOffset(u.X, math.ceil(u.Y - y - h) + 1)
		tepi[3].Position, tepi[3].Size = UDim2.fromOffset(0, 0), UDim2.fromOffset(math.ceil(x), u.Y)
		tepi[4].Position, tepi[4].Size = UDim2.fromOffset(math.floor(x + w), 0), UDim2.fromOffset(math.ceil(x) + 1, u.Y)
		judul.Position, judul.Size = UDim2.fromOffset(x + w / 2, y + h * 0.45), UDim2.fromOffset(w * 0.84, h * 0.24)
		ajakan.Position, ajakan.Size = UDim2.fromOffset(x + w / 2, y + h * 0.66), UDim2.fromOffset(w * 0.8, h * 0.1)
		besar(judul, math.min(w * 0.11, h * 0.2))
		besar(ajakan, math.min(w * 0.05, h * 0.05))
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(susun)
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	susun()
	return gui, { hitam = hitam, judul = judul, ajakan = ajakan }
end

local function sembunyikanAntarmuka(sembunyi: boolean): { ScreenGui }
	local ditutup: { ScreenGui } = {}
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, not sembunyi)
	task.spawn(function()
		-- SetCore gagal selama antarmuka inti belum siap.
		for _ = 1, 20 do
			if pcall(StarterGui.SetCore, StarterGui, "TopbarEnabled", not sembunyi) then
				return
			end
			task.wait(0.25)
		end
	end)
	if sembunyi then
		for _, g in Players.LocalPlayer:WaitForChild("PlayerGui"):GetChildren() do
			if g:IsA("ScreenGui") and g.Enabled and g.Name ~= "Trailer" then
				g.Enabled = false
				table.insert(ditutup, g)
			end
		end
	end
	return ditutup
end

function Trailer.putar(
	naskah: { Jalur.Adegan },
	rasio: string,
	teks: Teks,
	kait: { [string]: (k: any, t: number) -> () }?
)
	local gui, bagian = layar(rasio)
	bagian.hitam.BackgroundTransparency = 0
	bagian.judul.Text, bagian.ajakan.Text = teks.judul, teks.ajakan
	local ditutup = sembunyikanAntarmuka(true)
	local kamera = workspace.CurrentCamera
	local tipeLama, fovLama = kamera.CameraType, kamera.FieldOfView

	local fokus = Instance.new("DepthOfFieldEffect")
	fokus.FarIntensity, fokus.NearIntensity = 0, 0
	fokus.Parent = Lighting
	local warna = Instance.new("ColorCorrectionEffect")
	warna.Parent = Lighting

	local gerak: { Gerak } = {}
	local kembalikan: { () -> () } = {}
	local sosok: Model? = nil
	local catatan: { string } = {}

	local function hapusSosok()
		if sosok then
			sosok:Destroy()
			sosok = nil
		end
	end

	-- Model monster yang asli, hanya di layar ini.
	local function buatSosok(posisi: Vector3, hadap: Vector3, animasi: string)
		hapusSosok()
		local contoh = ReplicatedStorage:WaitForChild("ModelMonster", 5)
		assert(contoh, "trailer butuh ReplicatedStorage.ModelMonster")
		local m = contoh:Clone() :: Model
		m.Name = "SosokTrailer"
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then
				d.CanCollide, d.CanQuery, d.CanTouch = false, false, false
				d.Anchored = d.Name == "HumanoidRootPart"
			end
		end
		m.Parent = workspace
		local _, ukuran = m:GetBoundingBox()
		local dasar = posisi + Vector3.new(0, ukuran.Y / 2, 0)
		m:PivotTo(CFrame.lookAt(dasar, Vector3.new(hadap.X, dasar.Y, hadap.Z)))
		local humanoid = m:FindFirstChildWhichIsA("Humanoid")
		local animator = humanoid and humanoid:FindFirstChildWhichIsA("Animator")
		if animator then
			local a = Instance.new("Animation")
			a.AnimationId = ANIMASI[animasi] or ANIMASI.diam
			local trek = animator:LoadAnimation(a)
			trek.Looped = true
			trek:Play(0)
		end
		sosok = m
	end

	local function geserSosok(ke: Vector3)
		local m = sosok
		if m then
			local p = m:GetPivot()
			local tujuan = Vector3.new(ke.X, p.Y, ke.Z)
			if (tujuan - p.Position).Magnitude > 0.01 then
				m:PivotTo(CFrame.lookAt(p.Position, tujuan).Rotation + tujuan)
			end
		end
	end

	local jenis: { [string]: (k: any, t: number) -> () } = {}
	function jenis.pintu(k: any, t: number)
		for _, x in CollectionService:GetTagged("Pintu") do
			if x:GetAttribute("PintuId") == k.id and x:IsA("BasePart") then
				local asal = x.CFrame
				local lebar = math.max(x.Size.X, x.Size.Z)
				local geser = if x.Size.X > x.Size.Z then Vector3.new(lebar / 2, 0, 0) else Vector3.new(0, 0, lebar / 2)
				table.insert(kembalikan, function()
					x.CFrame = asal
				end)
				table.insert(gerak, {
					mulai = t,
					lama = k.lama or 2.5,
					tiap = function(u: number)
						local sudut = math.rad(k.sudut or 95) * u * u * (3 - 2 * u)
						x.CFrame = asal * CFrame.new(geser) * CFrame.Angles(0, sudut, 0) * CFrame.new(-geser)
					end,
				})
				Suasana.bunyi("pintu", x.Position)
			end
		end
	end
	function jenis.redam(k: any)
		Suasana.redam(k.nyala)
	end
	function jenis.ruang(k: any)
		Suasana.ruang(k.nama)
	end
	function jenis.bahaya(k: any)
		Suasana.bahaya(k.tingkat)
	end
	function jenis.bunyi(k: any)
		Suasana.bunyi(k.nama, if k.posisi then v3(k.posisi) else nil, k.volume)
	end
	function jenis.kejut(k: any)
		Suasana.kejut(k.besar == true)
	end
	function jenis.padam(k: any)
		Suasana.padam(k.lama)
	end
	function jenis.jatuh(k: any, t: number)
		local p = Instance.new("Part")
		p.Name = "BendaJatuh"
		p.Size = v3(k.ukuran)
		p.Color = Color3.fromHex(k.warna or "#5a4a38")
		p.Material = Enum.Material.Wood
		p.Anchored, p.CanCollide, p.CanQuery = true, false, false
		p.Parent = workspace
		table.insert(kembalikan, function()
			p:Destroy()
		end)
		local dari, ke = v3(k.dari), v3(k.ke)
		table.insert(gerak, {
			mulai = t,
			lama = k.lama or 0.55,
			tiap = function(u: number)
				local datar = dari:Lerp(ke, u)
				local y = dari.Y + (ke.Y - dari.Y) * u * u
				p.CFrame = CFrame.new(datar.X, y, datar.Z) * CFrame.Angles(u * 2.2, u * 0.6, u * 1.4)
			end,
			akhir = function()
				Suasana.bunyi("jatuh", ke)
			end,
		})
	end
	function jenis.sosok(k: any)
		buatSosok(v3(k.posisi), v3(k.hadap), k.animasi or "diam")
	end
	function jenis.sosokKe(k: any, t: number)
		local mulai = v3(k.dari)
		buatSosok(mulai, v3(k.ke), k.animasi or "lari")
		table.insert(gerak, {
			mulai = t,
			lama = k.lama,
			tiap = function(u: number)
				geserSosok(mulai:Lerp(v3(k.ke), u))
			end,
			akhir = if k.hilang then hapusSosok else nil,
		})
	end
	function jenis.sosokHilang()
		hapusSosok()
	end
	function jenis.gelap(k: any, t: number)
		local dari, ke = bagian.hitam.BackgroundTransparency, if k.nyala then 0 else 1
		table.insert(gerak, {
			mulai = t,
			lama = math.max(k.lama or 0, 0.01),
			tiap = function(u: number)
				bagian.hitam.BackgroundTransparency = dari + (ke - dari) * u
			end,
		})
	end
	function jenis.judul(_: any, t: number)
		table.insert(gerak, {
			mulai = t,
			lama = 1.6,
			tiap = function(u: number)
				bagian.judul.TextTransparency = 1 - u
			end,
		})
		table.insert(gerak, {
			mulai = t + 1.6,
			lama = 1.2,
			tiap = function(u: number)
				bagian.ajakan.TextTransparency = 1 - u
			end,
		})
	end

	-- Jenis kejadian milik game itu sendiri, misalnya terkam.
	for nama, f in kait or {} do
		jenis[nama] = f
	end
	local masalah = Jalur.periksa(naskah, jenis)
	assert(#masalah == 0, "naskah trailer: " .. table.concat(masalah, "; "))
	local jadwal, berikut = Jalur.jadwal(naskah), 1
	local total = Jalur.total(naskah)
	kamera.CameraType = Enum.CameraType.Scriptable

	-- Map yang jauh belum tentu sudah dikirim (StreamingEnabled): minta semua yang akan dilewati kamera.
	for _, a in naskah do
		for _, titik in { a.titik[1], a.titik[#a.titik], a.tatap[#a.tatap] } do
			pcall(function()
				Players.LocalPlayer:RequestStreamAroundAsync(v3(titik), 5)
			end)
		end
	end
	-- Lalu beri waktu cahaya dan suara siap di balik layar hitam.
	local _, awal = Jalur.pada(naskah, 0)
	kamera.CFrame = CFrame.lookAt(v3(Jalur.posisi(naskah[1].titik, awal)), v3(Jalur.posisi(naskah[1].tatap, awal)))
	task.wait(tonumber(workspace:GetAttribute("TrailerTunggu")) or 6)
	while workspace:GetAttribute("TrailerTahan") do
		task.wait()
	end

	local mulai = os.clock()
	local selesai = Instance.new("BindableEvent")
	RunService:BindToRenderStep("Trailer", Enum.RenderPriority.Camera.Value + 1, function()
		local t = os.clock() - mulai
		while jadwal[berikut] and jadwal[berikut].pada <= t do
			local k = jadwal[berikut]
			berikut += 1
			jenis[k.jenis](k, k.pada)
			table.insert(catatan, string.format("%.2f %s", k.pada, k.jenis))
		end
		for i = #gerak, 1, -1 do
			local g = gerak[i]
			if t >= g.mulai then
				local u = math.clamp((t - g.mulai) / g.lama, 0, 1)
				g.tiap(u)
				if u >= 1 then
					table.remove(gerak, i)
					if g.akhir then
						g.akhir()
					end
				end
			end
		end

		local i, u = Jalur.pada(naskah, t)
		local a = naskah[i]
		local posisi, tatap = v3(Jalur.posisi(a.titik, u)), v3(Jalur.posisi(a.tatap, u))
		local g = a.goyang or 0
		local f = 0.9 + g * 1.6
		local goyang = CFrame.Angles(
			math.noise(t * f, 1.5) * 0.022 * g,
			math.noise(t * f, 7.5) * 0.026 * g,
			math.noise(t * f, 13.5) * 0.018 * g
		)
		-- Ayunan langkah: naik-turun dua kali lebih cepat daripada kiri-kanan.
		local ayun = Vector3.new(math.sin(t * 5.2) * 0.05, math.abs(math.sin(t * 5.2)) * 0.09, 0) * g
		kamera.CFrame = CFrame.lookAt(posisi, tatap) * CFrame.new(ayun) * goyang
		kamera.Focus = CFrame.new(tatap)
		local fov = if rasio == "9:16" then a.fovTegak or { a.fov[1] + 8, a.fov[2] + 8 } else a.fov
		kamera.FieldOfView = fov[1] + (fov[2] - fov[1]) * u
		local df = a.fokus
		fokus.FocusDistance = if df then df.jarak else 30
		fokus.InFocusRadius = if df then df.radius else 60
		fokus.FarIntensity = if df then df.kabur else 0
		fokus.NearIntensity = if df then df.kabur * 0.5 else 0
		local w = a.warna
		warna.Contrast = if w then w.kontras else 0.08
		warna.Saturation = if w then w.jenuh else -0.2
		warna.Brightness = if w then w.terang else 0
		workspace:SetAttribute("TrailerDetik", math.floor(t * 10) / 10)
		workspace:SetAttribute("TrailerAdegan", a.nama)
		if t >= total then
			RunService:UnbindFromRenderStep("Trailer")
			selesai:Fire()
		end
	end)
	selesai.Event:Wait()
	workspace:SetAttribute("TrailerCatatan", table.concat(catatan, "\n"))
	workspace:SetAttribute("TrailerSelesai", true)

	return function()
		hapusSosok()
		for _, f in kembalikan do
			f()
		end
		fokus:Destroy()
		warna:Destroy()
		gui:Destroy()
		Suasana.redam(false)
		Suasana.bahaya(0)
		sembunyikanAntarmuka(false)
		for _, g in ditutup do
			g.Enabled = true
		end
		kamera.CameraType, kamera.FieldOfView = tipeLama, fovLama
	end
end

return Trailer
