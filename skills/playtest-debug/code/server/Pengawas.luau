--!strict
--[[
	Mengawasi playtest dan menulis laporannya ke atribut workspace.LaporanUji. Hanya hidup di Studio.
	Galat klien tidak terlihat dari server: baca juga konsol Studio.
]]

local CollectionService = game:GetService("CollectionService")
local PathfindingService = game:GetService("PathfindingService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ScriptContext = game:GetService("ScriptContext")

local PenilaiUji = require(script.Parent.PenilaiUji)

export type Opsi = {
	tagMonster: string,
	hidup: (Player) -> boolean,
	bersembunyi: (Player) -> boolean,
	tujuan: () -> (string?, Vector3?), -- yang harus didatangi pemain sekarang
}

local Pengawas = {}

local JANGKAU = 4.5 -- sejauh ini pemain masih bisa mengambil atau menekan tujuannya

-- Benda sering ada di atas meja, jadi yang dicari jalan ke lantai DI SEKITARNYA. true kalau salah satu bisa.
local function bisaDidatangi(dari: Vector3, tujuan: Vector3): boolean
	local jalur = PathfindingService:CreatePath({ AgentRadius = 1.2, AgentHeight = 5 })
	for i = 0, 8 do
		local sudut = i * math.pi / 4
		local geser = if i == 0 then Vector3.zero else Vector3.new(math.cos(sudut), 0, math.sin(sudut)) * JANGKAU
		local ok = pcall(function()
			jalur:ComputeAsync(dari, tujuan + geser)
		end)
		if ok and jalur.Status == Enum.PathStatus.Success then
			return true
		end
	end
	return false
end

function Pengawas.mulai(o: Opsi)
	if not RunService:IsStudio() then
		return
	end
	local mulai = os.clock()
	local penilai = PenilaiUji.new()
	ScriptContext.Error:Connect(function(pesan, _, sumber)
		penilai:catat(os.clock() - mulai, "galat", `{if sumber then sumber:GetFullName() else "?"}: {pesan}`)
	end)

	task.spawn(function()
		while true do
			task.wait(0.5)
			local t = os.clock() - mulai
			for _, m in CollectionService:GetTagged(o.tagMonster) do
				local akar = m:FindFirstChild("HumanoidRootPart")
				if akar and akar:IsA("BasePart") and m:IsDescendantOf(workspace) then
					penilai:amatiMonster(t, m.Name, akar.Position :: any, m:GetAttribute("InginGerak") == true)
				end
			end
			for _, player in Players:GetPlayers() do
				local badan = player.Character
				local akar = badan and badan:FindFirstChild("HumanoidRootPart")
				local humanoid = badan and badan:FindFirstChildWhichIsA("Humanoid")
				local ada = akar ~= nil and akar:IsA("BasePart") and humanoid ~= nil
				penilai:amatiPemain(t, player.Name, {
					hidup = o.hidup(player),
					adaBadan = ada,
					y = if ada then (akar :: BasePart).Position.Y else 0,
					darah = if ada then (humanoid :: Humanoid).Health else 0,
					laju = if ada then (humanoid :: Humanoid).WalkSpeed else 0,
					beku = ada and (akar :: BasePart).Anchored and not o.bersembunyi(player),
				})
			end
			workspace:SetAttribute("LaporanUji", penilai:laporan())
		end
	end)

	task.spawn(function()
		while true do
			task.wait(6)
			local nama, posisi = o.tujuan()
			for _, player in Players:GetPlayers() do
				local akar = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
				if
					nama
					and posisi
					and akar
					and akar:IsA("BasePart")
					and o.hidup(player)
					and not o.bersembunyi(player)
				then
					penilai:amatiJalan(os.clock() - mulai, nama, bisaDidatangi(akar.Position, posisi))
					break
				end
			end
		end
	end)
end

return Pengawas
