--!strict
--[[
	Badan monster: menjalankan perintah Otak lewat PathfindingService di server.
	Kepala digambar klien (client/KepalaMonster) dari atribut Tatap, karena pose sendi tidak direplikasi.
	Atribut di model: State, Gaya, Rasa, RasaKe, Sadar, Tatap, IntipKe (ada = sedang mengintip ke sana), InginGerak, Macet (jumlah kejadian), Jalur (hanya saat debug).
]]

local CollectionService = game:GetService("CollectionService")
local PathfindingService = game:GetService("PathfindingService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Gaya = require(script.Parent.Gaya)
local Macet = require(script.Parent.Macet)
local Otak = require(script.Parent.Otak)
local Rasa = require(script.Parent.Rasa)

export type Opsi = {
	model: Model,
	aturan: Otak.Aturan,
	titik: { Vector3 },
	sembunyi: { [string]: Vector3 },
	acak: () -> number,
	pemain: () -> { Otak.Pemain },
	bukaPintu: (BasePart) -> (),
	tangkap: (id: number, lewat: string?) -> (),
	-- Untuk aturan dengan waktuIntip. `intip` dipanggil saat mulai mengintip dan saat ia menjadi yakin.
	dalam: { [string]: Vector3 }?, -- mata orang di tiap tempat sembunyi: ke sanalah ia mengintip
	intip: ((id: number, tahu: boolean, hafal: number) -> ())?,
	tarik: ((id: number) -> ())?,
	berubah: ((Otak.State) -> ())?,
	gaya: Gaya.Aturan?, -- kosong = selalu berjalan
	rasa: Rasa.Aturan?, -- kosong = tidak pernah menangis atau tertawa
}

local Monster = {}
Monster.__index = Monster

export type Monster = typeof(setmetatable(
	{} :: {
		opsi: Opsi,
		otak: Otak.Otak,
		macet: Macet.Macet,
		rasa: Rasa.Perasaan?,
		gaya: Gaya.Gaya?,
		humanoid: Humanoid,
		akar: BasePart,
		suara: { Otak.Suara },
		perintah: Otak.Perintah?,
		jalur: { PathWaypoint },
		indeks: number,
		jalurUntuk: Vector3?,
		menghitung: boolean,
		hitungLagi: number,
		langsungLagi: number,
		tatap: Vector3,
		intip: string?,
		sisa: number,
		sambungan: { RBXScriptConnection },
		trek: { [string]: AnimationTrack },
		params: RaycastParams,
	},
	Monster
))

local TIK = 0.1
local PUTAR_KEPALA = 3.2 -- radian per detik
local LEHER = math.rad(75)
local ANIMASI: { [string]: string } = {
	diam = "rbxassetid://507766388",
	jalan = "rbxassetid://507777826",
	lari = "rbxassetid://507767714",
}

-- Saklar uji: workspace:SetAttribute("MonsterButa", true) untuk memeriksa map tanpa dikejar. Hanya di Studio.
local function buta(): boolean
	return RunService:IsStudio() and workspace:GetAttribute("MonsterButa") == true
end

local function datar(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

function Monster.new(opsi: Opsi): Monster
	local humanoid = opsi.model:FindFirstChildWhichIsA("Humanoid") :: Humanoid
	local akar = opsi.model:FindFirstChild("HumanoidRootPart") :: BasePart
	assert(humanoid and akar, "model monster butuh Humanoid dan HumanoidRootPart")
	local titik: { vector }, sembunyi: { [string]: vector } = opsi.titik :: any, opsi.sembunyi :: any
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local self: Monster = setmetatable(
		{
			opsi = opsi,
			otak = Otak.new(opsi.aturan, titik, sembunyi, opsi.acak),
			macet = Macet.new(),
			gaya = if opsi.gaya then Gaya.new(opsi.gaya, opsi.acak) else nil,
			rasa = if opsi.rasa then Rasa.new(opsi.rasa, opsi.acak) else nil,
			humanoid = humanoid,
			akar = akar,
			suara = {},
			perintah = nil,
			jalur = {},
			indeks = 1,
			jalurUntuk = nil,
			menghitung = false,
			hitungLagi = 0,
			langsungLagi = 0,
			tatap = akar.CFrame.LookVector,
			sisa = 0,
			sambungan = {},
			trek = {},
			params = params,
		} :: any,
		Monster
	)
	akar:SetNetworkOwner(nil)
	humanoid.BreakJointsOnDeath = false
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	local animator = humanoid:FindFirstChildWhichIsA("Animator") or Instance.new("Animator")
	animator.Parent = humanoid
	for nama, id in ANIMASI do
		local animasi = Instance.new("Animation")
		animasi.AnimationId = id
		local trek = animator:LoadAnimation(animasi)
		trek.Looped = true
		self.trek[nama] = trek
	end
	opsi.model:SetAttribute("Macet", 0)
	return self
end

-- Lari, pintu, benda jatuh. `keras` = jangkauannya dalam stud di ruang terbuka.
function Monster.dengar(self: Monster, posisi: Vector3, keras: number)
	table.insert(self.suara, { posisi = posisi :: any, keras = keras })
end

function Monster.lupakan(self: Monster, id: number, puasDi: Vector3?)
	self.otak:lupakan(id, os.clock(), puasDi :: any)
	if puasDi and self.rasa then
		self.rasa:tertangkap(os.clock())
	end
end

function Monster.lepas(self: Monster, id: number, posisi: Vector3)
	self.otak:lepas(id, posisi :: any, os.clock())
end

local function abaikanTokoh(self: Monster)
	local daftar: { Instance } = { self.opsi.model }
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(daftar, player.Character)
		end
	end
	self.params.FilterDescendantsInstances = daftar
end

local function tembus(self: Monster, dari: Vector3, ke: Vector3): boolean
	local hasil = workspace:Raycast(dari, ke - dari, self.params)
	return hasil == nil
end

local function hitungJalur(self: Monster, tujuan: Vector3)
	self.menghitung = true
	self.hitungLagi = os.clock() + 0.35
	task.spawn(function()
		local jalur = PathfindingService:CreatePath({
			AgentRadius = 1, -- jarak antarmeja 2,3 stud; lebih gemuk dari ini, lemari di kelas tidak pernah ia capai
			AgentHeight = 5,
			AgentCanJump = true,
			WaypointSpacing = 5,
		})
		local ok = pcall(function()
			jalur:ComputeAsync(self.akar.Position, tujuan)
		end)
		self.menghitung = false
		if not ok or jalur.Status ~= Enum.PathStatus.Success then
			self.jalur, self.jalurUntuk = {}, nil
			-- Berkeliling: titik yang terkunci langsung dilewati, supaya ia tidak berdiri bengong mencobanya satu-satu.
			local santai = self.otak.state == "patroli" or self.otak.state == "kembali"
			self.hitungLagi = os.clock() + (if santai then 0.1 else 0.8)
			self.otak:buntu(os.clock())
			return
		end
		self.jalur, self.indeks, self.jalurUntuk = jalur:GetWaypoints(), 2, tujuan
		if workspace:GetAttribute("DebugMonster") then
			local teks = {}
			for _, w in self.jalur do
				table.insert(teks, string.format("%.1f,%.1f,%.1f", w.Position.X, w.Position.Y, w.Position.Z))
			end
			self.opsi.model:SetAttribute("Jalur", table.concat(teks, ";"))
		end
	end)
end

-- Pintu tertutup di depan langkah: dibuka, bukan ditabrak. Pintu terkunci tidak pernah masuk jalurnya.
local function bukaDiDepan(self: Monster, arah: Vector3)
	local hasil = workspace:Raycast(self.akar.Position, arah * 4.5, self.params)
	local pintu = hasil and hasil.Instance
	if pintu and CollectionService:HasTag(pintu, "Pintu") and not pintu:GetAttribute("Terkunci") then
		self.opsi.bukaPintu(pintu :: BasePart)
	end
end

-- Dengan muka di balik telapak tangan, ia hanya melihat yang sangat dekat.
local function terlihatOleh(self: Monster): { Otak.Pemain }
	local daftar = self.opsi.pemain()
	local r = self.rasa
	if r and r.rasa == "nangis" then
		for _, p in daftar do
			p.tampak = (p.tampak or 1) * r.aturan.lihatSaatNangis
		end
	end
	return daftar
end

local function berpikir(self: Monster, dt: number)
	local now = os.clock()
	abaikanTokoh(self)
	local suara = if buta() then {} else self.suara
	self.suara = {}
	local perintah = self.otak:langkah({
		waktu = now,
		dt = dt,
		posisi = self.akar.Position :: any,
		arah = self.tatap :: any,
		pemain = if buta() then {} else terlihatOleh(self),
		suara = suara,
		tembus = function(a: vector, b: vector): boolean
			return tembus(self, a :: any, b :: any)
		end,
	})
	self.perintah = perintah
	local model = self.opsi.model
	local celah: Vector3? = nil
	if perintah.intip and self.opsi.dalam then
		for _, p in self.opsi.pemain() do
			if p.id == perintah.intip and p.sembunyi then
				celah = self.opsi.dalam[p.sembunyi]
			end
		end
		perintah.tatap = (celah :: any) or perintah.tatap
	end
	local r = self.rasa
	if r then
		-- UjiGaya untuk menonton jalannya, jadi tidak dipotong tangis.
		if r:langkah(now, perintah.state) == "nangis" and not workspace:GetAttribute("UjiGaya") then
			perintah.tujuan, perintah.tatap = nil, nil
		end
		model:SetAttribute("Rasa", r.rasa)
		model:SetAttribute("RasaKe", r.ke)
	end
	if self.gaya then
		local tegak = celah ~= nil or (r ~= nil and r.rasa == "nangis")
		local gaya: string = self.gaya:langkah(now, perintah.state, tegak)
		if RunService:IsStudio() then
			gaya = (workspace:GetAttribute("UjiGaya") :: string?) or gaya
		end
		model:SetAttribute("Gaya", gaya)
	end
	model:SetAttribute("State", perintah.state)
	model:SetAttribute("Sadar", math.floor(perintah.sadar * 20) / 20)
	model:SetAttribute("Tatap", self.akar.Position + self.tatap * 12)
	model:SetAttribute("InginGerak", perintah.tujuan ~= nil)
	self.humanoid.WalkSpeed = math.max(perintah.laju, 0.1)
	if perintah.berubah and self.opsi.berubah then
		self.opsi.berubah(perintah.state)
	end
	local intip = if perintah.intip then `{perintah.intip} {perintah.tahu}` else nil
	if intip ~= self.intip then
		self.intip = intip
		if perintah.intip and self.opsi.intip then
			self.opsi.intip(perintah.intip, perintah.tahu == true, perintah.hafal or 0)
		end
	end
	model:SetAttribute("IntipKe", celah)
	if perintah.tarik and self.opsi.tarik then
		self.opsi.tarik(perintah.tarik)
	end
	if perintah.tangkap then
		self.opsi.tangkap(perintah.tangkap, perintah.periksa)
	end

	local obat = self.macet:langkah(now, self.akar.Position :: any, perintah.tujuan ~= nil and not self.menghitung)
	if obat then
		model:SetAttribute("Macet", self.macet.total)
		self.langsungLagi = now + 2.5
		if obat == "lompat" then
			self.humanoid.Jump = true
		elseif obat == "jalurBaru" then
			self.jalurUntuk = nil
			self.hitungLagi = 0
		else
			self.jalurUntuk = nil
			self.otak:buntu(now)
		end
	end
end

local function bergerak(self: Monster)
	local perintah = self.perintah
	local posisi = self.akar.Position
	local tujuan = if perintah then (perintah.tujuan :: any) :: Vector3? else nil
	if not perintah or not tujuan then
		self.humanoid:Move(Vector3.zero)
		self.jalurUntuk = nil
		return
	end
	local now = os.clock()
	local sasaran: Vector3? = nil
	-- Mengejar di tempat terbuka: lurus ke pemain, tanpa patah-patah mengikuti titik jalur.
	if
		perintah.state == "kejar"
		and now > self.langsungLagi
		and math.abs(tujuan.Y - posisi.Y) < 1.5
		and tembus(self, posisi - Vector3.yAxis * 1.2, tujuan - Vector3.yAxis * 1.2)
	then
		sasaran = tujuan
		self.jalurUntuk = nil
	else
		local lama = self.jalurUntuk
		if (not lama or (lama - tujuan).Magnitude > 2) and not self.menghitung and now >= self.hitungLagi then
			hitungJalur(self, tujuan)
		end
		local titik = self.jalur[self.indeks]
		while titik and datar(titik.Position - posisi).Magnitude < 1.6 and math.abs(titik.Position.Y - posisi.Y) < 5 do
			self.indeks += 1
			titik = self.jalur[self.indeks]
		end
		if titik then
			sasaran = titik.Position
			if titik.Action == Enum.PathWaypointAction.Jump then
				self.humanoid.Jump = true
			end
		end
	end
	if not sasaran then
		self.humanoid:Move(Vector3.zero)
		return
	end
	local arah = datar(sasaran - posisi)
	if arah.Magnitude > 0.05 then
		self.humanoid:Move(arah.Unit)
		bukaDiDepan(self, arah.Unit)
	end
end

-- Kepala berputar dengan laju terbatas dan tidak melewati bahu; kerucut pandang mengikutinya.
local function melirik(self: Monster, dt: number)
	local perintah = self.perintah
	local badan = datar(self.akar.CFrame.LookVector)
	local ingin = badan
	if perintah and perintah.tatap then
		local ke = datar(((perintah.tatap :: any) :: Vector3) - self.akar.Position)
		if ke.Magnitude > 0.5 then
			ingin = ke.Unit
		end
	end
	if perintah and not perintah.tujuan and badan:Angle(ingin) > 0.6 then
		-- Diam dan tertarik ke samping: badan ikut berputar pelan.
		local arah = self.akar.CFrame.Rotation:Lerp(CFrame.lookAt(Vector3.zero, ingin), 1 - math.exp(-dt * 2.4))
		self.akar.CFrame = arah + self.akar.Position
	end
	local sudut = badan:Angle(ingin, Vector3.yAxis)
	local kini = badan:Angle(self.tatap, Vector3.yAxis)
	local target = math.clamp(sudut, -LEHER, LEHER)
	kini += math.clamp(target - kini, -PUTAR_KEPALA * dt, PUTAR_KEPALA * dt)
	self.tatap = (CFrame.fromAxisAngle(Vector3.yAxis, math.clamp(kini, -LEHER, LEHER)) * badan).Unit
end

local function beranimasi(self: Monster)
	local laju = datar(self.akar.AssemblyLinearVelocity).Magnitude
	local pilih = if laju < 0.8 then "diam" elseif laju < 11 then "jalan" else "lari"
	for nama, trek in self.trek do
		if nama == pilih then
			if not trek.IsPlaying then
				trek:Play(0.25)
			end
			trek:AdjustSpeed(if nama == "jalan" then laju / 9 elseif nama == "lari" then laju / 16 else 1)
		elseif trek.IsPlaying then
			trek:Stop(0.25)
		end
	end
end

function Monster.mulai(self: Monster)
	table.insert(
		self.sambungan,
		RunService.Heartbeat:Connect(function(dt)
			self.sisa += dt
			if self.sisa >= TIK then
				berpikir(self, self.sisa)
				beranimasi(self)
				self.sisa = 0
			end
			melirik(self, dt)
			bergerak(self)
		end)
	)
end

function Monster.berhenti(self: Monster)
	self.opsi.model:SetAttribute("InginGerak", false)
	self.opsi.model:SetAttribute("IntipKe", nil)
	for _, s in self.sambungan do
		s:Disconnect()
	end
	table.clear(self.sambungan)
	self.humanoid:Move(Vector3.zero)
end

return Monster
