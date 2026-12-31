--!strict
--[[
	Voice chat menurut jarak, bagian klien: suara teman keluar dari kepalanya, mengecil dengan jarak, dan
	kehilangan nada tinggi di balik tembok. Teman tanpa badan (menunggu atau gugur) terdengar datar; server yang
	memastikan hanya sesamanya yang mendengar. Suara sendiri tidak pernah disambungkan.
]]

local Players = game:GetService("Players")

local SuaraDekat = {}

local BENING, TERTUTUP = 18000, 750 -- Hz
local JEDA = 0.2

type Jalur = { wadah: Folder, saring: AudioFilter, kepala: BasePart?, mik: AudioDeviceInput }

local jalur: { [Player]: Jalur } = {}
local keluaran: AudioDeviceOutput

local function kawat(dari: Instance, ke: Instance, induk: Instance)
	local w = Instance.new("Wire")
	w.SourceInstance, w.TargetInstance = dari, ke
	w.Parent = induk
end

function SuaraDekat.redaman(jangkau: number): { [number]: number }
	return { [0] = 1, [jangkau * 0.12] = 0.9, [jangkau * 0.4] = 0.4, [jangkau * 0.75] = 0.1, [jangkau] = 0 }
end

local function bongkar(p: Player)
	local j = jalur[p]
	if j then
		j.wadah:Destroy()
		if j.kepala then
			local lama = j.kepala:FindFirstChild("SuaraTeman")
			if lama then
				lama:Destroy()
			end
		end
		jalur[p] = nil
	end
end

local function rakit(p: Player, mik: AudioDeviceInput, kepala: BasePart?, jangkau: number)
	bongkar(p)
	local wadah = Instance.new("Folder")
	wadah.Name = `Suara{p.UserId}`
	local saring = Instance.new("AudioFilter")
	saring.FilterType = Enum.AudioFilterType.Lowpass12dB
	saring.Frequency = BENING
	saring.Parent = wadah
	kawat(mik, saring, wadah)
	if kepala then
		local pemancar = Instance.new("AudioEmitter")
		pemancar.Name = "SuaraTeman"
		pemancar:SetDistanceAttenuation(SuaraDekat.redaman(jangkau))
		pemancar.Parent = kepala
		kawat(saring, pemancar, wadah)
	else
		kawat(saring, keluaran, wadah)
	end
	wadah.Parent = script
	jalur[p] = { wadah = wadah, saring = saring, kepala = kepala, mik = mik }
end

local function tembok(kepala: BasePart, params: RaycastParams): boolean
	local abaikan: { Instance } = {}
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(abaikan, p.Character)
		end
	end
	params.FilterDescendantsInstances = abaikan
	local mata = workspace.CurrentCamera.CFrame.Position
	local kena = workspace:Raycast(mata, kepala.Position - mata, params)
	return kena ~= nil and kena.Instance.CanCollide
end

function SuaraDekat.mulai(jangkau: number)
	keluaran = Instance.new("AudioDeviceOutput")
	keluaran.Name = "SuaraDatar"
	keluaran.Parent = script
	local params = RaycastParams.new()
	Players.PlayerRemoving:Connect(bongkar)
	task.spawn(function()
		while true do
			for _, p in Players:GetPlayers() do
				local mik = p ~= Players.LocalPlayer and p:FindFirstChildOfClass("AudioDeviceInput")
				if not mik then
					continue
				end
				local x = p.Character and p.Character:FindFirstChild("Head")
				local kepala = if x and x:IsA("BasePart") and x:IsDescendantOf(workspace) then x else nil
				local j = jalur[p]
				if not j or j.kepala ~= kepala or j.mik ~= mik then
					rakit(p, mik, kepala, jangkau)
					j = jalur[p]
				end
				if kepala then
					local tuju = if tembok(kepala, params) then TERTUTUP else BENING
					-- Bertahap, supaya melewati kusen pintu tidak terdengar seperti sakelar.
					j.saring.Frequency += (tuju - j.saring.Frequency) * 0.55
				end
			end
			task.wait(JEDA)
		end
	end)
end

return SuaraDekat
