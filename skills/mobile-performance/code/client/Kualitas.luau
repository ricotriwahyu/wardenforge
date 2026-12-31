--!strict
--[[
	Hanya lampu terdekat yang menyala, dan hanya beberapa yang berbayangan; sisanya dimatikan.
	Jumlahnya mengikuti fps sungguhan. Partikel dikalikan, tidak dihapus.
	Lampu bertag "LampuPenting" (senter, tanda keluar) tidak pernah dimatikan.
	Yang diubah hanya Enabled dan Shadows; Brightness milik modul Suasana.
	Game yang memadamkan lampu sendiri menulis atribut "Padam" = true; lampu itu tidak dinyalakan lagi di sini.
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Anggaran = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Anggaran"))

type Urutan = { l: Light, data: { bayangan: boolean }, jarak: number }

local Kualitas = {}

local lampu: { [Light]: { bayangan: boolean } } = {}
local partikel: { [ParticleEmitter]: number } = {}

local function posisi(l: Light): Vector3?
	local induk = l.Parent
	if induk and induk:IsA("BasePart") then
		return induk.Position
	elseif induk and induk:IsA("Attachment") then
		return induk.WorldPosition
	end
	return nil
end

local function daftarkan(d: Instance)
	if d:IsA("Light") and not lampu[d] and (d.Enabled or d:GetAttribute("Padam")) then
		local induk = d.Parent
		if
			not CollectionService:HasTag(d, "LampuPenting")
			and not (induk and CollectionService:HasTag(induk, "LampuPenting"))
		then
			lampu[d] = { bayangan = d.Shadows }
			d.Destroying:Once(function()
				lampu[d] = nil
			end)
		end
	elseif d:IsA("ParticleEmitter") and not partikel[d] then
		partikel[d] = d.Rate
		d.Destroying:Once(function()
			partikel[d] = nil
		end)
	end
end

function Kualitas.mulai()
	local anggaran = Anggaran.new(UserInputService.PreferredInput == Enum.PreferredInput.Touch)
	for _, d in workspace:GetDescendants() do
		daftarkan(d)
	end
	workspace.DescendantAdded:Connect(daftarkan) -- streaming mendatangkan lampu belakangan

	local function partikelkan()
		for p, laju in partikel do
			p.Rate = laju * anggaran:kini().partikel
		end
		workspace:SetAttribute("Mutu", anggaran:kini().nama)
	end
	local player = Players.LocalPlayer
	local function pilihan()
		local mutu = tonumber(player:GetAttribute("SetMutu")) or 0
		anggaran:tetapkan(if mutu > 0 then mutu else nil)
		partikelkan()
	end
	player:GetAttributeChangedSignal("SetMutu"):Connect(pilihan)
	pilihan()

	local frame, waktu = 0, 0
	RunService.Heartbeat:Connect(function(dt)
		frame += 1
		waktu += dt
		if waktu < 0.5 then
			return
		end
		local fps = frame / waktu
		if anggaran:langkah(waktu, fps) then
			partikelkan()
		end
		frame, waktu = 0, 0

		local kamera = workspace.CurrentCamera
		if not kamera then
			return
		end
		local t = anggaran:kini()
		local urut: { Urutan } = {}
		for l, data in lampu do
			local p = posisi(l)
			if p then
				table.insert(urut, { l = l, data = data, jarak = (p - kamera.CFrame.Position).Magnitude })
			end
		end
		table.sort(urut, function(a: Urutan, b: Urutan)
			return a.jarak < b.jarak
		end)
		local bayangan = 0
		for i, x in urut do
			x.l.Enabled = i <= t.lampu and x.jarak < t.jangkauLampu and not x.l:GetAttribute("Padam")
			local pakai = x.l.Enabled and x.data.bayangan and bayangan < t.bayangan
			bayangan += if pakai then 1 else 0
			x.l.Shadows = pakai
		end
	end)
end

return Kualitas
