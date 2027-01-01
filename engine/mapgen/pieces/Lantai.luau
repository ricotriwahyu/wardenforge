--!strict
-- Benda besar antarlantai dan kamar jenazah: tangga bordes, lift, laci jenazah. Sumbunya sama dengan Isi.luau.

local Builder = require("../Builder")
local Palette = require("../Palette")
local Tulisan = require("../Tulisan")

type B = Builder.Builder

local s = Palette.style
local v = vector.create

local BAJA = s("#7d8486", "Metal")
local GELAP = s("#0c0e0f", "SmoothPlastic")

local Lantai = {}

-- Naik ke +Z dari `at` sampai bordes; `blocked` menutup bordesnya dengan plafon dan balok yang runtuh.
function Lantai.tangga(b: B, spec: any, _random: () -> number)
	local half, count = (spec.width or 5) / 2, math.clamp(math.round(spec.count or 8), 3, 12)
	local RISE, RUN = 0.65, 1.15
	local beton = s(spec.color or "#7f7d74", "Concrete")
	local tepi = s("#4a4a45", "Concrete")
	local long, high = count * RUN, count * RISE
	for i = 1, count do
		local z = (i - 1) * RUN
		b:box("AnakTangga", -half, 0, z, half, i * RISE - 0.1, z + RUN, beton)
		b:box("BibirTangga", -half, i * RISE - 0.1, z - 0.12, half, i * RISE, z + RUN, tepi)
	end
	b:box("Bordes", -half, 0, long, half, high, long + 4, beton)
	for _, side in { -1, 1 } do
		local x = side * (half - 0.2)
		for i = 0, 3 do
			-- Tepat di tengah sebuah anak tangga.
			local step = math.round((count - 1) * i / 3)
			local z = (step + 0.5) * RUN
			b:box(
				"TiangPegangan",
				x - 0.15,
				(step + 1) * RISE,
				z - 0.15,
				x + 0.15,
				z / RUN * RISE + 3.3,
				z + 0.15,
				BAJA
			)
		end
		b:beam(
			"Pegangan",
			v(x, 0.5 / RUN * RISE + 3.3, 0.5),
			v(x, (long - 0.5) / RUN * RISE + 3.3, long - 0.5),
			0.2,
			0.2,
			BAJA
		)
	end
	if spec.blocked ~= false then
		local puing = s("#5a564c", "Concrete")
		b:beam(
			"BalokRuntuh",
			v(-half + 0.4, high - 0.1, long + 1.6),
			v(half - 0.5, high + 4, long + 3.2),
			0.6,
			0.6,
			puing
		)
		b:beam(
			"BalokRuntuh",
			v(half - 0.5, high - 0.1, long + 1.1),
			v(-half + 0.6, high + 3.4, long + 2.2),
			0.45,
			0.45,
			s("#4b3524", "Wood")
		)
		for i = 1, 6 do
			local a = i * 2.4
			b:add(
				"PuingBordes",
				"Block",
				v(math.cos(a) * half * 0.6, high + 0.35, long + 2.5 + math.sin(a) * 0.9),
				v(1.5, 0.9, 1.1),
				v(8 * math.cos(a), a * 57, 6 * math.sin(a)),
				puing
			)
		end
	end
end

-- Pintu lift di tembok. `open` = lebar celah pintunya, 0 tertutup sampai 1 terbuka penuh.
function Lantai.lift(b: B, spec: any, _random: () -> number)
	local wide, high = 4.4, 7.6
	local rangka = s("#4c5254", "Metal")
	for _, side in { -1, 1 } do
		local a, c = side * wide / 2, side * (wide / 2 + 0.5)
		b:box("RangkaLift", math.min(a, c), 0, -0.6, math.max(a, c), high, 0, rangka)
	end
	b:box("RangkaLift", -wide / 2 - 0.5, high, -0.6, wide / 2 + 0.5, high + 1.2, 0, rangka)
	b:box("LubangLift", -wide / 2, 0, -0.1, wide / 2, high, 0, GELAP)
	local gap = math.clamp(spec.open or 0.25, 0, 1) * (wide / 2 - 0.3)
	b:box("DaunLift", -wide / 2, 0, -0.4, -gap, high, -0.1, BAJA)
	b:box("DaunLift", gap, 0, -0.4, wide / 2, high, -0.1, BAJA)
	b:box(
		"AngkaLift",
		-0.9,
		high + 0.25,
		-0.7,
		0.9,
		high + 0.95,
		-0.6,
		s("#141210", "SmoothPlastic", {
			children = Tulisan.onBox(spec.text or "4", v(1.8, 0.7, 0.1), "#d8452e", nil, "Code"),
		})
	)
	b:box(
		"TombolLift",
		wide / 2 + 0.14,
		3.6,
		-0.68,
		wide / 2 + 0.36,
		3.9,
		-0.6,
		s("#d8a23c", "Neon", { castShadow = false })
	)
end

-- Lemari pendingin kamar jenazah: tiga kolom dua baris, satu laci tertarik dan kosong.
function Lantai.laci(b: B, spec: any, _random: () -> number)
	local columns = math.clamp(math.round(spec.count or 3), 1, 6)
	local W, H, DEEP = 2.6, 2.7, 2.2
	local half = columns * W / 2
	b:box("BadanLaci", -half - 0.15, 0, -DEEP, half + 0.15, H * 2 + 0.3, 0, s("#5f676a", "Metal"))
	for column = 1, columns do
		for row = 0, 1 do
			local x, y = -half + (column - 0.5) * W, 0.15 + row * H
			local pulled = spec.open ~= false and row == 0 and column == math.ceil(columns / 2)
			if pulled then
				b:box("MulutLaci", x - 1.15, y + 0.15, -DEEP - 0.06, x + 1.15, y + H - 0.15, -DEEP, GELAP)
				b:box("AlasLaci", x - 1, y + 0.6, -DEEP - 2.6, x + 1, y + 0.75, -DEEP - 0.06, BAJA)
				b:box(
					"KainLaci",
					x - 0.8,
					y + 0.75,
					-DEEP - 2.3,
					x + 0.7,
					y + 0.95,
					-DEEP - 0.5,
					s("#b9b6a6", "Fabric")
				)
				b:box("PintuLaci", x - 1.15, y + 0.15, -DEEP - 2.8, x + 1.15, y + H - 0.15, -DEEP - 2.6, BAJA)
				b:box("GagangLaci", x - 0.4, y + 1.2, -DEEP - 2.95, x + 0.4, y + 1.35, -DEEP - 2.8, GELAP)
			else
				b:box("PintuLaci", x - 1.15, y + 0.15, -DEEP - 0.15, x + 1.15, y + H - 0.15, -DEEP, BAJA)
				b:box("GagangLaci", x - 0.4, y + 1.2, -DEEP - 0.3, x + 0.4, y + 1.35, -DEEP - 0.15, GELAP)
			end
		end
	end
end

return Lantai
