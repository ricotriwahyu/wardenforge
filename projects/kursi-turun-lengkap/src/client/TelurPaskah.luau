--!strict
--[[
	Yang lucu di sela yang seram: tuyul berlari di ujung lorong, murid yang mengintip dari balik tembok lalu hilang
	begitu dilihat, pocong yang melompat dan tersandung. Hanya gambar di klien yang bersangkutan; dipicu Sutradara
	lewat katalog Config.Adegan, jadi tidak pernah muncul saat dikejar.
]]

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local Hantu = script.Parent:WaitForChild("Hantu")
local AdeganTakut = require(Hantu:WaitForChild("AdeganTakut"))
local SuasanaHantu = require(Hantu:WaitForChild("Suasana"))
local RupaBenda = require(script.Parent:WaitForChild("RupaBenda"))
local Langit = require(script.Parent:WaitForChild("Langit"))
local Sosok = require(script.Parent:WaitForChild("Sosok"))

local TelurPaskah = {}

local DATAR = Vector3.new(1, 0, 1)
local BELAKANG = -82 -- di belakang gedung sayap: kebun jagung dan rumpun pisangnya
local lapor: (id: string) -> () = function() end

local function diLayar(di: Vector3): boolean
	local _, tampak = workspace.CurrentCamera:WorldToViewportPoint(di)
	return tampak
end

local function kena(dari: Vector3, ke: Vector3): RaycastResult?
	return AdeganTakut.sinar(dari, ke - dari)
end

-- Lantai di bawah titik itu, atau nil kalau tidak ada tempat berpijak.
local function lantai(di: Vector3): Vector3?
	local k = AdeganTakut.sinar(di + Vector3.new(0, 1, 0), Vector3.new(0, -9, 0))
	return if k and k.Normal.Y > 0.9 then k.Position else nil
end

-- Lintasan melintang jauh di depan mata yang kelihatan dari ujung ke ujung. Di luar lebar, di lorong selebar lorongnya.
local function lintasan(min: number, max: number): (Vector3?, Vector3?)
	local kamera = workspace.CurrentCamera
	local mata = kamera.CFrame.Position
	local arah = kamera.CFrame.LookVector * DATAR
	if arah.Magnitude < 0.5 then
		return nil, nil
	end
	arah = arah.Unit
	local samping = Vector3.new(-arah.Z, 0, arah.X)
	for jarak = max, min, -6 do
		for _, lebar in { 10, 6, 3 } do
			local tengah = mata + arah * jarak
			local a, b = tengah - samping * lebar, tengah + samping * lebar
			if not kena(mata, a) and not kena(mata, b) and not kena(mata, tengah) and not kena(a, b) then
				local la, lb = lantai(a), lantai(b)
				if la and lb and math.abs(la.Y - lb.Y) < 0.8 then
					if math.random() < 0.5 then
						return lb, la
					end
					return la, lb
				end
			end
		end
	end
	return nil, nil
end

-- Cahaya samar yang ikut badannya: di ujung lorong yang gelap ia harus tetap terbaca.
local function samar(induk: BasePart)
	local titik = Instance.new("Attachment")
	titik.Position = Vector3.new(0, 1, -2.2)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness = Color3.fromRGB(190, 206, 214), 7, 1.1
	l:AddTag("LampuPenting")
	l.Parent = titik
	titik.Parent = induk
end

-- Bagian badan yang letaknya diatur tiap frame: { mesh, engsel di badan, engsel di model }.
type Anggota = { mesh: MeshPart, engsel: CFrame, tengah: CFrame }
local function anggota(nama: string, engsel: CFrame, induk: Instance): Anggota?
	local mesh = RupaBenda.ambil(nama)
	if not mesh then
		return nil
	end
	mesh.Parent = induk
	return { mesh = mesh, engsel = engsel, tengah = CFrame.new(mesh:GetAttribute("Tengah") :: Vector3) }
end

-- `langkah(t, dt)` mengembalikan false kalau selesai. Dipanggil tiap frame sampai itu.
local function putar(langkah: (t: number, dt: number) -> boolean, selesai: () -> ())
	local mulai = os.clock()
	local sambungan: RBXScriptConnection
	sambungan = RunService.PreRender:Connect(function(dt)
		if not langkah(os.clock() - mulai, dt) then
			sambungan:Disconnect()
			selesai()
		end
	end)
end

-- Tuyul di dalam `induk`. Fungsinya menaruh badannya: ayunan kaki dan angkatan tangan dalam radian.
function TelurPaskah.buatTuyul(
	induk: Instance
): ((letak: CFrame, kaki: number, tangan: number, ayunTangan: number?) -> ())?
	local badan = anggota("tuyul_badan", CFrame.identity, induk)
	local tubuh: { { a: Anggota, arah: number, tangan: boolean } } = {}
	for _, s in { -1, 1 } do
		local kaki = anggota("tuyul_kaki", CFrame.new(0.21 * s, 0.93, 0), induk)
		local tangan = anggota("tuyul_tangan", CFrame.new(0.4 * s, 1.6, 0) * CFrame.Angles(0, 0, 0.35 * s), induk)
		if not kaki or not tangan then
			return nil
		end
		table.insert(tubuh, { a = kaki, arah = s, tangan = false })
		table.insert(tubuh, { a = tangan, arah = -s, tangan = true })
	end
	if not badan then
		return nil
	end
	samar(badan.mesh)
	return function(letak, kaki, tangan, ayunTangan)
		badan.mesh.CFrame = letak * badan.tengah
		for _, x in tubuh do
			local sudut = if x.tangan then tangan + (ayunTangan or 0) * x.arah else kaki * x.arah
			x.a.mesh.CFrame = letak * x.a.engsel * CFrame.Angles(sudut, 0, 0) * x.a.tengah
		end
	end
end

function TelurPaskah.tuyul(): boolean
	local a, b = lintasan(26, 56)
	if not a or not b then
		return false
	end
	local m = Instance.new("Model")
	m.Name = "Tuyul"
	local pose = TelurPaskah.buatTuyul(m)
	if not pose then
		return false
	end
	m.Parent = workspace
	local jalan, arah = (b - a).Magnitude, (b - a).Unit
	local jauh, berhenti, sudahLihat = 0, 0, false
	SuasanaHantu.bunyi("cekikik", a + Vector3.new(0, 2, 0))
	putar(function(t, dt)
		-- Di tengah jalan ia sadar sedang dilihat: berhenti, menoleh, lalu kabur lebih cepat.
		if not sudahLihat and jauh > jalan * 0.45 then
			if diLayar(a + arah * jauh) then
				task.delay(2, lapor, "tuyul")
			end
			sudahLihat, berhenti = true, 0.75
		end
		local lari = berhenti <= 0
		berhenti -= dt
		if lari then
			jauh += dt * (if sudahLihat then 17 else 11)
		end
		local di = a + arah * jauh
		local fase = jauh * 1.9
		local letak: CFrame
		if lari then
			letak = CFrame.lookAt(di, di + arah)
				* CFrame.new(0, math.abs(math.sin(fase)) * 0.16, 0)
				* CFrame.Angles(-0.2, 0, math.sin(fase) * 0.1)
		else
			local mata = workspace.CurrentCamera.CFrame.Position
			letak = CFrame.lookAt(di, Vector3.new(mata.X, di.Y, mata.Z)) * CFrame.Angles(0, 0, math.sin(t * 9) * 0.08)
		end
		local ayun = if lari then math.sin(fase) else 0
		-- Saat menoleh, kedua tangannya di atas kepala seperti orang tertangkap basah.
		pose(letak, ayun, if lari then 0 else 2.7, ayun * 1.3)
		return jauh < jalan
	end, function()
		m:Destroy()
	end)
	return true
end

-- Tepi tembok yang terlihat: di satu sudut pandang sinar mengenai tembok dekat, sedikit di sebelahnya jauh lebih jauh.
local function pojok(): (Vector3?, Vector3?)
	local kamera = workspace.CurrentCamera
	local mata = kamera.CFrame.Position
	local arah = kamera.CFrame.LookVector * DATAR
	if arah.Magnitude < 0.5 then
		return nil, nil
	end
	arah = arah.Unit
	local calon: { { Vector3 } } = {}
	local lalu: number? = nil
	for i = -30, 30 do
		local sinar = (CFrame.Angles(0, math.rad(i * 1.2), 0) * arah) * 70
		local k = AdeganTakut.sinar(mata, sinar)
		local d = if k then k.Distance else 70
		if lalu and math.abs(d - lalu) > 9 then
			local dekat = math.min(d, lalu)
			-- Tidak tepat di tengah pandangan: yang mengintip selalu di pinggir mata.
			if dekat > 11 and dekat < 38 and math.abs(i) > 6 then
				local kiri = if d < lalu then 1 else -1 -- ke arah temboknya
				local satuan = sinar.Unit
				table.insert(calon, {
					mata + satuan * (dekat + 1.1),
					Vector3.new(-satuan.Z, 0, satuan.X) * -kiri,
				})
			end
		end
		lalu = d
	end
	if #calon == 0 then
		return nil, nil
	end
	local c = calon[math.random(#calon)]
	return lantai(c[1]), c[2]
end

function TelurPaskah.intip(): boolean
	local di, tembok = pojok()
	if not di or not tembok then
		return false
	end
	local mata = workspace.CurrentCamera.CFrame.Position
	local dasar = CFrame.lookAt(di, Vector3.new(mata.X, di.Y, mata.Z))
	local m, kepala = Sosok.buat(dasar)
	if not m or not kepala then
		return false
	end
	local muka = kepala:FindFirstChildWhichIsA("BasePart")
	if muka then
		samar(muka)
	end
	m.Parent = workspace
	local keluar, dilihat = 0, 0
	local pergi = false
	putar(function(t, dt)
		local kamera = workspace.CurrentCamera
		local ke = di + Vector3.new(0, 3.4, 0) - kamera.CFrame.Position
		if ke.Unit:Dot(kamera.CFrame.LookVector) > 0.965 then
			dilihat += dt
		end
		-- Begitu matanya bertemu, ia menarik kepalanya masuk.
		if not pergi and (dilihat > 0.45 or ke.Magnitude < 9 or t > 14) then
			pergi = true
			if dilihat > 0.45 then
				SuasanaHantu.bunyi("bisik", di + Vector3.new(0, 3, 0))
				task.delay(1, lapor, "intip")
			end
		end
		keluar = math.clamp(keluar + dt * (if pergi then -5 else 0.9), 0, 1)
		m:PivotTo(
			dasar
				* CFrame.new(dasar:VectorToObjectSpace(tembok) * (1.25 - 0.95 * keluar))
				* CFrame.Angles(0, 0, (if dasar.RightVector:Dot(tembok) > 0 then 1 else -1) * 0.16 * keluar)
		)
		return not (pergi and keluar <= 0) and m.Parent ~= nil
	end, function()
		m:Destroy()
	end)
	return true
end

function TelurPaskah.pocong(): boolean
	local a, b = lintasan(24, 50)
	local mesh = a and RupaBenda.ambil("pocong")
	if not a or not b or not mesh then
		return false
	end
	local tengah = CFrame.new(mesh:GetAttribute("Tengah") :: Vector3)
	mesh.CastShadow = true
	samar(mesh)
	mesh.Parent = workspace
	local mata = workspace.CurrentCamera.CFrame.Position
	local jalan = (b - a).Magnitude
	local lompatan = math.max(2, math.floor(jalan / 3))
	local LAMA, JATUH = 0.62, 0.55
	local terakhir = -1
	putar(function(t)
		local n = math.floor(t / LAMA)
		if n < lompatan then
			local u = (t % LAMA) / LAMA
			local maju = math.clamp((u - 0.2) / 0.6, 0, 1)
			local di = a:Lerp(b, (n + maju) / lompatan) + Vector3.new(0, math.sin(maju * math.pi) * 1.3, 0)
			if n ~= terakhir then
				terakhir = n
				SuasanaHantu.bunyi("jatuhKayu", di, 0.35)
			end
			-- Badannya menghadap kita, melompat menyamping.
			mesh.CFrame = CFrame.lookAt(di, Vector3.new(mata.X, di.Y, mata.Z)) * tengah
			return true
		end
		-- Lompatan terakhir tersandung kainnya sendiri: rebah ke depan, diam malu, hilang.
		local u = math.clamp((t - lompatan * LAMA) / JATUH, 0, 1)
		mesh.CFrame = CFrame.lookAt(b, Vector3.new(mata.X, b.Y, mata.Z))
			* CFrame.new(0, 0.35 * u, 0)
			* CFrame.Angles(-math.pi / 2 * u * u, 0, 0)
			* tengah
		if u >= 1 and terakhir < 1000 then
			terakhir = 1000
			SuasanaHantu.bunyi("jatuhKayu", b)
			if diLayar(b) then
				task.delay(1, lapor, "pocong")
			end
		end
		return t < lompatan * LAMA + JATUH + 1.1
	end, function()
		mesh:Destroy()
	end)
	return true
end

--[[
	Pocong di kebun pisang belakang: berdiri diam di samping batangnya, menghadap siapa pun yang melihat.
	Didekati, ia sudah tidak ada. Tidak pernah bergerak selama dilihat; itu yang membuatnya tidak enak.
]]
local JARAK_PISANG = { 26, 80 }
local HILANG = 15
local berdiri = false
function TelurPaskah.pisang(): boolean
	local mata = workspace.CurrentCamera.CFrame.Position
	local calon: { Vector3 } = {}
	for _, x in CollectionService:GetTagged("Model3D") do
		if x:IsA("BasePart") and x:GetAttribute("Nama") == "pisang" and x.Position.Z < BELAKANG then
			local d = ((x.Position - mata) * DATAR).Magnitude
			if d > JARAK_PISANG[1] and d < JARAK_PISANG[2] then
				table.insert(calon, x.Position)
			end
		end
	end
	if berdiri or #calon == 0 then
		return false
	end
	local pohon = calon[math.random(#calon)]
	local menghadap = ((mata - pohon) * DATAR).Unit
	-- Setengah tertutup batangnya, sedikit lebih dekat ke pemain.
	local di = pohon
		+ menghadap * 0.9
		+ Vector3.new(-menghadap.Z, 0, menghadap.X) * (if math.random() < 0.5 then 1.7 else -1.7)
	local alas = lantai(Vector3.new(di.X, 3, di.Z))
	local mesh = alas and RupaBenda.ambil("pocong")
	if not alas or not mesh or kena(mata, alas + Vector3.new(0, 4, 0)) then
		return false
	end
	berdiri = true
	local geser = CFrame.new(mesh:GetAttribute("Tengah") :: Vector3)
	mesh.CastShadow = true
	samar(mesh)
	mesh.Parent = workspace
	local terlihat = false
	putar(function(t)
		local kini = workspace.CurrentCamera.CFrame.Position
		local jauh = ((kini - alas) * DATAR).Magnitude
		terlihat = terlihat or diLayar(alas + Vector3.new(0, 4, 0))
		-- Hanya berputar menghadap saat tidak ada di layar.
		if t < 0.1 or not diLayar(alas + Vector3.new(0, 3, 0)) then
			mesh.CFrame = CFrame.lookAt(alas, Vector3.new(kini.X, alas.Y, kini.Z)) * geser
		end
		if jauh < HILANG then
			SuasanaHantu.bunyi("semak", alas + Vector3.new(0, 2, 0))
			SuasanaHantu.bunyi("bisik", alas + Vector3.new(0, 4, 0))
			RupaBenda.goyang(alas)
			if terlihat then
				task.delay(1.2, lapor, "pisang")
			end
			return false
		end
		return t < 45 and jauh < 110
	end, function()
		berdiri = false
		mesh:Destroy()
	end)
	return true
end

function TelurPaskah.mulai(saatTerlihat: (id: string) -> ())
	lapor = saatTerlihat
	Langit.mulai(saatTerlihat)
	task.spawn(function()
		while true do
			task.wait(math.random(20, 45))
			if
				workspace:GetAttribute("Fase") ~= "lobi"
				and workspace.CurrentCamera.CameraType ~= Enum.CameraType.Scriptable
			then
				TelurPaskah.pisang()
			end
		end
	end)
	AdeganTakut.tambah("tuyul", TelurPaskah.tuyul)
	AdeganTakut.tambah("intip", TelurPaskah.intip)
	AdeganTakut.tambah("pocong", TelurPaskah.pocong)
end

return TelurPaskah
