--!strict
--[[
	Prompt bawaan muncul menembus tembok: RequiresLineOfSight memeriksa dari kamera ke titik tengah benda, jadi
	benda yang menempel di dinding atau di dalam peti ikut hilang kalau dinyalakan. Di sini aturannya sama dengan
	server (Jangkau). Hanya mengubah jaraknya di klien ini; Enabled tetap milik server.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Jangkau = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Jangkau"))

local PromptJujur = {}

local JEDA, PERIKSA = 0.1, 18
local MENGHADAP = 0.35 -- cos sudut antara arah pandang dan lemari

local jarak: { [ProximityPrompt]: number } = {}

local function daftar(d: Instance)
	if d:IsA("ProximityPrompt") and not jarak[d] then
		jarak[d] = d.MaxActivationDistance
	end
end

local function boleh(p: ProximityPrompt, kepala: Vector3, akar: Vector3, player: Player): boolean
	local induk = p.Parent
	if not induk or induk:GetAttribute("Hangus") or player:GetAttribute("Memegang") then
		return false -- sudah jadi abu, atau tangannya sedang memegang sesuatu
	end
	-- Di halaman depan hanya papan-papannya yang berlaku, dan papan itu tidak berlaku selama malam.
	if (p:GetAttribute("Lobi") == true) ~= (workspace:GetAttribute("Fase") == "lobi") then
		return false
	end
	local lemari = induk.Parent -- lemarinya Model, tempat sembunyi lain satu part
	while lemari and not lemari:HasTag("TempatSembunyi") do
		lemari = lemari.Parent
	end
	local di = player:GetAttribute("Sembunyi")
	if di ~= nil then
		return lemari ~= nil and lemari:GetAttribute("TempatId") == di
	end
	if lemari and induk:IsA("Attachment") then
		local badan = induk.Parent :: BasePart
		local arah = (induk.WorldPosition - workspace.CurrentCamera.CFrame.Position).Unit
		return Jangkau.diDepan(badan, akar)
			and arah:Dot(workspace.CurrentCamera.CFrame.LookVector) > MENGHADAP
			and not Jangkau.terhalang(kepala, induk.WorldPosition, { player.Character :: Instance, lemari })
	end
	if induk:HasTag("Pintu") then
		return Jangkau.pintu(kepala, induk :: BasePart, { player.Character :: Instance })
	end
	local ke = if induk:IsA("Attachment") then induk.WorldPosition else (induk :: BasePart).Position
	return not Jangkau.terhalang(kepala, ke, { player.Character :: Instance, induk })
end

function PromptJujur.mulai()
	workspace.DescendantAdded:Connect(daftar)
	workspace.DescendantRemoving:Connect(function(d)
		if d:IsA("ProximityPrompt") and jarak[d] then
			d.MaxActivationDistance = jarak[d] -- bendanya bisa kembali di ronde berikutnya
			jarak[d] = nil
		end
	end)
	for _, d in workspace:GetDescendants() do
		daftar(d)
	end
	local player = Players.LocalPlayer
	task.spawn(function()
		while true do
			local badan = player.Character
			local kepala = badan and badan:FindFirstChild("Head")
			local akar = badan and badan:FindFirstChild("HumanoidRootPart")
			if kepala and akar and kepala:IsA("BasePart") and akar:IsA("BasePart") then
				for p, asli in jarak do
					local induk = p.Parent
					local di = if induk and induk:IsA("BasePart")
						then induk.Position
						elseif induk and induk:IsA("Attachment") then induk.WorldPosition
						else nil
					if p.Enabled and di and (di - akar.Position).Magnitude < PERIKSA then
						local kini = if boleh(p, kepala.Position, akar.Position, player) then asli else 0
						if p.MaxActivationDistance ~= kini then
							p.MaxActivationDistance = kini
						end
					end
				end
			end
			task.wait(JEDA)
		end
	end)
end

return PromptJujur
