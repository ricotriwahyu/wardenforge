--!strict
--[[
	Urutan jumpscare. Monsternya milik game: beri fungsi yang menaruh mukanya di depan kamera.

	Terkam.putar({
		detik = 1.2,
		pasang = function(muka, t, dekat) end,  muka = CFrame wajah menghadap kamera; dekat 0 jauh .. 1 kena
	})

	0.00  jeritan + stinger, muka melesat
	0.24  kena: bunyi daging, darah muncrat, layar tersentak
	detik selesai; darahnya tetap di layar sampai DarahLayar.hapus
]]

local RunService = game:GetService("RunService")

local DarahLayar = require(script.Parent.DarahLayar)
local Suasana = require(script.Parent.Suasana)
local Tenang = require(script.Parent.Tenang)

export type Opsi = {
	detik: number,
	pasang: (muka: CFrame, t: number, dekat: number) -> (),
	jauh: number?, -- stud di awal
	rapat: number?, -- stud saat kena
}

local Terkam = {}

local SAMPAI = 0.24
local DATAR = Vector3.new(1, 0, 1)
local jalan = false

function Terkam.putar(o: Opsi)
	if jalan then
		return
	end
	jalan = true
	Suasana.bunyi("jeritan")
	Suasana.kejut(true)
	local tenang = Tenang()
	local jauh, rapat = o.jauh or 6, o.rapat or 1.3
	-- Cahaya dari bawah kamera: mukanya harus terbaca walau senter mati dan lampu padam.
	local pelita = Instance.new("Part")
	pelita.Size, pelita.Transparency = Vector3.new(0.05, 0.05, 0.05), 1
	pelita.Anchored, pelita.CanCollide, pelita.CanQuery, pelita.CanTouch = true, false, false, false
	local cahaya = Instance.new("PointLight")
	cahaya.Color, cahaya.Brightness, cahaya.Range = Color3.fromRGB(215, 222, 230), 1.5, 7
	cahaya.Parent = pelita
	pelita.Parent = workspace

	local mulai, kena = os.clock(), false
	RunService:BindToRenderStep("Terkam", Enum.RenderPriority.Camera.Value + 3, function()
		local kamera = workspace.CurrentCamera
		local t = os.clock() - mulai
		local dekat = 1 - (1 - math.clamp(t / SAMPAI, 0, 1)) ^ 3
		if t >= SAMPAI and not kena then
			kena = true
			Suasana.bunyi("daging")
			Suasana.bunyi("muncrat")
			Suasana.guncang(1.2, 0.5)
			DarahLayar.muncrat()
			cahaya.Color = Color3.fromRGB(235, 150, 135)
		end
		local jarak = jauh + (rapat - jauh) * dekat - 0.25 * math.clamp((t - SAMPAI) / o.detik, 0, 1)
		local kuat = if tenang then 0 else 0.09 * dekat
		local getar = Vector3.new(math.noise(t * 34, 1), math.noise(t * 34, 5), 0) * kuat
		o.pasang(kamera.CFrame * CFrame.new(getar + Vector3.new(0, 0, -jarak)) * CFrame.Angles(0, math.pi, 0), t, dekat)
		pelita.CFrame = kamera.CFrame * CFrame.new(0.4, -0.5, 0)
	end)
	task.wait(o.detik)
	RunService:UnbindFromRenderStep("Terkam")
	pelita:Destroy()
	jalan = false
end

-- Bidang lantai di bawah titik itu; dipakai supaya kamera yang jatuh berhenti di lantai, bukan di dalamnya.
local function lantai(di: Vector3): number
	local kena = workspace:Raycast(di, Vector3.new(0, -12, 0))
	return if kena then kena.Position.Y else di.Y - 4.5
end

local function lunak(t: number): number
	return t * t * (3 - 2 * t)
end

--[[
	Kepala pemain dipegang lalu diputar. Yang bergerak hanya kamera: mukanya diam menatap, tangannya menutup dari
	kiri kanan, pandangan terpuntir sampai ke belakang, lalu badannya jatuh dan mukanya melihat dari atas.

	0.00  mukanya sudah di depan, sunyi: tidak ada jeritan
	0.75  krek pertama, miring sedikit; ia memiringkan kepala, menikmati
	1.25  krek kedua, terpuntir ke belakang
	1.60  jatuh ke lantai, pandangan rebah
]]
function Terkam.putarKepala(pasang: (CFrame, number, number) -> ())
	if jalan then
		return
	end
	jalan = true
	local tenang = Tenang()
	local kamera = workspace.CurrentCamera
	local awal = CFrame.lookAt(Vector3.zero, kamera.CFrame.LookVector * DATAR) + kamera.CFrame.Position
	local rebah = lantai(awal.Position) + 0.7
	local pelita = Instance.new("Attachment")
	pelita.Parent = workspace.Terrain
	local cahaya = Instance.new("PointLight")
	cahaya.Color, cahaya.Brightness, cahaya.Range = Color3.fromRGB(214, 220, 226), 1.3, 7
	cahaya:AddTag("LampuPenting")
	cahaya.Parent = pelita
	Suasana.bunyi("napas", nil, 1.4)
	local tahap = 0
	local function saat(n: number, t: number, kapan: number, f: () -> ())
		if tahap < n and t >= kapan then
			tahap = n
			f()
		end
	end
	local mulai = os.clock()
	RunService:BindToRenderStep("Terkam", Enum.RenderPriority.Last.Value, function()
		local t = os.clock() - mulai
		saat(1, t, 0.75, function()
			Suasana.bunyi("ranting", nil, 1.8)
			Suasana.guncang(0.35, 0.3)
		end)
		saat(2, t, 1.25, function()
			Suasana.bunyi("ranting", nil, 3)
			Suasana.bunyi("daging")
			Suasana.kejut(true)
			DarahLayar.muncrat()
		end)
		saat(3, t, 1.85, function()
			Suasana.bunyi("jatuhKayu", nil, 1.3)
			Suasana.guncang(0.9, 0.4)
		end)
		local satu = lunak(math.clamp((t - 0.75) / 0.12, 0, 1))
		local dua = lunak(math.clamp((t - 1.25) / 0.13, 0, 1))
		local jatuh = math.clamp((t - 1.5) / 0.35, 0, 1) ^ 2
		-- Dengan "kurangi gerakan", pandangannya hanya miring, tidak terpuntir.
		local puntir = if tenang then 0.3 * satu else 0.45 * satu + 2.5 * dua
		local miring = if tenang then 0.2 * dua else 0.5 * satu + 0.5 * dua * (1 - jatuh) + 0.95 * jatuh
		local tinggi = awal.Position.Y + (rebah - awal.Position.Y) * jatuh
		local di = Vector3.new(awal.Position.X, tinggi, awal.Position.Z) + awal.LookVector * -0.8 * jatuh
		if jatuh > 0 then
			-- Rebah di lantai, menengadah ke arahnya.
			local melihat = CFrame.lookAt(di, awal.Position + awal.LookVector * 2.6 + Vector3.new(0, 0.4, 0))
			local terpuntir = CFrame.new(di) * awal.Rotation * CFrame.Angles(0, puntir, 0)
			kamera.CFrame = terpuntir:Lerp(melihat, jatuh) * CFrame.Angles(0, 0, miring)
		else
			kamera.CFrame = CFrame.new(di)
				* awal.Rotation
				* CFrame.Angles(0, puntir, 0)
				* CFrame.Angles(math.noise(t * 11, 2) * 0.03, 0, miring)
		end
		kamera.FieldOfView = 70 - 16 * lunak(math.clamp(t / 0.75, 0, 1)) + 22 * dua
		-- Mukanya tetap di depan badan pemain, mendekat sedikit demi sedikit.
		local jarak = 2.1 - 0.5 * math.clamp(t / 1.2, 0, 1) + 1.5 * jatuh
		local muka = CFrame.new(awal.Position + awal.LookVector * jarak + Vector3.new(0, 0.05 + 0.25 * jatuh, 0))
			* awal.Rotation
			* CFrame.Angles(0, math.pi, 0)
			* CFrame.Angles(-0.5 * jatuh, 0, 0)
		pasang(muka, t, math.clamp(0.35 + t * 0.6, 0, 1))
		pelita.WorldPosition = muka.Position + muka.LookVector * 1.3 + Vector3.new(0.4, -0.5, 0)
	end)
	task.wait(2.75)
	RunService:UnbindFromRenderStep("Terkam")
	kamera.FieldOfView = 70
	pelita:Destroy()
	jalan = false
end

--[[
	Jatuh, lalu kakinya ditarik: pandangan rebah di lantai, ruangan menjauh, tangannya sendiri yang terlihat menarik.
	Ruangnya di belakang pemain harus panjang; kalau pendek, tarikannya ikut pendek.
]]
function Terkam.seret(pasang: (CFrame, number, number) -> ())
	if jalan then
		return
	end
	jalan = true
	local tenang = Tenang()
	local kamera = workspace.CurrentCamera
	local hadap = kamera.CFrame.LookVector * DATAR
	hadap = if hadap.Magnitude > 0.1 then hadap.Unit else Vector3.zAxis
	local awal = kamera.CFrame.Position
	local rebah = lantai(awal) + 0.65
	-- Ditarik ke arah yang paling panjang.
	local arah, panjang = hadap, 0
	for i = 0, 7 do
		local a = CFrame.Angles(0, i * math.pi / 4, 0) * hadap
		local kena = workspace:Raycast(Vector3.new(awal.X, rebah + 0.8, awal.Z), a * 26)
		local d = if kena then kena.Distance - 3.5 else 22
		if d > panjang + 1 then
			arah, panjang = a, d
		end
	end
	local pelita = Instance.new("Attachment")
	pelita.Parent = workspace.Terrain
	local cahaya = Instance.new("PointLight")
	cahaya.Color, cahaya.Brightness, cahaya.Range = Color3.fromRGB(200, 208, 220), 1.1, 9
	cahaya:AddTag("LampuPenting")
	cahaya.Parent = pelita
	Suasana.kejut(true)
	Suasana.bunyi("jatuhKayu", nil, 1.4)
	local tahap = 0
	local mulai = os.clock()
	RunService:BindToRenderStep("Terkam", Enum.RenderPriority.Last.Value, function()
		local t = os.clock() - mulai
		local jatuh = math.clamp(t / 0.32, 0, 1) ^ 2
		-- Tiga hentakan, makin cepat.
		local tarik = 0
		for i, x in { { 0.7, 0.45, 0.2 }, { 1.3, 0.4, 0.28 }, { 1.85, 0.75, 0.52 } } do
			tarik += x[3] * lunak(math.clamp((t - x[1]) / x[2], 0, 1))
			if t >= x[1] and tahap < i then
				tahap = i
				Suasana.bunyi(if i == 3 then "jeritan" else "tawa1", nil, 0.9)
				Suasana.guncang(0.4 + 0.2 * i, 0.4)
				if i == 3 then
					DarahLayar.muncrat()
				end
			end
		end
		local dasar = Vector3.new(awal.X, awal.Y + (rebah - awal.Y) * jatuh, awal.Z)
		local di = dasar + arah * panjang * tarik
		local goyang = if tenang then 0 else 0.05 * jatuh
		-- Badannya telentang: kakinya di arah tarikan, jadi yang terlihat justru yang menariknya.
		local lihat = CFrame.lookAt(di, di + arah * 5 + Vector3.new(0, 1.5, 0))
		kamera.CFrame = kamera.CFrame.Rotation:Lerp(lihat.Rotation, math.clamp(t / 0.35, 0, 1))
				* CFrame.Angles(math.noise(t * 8, 1) * goyang, 0, math.noise(t * 6, 4) * goyang * 3 + 0.12 * jatuh)
			+ di
		local muka = CFrame.lookAt(
			di + arah * (3.7 - 1.7 * lunak(math.clamp((t - 2) / 0.5, 0, 1))) + Vector3.new(0, 0.95, 0),
			di
		)
		pasang(muka, t, math.clamp(t / 2.4, 0, 1))
		pelita.WorldPosition = di + arah * 1.6 + Vector3.new(0, 0.9, 0)
		cahaya.Brightness = 1.1 * (if t > 2.55 then 0 else 1)
	end)
	task.wait(2.75)
	RunService:UnbindFromRenderStep("Terkam")
	pelita:Destroy()
	jalan = false
end

return Terkam
