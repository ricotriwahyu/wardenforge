--!strict
--[[
	Bunyi radio tua: mencari gelombang, dan di sela-selanya sepotong lagu lama yang tidak pernah utuh.
	Makin dekat hantunya ke radio itu, makin habis lagunya dimakan desis.
]]

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local RadioRusak = {}

local DESIS = "rbxassetid://9112851641" -- ProSoundEffects: Radio Tuning 1
local LAGU = "rbxassetid://1842166359" -- APMOfficial: Dvorak, String Quartet No. 12, Lento
local REDAMAN = { [0] = 1, [10] = 0.75, [28] = 0.3, [55] = 0.08, [80] = 0 }

type Suara = { desis: AudioPlayer, lagu: AudioPlayer, lampu: PointLight, keras: number }
local milik: { [BasePart]: Suara } = {}

local function kawat(dari: Instance, ke: Instance)
	local w = Instance.new("Wire")
	w.SourceInstance, w.TargetInstance, w.Parent = dari, ke, ke
end

local function buat(x: BasePart): Suara
	local pemancar = Instance.new("AudioEmitter")
	pemancar:SetDistanceAttenuation(REDAMAN)
	pemancar.Parent = x
	-- Pengeras suara sekecil itu tidak punya nada rendah maupun nada tinggi.
	local rendah, tinggi = Instance.new("AudioFilter"), Instance.new("AudioFilter")
	rendah.FilterType, rendah.Frequency = Enum.AudioFilterType.Highpass12dB, 420
	tinggi.FilterType, tinggi.Frequency = Enum.AudioFilterType.Lowpass12dB, 2600
	rendah.Parent, tinggi.Parent = pemancar, pemancar
	kawat(rendah, tinggi)
	kawat(tinggi, pemancar)
	local function pemutar(aset: string): AudioPlayer
		local p = Instance.new("AudioPlayer")
		p.Asset, p.Looping, p.Volume, p.Parent = aset, true, 0, pemancar
		kawat(p, rendah)
		return p
	end
	local lampu = Instance.new("PointLight")
	lampu.Color, lampu.Range, lampu.Brightness, lampu.Enabled = Color3.fromRGB(255, 168, 74), 7, 0, false
	lampu:AddTag("LampuPenting")
	lampu.Parent = x
	return { desis = pemutar(DESIS), lagu = pemutar(LAGU), lampu = lampu, keras = 0 }
end

local function dekatHantu(di: Vector3): number
	local n = 0
	for _, m in CollectionService:GetTagged(Config.TagMonster) do
		if m:IsA("Model") and m:IsDescendantOf(workspace) then
			n = math.max(n, 1 - (m:GetPivot().Position - di).Magnitude / 50)
		end
	end
	return n
end

function RadioRusak.mulai()
	RunService.Heartbeat:Connect(function(dt)
		local t = os.clock()
		for _, x in CollectionService:GetTagged("Radio") do
			if not x:IsA("BasePart") then
				continue
			end
			local nyala = x:GetAttribute("Nyala") == true
			local s = milik[x]
			if not s then
				if not nyala then
					continue
				end
				s = buat(x)
				milik[x] = s
			end
			if nyala and not s.desis.IsPlaying then
				s.desis.TimePosition, s.lagu.TimePosition = math.random() * 25, 8 + math.random() * 120
				s.desis:Play()
				s.lagu:Play()
			end
			s.keras += ((if nyala then 1 else 0) - s.keras) * (1 - math.exp(-dt * (if nyala then 5 else 14)))
			local hantu = dekatHantu(x.Position)
			-- Saat kursi bergeser arahnya harus terdengar jelas, jadi radionya hampir hilang.
			local pelan = if workspace:GetAttribute("Fase") == "malam" then 0.12 else 1
			-- Gelombangnya datang dan pergi.
			local tangkap = math.clamp(math.noise(t * 0.35, x.Position.X) * 2.4 + 0.35, 0, 1) * (1 - hantu)
			s.lagu.Volume = 1.1 * tangkap * s.keras * pelan
			s.lagu.PlaybackSpeed = 0.9 + math.noise(t * 0.8, 7) * 0.09
			s.desis.Volume = (0.35 + 0.5 * (1 - tangkap) + 0.6 * hantu) * s.keras * pelan
			s.lampu.Enabled = s.keras > 0.03
			s.lampu.Brightness = s.keras * (0.8 + math.noise(t * 14, 3) * (0.3 + hantu))
			if not nyala and s.keras < 0.02 and s.desis.IsPlaying then
				s.desis:Stop()
				s.lagu:Stop()
			end
		end
	end)
end

return RadioRusak
