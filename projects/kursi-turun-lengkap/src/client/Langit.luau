--!strict
--[[
	Hantu yang pamer terbang di langit lalu ditabrak pesawat. Hanya di klien yang melihatnya.
	Tempatnya dicari di bagian langit yang sungguh terlihat dari mata pemain (di atas atap dan pohon), dan
	pesawatnya baru berangkat sesudah hantunya dilihat, jadi tabrakannya tidak pernah terjadi di belakang punggung.
]]

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Hantu = script.Parent:WaitForChild("Hantu")
local AdeganTakut = require(Hantu:WaitForChild("AdeganTakut"))
local Layar = require(script.Parent:WaitForChild("Layar"))
local RupaBenda = require(script.Parent:WaitForChild("RupaBenda"))
local SuasanaHantu = require(Hantu:WaitForChild("Suasana"))
local Teks = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Teks"))

local Langit = {}

local JAUH, LAJU = 54, 34
local NAIK, GESER = { 23, 29, 36, 44 }, { 0, 12, -12, 25, -25, 40, -40 } -- derajat
local BAHU, DADA = Vector3.new(0.95, 5.75, 0), 4
local MONCONG = 13.8
local lapor: (id: string) -> () = function() end
local berjalan = false

type Anggota = { mesh: MeshPart, tengah: CFrame }

local function ambil(nama: string, induk: Instance): Anggota?
	local mesh = RupaBenda.ambil(nama)
	if not mesh then
		return nil
	end
	mesh.CastShadow = false
	mesh.Parent = induk
	return { mesh = mesh, tengah = CFrame.new(mesh:GetAttribute("Tengah") :: Vector3) }
end

local function lampu(a: Anggota, di: Vector3, warna: Color3, jangkau: number, terang: number): PointLight
	local titik = Instance.new("Attachment")
	titik.Position = di - a.tengah.Position
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness = warna, jangkau, terang
	l:AddTag("LampuPenting")
	l.Parent = titik
	titik.Parent = a.mesh
	return l
end

-- Yang tidak terlihat (batas map, pemicu) tidak menghalangi pandangan.
local function tertutup(dari: Vector3, ke: Vector3): boolean
	for _ = 1, 6 do
		local k = AdeganTakut.sinar(dari, ke - dari)
		if not k then
			return false
		elseif k.Instance:IsA("BasePart") and k.Instance.Transparency < 0.9 then
			return true
		end
		dari = k.Position + (ke - dari).Unit * 0.05
		if (ke - dari).Magnitude < 0.1 then
			return false
		end
	end
	return true
end

-- Pusat adegan dan arah terbangnya, atau nil kalau dari sini langitnya tidak kelihatan.
local function tempat(): (Vector3?, Vector3?)
	local kamera = workspace.CurrentCamera
	local mata = kamera.CFrame.Position
	local depan = kamera.CFrame.LookVector * Vector3.new(1, 0, 1)
	if depan.Magnitude < 0.3 or tertutup(mata, mata + Vector3.new(0, 60, 0)) then
		return nil, nil
	end
	depan = depan.Unit
	local pohon = {}
	for _, x in CollectionService:GetTagged("Model3D") do
		local n = x:GetAttribute("Nama")
		if x:IsA("BasePart") and (n == "pohon" or n == "bambu" or n == "kelapa") then
			if (x.Position - mata).Magnitude < JAUH + 20 then
				table.insert(pohon, x.Position + Vector3.new(0, if n == "bambu" then 9 else 13, 0))
			end
		end
	end
	local function tampak(ke: Vector3): boolean
		local arah = ke - mata
		for _, p in pohon do
			local maju = math.clamp((p - mata):Dot(arah.Unit), 0, arah.Magnitude)
			if (mata + arah.Unit * maju - p).Magnitude < 6 then
				return false
			end
		end
		return not tertutup(mata, ke)
	end
	for _, naik in NAIK do
		for _, geser in GESER do
			local arah = CFrame.Angles(0, math.rad(geser), 0) * depan
			local pusat = mata + (arah * math.cos(math.rad(naik)) + Vector3.yAxis * math.sin(math.rad(naik))) * JAUH
			local kanan = arah:Cross(Vector3.yAxis)
			local bebas = true
			for _, k in { -20, -13, 0, 12 } do
				bebas = bebas and tampak(pusat + kanan * k)
			end
			if bebas then
				return pusat, kanan * (if math.random() < 0.5 then 1 else -1)
			end
		end
	end
	return nil, nil
end

function Langit.tabrak(): boolean
	local pusat, kanan = tempat()
	if berjalan or not pusat or not kanan then
		return false
	end
	local wadah = Instance.new("Model")
	wadah.Name = "Langit"
	local badan, tanganA, tanganB =
		ambil("kunti_badan", wadah), ambil("kunti_tangan", wadah), ambil("kunti_tangan", wadah)
	local pesawat, baling = ambil("pesawat", wadah), ambil("pesawat_baling", wadah)
	if not badan or not tanganA or not tanganB or not pesawat or not baling then
		wadah:Destroy()
		return false
	end
	berjalan = true
	local mata = workspace.CurrentCamera.CFrame.Position
	local dekat = ((mata - pusat) * Vector3.new(1, 0, 1)).Unit -- ke arah yang melihat
	local PUCAT = Color3.fromRGB(198, 214, 226)
	lampu(badan, Vector3.new(0, 4.6, -5), PUCAT, 15, 1.7)
	lampu(badan, Vector3.new(0, 3, 5), PUCAT, 13, 0.8)

	-- Lampu sayap menurut aturan: merah di kiri, hijau di kanan, putih berkedip di ekor.
	local bola: { { part: Part, di: Vector3 } } = {}
	for _, x in
		{
			{ Vector3.new(-15.8, 3.35, -4.6), Color3.fromRGB(255, 40, 30) },
			{ Vector3.new(15.8, 3.35, -4.6), Color3.fromRGB(40, 255, 90) },
			{ Vector3.new(0, 6.3, 13.4), Color3.fromRGB(255, 255, 255) },
			{ Vector3.new(0, -1.1, -12.2), Color3.fromRGB(255, 240, 205) },
		} :: { any }
	do
		local b = Instance.new("Part")
		b.Shape, b.Size, b.Material, b.Color = Enum.PartType.Ball, Vector3.one * 0.55, Enum.Material.Neon, x[2]
		b.Anchored, b.CanCollide, b.CanQuery, b.CanTouch, b.CastShadow = true, false, false, false, false
		b.Parent = wadah
		table.insert(bola, { part = b, di = x[1] })
		lampu(pesawat, x[1] + Vector3.new(0, 0.6, 0), x[2], 9, 1.6)
	end
	local sisi = if kanan:Cross(Vector3.yAxis):Dot(dekat) > 0 then 1 else -1 -- sayap yang menghadap pemain
	lampu(pesawat, Vector3.new(13 * sisi, -7, -3), PUCAT, 32, 1.5)
	lampu(pesawat, Vector3.new(8 * sisi, -4, 9), PUCAT, 22, 1)

	local function pose(letak: CFrame, a: CFrame, b: CFrame)
		badan.mesh.CFrame = letak * badan.tengah
		tanganA.mesh.CFrame = letak * CFrame.new(-BAHU.X, BAHU.Y, 0) * a * tanganA.tengah
		tanganB.mesh.CFrame = letak * CFrame.new(BAHU) * b * tanganB.tengah
	end
	local putarBaling = 0
	local function posePesawat(letak: CFrame, dt: number, laju: number)
		pesawat.mesh.CFrame = letak * pesawat.tengah
		putarBaling += dt * laju
		baling.mesh.CFrame = letak * CFrame.new(0, 0, -12.7) * CFrame.Angles(0, 0, putarBaling) * baling.tengah
		for i, x in bola do
			x.part.CFrame = letak * CFrame.new(x.di)
			if i == 3 then
				x.part.Transparency = if os.clock() % 1.1 < 0.12 then 0 else 1
			end
		end
	end
	local function hadap(di: Vector3, ke: Vector3): CFrame
		return CFrame.lookAt(di, Vector3.new(ke.X, di.Y, ke.Z))
	end

	local TITIK = pusat - kanan * 13 -- tempat ia pamer, dan ditabrak
	local arahPesawat = CFrame.lookAt(Vector3.zero, kanan)
	local tahap, sejak, dilihat = "terbang", os.clock(), 0
	local kini, laju, putaran = pusat, Vector3.zero, 0
	local maju = -170.0 -- letak pesawat di sepanjang jalurnya, 0 = moncongnya di TITIK
	local mulaiPamer = CFrame.identity
	local sudah: { [string]: boolean } = {}
	local function sekali(nama: string, f: () -> ())
		if not sudah[nama] then
			sudah[nama] = true
			f()
		end
	end
	local function ganti(ke: string)
		tahap, sejak = ke, os.clock()
	end
	pesawat.mesh.CFrame = CFrame.new(pusat - kanan * 200)
	wadah.Parent = workspace
	SuasanaHantu.bunyi("tawaLangit", badan.mesh)

	local sambungan: RBXScriptConnection
	local function selesai()
		sambungan:Disconnect()
		wadah:Destroy()
		berjalan = false
	end
	sambungan = RunService.PreRender:Connect(function(dt)
		local t = os.clock() - sejak
		local w = os.clock()
		local kamera = workspace.CurrentCamera
		if tahap == "terbang" then
			-- Angka delapan pelan, badannya rata seperti pahlawan film, sesekali berguling.
			local function di(u: number): Vector3
				return pusat
					+ kanan * (-3 + 13 * math.sin(u))
					+ Vector3.new(0, 3.2 * math.sin(2 * u), 0)
					+ dekat * (5 * math.cos(u))
			end
			local u = t * 0.85
			kini = di(u)
			local guling = if t % 5 > 3.8 then (t % 5 - 3.8) / 1.2 * math.pi * 2 else 0
			local rebah = CFrame.lookAt(kini, di(u + 0.05))
				* CFrame.Angles(-math.rad(80), 0, 0)
				* CFrame.Angles(0, guling, 0)
			mulaiPamer = rebah
			pose(
				rebah * CFrame.new(0, -DADA, 0),
				CFrame.Angles(math.pi - 0.15, 0, 0.12),
				CFrame.Angles(math.pi - 0.15 + math.sin(w * 3) * 0.1, 0, -0.12)
			)
			local ke = (kini - kamera.CFrame.Position).Unit
			if ke:Dot(kamera.CFrame.LookVector) > 0.86 then
				dilihat += dt
			end
			if dilihat > 1.8 then
				ganti("pamer")
				SuasanaHantu.bunyi("balingbaling", pesawat.mesh)
			elseif t > 22 then
				selesai() -- tidak ada yang mendongak; lain kali
			end
		elseif tahap == "pamer" then
			maju += dt * LAJU
			local sisa = -maju / LAJU
			-- Berhenti di udara, menghadap yang melihat, melambai dengan dua tangan.
			local masuk = math.min(1, t / 0.9)
			masuk = masuk * masuk * (3 - 2 * masuk)
			local diam = TITIK + Vector3.new(0, math.sin(w * 2.4) * 0.5, 0)
			kini = diam
			local tegak = hadap(diam, kamera.CFrame.Position) * CFrame.Angles(0, 0, math.sin(w * 3.2) * 0.12)
			local a, b = 2.3 + math.sin(w * 9) * 0.45, 2.3 + math.cos(w * 9) * 0.45
			if sisa < 0.75 then
				-- Baru sadar.
				local kaget = math.min(1, (0.75 - sisa) / 0.2)
				tegak = tegak:Lerp(CFrame.lookAt(diam, diam - kanan) * CFrame.Angles(0.25, 0, 0), kaget)
				a, b = 2.9, 2.9
				sekali("jerit", function()
					SuasanaHantu.bunyi("jeritLangit", badan.mesh)
				end)
			end
			pose(
				mulaiPamer:Lerp(tegak, masuk) * CFrame.new(0, -DADA, 0),
				CFrame.Angles(0, 0, -a),
				CFrame.Angles(0, 0, b)
			)
			if maju >= 0 then
				ganti("nempel")
				SuasanaHantu.bunyi("tabrakPesawat", badan.mesh)
				task.delay(0.35, SuasanaHantu.bunyi, "klakson", pesawat.mesh, 1)
				task.delay(0.95, SuasanaHantu.bunyi, "klakson", pesawat.mesh, 1)
			end
		elseif tahap == "nempel" then
			maju += dt * 17
		else
			maju += dt * LAJU
		end

		if tahap ~= "terbang" then
			local oleng = if tahap == "pamer" then 0 elseif tahap == "nempel" then t else t + 1.5
			local miring = if oleng > 0 then math.sin(oleng * 7.5) * 0.34 * math.exp(-oleng * 0.75) else 0
			local naik = if tahap == "jatuh" then t * t * 1.6 else 0
			local letak = CFrame.new(TITIK + kanan * (maju - MONCONG) + Vector3.new(0, naik - 1, 0))
				* arahPesawat
				* CFrame.Angles(
					(if tahap == "jatuh" then math.min(0.14, t * 0.08) else 0) + miring * 0.25,
					0,
					miring + math.sin(w * 1.1) * 0.02
				)
			posePesawat(letak, dt, if tahap == "nempel" then 13 else 46)
			if tahap == "nempel" then
				-- Terpampang di kaca depan, mukanya ke pilot, kedua tangannya berkibar.
				local g = math.sin(w * 31) * 0.05
				kini = (letak * CFrame.new(0, 2.1, -9.6)).Position
				pose(
					letak
						* CFrame.new(0, 2.1, -9.6)
						* CFrame.Angles(0, math.pi, 0)
						* CFrame.Angles(-0.55 + g, 0, g)
						* CFrame.new(0, -DADA, 0),
					CFrame.Angles(0, 0, -1.75 + math.sin(w * 26) * 0.2),
					CFrame.Angles(0, 0, 1.75 + math.cos(w * 24) * 0.2)
				)
				if t > 1.5 then
					ganti("jatuh")
					laju = kanan * 13 + Vector3.new(0, 9, 0) + dekat * 5
					SuasanaHantu.bunyi("jeritLangit", badan.mesh, 0.8)
				end
			elseif tahap == "jatuh" and not sudah.mendarat then
				laju -= Vector3.new(0, 27 * dt, 0)
				kini += laju * dt
				putaran += dt * 8.5
				pose(
					CFrame.lookAt(kini, kini + kanan)
						* CFrame.Angles(-putaran, putaran * 0.35, 0)
						* CFrame.new(0, -DADA, 0),
					CFrame.Angles(0, 0, -1.6 + math.sin(w * 21) * 0.9),
					CFrame.Angles(0, 0, 1.6 + math.cos(w * 19) * 0.9)
				)
				if kini.Y < 1 then
					sudah.mendarat = true
					for _, x in { badan, tanganA, tanganB } do
						x.mesh.Transparency = 1
						for _, l in x.mesh:GetDescendants() do
							if l:IsA("Light") then
								l.Enabled = false
							end
						end
					end
					SuasanaHantu.bunyi("jatuhLogam", kini)
					SuasanaHantu.bunyi("semak", kini)
					RupaBenda.goyang(kini)
					task.delay(1.1, Layar.kalimat, Teks.aduh, 3)
					task.delay(2, lapor, "pesawat")
				end
			elseif tahap == "jatuh" and t > 6 then
				selesai()
			end
		end
	end)
	return true
end

function Langit.mulai(saatTerlihat: (id: string) -> ())
	lapor = saatTerlihat
	AdeganTakut.tambah("pesawat", Langit.tabrak)
end

return Langit
