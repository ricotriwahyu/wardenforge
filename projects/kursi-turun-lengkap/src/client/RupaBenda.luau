--!strict
--[[
	Memasang model Blender di atas benda part. Part-nya tetap ada untuk tabrakan, prompt, dan server; di layar
	ia disembunyikan. Model yang tidak ada di place ini dilewati, jadi part-nya yang tampil.
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ModelBlender = require(script.Parent:WaitForChild("Hantu"):WaitForChild("ModelBlender"))

local RupaBenda = {}

local JARAK_JAGUNG = 85
-- Selain ini selalu tampak.
local JARAK: { [string]: number } = {
	rumput = 75,
	semak = 110,
	jaring = 55,
	retak = 80,
	cakaran = 60,
	kelupas = 85,
	retak_lantai = 85,
	ubin = 85,
	lubang = 110,
	papan_lepas = 85,
}
-- Seberapa jauh model kecil tetap dipasang, menurut mutu grafis.
local JAUH: { [string]: number } = { rendah = 0.55, sedang = 0.8, tinggi = 1 }
-- Bekas hangus di dudukan kursi yang bukan milik murid mana pun, lengkap dengan asap tipisnya.
local ASAP = "rbxasset://textures/particles/smoke_main.dds"
local JELAGA = {
	{ di = Vector3.new(0.05, 0.06, 0), besar = Vector2.new(1.05, 1.2), putar = 0.4, tembus = 0.05 },
	{ di = Vector3.new(-0.3, 0.075, 0.35), besar = Vector2.new(0.55, 0.45), putar = 1.7, tembus = 0 },
	{ di = Vector3.new(0.35, 0.07, -0.42), besar = Vector2.new(0.4, 0.5), putar = 2.6, tembus = 0.1 },
}
local BERBAYANG = { pohon = true, sepeda = true, altar = true, jerami = true }

-- Tanaman dan yang jauh: jumlah daunnya yang bekerja, bukan reliefnya.
for _, nama in { "pohon", "bambu", "semak", "jerami", "pisang", "jagung", "rumah_desa" } do
	ModelBlender.datar[nama] = true
end
-- Pecahan lantai dan noda ada belasan jenis: reliefnya menghabiskan jatah gambar pratinjau, lalu tikus dan
-- tuyul tidak kebagian. Hasil unggahan tidak terpengaruh.
for _, nama in
	{
		"ubin",
		"papan_lepas",
		"daftar_murid",
		"sesajen",
		"lampu_tl",
		"lampu_gantung",
		"pesawat",
		"pesawat_baling",
		"kunti_badan",
		"kunti_tangan",
		"daftar_abu",
		"papan_kosong",
		"ember",
		"drum",
		"tong_sampah",
		"kentongan",
		"buku_tua",
		"peti_tutup",
		"kotak_kunci",
		"murid_duduk",
		"murid_kepala",
	}
do
	ModelBlender.datar[nama] = true
end

for _, nama in { "pocong", "tuyul_badan", "senter", "papan_jalan", "pintu", "lemari" } do
	ModelBlender.utama[nama] = true
end

local gagal: { [string]: boolean } = {}

function RupaBenda.ambil(nama: string): MeshPart?
	if gagal[nama] then
		return nil
	end
	local ok, hasil = pcall(ModelBlender.ambil, nama)
	if not ok or not hasil then
		gagal[nama] = true
		if not ok then
			warn(`model {nama} tidak bisa dipasang, memakai part: {hasil}`)
		end
		return nil
	end
	return hasil
end

local function tengah(mesh: MeshPart): CFrame
	return CFrame.new(mesh:GetAttribute("Tengah") :: Vector3)
end

local function sembunyikan(part: Instance)
	if part:IsA("BasePart") then
		part.Transparency = 1
		part.CastShadow = false
	end
end

local function pasang(nama: string, letak: CFrame, induk: Instance): MeshPart?
	local mesh = RupaBenda.ambil(nama)
	if mesh then
		mesh.CFrame = letak * tengah(mesh)
		mesh.Parent = induk
	end
	return mesh
end

-- Kursi dipindah server maupun animasi klien; mesh-nya mengikuti dudukan, bukan sebaliknya.
local function bangku(meja: Instance)
	local daun = meja:WaitForChild("DaunMeja", 10)
	local kursi = meja:WaitForChild("Kursi", 10)
	local dudukan = kursi and kursi:WaitForChild("Dudukan", 10)
	if not (daun and daun:IsA("BasePart") and kursi and kursi:IsA("Model") and dudukan and dudukan:IsA("BasePart")) then
		return
	end
	local lantai = daun.CFrame * CFrame.new(0, -2.525, 0)
	if pasang("meja", lantai, meja) then
		for _, p in meja:GetChildren() do
			if p.Name ~= "meja" then
				sembunyikan(p)
			end
		end
	end
	while not kursi:GetAttribute("PoseTurun") do
		kursi:GetAttributeChangedSignal("PoseTurun"):Wait()
	end
	local mesh = RupaBenda.ambil("kursi")
	if not mesh then
		return
	end
	local dudukanTurun = (kursi:GetAttribute("PoseTurun") :: CFrame) * kursi:GetPivot():ToObjectSpace(dudukan.CFrame)
	local geser = dudukanTurun:ToObjectSpace(lantai * tengah(mesh))
	local jelaga: { { part: BasePart, geser: CFrame } }? = nil
	local function ikuti()
		mesh.CFrame = dudukan.CFrame * geser
		for _, x in jelaga or {} do
			x.part.CFrame = dudukan.CFrame * x.geser
		end
	end
	dudukan:GetPropertyChangedSignal("CFrame"):Connect(ikuti)
	ikuti()
	mesh.Parent = meja
	local function berjelaga()
		if kursi:GetAttribute("Berjelaga") and not jelaga then
			local baru = {}
			for _, x in JELAGA do
				local p = Instance.new("Part")
				p.Shape, p.Size = Enum.PartType.Cylinder, Vector3.new(0.03, x.besar.X, x.besar.Y)
				p.Color, p.Material = Color3.fromRGB(9, 8, 8), Enum.Material.Slate
				p.Transparency = x.tembus
				p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
				p.Parent = meja
				-- Tabung rebah: sumbunya X, jadi diputar supaya menghadap ke atas.
				local di = CFrame.new(x.di.X, dudukan.Size.Y / 2 + x.di.Y, x.di.Z)
					* CFrame.Angles(0, x.putar, math.pi / 2)
				table.insert(baru, { part = p, geser = di })
			end
			local asap = Instance.new("ParticleEmitter")
			asap.Texture = ASAP
			asap.Color = ColorSequence.new(Color3.fromRGB(16, 15, 15))
			asap.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 1.7) })
			asap.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.2, 0.55),
				NumberSequenceKeypoint.new(1, 1),
			})
			asap.Lifetime, asap.Rate, asap.Speed = NumberRange.new(2.2, 3.6), 5, NumberRange.new(0.5, 1)
			asap.EmissionDirection, asap.SpreadAngle = Enum.NormalId.Right, Vector2.new(12, 12)
			asap.Rotation, asap.RotSpeed = NumberRange.new(0, 360), NumberRange.new(-25, 25)
			asap.LightInfluence = 1
			asap.Parent = baru[1].part
			jelaga = baru
			ikuti()
		elseif jelaga and not kursi:GetAttribute("Berjelaga") then
			for _, x in jelaga do
				x.part:Destroy()
			end
			jelaga = nil
		end
	end
	kursi:GetAttributeChangedSignal("Berjelaga"):Connect(berjelaga)
	berjelaga()
	for _, p in kursi:GetDescendants() do
		sembunyikan(p)
	end
end

local function lemari(x: Instance)
	if x:IsA("BasePart") then
		return -- penanda: kolong, tirai, bilik, jerami
	end
	local badan = x:WaitForChild("BadanLemari", 10)
	if badan and badan:IsA("BasePart") and pasang("lemari", badan.CFrame * CFrame.new(0, -3.5, 0.8), x) then
		for _, p in x:GetChildren() do
			if p.Name ~= "lemari" then
				sembunyikan(p)
			end
		end
	end
end

-- Part tabung di map direbahkan: sumbu X-nya yang tegak. CFrame ini menegakkannya lagi, dari alasnya.
local function alasTabung(part: BasePart): CFrame
	return CFrame.Angles(0, 0, -math.pi / 2) * CFrame.new(0, -part.Size.X / 2, 0)
end

-- Mesh yang ikut ke mana pun part-nya digerakkan server atau animasi. `geser`: dari part ke titik nol model.
local function tempelkan(nama: string, part: BasePart, geser: CFrame, skala: number?): MeshPart?
	local mesh = RupaBenda.ambil(nama)
	if not mesh then
		return nil
	end
	local s = skala or 1
	mesh.Size *= s
	local letak = geser * CFrame.new((mesh:GetAttribute("Tengah") :: Vector3) * s)
	local function ikuti()
		mesh.CFrame = part.CFrame * letak
	end
	part:GetPropertyChangedSignal("CFrame"):Connect(ikuti)
	ikuti()
	mesh.Parent = part
	sembunyikan(part)
	return mesh
end

local BALIK = CFrame.Angles(0, math.pi, 0)

local function peti()
	local tutup, gembok = CollectionService:GetTagged("TutupPeti")[1], CollectionService:GetTagged("PetiAbsen")[1]
	local wadah = tutup and tutup.Parent
	local alas = wadah and wadah:FindFirstChild("AlasPeti")
	if not (alas and alas:IsA("BasePart") and tutup:IsA("BasePart") and gembok and gembok:IsA("BasePart")) then
		return
	end
	if tempelkan("peti", alas, CFrame.new(0, -alas.Size.Y / 2, 0) * BALIK) then
		for _, x in (wadah :: Instance):GetChildren() do
			if x.Name == "SisiPeti" then
				sembunyikan(x)
			end
		end
	end
	tempelkan("peti_tutup", tutup, CFrame.new(0, -tutup.Size.Y / 2, 0) * BALIK)
	local SKALA = 0.085
	local bawah = CFrame.new(0, -gembok.Size.Y / 2 - 0.06, 0.02) * BALIK
	local bagian = {
		tempelkan("gembok", gembok, bawah, SKALA),
		tempelkan("gembok_lengkung", gembok, bawah * CFrame.new(0, 3.3 * SKALA, 0), SKALA),
	}
	if not bagian[1] then
		return
	end
	-- Server menghapus gemboknya dengan Transparency; yang tampil di sini mesh-nya, dan part-nya tetap tersembunyi.
	local function tampak()
		for _, m in bagian do
			m.Transparency = if gembok:GetAttribute("Pecah") then 1 else 0
		end
		if gembok.Transparency < 1 then
			gembok.Transparency = 1
		end
	end
	gembok:GetAttributeChangedSignal("Pecah"):Connect(tampak)
	gembok:GetPropertyChangedSignal("Transparency"):Connect(tampak)
	tampak()
end

local function lonceng()
	local bibir: BasePart? = nil
	local semua = CollectionService:GetTagged("LoncengSekolah")
	for _, x in semua do
		if x:IsA("BasePart") and x.Name == "Lonceng" and (not bibir or x.Position.Y < bibir.Position.Y) then
			bibir = x
		end
	end
	if bibir and tempelkan("lonceng", bibir, alasTabung(bibir)) then
		for _, x in semua do
			if x.Name == "Lonceng" then
				sembunyikan(x)
			end
		end
	end
end

-- Perabot kecil yang dikenali dari nama part-nya. Yang berikutnya menghilang bersama part utamanya.
local PERABOT: { [string]: { model: string, tinggi: number, ikut: string? } } = {
	Ember = { model = "ember", tinggi = 0.95 },
	Drum = { model = "drum", tinggi = 3.2 },
	TongSampah = { model = "tong_sampah", tinggi = 2.6, ikut = "TutupTong" },
	Kentongan = { model = "kentongan", tinggi = 3.2 },
}
local function perabot()
	for _, x in workspace:WaitForChild("Map"):GetDescendants() do
		local p = PERABOT[x.Name]
		if p and x:IsA("BasePart") and tempelkan(p.model, x, alasTabung(x), x.Size.X / p.tinggi) then
			local ikut = p.ikut and x.Parent and x.Parent:FindFirstChild(p.ikut)
			if ikut then
				sembunyikan(ikut)
			end
		end
	end
end

local function benda(x: Instance)
	if not x:IsA("BasePart") or x:FindFirstChildWhichIsA("MeshPart") then
		return
	end
	local id = tostring(x:GetAttribute("BendaId"))
	local nama = if string.find(id, "^Kunci")
		then "kunci"
		elseif id == "Bensin" then "jeriken"
		elseif string.find(id, "^Buku") then "buku_tua"
		else nil
	if CollectionService:HasTag(x, "Baterai") then
		nama = "baterai"
	end
	if not nama then
		return
	end
	local letak = x.CFrame * CFrame.new(0, -x.Size.Y / 2, 0)
	if nama == "kunci" and x.Size.Y > x.Size.X then
		-- Yang tergantung: gantungannya di atas, giginya ke bawah, rata dengan papannya.
		letak = x.CFrame * CFrame.Angles(0, 0, -math.pi / 2) * CFrame.new(0.2, 0, 0)
	end
	if pasang(nama, letak, x) then
		sembunyikan(x)
	end
end

local tanaman: { { mesh: MeshPart, posisi: Vector3 } } = {}

-- Sesuatu lewat di antara batang jagung: yang dekat bergoyang bergantian, seperti ada yang menyibaknya.
function RupaBenda.goyang(di: Vector3)
	local goyang = {}
	for _, j in tanaman do
		local d = ((j.posisi - di) * Vector3.new(1, 0, 1)).Magnitude
		if d < 11 and j.mesh.Parent and #goyang < 40 then
			table.insert(goyang, { mesh = j.mesh, asal = j.mesh.CFrame, tunda = d * 0.13, tinggi = j.mesh.Size.Y / 2 })
		end
	end
	if #goyang == 0 then
		return
	end
	local mulai = os.clock()
	local sambungan: RBXScriptConnection
	sambungan = RunService.PreRender:Connect(function()
		local t = os.clock() - mulai
		for _, p in goyang do
			local u = math.max(0, t - p.tunda)
			local miring = math.sin(u * 9) * math.exp(-u * 1.5) * 0.16
			-- Berputar di pangkalnya, bukan di tengah batang.
			local kaki = CFrame.new(0, -p.tinggi, 0)
			p.mesh.CFrame = p.asal * kaki * CFrame.Angles(miring, 0, miring * 0.6) * kaki:Inverse()
		end
		if t > 5 then
			sambungan:Disconnect()
			for _, p in goyang do
				p.mesh.CFrame = p.asal
			end
		end
	end)
end

local function kebun()
	for _, x in CollectionService:GetTagged("Jagung") do
		if not x:IsA("BasePart") then
			continue
		end
		local skala = tonumber(x:GetAttribute("Skala")) or 1
		local mesh = RupaBenda.ambil("jagung")
		if not mesh then
			return
		end
		local dasar = CFrame.new(x.Position.X, -0.1, x.Position.Z) * x.CFrame.Rotation
		mesh.Size *= skala
		mesh.CFrame = dasar * CFrame.new((mesh:GetAttribute("Tengah") :: Vector3) * skala)
		mesh.CastShadow = false
		sembunyikan(x)
		table.insert(tanaman, { mesh = mesh, posisi = x.Position })
		if #tanaman % 60 == 0 then
			task.wait()
		end
	end
	for _, d in workspace:GetDescendants() do
		if d.Name == "DaunJagung" then
			sembunyikan(d)
		end
	end
end

-- Ratusan rumput, retakan, dan jaring: hanya yang dekat yang dipasang di dunia.
local jauhDekat: { { mesh: MeshPart, posisi: Vector3, jarak: number } } = {}
local function saring()
	local wadah = Instance.new("Folder")
	wadah.Name = "BendaBlender"
	wadah.Parent = workspace
	local function atur(mesh: MeshPart, posisi: Vector3, mata: Vector3, jarak: number)
		local dekat = (posisi - mata).Magnitude < jarak
		if dekat ~= (mesh.Parent ~= nil) then
			mesh.Parent = if dekat then wadah else nil
		end
	end
	while true do
		local kamera = workspace.CurrentCamera
		local mata = if kamera then kamera.CFrame.Position else Vector3.zero
		local kali = JAUH[tostring(workspace:GetAttribute("Mutu"))] or 1
		for _, j in tanaman do
			atur(j.mesh, j.posisi, mata, JARAK_JAGUNG * kali)
		end
		for _, j in jauhDekat do
			atur(j.mesh, j.posisi, mata, j.jarak * kali)
		end
		task.wait(0.4)
	end
end

-- Papan tulis: part "Papan" tinggal kaca tak terlihat yang memuat tulisannya.
local function papanTulis(x: Instance)
	local papan = x:WaitForChild("Papan", 10)
	if papan and papan:IsA("BasePart") then
		if pasang("papan_tulis", papan.CFrame * CFrame.new(0, -5.1, 0.1), x) then
			for _, p in x:GetChildren() do
				if p.Name ~= "papan_tulis" then
					sembunyikan(p)
				end
			end
		end
	end
end

local function patung()
	for _, baju in CollectionService:GetTagged("Orangan") do
		if baju:IsA("BasePart") and baju.Parent then
			local alas = CFrame.new(baju.Position.X, -0.3, baju.Position.Z) * CFrame.Angles(0, math.pi, 0)
			if pasang("orangan", alas, workspace) then
				for _, d in baju.Parent:GetChildren() do
					if string.find(d.Name, "Orangan$") then
						sembunyikan(d)
					end
				end
			end
		end
	end
	for _, badan in CollectionService:GetTagged("Genset") do
		if badan:IsA("BasePart") and badan.Parent then
			local mesh = RupaBenda.ambil("genset")
			if mesh then
				local skala = 0.92
				mesh.Size *= skala
				mesh.CFrame = CFrame.new(31, 0.8, -71.5)
					* CFrame.Angles(0, math.pi, 0)
					* CFrame.new((mesh:GetAttribute("Tengah") :: Vector3) * skala)
				mesh.Parent = workspace
				for _, d in badan.Parent:GetChildren() do
					if string.find(d.Name, "Genset$") then
						sembunyikan(d)
					end
				end
			end
		end
	end
end

-- Benda yang letaknya ditulis tools/telantar.mjs: sepeda, sepatu, tas, pohon, tanaman rambat, puing.
local function model3D(x: Instance)
	local nama = x:GetAttribute("Nama3D") or x:GetAttribute("Nama")
	if type(nama) ~= "string" or not x:IsA("BasePart") then
		return
	end
	local mesh = if x:FindFirstChildWhichIsA("MeshPart") then nil else RupaBenda.ambil(nama)
	if not mesh then
		return -- tidak ada modelnya, atau sudah terpasang (sesajen yang dikembalikan di ronde baru)
	end
	local skala = tonumber(x:GetAttribute("Skala")) or 1
	local yaw = math.rad(tonumber(x:GetAttribute("Putar")) or 0)
	local rebah = math.rad(tonumber(x:GetAttribute("Rebah")) or 0)
	local miring = math.rad(tonumber(x:GetAttribute("Miring")) or 0)
	mesh.Size *= skala
	mesh.CFrame = CFrame.new(x.Position.X, tonumber(x:GetAttribute("Dasar")) or 0, x.Position.Z)
		* CFrame.Angles(0, yaw, 0)
		* CFrame.Angles(rebah, 0, miring)
		* CFrame.new((mesh:GetAttribute("Tengah") :: Vector3) * skala)
	mesh.CastShadow = BERBAYANG[nama] == true
	sembunyikan(x)
	if JARAK[nama] then
		table.insert(jauhDekat, { mesh = mesh, posisi = x.Position, jarak = JARAK[nama] })
	else
		-- Yang bisa diambil atau disamarkan ikut part-nya.
		mesh.Parent = if #CollectionService:GetTags(x) > 1 then x else workspace
	end
end

-- Daun pintu: mesh-nya selebar bukaannya dan ikut berputar di engsel yang dihitung server.
local function pintu(x: Instance)
	if not x:IsA("BasePart") then
		return
	end
	local mesh = RupaBenda.ambil("pintu")
	if not mesh then
		return
	end
	local sepanjangX = x.Size.X > x.Size.Z
	local skala = Vector3.new((if sepanjangX then x.Size.X else x.Size.Z) / 4, x.Size.Y / 7.5, 1)
	mesh.Size *= skala
	-- Engsel model di +X; daun yang membentang di Z diputar supaya engselnya di +Z.
	local putar = (if sepanjangX then 0 else -math.pi / 2)
		+ (if (tonumber(x:GetAttribute("Engsel")) or 1) < 0 then math.pi else 0)
	local geser = CFrame.new(0, -x.Size.Y / 2, 0)
		* CFrame.Angles(0, putar, 0)
		* CFrame.new((mesh:GetAttribute("Tengah") :: Vector3) * skala)
	local function ikuti()
		mesh.CFrame = x.CFrame * geser
	end
	x:GetPropertyChangedSignal("CFrame"):Connect(ikuti)
	ikuti()
	mesh.CastShadow = true
	mesh.Parent = x
	sembunyikan(x)
end

-- Nama semua model di place ini, untuk layar pemuatan.
function RupaBenda.daftar(): { string }
	local nama: { [string]: boolean } = {}
	for _, tempat in { "ModelBlender", "PratinjauModel" } do
		local folder = ReplicatedStorage:FindFirstChild(tempat)
		for _, x in if folder then folder:GetChildren() else {} do
			nama[x.Name] = true
		end
	end
	local urut = {}
	for n in nama do
		table.insert(urut, n)
	end
	return urut
end

-- Pohon part di depan sekolah diganti model yang sama.
local function pohonLama()
	local mesh = RupaBenda.ambil("pohon")
	if not mesh then
		return
	end
	mesh.CFrame = CFrame.new(16, 0, 15.5) * CFrame.Angles(0, 0.6, 0) * tengah(mesh)
	mesh.Parent = workspace
	for _, d in workspace:GetDescendants() do
		if d.Name == "Dahan" or d.Name == "BatangPohon" or d.Name == "AkarPohon" then
			sembunyikan(d)
		end
	end
end

-- Senter di tangan pemain lain, supaya terlihat siapa yang memegang cahaya.
local function senterTeman()
	local punya: { [Player]: MeshPart } = {}
	Players.PlayerRemoving:Connect(function(p)
		if punya[p] then
			punya[p]:Destroy()
			punya[p] = nil
		end
	end)
	RunService.PreRender:Connect(function()
		for _, p in Players:GetPlayers() do
			local badan = p ~= Players.LocalPlayer and p.Character
			local tangan = badan and badan:FindFirstChild("RightHand")
			local akar = badan and badan:FindFirstChild("HumanoidRootPart")
			if tangan and akar and tangan:IsA("BasePart") and akar:IsA("BasePart") then
				local mesh = punya[p] or RupaBenda.ambil("senter")
				if not mesh then
					return
				end
				punya[p] = mesh
				mesh.CFrame = (akar.CFrame.Rotation + tangan.Position) * tengah(mesh)
				mesh.Parent = workspace
			end
		end
	end)
end

function RupaBenda.mulai()
	local function tiap(tag: string, fungsi: (Instance) -> ())
		CollectionService:GetInstanceAddedSignal(tag):Connect(fungsi)
		for _, x in CollectionService:GetTagged(tag) do
			task.spawn(fungsi, x)
		end
	end
	tiap("Bangku", bangku)
	tiap("TempatSembunyi", lemari)
	tiap("Benda", benda)
	tiap("Baterai", benda)
	tiap("Model3D", model3D)
	tiap("PapanDenah", papanTulis)
	tiap("Pintu", pintu)
	task.spawn(saring)
	task.spawn(pohonLama)
	task.spawn(peti)
	task.spawn(lonceng)
	task.spawn(perabot)
	task.spawn(patung)
	task.spawn(kebun)
	task.spawn(senterTeman)
end

return RupaBenda
