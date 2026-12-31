--!strict
-- Properti kampung. Setiap fungsi menerima builder yang sudah berada di kerangka propertinya.

local Builder = require("../Builder")
local Palette = require("../Palette")

type Builder = Builder.Builder
type Spec = { [string]: any }

local Properti: { [string]: (b: Builder, spec: Spec, random: () -> number) -> () } = {}

function Properti.pisang(b, _spec, random)
	for stem = 1, 3 do
		local angle = stem * 2.1 + random()
		local x, z = math.cos(angle) * 1.6, math.sin(angle) * 1.6
		local height = 6.5 + random() * 3
		b:post("BatangPisang", x, z, -0.5, height, 0.8 + random() * 0.25, Palette.batang)
		for leaf = 1, 6 do
			local yaw = leaf * 60 + random() * 35
			local droop = 14 + leaf * 6 + random() * 5
			local long = 4.2 + random() * 1.6
			local flat = math.cos(math.rad(droop)) * long
			local base = vector.create(x, height + 0.3, z)
			local tip = base
				+ vector.create(
					math.cos(math.rad(yaw)) * flat,
					math.sin(math.rad(25 - droop)) * long,
					math.sin(math.rad(yaw)) * flat
				)
			local style = if random() < 0.25 then Palette.daunKering else Palette.daun
			b:beam("DaunPisang", base, tip, 1.3, 0.1, style)
		end
	end
end

function Properti.bambu(b, _spec, random)
	for i = 1, 9 do
		local angle = i * 2.4
		local radius = 0.35 + i * 0.2
		local height = 15 + random() * 8
		local x, z = math.cos(angle) * radius, math.sin(angle) * radius
		local lean = 1 + random() * 0.8
		local foot, tip = vector.create(x, -1, z), vector.create(x * lean, height, z * lean)
		b:beam("RumpunBambu", foot, tip, 0.4, 0.4, Palette.bambuTua)
		-- Helai daun tipis menjuntai dari separuh atas batang.
		for leaf = 1, 6 do
			local from = foot + (tip - foot) * (0.45 + leaf * 0.09)
			local yaw = angle + leaf * 1.9 + random()
			local reach = 2 + random() * 2.2
			local to = from
				+ vector.create(math.cos(yaw) * reach, 0.5 - leaf * 0.2 - random() * 1.2, math.sin(yaw) * reach)
			b:beam("DaunBambu", from, to, 0.7, 0.06, if random() < 0.2 then Palette.daunKering else Palette.daun)
		end
	end
end

function Properti.rumput(b, spec, random)
	local spread = spec.spread or 2.5
	for i = 1, 14 do
		local x, z = (random() - 0.5) * 2 * spread, (random() - 0.5) * 2 * spread
		local lean = 0.25 + random() * 0.5
		local yaw = random() * 2 * math.pi
		b:beam(
			"Rumput",
			vector.create(x, -0.2, z),
			vector.create(x + math.cos(yaw) * lean, 0.7 + random() * 1.1, z + math.sin(yaw) * lean),
			0.22,
			0.05,
			if i % 4 == 0 then Palette.daunKering else Palette.daun
		)
	end
end

function Properti.jemuran(b, _spec, random)
	for _, x in { -4, 4 } do
		b:post("TiangJemuran", x, 0, -0.5, 6, 0.3, Palette.bambuTua)
	end
	b:box("TaliJemuran", -4, 5.6, -0.04, 4, 5.68, 0.04, Palette.kabel)
	local cloth = { "#8f8a80", "#4d2f33", "#33424d", "#a39b88" }
	for i = 1, 4 do
		local x = -3.4 + (i - 1) * 1.85
		local width, length = 1.25 + random() * 0.4, 1.8 + random() * 1.4
		b:box(
			"Kain",
			x,
			5.66 - length,
			-0.11 - i * 0.01,
			x + width,
			5.74,
			0.11 + i * 0.01,
			Palette.style(cloth[i], "Fabric", { canCollide = false })
		)
	end
end

function Properti.sumur(b, _spec, _random)
	local rim = Palette.semen
	b:box("BibirSumur", -2, -1, -2, 2, 2.4, -1.4, rim)
	b:box("BibirSumur", -2, -1, 1.4, 2, 2.4, 2, rim)
	b:box("BibirSumur", -2, -1, -1.4, -1.4, 2.4, 1.4, rim)
	b:box("BibirSumur", 1.4, -1, -1.4, 2, 2.4, 1.4, rim)
	b:box("AirSumur", -1.4, -1, -1.4, 1.4, 0.7, 1.4, Palette.style("#050607", "Glass", { reflectance = 0.2 }))
	for _, x in { -1.9, 1.6 } do
		b:box("TiangSumur", x, 2.4, -0.15, x + 0.3, 7, 0.15, Palette.kayuTua)
	end
	b:add("Kerekan", "Cylinder", vector.create(0, 6.4, 0), vector.create(3.2, 0.35, 0.35), vector.zero, Palette.besi)
	b:box("TaliTimba", -0.05, 3.3, -0.05, 0.05, 6.4, 0.05, Palette.tali)
	b:post("Timba", 0, 0, 2.6, 3.4, 0.9, Palette.besi)
end

function Properti.gerobak(b, _spec, _random)
	b:box("BakGerobak", -1.6, 1.6, -2.4, 1.6, 3.4, 2.4, Palette.style("#4a5a4c", "WoodPlanks"))
	for _, x in { -1.45, 1.25 } do
		for _, z in { -2.25, 2.05 } do
			b:box("TiangGerobak", x, 3.4, z, x + 0.2, 6.6, z + 0.2, Palette.kayuTua)
		end
	end
	b:box("AtapGerobak", -1.9, 6.6, -2.7, 1.9, 6.8, 2.7, Palette.atap.seng)
	for _, x in { -1.8, 1.8 } do
		b:add(
			"Roda",
			"Cylinder",
			vector.create(x, 1.2, 0.6),
			vector.create(0.4, 2.4, 2.4),
			vector.zero,
			Palette.kayuTua
		)
	end
	b:box("Standar", -0.2, 0, -2.1, 0.2, 1.6, -1.8, Palette.kayuTua)
	b:box("Gagang", -1.3, 2.6, 2.4, 1.3, 2.8, 3.9, Palette.kayuTua)
end

function Properti.warung(b, _spec, _random)
	b:box("LantaiWarung", -5, -1, -3.5, 5, 0.4, 3.5, Palette.semen)
	local wall = Palette.style("#4f6157", "WoodPlanks")
	-- Atap miring turun ke belakang; sisi bawahnya dihitung supaya dinding bertemu pas.
	local slope, roofY, roofZ, thick = 6, 8.4, -0.3, 0.25
	local function under(z: number): number
		return roofY - (z - roofZ) * math.tan(math.rad(slope)) - thick / 2 / math.cos(math.rad(slope))
	end
	local low, high = under(2.7), under(-2.3)
	b:box("DindingWarung", -4.6, 0.4, 2.7, 4.6, low + 0.02, 3.1, wall)
	for _, x in { -4.4, 4.4 } do
		b:box("DindingWarung", x - 0.2, 0.4, -2.3, x + 0.2, low, 2.7, wall)
		b:add(
			"DindingWarung",
			"Wedge",
			vector.create(x, (low + high) / 2, 0.2),
			vector.create(0.4, high - low, 5),
			vector.create(0, 180, 0),
			wall
		)
	end
	b:box("MejaWarung", -4.2, 0.4, -2.3, 4.2, 3.4, -1.6, Palette.kayu)
	for i = 0, 6 do
		b:box(
			"PapanTutup",
			-4.2 + i * 1.2,
			3.4,
			-2.1 + (i % 2) * 0.12,
			-4.2 + (i + 1) * 1.2,
			7.2,
			-1.8 + (i % 2) * 0.12,
			Palette.kayuTua
		)
	end
	b:box("AmbangWarung", -4.2, 7.2, -2.3, 4.2, high + 0.05, -1.6, wall)
	b:add(
		"AtapWarung",
		"Block",
		vector.create(0, roofY, roofZ),
		vector.create(10.6, thick, 8.6),
		vector.create(slope, 0, 0),
		Palette.atap.seng
	)
	b:box("BangkuWarung", -3.6, 1.7, -4.9, 1.6, 1.95, -4, Palette.bambu)
	for _, x in { -3.3, 1.1 } do
		b:box("KakiBangku", x, 0, -4.7, x + 0.2, 1.7, -4.2, Palette.bambuTua)
	end
end

function Properti.tong(b, _spec, _random)
	b:post("TongSampah", 0, 0, 0, 2.6, 1.9, Palette.style("#2f3f4d", "CorrodedMetal"))
	b:post("TutupTong", 0.12, 0.06, 2.6, 2.75, 2.1, Palette.besi)
end

return Properti
