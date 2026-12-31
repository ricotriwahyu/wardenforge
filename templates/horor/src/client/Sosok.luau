--!strict
--[[
	Sosok peniru: salinan karakter pemain yang ia tiru, berjalan di jejaknya sendiri.
	Kepalanya selalu menghadap kamera, sejauh apa pun badannya berpaling.
	Posisi datang dari server; di sini hanya digambar.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Suara = require(script.Parent.Suara)

local Sosok = {}

type Aktif = {
	model: Model,
	akar: BasePart,
	userId: number,
	jalan: AnimationTrack?,
	leher: any,
	leherAwal: CFrame,
	langkah: Suara.Sumber,
	jarakLangkah: number,
}

local aktif: Aktif? = nil
local tujuan = Vector3.zero
local terakhirDiterima = 0
local arah = CFrame.identity

local PANJANG_LANGKAH = 5.2

local function buang()
	if aktif then
		aktif.model:Destroy()
		aktif = nil
	end
end

local function cariLeher(model: Model): any
	for _, d in model:GetDescendants() do
		if d.Name == "Neck" and (d:IsA("AnimationConstraint") or d:IsA("Motor6D")) then
			return d
		end
	end
	return nil
end

local function buat(userId: number, posisi: Vector3): Aktif?
	local pemilik = Players:GetPlayerByUserId(userId)
	local karakter = pemilik and pemilik.Character
	if not karakter or not karakter:FindFirstChild("HumanoidRootPart") then
		return nil
	end
	local sebelumnya = karakter.Archivable
	karakter.Archivable = true
	local model = karakter:Clone()
	karakter.Archivable = sebelumnya
	if not model then
		return nil
	end

	local animasi: Animation? = nil
	local animate = model:FindFirstChild("Animate")
	local walk = animate and animate:FindFirstChild("walk")
	if walk then
		animasi = walk:FindFirstChildWhichIsA("Animation")
	end
	animasi = if animasi then animasi:Clone() else nil

	for _, d in model:GetDescendants() do
		if d:IsA("LuaSourceContainer") or d:IsA("Sound") or d:IsA("ForceField") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.CanCollide, d.CanQuery, d.CanTouch = false, false, false
			d.LocalTransparencyModifier = 0
			d.Color = d.Color:Lerp(Color3.new(0.05, 0.05, 0.06), 0.55)
		elseif d:IsA("SpotLight") then
			-- Ia juga membawa sentermu. Dingin, dan selalu menyala.
			d.Enabled = true
			d.Color = Color3.fromRGB(190, 210, 255)
			d.Brightness = 0.9
			d.Range = 26
		end
	end

	local akar = model:FindFirstChild("HumanoidRootPart") :: BasePart
	akar.Anchored = true
	local humanoid = model:FindFirstChildWhichIsA("Humanoid")
	local jalan: AnimationTrack? = nil
	if humanoid then
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		humanoid.EvaluateStateMachine = false
	end
	model.Name = "Peniru"
	model:PivotTo(CFrame.new(posisi))
	model.Parent = workspace
	local animator = humanoid and humanoid:FindFirstChildWhichIsA("Animator")
	if animator and animasi then
		jalan = animator:LoadAnimation(animasi)
		if jalan then
			jalan.Looped = true
			jalan:Play(0)
		end
	end

	local leher = cariLeher(model)
	return {
		model = model,
		akar = akar,
		userId = userId,
		jalan = jalan,
		leher = leher,
		leherAwal = CFrame.identity,
		langkah = Suara.langkah(akar),
		jarakLangkah = 0,
	}
end

function Sosok.terima(posisi: Vector3, userId: number)
	terakhirDiterima = os.clock()
	if aktif and aktif.userId ~= userId then
		buang()
	end
	if not aktif then
		aktif = buat(userId, posisi)
	end
	tujuan = posisi
end

function Sosok.hilang()
	buang()
end

-- Jarak ke kamera, atau nil kalau tidak ada sosok.
function Sosok.jarak(): number?
	local kamera = workspace.CurrentCamera
	if aktif and kamera then
		return (aktif.akar.Position - kamera.CFrame.Position).Magnitude
	end
	return nil
end

function Sosok.mulai()
	RunService.RenderStepped:Connect(function(dt)
		local a = aktif
		if not a then
			return
		end
		if os.clock() - terakhirDiterima > 3 then
			buang()
			return
		end
		local lama = a.akar.Position
		local baru = lama:Lerp(tujuan, 1 - math.exp(-dt * 9))
		local geser = (baru - lama) * Vector3.new(1, 0, 1)
		local laju = geser.Magnitude / math.max(dt, 1e-3)
		if laju > 1 then
			arah = arah:Lerp(CFrame.lookAt(Vector3.zero, geser), 1 - math.exp(-dt * 10))
		end
		a.akar.CFrame = arah.Rotation + baru
		if a.jalan then
			a.jalan:AdjustSpeed(if laju > 1 then laju / 16 else 0)
		end
		a.jarakLangkah += geser.Magnitude
		if a.jarakLangkah > PANJANG_LANGKAH then
			a.jarakLangkah = 0
			a.langkah.bunyikan(0.5, 1.6 + math.random() * 0.2)
		end
	end)

	-- Setelah animasi, sebelum fisika: satu-satunya saat pose sendi boleh ditimpa.
	RunService.PreSimulation:Connect(function()
		local a = aktif
		local kamera = workspace.CurrentCamera
		if not a or not a.leher or not kamera then
			return
		end
		local kepala = a.model:FindFirstChild("Head")
		if not kepala or not kepala:IsA("BasePart") then
			return
		end
		local relatif = a.akar.CFrame:PointToObjectSpace(kamera.CFrame.Position) - Vector3.new(0, 1.5, 0)
		local putar = math.atan2(-relatif.X, -relatif.Z)
		local angguk = math.atan2(relatif.Y, Vector2.new(relatif.X, relatif.Z).Magnitude)
		a.leher.Transform = CFrame.Angles(0, putar, 0) * CFrame.Angles(math.clamp(angguk, -0.7, 0.7), 0, 0)
	end)
end

return Sosok
