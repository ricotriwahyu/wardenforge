--!strict
--[[
	Menjalankan adegan yang dipilih Sutradara, hanya di layar pemain yang bersangkutan.
	Tambah adegan baru dengan menambah fungsi bernama sama dengan id-nya di katalog.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Suasana = require(script.Parent.Suasana)

local AdeganTakut = {}

local titik: { Vector3 } = {}

function AdeganTakut.mulai(titikPenampakan: { Vector3 })
	titik = titikPenampakan
end

-- Sinar dari mata pemain. Badan pemain dilewati: kameranya bisa berada sedikit di belakang kepalanya sendiri,
-- dan tanpa ini tidak ada satu pun tempat yang dianggap terlihat.
function AdeganTakut.sinar(dari: Vector3, arah: Vector3): RaycastResult?
	local badan: { Instance } = {}
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(badan, p.Character)
		end
	end
	local lewati = RaycastParams.new()
	lewati.FilterType = Enum.RaycastFilterType.Exclude
	lewati.FilterDescendantsInstances = badan
	return workspace:Raycast(dari, arah, lewati)
end

local function terhalang(dari: Vector3, ke: Vector3): boolean
	return AdeganTakut.sinar(dari, ke - dari) ~= nil
end

-- Titik terjauh yang sedang DILIHAT pemain. Kalau tidak ada, tidak muncul: penampakan yang tak terlihat percuma,
-- dan yang muncul di belakang pemain terasa curang.
local function titikTerlihat(min: number, max: number): Vector3?
	local kamera = workspace.CurrentCamera
	if not kamera then
		return nil
	end
	local pilih: Vector3?, terjauh = nil, 0
	for _, t in titik do
		local ke = t + Vector3.new(0, 4, 0) - kamera.CFrame.Position
		local jarak = ke.Magnitude
		if jarak > min and jarak < max and jarak > terjauh and ke.Unit:Dot(kamera.CFrame.LookVector) > 0.8 then
			if not terhalang(kamera.CFrame.Position, t + Vector3.new(0, 4, 0)) then
				pilih, terjauh = t, jarak
			end
		end
	end
	return pilih
end

function AdeganTakut.sosokDi(posisi: Vector3, menghadap: Vector3): Model?
	local contoh = ReplicatedStorage:FindFirstChild("ModelMonster")
	if not contoh or not contoh:IsA("Model") then
		return nil
	end
	local m = contoh:Clone()
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch = true, false, false, false
		end
	end
	local _, ukuran = m:GetBoundingBox()
	local datar = Vector3.new(menghadap.X, posisi.Y, menghadap.Z)
	m:PivotTo(CFrame.lookAt(posisi, datar) + Vector3.new(0, ukuran.Y / 2, 0))
	m.Name = "Penampakan"
	m.Parent = workspace
	return m
end

local adegan: { [string]: () -> boolean } = {}

function adegan.bisik(): boolean
	local kamera = workspace.CurrentCamera
	-- Selalu dari belakang bahu: arah 3D-nya yang membuat orang menoleh.
	Suasana.bunyi("bisik", (kamera.CFrame * CFrame.new(1.2, 0, 2.5)).Position)
	return true
end

function adegan.lampu(): boolean
	Suasana.padam(1.4)
	return true
end

function adegan.jatuh(): boolean
	local kamera = workspace.CurrentCamera
	Suasana.bunyi("jatuh", (kamera.CFrame * CFrame.new(-6, -2, 16)).Position)
	Suasana.guncang(0.15, 0.3)
	return true
end

function adegan.sosok(): boolean
	local posisi = titikTerlihat(18, 60)
	local kamera = workspace.CurrentCamera
	local m = posisi and AdeganTakut.sosokDi(posisi, kamera.CFrame.Position)
	if not m then
		return false
	end
	Suasana.kejut(false)
	task.wait(1.1)
	Suasana.padam(0.7)
	task.wait(0.2)
	m:Destroy()
	return true
end

-- Adegan milik game ini, di luar yang bawaan.
function AdeganTakut.tambah(id: string, f: () -> boolean)
	adegan[id] = f
end

-- false = tempatnya tidak memungkinkan; server boleh mencoba yang lain.
function AdeganTakut.jalankan(id: string): boolean
	local f = adegan[id]
	assert(f, `adegan "{id}" belum dibuat di AdeganTakut`)
	return f()
end

return AdeganTakut
