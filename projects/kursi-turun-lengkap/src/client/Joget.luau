--!strict
--[[
	Panggung ending bengong: Bu Sekar yang kebingungan, lalu joget bersama dua tuyul dan satu pocong.
	Ketukannya diambil dari posisi lagunya sendiri, jadi gerak dan musiknya tidak pernah bergeser.
]]

local RunService = game:GetService("RunService")

local Hantu = script.Parent:WaitForChild("Hantu")
local AdeganTakut = require(Hantu:WaitForChild("AdeganTakut"))
local SuasanaHantu = require(Hantu:WaitForChild("Suasana"))
local RupaBenda = require(script.Parent:WaitForChild("RupaBenda"))
local TelurPaskah = require(script.Parent:WaitForChild("TelurPaskah"))
local Tenang = require(script.Parent:WaitForChild("Tenang"))

local Joget = {}

local KETUK = 60 / 107 -- detik per ketuk, diukur dari lagunya
local LAMPU = { Color3.fromRGB(255, 70, 120), Color3.fromRGB(70, 190, 255), Color3.fromRGB(255, 190, 60) }

-- Bu Sekar diam di `di`, memiringkan kepala atau melambai. `dari` = detik pertama urutan bingungnya (lihat Gerak).
function Joget.bingung(wadah: Instance, di: Vector3, menghadap: Vector3, dari: number)
	local m = AdeganTakut.sosokDi(di, menghadap)
	if not m then
		return
	end
	m:SetAttribute("Gaya", "bingung")
	m:SetAttribute("Irama", dari)
	m.Parent = wadah
	local mulai = os.clock()
	while wadah.Parent do
		m:SetAttribute("Irama", dari + os.clock() - mulai)
		task.wait()
	end
end

local function lampu(wadah: Instance, di: Vector3): PointLight
	local p = Instance.new("Part")
	p.Size, p.Transparency, p.Position = Vector3.new(0.2, 0.2, 0.2), 1, di
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	local l = Instance.new("PointLight")
	l.Range, l.Brightness = 24, 2.2
	l:AddTag("LampuPenting")
	l.Parent = p
	p.Parent = wadah
	return l
end

--[[
	Semuanya joget menghadap `menghadap`. Fungsi yang dikembalikan membekukan mereka di pose terakhir dan
	mematikan musiknya: ketahuan.
]]
function Joget.mulai(wadah: Instance, di: Vector3, menghadap: Vector3): () -> ()
	local lagu = SuasanaHantu.bunyi("dangdut")
	lagu.Looping = true
	local dasar = CFrame.lookAt(di, Vector3.new(menghadap.X, di.Y, menghadap.Z))
	local ia = AdeganTakut.sosokDi(di, menghadap)
	local pusat = if ia then ia:GetPivot() else dasar
	if ia then
		ia:SetAttribute("Gaya", "joget")
		ia:SetAttribute("Irama", 0)
		ia.Parent = wadah
	end
	local tuyul = {}
	for _, s in { -1, 1 } do
		local t = TelurPaskah.buatTuyul(wadah)
		if t then
			table.insert(tuyul, { pose = t, letak = dasar * CFrame.new(2.5 * s, 0, 1.6), s = s })
		end
	end
	local pocong = RupaBenda.ambil("pocong")
	if pocong then
		pocong.Parent = wadah
	end
	local sorot = {
		lampu(wadah, (dasar * CFrame.new(-3, 7.5, -3)).Position),
		lampu(wadah, (dasar * CFrame.new(3, 7.5, -3)).Position),
	}
	local mulai = os.clock()
	local jalan = true
	local sambungan: RBXScriptConnection
	sambungan = RunService.PreRender:Connect(function()
		if not wadah.Parent or not jalan then
			sambungan:Disconnect()
			lagu:Stop()
			return
		end
		local detik = if lagu.IsPlaying and lagu.TimePosition > 0 then lagu.TimePosition else os.clock() - mulai
		local k = detik / KETUK
		local goyang = math.sin(k * math.pi)
		if ia then
			ia:SetAttribute("Irama", k)
			-- Jurus ketiga: berputar sekali tiap empat ketuk.
			local putar = if (k // 8) % 3 == 2 then (k % 4) / 4 * math.pi * 2 else 0
			ia:PivotTo(pusat * CFrame.Angles(0, putar, 0))
		end
		for _, t in tuyul do
			-- Bergantian jongkok dan melompat, kedua tangannya di atas kepala.
			local lompat = math.abs(math.sin((k + (if t.s > 0 then 0.5 else 0)) * math.pi))
			t.pose(
				t.letak * CFrame.new(0, lompat * 0.45, 0) * CFrame.Angles(0, goyang * 0.5, goyang * 0.22 * t.s),
				goyang * 0.7,
				2.4 + goyang * 0.5
			)
		end
		if pocong then
			local lompat = math.abs(goyang)
			pocong.CFrame = dasar
				* CFrame.new(math.sin(k * math.pi / 4) * 1.6, lompat * 0.9, 4.6)
				* CFrame.Angles(0, 0, goyang * 0.16)
				* CFrame.new(pocong:GetAttribute("Tengah") :: Vector3)
		end
		for i, l in sorot do
			-- Warnanya bergeser, tidak pernah berkelip: aman untuk yang peka cahaya.
			local n = k / (if Tenang() then 16 else 4) + i
			local a, b = LAMPU[math.floor(n) % #LAMPU + 1], LAMPU[(math.floor(n) + 1) % #LAMPU + 1]
			l.Color = a:Lerp(b, n % 1)
		end
	end)
	return function()
		jalan = false
	end
end

return Joget
