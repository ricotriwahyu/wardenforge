--!strict
--[[
	Darah yang menetes dari hantu dan bercaknya di lantai: jejak yang bisa dibaca pemain.
	  Tetes.siapkan("merah" | "hitam" | "mati")   sekali di awal
	  local t = Tetes.new()                       satu per hantu
	  t:langkah(now, sumber, deras, abaikan)      tiap bingkai; sumber = titik asal di dunia

	Tetesnya jatuh sungguhan sampai benda di bawahnya, jadi bercaknya juga ada di meja. Jumlahnya dibatasi:
	bercak tertua dipakai ulang. Pemain dengan atribut TanpaDarah tidak melihat apa-apa.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local ModelBlender = require(script.Parent.ModelBlender)
local Suasana = require(script.Parent.Suasana)

local Tetes = {}
Tetes.__index = Tetes

export type Tetes = typeof(setmetatable({} :: { lagi: { number } }, Tetes))
type Bercak = { part: MeshPart, dasar: Vector3, skala: number, mulai: number }
type Jatuh = { part: Part, dari: Vector3, kena: Vector3, normal: Vector3, mulai: number }

local SELA = { 0.3, 0.95 } -- detik antartetes per titik
local BANYAK = 64 -- bercak yang tersisa sekaligus
local LAMA, PUDAR = 40, 6 -- detik
local TUMBUH = 0.18
local JAUH = 70 -- lebih jauh dari kamera, tidak dihitung
local JANGKAU = 9
local GRAVITASI = 60

local WARNA = { merah = Color3.new(1, 1, 1), hitam = Color3.fromRGB(70, 60, 60) }
local BUTIR = { merah = Color3.fromRGB(92, 6, 5), hitam = Color3.fromRGB(12, 9, 9) }

local jenis: string? = nil
local bercak: { Bercak } = {}
local jatuh: { Jatuh } = {}
local bebas: { Part } = {}
local giliran = 0
local bunyiLagi = 0
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude

local function butir(): Part
	local lama = table.remove(bebas)
	local p = lama or Instance.new("Part")
	if not lama then
		p.Shape, p.Size = Enum.PartType.Ball, Vector3.one * 0.11
		p.Material, p.Color = Enum.Material.SmoothPlastic, (BUTIR :: any)[jenis]
		p.Reflectance = 0.08
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	end
	p.Parent = workspace
	return p
end

local function noda(kena: Vector3, normal: Vector3, now: number)
	giliran = giliran % BANYAK + 1
	local b = bercak[giliran]
	if not b then
		local part = ModelBlender.ambil("tetes_darah")
		if not part then
			return
		end
		part.CastShadow, part.Color = false, (WARNA :: any)[jenis]
		b = { part = part, dasar = part.Size, skala = 1, mulai = 0 }
		bercak[giliran] = b
	end
	-- Model menghadap -Z; punggungnya direbahkan ke permukaan, diputar acak.
	local acuan = if math.abs(normal.Y) > 0.9 then Vector3.xAxis else Vector3.yAxis
	b.part.CFrame = CFrame.lookAlong(kena + normal * 0.012, normal, acuan) * CFrame.Angles(0, 0, math.random() * 6.28)
	b.skala, b.mulai = 0.6 + 1.05 * math.random() ^ 2, now
	b.part.Parent = workspace
end

local function perbarui()
	local now = os.clock()
	for i = #jatuh, 1, -1 do
		local j = jatuh[i]
		local umur = now - j.mulai
		local y = j.dari.Y - GRAVITASI / 2 * umur * umur
		if y <= j.kena.Y then
			table.remove(jatuh, i)
			j.part.Parent = nil
			table.insert(bebas, j.part)
			noda(j.kena, j.normal, now)
			if now > bunyiLagi then
				bunyiLagi = now + 0.7
				Suasana.bunyi("tetes", j.kena, 0.6 + 0.4 * math.random())
			end
		else
			j.part.Position = Vector3.new(j.dari.X, y, j.dari.Z)
		end
	end
	for _, b in bercak do
		if b.part.Parent then
			local umur = now - b.mulai
			if umur >= LAMA then
				b.part.Parent = nil
			elseif umur < TUMBUH * 3 then
				local s = b.skala * (0.4 + 0.6 * math.min(umur / TUMBUH, 1))
				b.part.Size, b.part.Transparency = b.dasar * Vector3.new(s, s, 1), 0
			elseif umur > LAMA - PUDAR then
				b.part.Transparency = 1 - (LAMA - umur) / PUDAR
			end
		end
	end
end

function Tetes.siapkan(pilihan: string)
	if pilihan == "mati" or jenis then
		return
	end
	assert((WARNA :: any)[pilihan], `warna darah "{pilihan}" tidak dikenal: pakai merah, hitam, atau mati`)
	jenis = pilihan
	task.spawn(ModelBlender.ambil, "tetes_darah")
	RunService.Heartbeat:Connect(perbarui)
end

function Tetes.new(): Tetes
	return setmetatable({ lagi = {} }, Tetes)
end

function Tetes.langkah(self: Tetes, now: number, sumber: { Vector3 }, deras: number, abaikan: Instance)
	if not jenis or Players.LocalPlayer:GetAttribute("TanpaDarah") then
		return
	end
	local mata = workspace.CurrentCamera.CFrame.Position
	for i, di in sumber do
		if now < (self.lagi[i] or 0) then
			continue
		end
		self.lagi[i] = now + (SELA[1] + (SELA[2] - SELA[1]) * math.random()) / deras
		if (di - mata).Magnitude > JAUH then
			continue
		end
		local kecuali: { Instance } = { abaikan }
		for _, p in Players:GetPlayers() do
			if p.Character then
				table.insert(kecuali, p.Character)
			end
		end
		params.FilterDescendantsInstances = kecuali
		-- Merangkak: ujung jarinya bisa sudah di bawah lantai.
		local hasil = workspace:Raycast(di + Vector3.new(0, 0.5, 0), Vector3.new(0, -JANGKAU, 0), params)
		if hasil then
			table.insert(
				jatuh,
				{ part = butir(), dari = di, kena = hasil.Position, normal = hasil.Normal, mulai = now }
			)
		end
	end
end

return Tetes
