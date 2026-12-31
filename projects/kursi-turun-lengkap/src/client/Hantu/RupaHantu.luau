--!strict
--[[
	Tubuh hantu wanita (models/hantu_*.py) untuk setiap model bertag RupaHantu. Rig R15 di bawahnya tetap
	yang berjalan, dilihat server, dan ditabrak; di layar ia disembunyikan dan digantikan mesh ini.
	Tanpa modelnya, rig itu sendiri yang tampil, jadi game tetap bisa dimainkan.
	Geraknya dari Gerak.luau; di sini hanya memindahkan sudutnya ke tulang.

	RupaHantu.mulai()        sekali
	RupaHantu.terkam(detik)  jumpscare; kembali setelah selesai
]]

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local Gerak = require(script.Parent.Gerak)
local ModelBlender = require(script.Parent.ModelBlender)
local Suasana = require(script.Parent.Suasana)
local Tenang = require(script.Parent.Parent:WaitForChild("Tenang"))
local Terkam = require(script.Parent.Terkam)
local Tetes = require(script.Parent.Tetes)

local RupaHantu = {}

local TAG = "RupaHantu"
local MUKA_BIASA, MUKA_TERKAM = "hantu_muka", "hantu_terkam"
local BADAN = { "hantu_tubuh", "hantu_rambut", "hantu_kanan", "hantu_kiri" }

-- Titik di ruang model (lantai Y 0, menghadap -Z). PINGGUL, DADA, dan bahu sama dengan tulang di _hantu.py.
local PINGGUL = Vector3.new(0, 3.2, 0.17)
local DADA = Vector3.new(0, 3.9, 0.19)
local LEHER = Vector3.new(0, 5.2, -0.28)
local WAJAH = Vector3.new(0, 5.5, -0.85)
local DAGU = Vector3.new(0, 5.16, -0.78)
local MATA = Vector3.new(-0.146, 5.772, -0.765)
local BAHU = { N = Vector3.new(0.42, 4.5, 0.05), K = Vector3.new(-0.42, 4.5, 0.05) }

-- Sendi Gerak -> tulang, per bagian. Pinggul dan dada juga menggeser bagian lain, jadi dihitung terpisah.
local TULANG: { [string]: { [string]: string } } = {
	hantu_tubuh = {
		pinggul = "pinggul",
		dada = "dada",
		leher = "leher",
		rokD = "rokD",
		rokD2 = "rokD2",
		rokB = "rokB",
		rokB2 = "rokB2",
		rokN = "rokN",
		rokN2 = "rokN2",
		rokK = "rokK",
		rokK2 = "rokK2",
	},
	hantu_kanan = { bawah = "sikuN", tangan = "tanganN", jari = "jariN", jariUjung = "jariUjungN" },
	hantu_kiri = { bawah = "sikuK", tangan = "tanganK", jari = "jariK", jariUjung = "jariUjungK" },
	hantu_rambut = {
		rambutB = "rambutB",
		rambutB2 = "rambutB2",
		rambutN = "rambutN",
		rambutN2 = "rambutN2",
		rambutK = "rambutK",
		rambutK2 = "rambutK2",
	},
	hantu_muka = { rahang = "rahang" },
}

local SELA_RATAP = { 13, 22 }
local UCAPAN: { [string]: { string } } = {
	nangis = { "nangis1", "nangis2" },
	terkikik = { "kikik1", "kikik2" },
	tawa = { "tawa1", "tawa2" },
}

type Engsel = { bone: Bone, sendi: string, diam: CFrame }
type Bagian = { [string]: MeshPart }
type Rakitan = { part: Bagian, engsel: { Engsel } }
type Tubuh = {
	rakitan: Rakitan,
	kilat: Part,
	tetes: Tetes.Tetes,
	jari: { Bone },
	gerak: Gerak.Gerak,
	posisi: Vector3?,
	hadap: Vector3?,
	belok: number,
	ratapLagi: number,
	mengejar: boolean,
	rasa: string?,
	rasaKe: number,
	ucapKe: number, -- rekaman keberapa dalam perasaan ini
	ucap: AudioPlayer?,
	ukur: AudioAnalyzer?,
	puncak: number,
	paruh: number, -- setengah siklus langkah terakhir
	desirLagi: number,
	intip: number, -- 0..1, seberapa jauh ia sudah membungkuk ke celah
}

local function acak(): number
	return math.random()
end

local siap = false
local menerkam = false
local tubuh: { [Model]: Tubuh } = {}

-- Tulang hasil unggahan bisa punya sumbu sendiri. `diam` = arahnya di ruang mesh, supaya sudutnya tetap berarti sama.
local function engselDi(part: MeshPart, daftar: { [string]: string }): { Engsel }
	local hasil = {}
	local function telusur(induk: Instance, putar: CFrame)
		for _, b in induk:GetChildren() do
			if b:IsA("Bone") then
				local kini = putar * b.CFrame.Rotation
				if daftar[b.Name] then
					table.insert(hasil, { bone = b, sendi = daftar[b.Name], diam = kini })
				end
				telusur(b, kini)
			end
		end
	end
	telusur(part, CFrame.identity)
	return hasil
end

local function rakit(muka: string): Rakitan?
	local part: Bagian, engsel: { Engsel } = {}, {}
	for _, nama in { muka, table.unpack(BADAN) } do
		local p = ModelBlender.ambil(nama)
		if not p then
			return nil
		end
		part[nama] = p
		for _, e in engselDi(p, TULANG[nama] or {}) do
			table.insert(engsel, e)
		end
	end
	return { part = part, engsel = engsel }
end

local function putarDi(titik: Vector3, putar: CFrame): CFrame
	return CFrame.new(titik) * putar * CFrame.new(-titik)
end

local function sudut(s: Gerak.Sudut): CFrame
	return CFrame.Angles(s.x, s.y, s.z)
end

local function pasang(r: Rakitan, lantai: CFrame, pose: Gerak.Pose): CFrame
	for _, e in r.engsel do
		e.bone.Transform = e.diam:Inverse() * sudut(pose[e.sendi]) * e.diam
	end
	-- Lengan dan kepala mesh terpisah: ikut dada persis seperti kulit di sekelilingnya.
	local dada = lantai * putarDi(PINGGUL, sudut(pose.pinggul)) * putarDi(DADA, sudut(pose.dada))
	local k = pose.kepala
	local kepala = dada * putarDi(LEHER, CFrame.Angles(k.x, k.y, 0) * CFrame.Angles(0, 0, k.z))
	local letak: { [string]: CFrame } = {
		hantu_tubuh = lantai,
		[MUKA_BIASA] = kepala,
		[MUKA_TERKAM] = kepala,
		hantu_rambut = kepala,
		hantu_kanan = dada * putarDi(BAHU.N, sudut(pose.bahuN)),
		hantu_kiri = dada * putarDi(BAHU.K, sudut(pose.bahuK)),
	}
	for nama, p in r.part do
		p.CFrame = letak[nama] * CFrame.new(p:GetAttribute("Tengah") :: Vector3)
	end
	return kepala
end

-- Setitik pantulan di matanya: dari ujung lorong yang gelap, itu yang pertama terlihat.
local function buatKilat(): Part
	local p = Instance.new("Part")
	p.Shape, p.Size = Enum.PartType.Ball, Vector3.one * 0.05
	p.Material, p.Color = Enum.Material.Neon, Color3.fromRGB(196, 202, 178)
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	-- Muka di celah lemari harus terbaca walau senternya padam.
	local pucat = Instance.new("PointLight")
	pucat.Name, pucat.Range, pucat.Brightness, pucat.Enabled = "Pucat", 7, 0, false
	pucat.Color = Color3.fromRGB(176, 196, 190)
	CollectionService:AddTag(pucat, "LampuPenting")
	pucat.Parent = p
	p.Parent = workspace
	return p
end

-- Membungkuk ke tempat orang bersembunyi: badan maju, mukanya turun setinggi mata, kepala miring pelan.
local function mengintip(t: Tubuh, model: Model, lantai: Vector3, pose: Gerak.Pose, dt: number): Vector3
	local ke = model:GetAttribute("IntipKe")
	local ada = typeof(ke) == "Vector3"
	t.intip += ((if ada then 1 else 0) - t.intip) * (1 - math.exp(-dt * (if ada then 1.6 else 4)))
	local n = t.intip
	if n < 0.01 then
		return lantai
	end
	local ayun = math.sin(os.clock() * 0.9)
	pose.dada = { x = pose.dada.x - 0.3 * n, y = pose.dada.y, z = pose.dada.z }
	pose.kepala =
		{ x = pose.kepala.x + 0.26 * n, y = pose.kepala.y * (1 - n), z = pose.kepala.z + (0.3 + 0.14 * ayun) * n }
	if typeof(ke) ~= "Vector3" then
		return lantai
	end
	local arah = (ke - lantai) * Vector3.new(1, 0, 1)
	local jauh = arah.Magnitude
	if jauh < 0.1 then
		return lantai
	end
	-- Mukanya sendiri sudah menjorok 1,3 stud ke depan; berhenti tepat di luar pintu lemari.
	local maju = math.clamp(jauh - 1.3 - 1.35, 0, 1.2)
	-- Kolong meja dan ranjang: ia berlutut, dan mukanya sampai ke lantai.
	local turun = math.clamp(lantai.Y + 5.65 - ke.Y, 0, 3.4)
	local bungkuk = math.max(0, turun - 1.3) / 2.1
	pose.dada = { x = pose.dada.x - 0.75 * bungkuk * n, y = pose.dada.y, z = pose.dada.z }
	pose.kepala = { x = pose.kepala.x + 0.6 * bungkuk * n, y = pose.kepala.y, z = pose.kepala.z }
	return lantai + arah.Unit * maju * n - Vector3.new(0, turun * n, 0)
end

local function buat(model: Model): Tubuh?
	local r = rakit(MUKA_BIASA)
	if not r then
		return nil
	end
	-- Bagian avatarnya datang menyusul dari server satu per satu; yang telat pun harus ikut hilang, atau kaki
	-- dan dada kotaknya berdiri kaku di dalam gaunnya.
	local function hilangkan(d: Instance)
		if d:IsA("BasePart") or d:IsA("Decal") then
			d.LocalTransparencyModifier = 1
		end
	end
	model.DescendantAdded:Connect(hilangkan)
	for _, d in model:GetDescendants() do
		hilangkan(d)
	end
	for _, p in r.part do
		p.Parent = workspace
	end
	local jari = {}
	for _, e in r.engsel do
		if e.sendi == "jariUjungN" or e.sendi == "jariUjungK" then
			table.insert(jari, e.bone)
		end
	end
	local t: Tubuh = {
		rakitan = r,
		tetes = Tetes.new(),
		jari = jari,
		kilat = buatKilat(),
		gerak = Gerak.new(acak),
		belok = 0,
		ratapLagi = os.clock() + 3,
		mengejar = false,
		rasaKe = 0,
		ucapKe = 0,
		puncak = 0.05,
		intip = 0,
		paruh = 0,
		desirLagi = 0,
	}
	tubuh[model] = t
	model.AncestryChanged:Connect(function()
		if not model:IsDescendantOf(workspace) and tubuh[model] then
			for _, p in t.rakitan.part do
				p:Destroy()
			end
			t.kilat:Destroy()
			tubuh[model] = nil
		end
	end)
	return t
end

-- Tangisnya putus begitu perasaannya berubah: yang membuat takut adalah sunyi sesudahnya.
local function diamkan(t: Tubuh)
	if t.ucap then
		t.ucap:Stop()
	end
	t.ucap, t.ukur = nil, nil
end

local function ucapkan(t: Tubuh, akar: BasePart, nama: string)
	local p = Suasana.bunyi(nama, akar)
	local ukur = Instance.new("AudioAnalyzer")
	ukur.SpectrumEnabled = false
	ukur.Parent = p
	local kawat = Instance.new("Wire")
	kawat.SourceInstance, kawat.TargetInstance = p, ukur
	kawat.Parent = p
	t.ucap, t.ukur, t.puncak = p, ukur, 0.05
	p.Ended:Once(function()
		if t.ucap == p then
			t.ucap, t.ukur = nil, nil
		end
	end)
end

local function suara(model: Model, akar: BasePart, t: Tubuh, now: number)
	local state = model:GetAttribute("State")
	if state == nil then
		return -- salinan untuk trailer dan penampakan diam saja
	end
	local rasa = model:GetAttribute("Rasa")
	local ke = model:GetAttribute("RasaKe")
	local daftar = if type(rasa) == "string" then UCAPAN[rasa] else nil
	local mengejar = state == "kejar"
	if daftar and type(ke) == "number" then
		-- Rekaman dipilih dari urutan server, jadi semua pemain mendengar yang sama.
		if ke ~= t.rasaKe then
			diamkan(t)
			t.rasaKe, t.ucapKe = ke, 0
		end
		if not t.ucap and (t.ucapKe == 0 or rasa == "nangis") then
			ucapkan(t, akar, daftar[(ke + t.ucapKe) % #daftar + 1])
			t.ucapKe += 1
		end
		t.ratapLagi = now + 6
	else
		if t.ucap and rasa == "tenang" and t.rasa == "nangis" then
			diamkan(t)
		end
		if mengejar and not t.mengejar then
			Suasana.bunyi("jeritJauh", akar)
		elseif now > t.ratapLagi and not mengejar then
			t.ratapLagi = now + math.random(SELA_RATAP[1], SELA_RATAP[2])
			Suasana.bunyi("ratap", akar)
		end
	end
	t.rasa = if type(rasa) == "string" then rasa else nil
	t.mengejar = mengejar
end

-- 0..1 dibanding puncak rekaman itu sendiri, supaya rekaman pelan pun menggerakkan rahangnya.
local function kerasUcapan(t: Tubuh, dt: number): number?
	local ukur = t.ukur
	if not ukur then
		return nil
	end
	local kini = ukur.PeakLevel
	t.puncak = math.max(t.puncak * math.exp(-dt * 0.25), kini, 0.02)
	return kini / t.puncak
end

-- Merayap: sendinya berderak tiap tangan menapak. Melayang: tidak ada langkah, hanya napas yang mendekat.
local function bunyiGerak(akar: BasePart, t: Tubuh, laju: number, now: number)
	local g = t.gerak
	local paruh = math.floor(g.fase * 2)
	if math.max(g.gaya.rangkak, g.gaya.tiarap) > 0.6 then
		if paruh ~= t.paruh and laju > 2 then
			Suasana.bunyi("ranting", akar, 0.4)
		end
	elseif g.gaya.terbang > 0.6 and now > t.desirLagi then
		t.desirLagi = now + 2.4
		Suasana.bunyi("bisik", akar, 1.3)
	end
	t.paruh = paruh
end

local function langkah(model: Model, akar: BasePart, t: Tubuh, dt: number)
	local now = os.clock()
	local kini = akar.Position
	local geser = if t.posisi then (kini - t.posisi) * Vector3.new(1, 0, 1) else Vector3.zero
	t.posisi = kini
	local laju = if geser.Magnitude > 6 or dt <= 0 then 0 else geser.Magnitude / dt
	suara(model, akar, t, now)

	-- Badan tidak berputar seketika di tikungan; putarannya yang mengibaskan rambut dan rok.
	local arah = (akar.CFrame.LookVector * Vector3.new(1, 0, 1)).Unit
	local diintip = model:GetAttribute("IntipKe")
	if typeof(diintip) == "Vector3" then
		local ke = (diintip - kini) * Vector3.new(1, 0, 1)
		arah = if ke.Magnitude > 0.3 then ke.Unit else arah
	end
	local lama = t.hadap or arah
	local hadap = lama:Lerp(arah, 1 - math.exp(-dt * 9))
	hadap = if hadap.Magnitude > 0.05 then hadap.Unit else arah
	t.hadap = hadap
	local putar = if dt > 0 then lama:Angle(hadap, Vector3.yAxis) / dt else 0
	t.belok += (putar - t.belok) * (1 - math.exp(-dt * 8))

	local toleh = 0
	local tatap = model:GetAttribute("Tatap")
	if typeof(tatap) == "Vector3" then
		local lokal = CFrame.lookAlong(kini, hadap):PointToObjectSpace(tatap)
		toleh = math.clamp(math.atan2(-lokal.X, -lokal.Z), -1.35, 1.35)
	end
	local pose = t.gerak:langkah(dt, {
		laju = laju,
		belok = t.belok,
		toleh = toleh,
		state = model:GetAttribute("State") :: string?,
		rasa = t.rasa,
		gaya = model:GetAttribute("Gaya") :: string?,
		irama = model:GetAttribute("Irama") :: number?,
		suara = kerasUcapan(t, dt),
	})

	local humanoid = model:FindFirstChildWhichIsA("Humanoid")
	local kaki = akar.Size.Y / 2 + (if humanoid then humanoid.HipHeight else 2)
	local lantai = kini - Vector3.new(0, kaki - 0.06 - t.gerak.naik, 0)
	lantai = mengintip(t, model, lantai, pose, dt)
	local g = t.gerak
	-- Rebah di pinggul: gaunnya menyapu lantai di belakang. Mundur sedikit supaya mukanya tidak menembus tembok.
	local geserBadan = hadap * (g.maju - 0.9 * math.min(g.rebah, 1)) + hadap:Cross(Vector3.yAxis) * g.samping
	local letak = CFrame.lookAlong(lantai - Vector3.new(0, g.turun, 0) + geserBadan, hadap)
		* putarDi(PINGGUL, CFrame.Angles(-g.rebah, 0, g.oleng))
	local kepala = pasang(t.rakitan, letak, pose)
	bunyiGerak(akar, t, laju, now)
	if not menerkam and model:GetAttribute("State") ~= nil then
		-- Menetes dari ujung jari dan dagunya; waktu mengejar, lebih deras.
		local sumber = { kepala * DAGU }
		for _, b in t.jari do
			table.insert(sumber, b.TransformedWorldCFrame.Position)
		end
		t.tetes:langkah(now, sumber, if t.mengejar or t.intip > 0.3 then 2.2 else 1, model)
	end
	local pucat = t.kilat:FindFirstChild("Pucat") :: PointLight
	pucat.Enabled, pucat.Brightness = t.intip > 0.05 and not menerkam, 2.6 * t.intip
	-- Saat menerkam ia ada di depan mata pemain, jadi tidak boleh sekaligus berdiri di lorong.
	for _, bagian in t.rakitan.part do
		bagian.LocalTransparencyModifier = if menerkam then 1 else 0
	end
	-- Lampunya sedikit di depan mukanya, bukan di dalam tengkorak.
	t.kilat.CFrame = kepala * CFrame.new(MATA) * CFrame.new(0, 0, -0.7 * t.intip)
	local jarak = (workspace.CurrentCamera.CFrame.Position - t.kilat.Position).Magnitude
	t.kilat.Transparency = if menerkam then 1 else math.clamp((16 - jarak) / 6, 0, 1)
end

function RupaHantu.mulai()
	task.spawn(function()
		-- Merakit pratinjau butuh waktu; lakukan sekarang, bukan saat hantunya muncul.
		siap = rakit(MUKA_BIASA) ~= nil
		ModelBlender.ambil(MUKA_TERKAM)
	end)
	RunService.PreRender:Connect(function(dt)
		if not siap then
			return
		end
		for _, model in CollectionService:GetTagged(TAG) do
			local akar = model:FindFirstChild("HumanoidRootPart")
			if model:IsA("Model") and model:IsDescendantOf(workspace) and akar and akar:IsA("BasePart") then
				local t = tubuh[model] or buat(model)
				if t then
					langkah(model, akar, t, dt)
				end
			end
		end
	end)
end

-- Mukanya, kalau ia sedang mengintip tempat di sekitar `mata`; kedua: 0..1, seberapa dekat ia sudah membungkuk.
function RupaHantu.pengintip(mata: Vector3): (Vector3?, number)
	for model, t in tubuh do
		local ke = model:GetAttribute("IntipKe")
		if typeof(ke) == "Vector3" and (ke - mata).Magnitude < 5 then
			return t.kilat.Position, t.intip
		end
	end
	return nil, 0
end

-- Cara matinya bergantian, jadi yang ketiga kali pun tetap tidak tahu akan melihat apa.
local CARA = { "terkam", "putar", "seret" }
local urutan = 0

function RupaHantu.terkam(detik: number, cara: string?)
	local ini = cara or CARA[urutan % #CARA + 1]
	urutan += 1
	-- Rahang yang copot disimpan untuk terkaman; memutar kepala justru lebih buruk dengan muka yang tenang.
	local r = if siap then rakit(if ini == "putar" then MUKA_BIASA else MUKA_TERKAM) else nil
	if r then
		for _, p in r.part do
			p.Parent = workspace
		end
	end
	menerkam = true
	local halus = if Tenang() then 0.35 else 1
	local pose = Gerak.new(acak).pose
	local function lengan(dekat: number, cakar: number)
		pose.bahuN = { x = 1.9 - 0.45 * dekat, y = 0.5 - 0.35 * dekat, z = 0 }
		pose.bahuK = { x = 1.8 - 0.4 * dekat, y = -0.5 + 0.35 * dekat, z = 0 }
		pose.sikuN = { x = 0.9 - 0.6 * dekat + cakar * 0.06, y = 0, z = 0 }
		pose.sikuK = { x = 0.8 - 0.5 * dekat - cakar * 0.06, y = 0, z = 0 }
		pose.jariN = { x = -0.35 + 0.8 * dekat + cakar * 0.12, y = 0, z = 0 }
		pose.jariK = { x = -0.35 + 0.8 * dekat - cakar * 0.12, y = 0, z = 0 }
		pose.jariUjungN, pose.jariUjungK = pose.jariN, pose.jariK
	end
	local function rambut(kibar: number, t: number)
		pose.rambutN = { x = kibar, y = 0, z = 0.7 * kibar + math.noise(t * 9, 1) * 0.3 }
		pose.rambutK = { x = kibar, y = 0, z = -0.7 * kibar + math.noise(t * 9, 5) * 0.3 }
		pose.rambutN2, pose.rambutK2 = pose.rambutN, pose.rambutK
	end
	local function letakkan(muka: CFrame)
		if r then
			pasang(r, muka * CFrame.new(-WAJAH), pose)
		end
	end
	if ini == "putar" then
		Terkam.putarKepala(function(muka, t, dekat)
			-- Diam, lalu kepalanya sendiri ikut miring mengikuti puntirannya.
			local miring = math.clamp((t - 0.75) / 0.5, 0, 1)
			pose.kepala = { x = 0.08, y = 0, z = 0.55 * miring }
			pose.rahang = { x = 0.1 + 0.35 * math.clamp((t - 1.25) / 0.2, 0, 1), y = 0, z = 0 }
			lengan(dekat, if t > 1.2 then math.sin(t * 30) else 0)
			rambut(0.08, t * 0.3)
			letakkan(muka)
		end)
	elseif ini == "seret" then
		Terkam.seret(function(muka, t, dekat)
			pose.kepala = { x = -0.2, y = math.noise(t * 7, 9) * 0.3, z = 0.35 * math.sin(t * 2.2) }
			lengan(1, math.sin(t * 9))
			rambut(0.3 * dekat, t)
			letakkan(muka)
		end)
	else
		Terkam.putar({
			detik = detik,
			pasang = function(muka, t, dekat)
				-- Lengan menyergap dari luar layar lalu menutup di kedua sisi muka pemain; jarinya terus mencakar.
				-- Tiga ketukan: menggeleng beringas, mendadak diam dan miring menatap, lalu menerjang dengan mulutnya.
				local h = halus
				local geleng = dekat * (1 - math.clamp((t - 0.34) / 0.22, 0, 1))
				local miring = math.clamp((t - 0.5) / 0.16, 0, 1) * (1 - math.clamp((t - 0.98) / 0.1, 0, 1))
				local terjang = math.clamp((t - 0.98) / 0.14, 0, 1) ^ 2
				local kedut = math.noise(t * 11, 3.4) * 0.16 * dekat * h
				pose.kepala = {
					x = 0.06 * geleng * math.sin(t * 61) * h + 0.22 * terjang,
					y = (0.4 * geleng * math.sin(t * 52) - 0.16 * miring) * h + kedut,
					z = (0.3 * geleng * math.sin(t * 44 + 1) + 0.5 * miring) * h + kedut,
				}
				pose.dada = { x = -0.12 * terjang, y = 0.1 * geleng * math.sin(t * 52 + 0.8) * h, z = 0 }
				lengan(dekat, math.sin(t * 26))
				rambut(0.35 * dekat + 0.3 * geleng + 0.4 * terjang, t * (1 + geleng))
				letakkan(muka * CFrame.new(0, 0.12 * terjang, -0.6 * terjang))
			end,
		})
	end
	menerkam = false
	if r then
		for _, p in r.part do
			p:Destroy()
		end
	end
end

return RupaHantu
