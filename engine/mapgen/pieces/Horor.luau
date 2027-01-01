--!strict
--[[
	Perlengkapan seram: ubin dan kaca pecah, jaring laba-laba, cermin, TV, rantai, loker, kabel, berkas cahaya, bocor.
	Aturan sumbunya sama dengan Isi.luau; noda tembok dan lantai ada di Noda.luau.
]]

local Builder = require("../Builder")
local Cari = require("../Cari")
local Noda = require("./Noda")
local Palette = require("../Palette")
local Tulisan = require("../Tulisan")

type B = Builder.Builder
type Style = Builder.Style
type Spec = { [string]: any }
type Random = () -> number

local s = Palette.style
local v = vector.create

local BESI = s("#57564f", "Metal")
local KARET = s("#16171a", "Rubber", { canCollide = false })

local Horor: { [string]: (b: B, spec: Spec, random: Random) -> () } = {}

local function between(random: Random, low: number, high: number): number
	return low + random() * (high - low)
end

local stain, disc, line, cap = Noda.layer, Noda.disc, Noda.line, Noda.cap

-- ── Ubin dan kaca ───────────────────────────────────────────────────────────

-- Ubin yang hilang memperlihatkan adukan di bawahnya; yang longgar terangkat, yang pecah tinggal keping.
function Horor.ubinPecah(b, spec, random)
	local TILE = 1.25
	local size = spec.size or { 6, 5 }
	local nx, nz = math.max(2, math.round(size[1] / TILE)), math.max(2, math.round(size[2] / TILE))
	local bed = stain("#2b2823", "Ground")
	local color = spec.color or "#7a7a6e"
	local tile = s(color, "Marble", { canCollide = false })
	local function gone(i: number, k: number): boolean
		local dx, dz = (i - (nx + 1) / 2) / (nx / 2), (k - (nz + 1) / 2) / (nz / 2)
		return dx * dx + dz * dz < between(random, 0.35, 1.15)
	end
	for i = 1, nx do
		for k = 1, nz do
			if not gone(i, k) then
				continue
			end
			local x, z = (i - (nx + 1) / 2) * TILE, (k - (nz + 1) / 2) * TILE
			b:box("AdukanUbin", x - TILE / 2, -0.02, z - TILE / 2, x + TILE / 2, 0.045, z + TILE / 2, bed)
			local luck = random()
			if luck < 0.3 then
				-- Masih utuh tetapi lepas dari adukannya.
				local tilt = between(random, 3, 9)
				b:add(
					"UbinLepas",
					"Block",
					v(x, 0.1 + math.sin(math.rad(tilt)) * 0.55, z),
					v(1.16, 0.09, 1.16),
					v(tilt, between(random, -16, 16), between(random, -4, 4)),
					tile
				)
			elseif luck < 0.75 then
				for n = 1, 3 do
					local w = between(random, 0.16, 0.42)
					b:add(
						"KepingUbin",
						"Wedge",
						v(x + (n - 2) * 0.42, 0.1, z + between(random, -0.4, 0.4)),
						v(0.09, w, between(random, 0.25, 0.6)),
						v(0, random() * 360, 90),
						tile
					)
				end
			end
		end
	end
end

local KACA = s("#a9bcbb", "Glass", {
	transparency = 0.4,
	reflectance = 0.15,
	canCollide = false,
	castShadow = false,
	extra = { CanQuery = false, CanTouch = false },
})

-- Serpihan rebah dalam kipas: rapat di dekat asalnya, jarang di ujung.
function Horor.kacaPecah(b, spec, random)
	local spread = spec.spread or 2.4
	for i = 1, math.clamp(spec.count or 26, 4, 60) do
		local far = random() ^ 1.4 * spread
		local a = random() * math.pi * 2
		local x, z = math.cos(a) * far, math.sin(a) * far
		local size = between(random, 0.12, 0.34) * (if i % 6 == 0 then 2.3 else 1)
		b:add(
			"SerpihKaca",
			"Wedge",
			v(x, 0.05 + (i % 3) * 0.02, z),
			v(0.04, size, size * between(random, 0.8, 1.9)),
			-- Rebah (tebalnya ke atas), sedikit ada yang terangkat.
			v(0, random() * 360, 90 + (if i % 5 == 0 then between(random, -16, 16) else 0)),
			KACA
		)
	end
end

-- ── Jaring laba-laba ────────────────────────────────────────────────────────

-- Jaring sudut: mencari sendiri pojok tembok terdekat dan plafonnya, lalu membentang miring menghadap ruangan.
function Horor.jaring(b, spec, random)
	local size = spec.size or 2.6
	local function seek(x: number, y: number, z: number, from: vector): number?
		local origin = b:toWorld(from)
		return Cari.ray(b.pieces, origin, b:toWorld(from + v(x, y, z)) - origin, 60, Cari.solid)
	end
	local eye = v(0, 0, -0.35)
	local left, right = seek(-1, 0, 0, eye), seek(1, 0, 0, eye)
	local side = if (left or 99) < (right or 99) then -1 else 1
	local across = math.min(left or 99, right or 99)
	if across > 30 then
		table.insert(b.problems, "cobweb: no wall corner within 30 studs; put it near a corner of the room")
		return
	end
	local corner = side * across
	local up = if spec.y then 0 else seek(0, 1, 0, v(corner - side * 0.35, 0, -0.35)) or 0
	local thread = stain("#c9c7be", "SmoothPlastic", 0.35)
	local C = v(corner, up, 0)
	local A, D = C + v(-side * size, -size * 0.95, 0), C + v(0, -size * 0.95, -size)
	local rays = {}
	for i = 0, 6 do
		local f = i / 6
		-- Ujung tengah menggantung sedikit lebih rendah dari tambatannya di tembok.
		local tip = A + (D - A) * f + v(0, -math.sin(f * math.pi) * size * 0.16, 0)
		local out = C + (tip - C) * (if i == 0 or i == 6 then 1 else between(random, 0.82, 1))
		table.insert(rays, out)
		b:beam("Jaring", C, out, 0.022, 0.022, thread)
	end
	for ring = 1, 7 do
		local f = (ring / 7.4) ^ 1.15
		for i = 1, 6 do
			if ring > 3 and random() < 0.14 then
				continue -- helai yang sudah putus
			end
			local p, q = C + (rays[i] - C) * f, C + (rays[i + 1] - C) * f
			b:beam("Jaring", p, q, 0.016, 0.016, thread)
		end
	end
	-- Helai debu yang menjuntai.
	for i = 2, 6, 2 do
		local p = C + (rays[i] - C) * between(random, 0.5, 0.95)
		b:beam("Jaring", p, p + v(between(random, -0.06, 0.06), -between(random, 0.4, 1.3), 0), 0.02, 0.02, thread)
	end
end

-- ── Benda ───────────────────────────────────────────────────────────────────

function Horor.cermin(b, spec, random)
	local wide, high = spec.width or 2.6, spec.height or 4
	local half, tall = wide / 2, high / 2
	local wood = s(spec.color or "#38281c", "Wood")
	b:box("BingkaiCermin", -half - 0.2, -tall - 0.2, -0.22, -half, tall + 0.2, 0, wood)
	b:box("BingkaiCermin", half, -tall - 0.2, -0.22, half + 0.2, tall + 0.2, 0, wood)
	b:box("BingkaiCermin", -half, tall, -0.22, half, tall + 0.2, 0, wood)
	b:box("BingkaiCermin", -half, -tall - 0.2, -0.22, half, -tall, 0, wood)
	b:box(
		"KacaCermin",
		-half,
		-tall,
		-0.12,
		half,
		tall,
		0,
		s("#7f8b8c", "Glass", { reflectance = 0.7, tags = { "Cermin" } })
	)
	-- Bercak hitam di tepi: perak di balik kaca yang sudah lepas.
	local old = stain("#15140f", "SmoothPlastic", 0.45)
	for i = 1, 22 do
		local edge, along = i % 4, between(random, -0.95, 0.95)
		local inset = random() ^ 2 * 0.3
		local size = between(random, 0.08, 0.26)
		local u = if edge < 2 then along * (half - 0.15) else (if edge == 2 then -1 else 1) * (half - 0.14 - inset)
		local w = if edge < 2 then (if edge == 0 then -1 else 1) * (tall - 0.14 - inset) else along * (tall - 0.15)
		disc(b, "wall", "BercakCermin", u, w, 0.162 + i * 0.00005, size, old)
	end
	if spec.cracked then
		local cu, cw = half * between(random, -0.35, 0.35), tall * between(random, 0, 0.45)
		local white = stain("#d7dedd", "SmoothPlastic", 0.15)
		local tips: { { number } } = {}
		for i = 1, 9 do
			local a = i / 9 * math.pi * 2 + between(random, -0.25, 0.25)
			local du, dw = math.cos(a), math.sin(a)
			local reach = math.min(
				if math.abs(du) > 0.01 then ((if du > 0 then half else -half) - cu) / du else 99,
				if math.abs(dw) > 0.01 then ((if dw > 0 then tall else -tall) - cw) / dw else 99
			) * (if i % 3 == 0 then 0.55 else 0.985)
			local bend = between(random, -0.12, 0.12)
			local m = { cu + du * reach * 0.5 - dw * bend, cw + dw * reach * 0.5 + du * bend }
			line(b, "wall", "RetakCermin", { cu, cw }, m, 0.035, 0.1695, white)
			line(b, "wall", "RetakCermin", m, { cu + du * reach, cw + dw * reach }, 0.022, 0.1695, white)
			table.insert(tips, { cu + du * math.min(reach, 0.42), cw + dw * math.min(reach, 0.42) })
		end
		for i, tip in tips do
			if i % 4 ~= 0 then
				line(b, "wall", "RetakCermin", tip, tips[i % #tips + 1], 0.02, 0.1695, white)
			end
		end
	end
end

-- TV tabung. `on`: layarnya semut dan menerangi ruangan.
function Horor.televisi(b, spec, random)
	local body = s(spec.color or "#3a2d22", "Wood")
	local plastic = s("#1d1c1a", "SmoothPlastic")
	local lit = spec.on ~= false
	b:box("BadanTV", -1.5, 0.15, -0.9, 1.5, 2.35, 0.55, body)
	b:box("PunggungTV", -1, 0.4, 0.55, 1, 2, 1, plastic)
	for _, x in { -1.2, 1 } do
		b:box("KakiTV", x, 0, -0.7, x + 0.2, 0.15, 0.4, plastic)
	end
	b:box("BingkaiTV", -1.38, 0.3, -0.98, 0.72, 2.2, -0.9, plastic)
	b:box("PanelTV", 0.84, 0.3, -0.96, 1.4, 2.2, -0.9, s("#55504a", "Metal"))
	for i = 0, 1 do
		b:add("KenopTV", "Cylinder", v(1.1, 1.85 - i * 0.5, -1.02), v(0.14, 0.34, 0.34), v(0, 90, 0), plastic)
	end
	for i = 0, 5 do
		b:box("KisiTV", 0.9, 0.42 + i * 0.16, -1.01, 1.3, 0.48 + i * 0.16, -0.96, plastic)
	end
	local x0, x1, y0, y1 = -1.24, 0.58, 0.44, 2.06
	local screen: Style = if lit
		then s("#39464d", "Neon", {
			tags = { "LayarTV" },
			castShadow = false,
			children = {
				{
					name = "Cahaya",
					className = "SurfaceLight",
					properties = {
						Color = { 0.66, 0.8, 0.9 },
						Range = spec.range or 18,
						Brightness = spec.brightness or 1.6,
						Angle = 120,
						Face = "Front",
						Shadows = true,
					},
				},
			},
		})
		else s("#0c0f10", "Glass", { reflectance = 0.25, tags = { "LayarTV" } })
	b:box("LayarTV", x0, y0, -1.03, x1, y1, -0.98, screen)
	if lit then
		-- Semut: baris-baris pendek terang gelap. Modul SetHidup mengacaknya saat permainan berjalan.
		local rows = 17
		for row = 0, rows - 1 do
			local u = x0
			while u < x1 - 0.02 do
				local w = math.min(between(random, 0.05, 0.3), x1 - u)
				local tone = math.floor(between(random, 4, 84))
				if random() < 0.72 then
					local low = y0 + row * (y1 - y0) / rows
					b:box(
						"SemutTV",
						u,
						low,
						-1.075,
						u + w,
						low + (y1 - y0) / rows,
						-1.03,
						stain(string.format("#%02x%02x%02x", tone, tone + 6, math.min(255, tone + 14)), "Neon")
					)
				end
				u += w
			end
		end
	else
		b:beam(
			"KilapTV",
			v(x0 + 0.2, y1 - 0.25, -1.05),
			v(x0 + 0.7, y1 - 0.12, -1.05),
			0.03,
			0.05,
			stain("#5c6a6e", "SmoothPlastic", 0.5)
		)
	end
	b:add("DudukanAntena", "Ball", v(0, 2.42, 0), v(0.36, 0.36, 0.36), v(0, 0, 0), plastic)
	for _, side in { -1, 1 } do
		b:beam("AntenaTV", v(0, 2.45, 0), v(side * 1.1, 4.1, between(random, -0.2, 0.3)), 0.05, 0.05, BESI)
	end
end

-- Rantai menggantung, mata rantainya bergantian menghadap.
function Horor.rantai(b, spec, random)
	local LINK = 0.5
	local drop = spec.drop or 4
	local iron = if spec.color
		then s(spec.color, "CorrodedMetal", { canCollide = false })
		else s("#3d342c", "CorrodedMetal", { canCollide = false })
	local count = math.clamp(spec.count or 1, 1, 6)
	for n = 1, count do
		local x = (n - (count + 1) / 2) * 0.9
		local z = if count > 1 then between(random, -0.25, 0.25) else 0
		local links = math.max(3, math.round(drop * (if n % 2 == 0 then 0.75 else 1) / (LINK * 0.78)))
		for i = 0, links - 1 do
			local y = -i * LINK * 0.78 - LINK / 2
			b:pose(v(x, y, z), v(0, if i % 2 == 0 then 12 else 102, 0), function()
				for _, side in { -0.13, 0.13 } do
					b:post("Rantai", side, 0, -LINK / 2 + 0.05, LINK / 2 - 0.05, 0.075, iron)
				end
				for _, h in { -LINK / 2 + 0.04, LINK / 2 - 0.04 } do
					b:add("Rantai", "Cylinder", v(0, h, 0), v(0.3, 0.075, 0.075), v(0, 0, 0), iron)
				end
			end)
		end
		if spec.hook ~= false and n == 1 then
			local y = -links * LINK * 0.78 - 0.1
			local last = v(x, y + 0.1, z)
			for i = 0, 7 do
				local a = math.rad(90 - i * 36)
				local p = v(x + 0.24 - math.cos(a + math.pi) * 0.24 - 0.24, y - 0.45 + math.sin(a) * 0.3, z)
				b:beam("Kait", last, p, 0.1, 0.1, iron)
				last = p
			end
		end
	end
end

-- Deretan loker, punggung di z = 0. `open`: nomor pintu yang menganga.
function Horor.loker(b, spec, random)
	local WIDE, DEEP, HIGH = 1.5, 1.5, spec.height or 6.6
	local count = math.clamp(spec.count or 4, 1, 12)
	local color = spec.color or "#4a5a58"
	local skin = s(color, "Metal")
	local dark = s("#0c0d0d", "SmoothPlastic", { canCollide = false })
	local opened: { [number]: boolean } = {}
	for _, n in if type(spec.open) == "table" then spec.open else { spec.open } do
		opened[n] = true
	end
	local left = -count * WIDE / 2
	b:box("AlasLoker", left, 0, -DEEP + 0.1, -left, 0.35, 0, s("#25292a", "Metal"))
	b:box("AtapLoker", left, HIGH, -DEEP, -left, HIGH + 0.1, 0, skin)
	b:box("PunggungLoker", left, 0.35, -0.08, -left, HIGH, 0, skin)
	for i = 0, count do
		local x = math.clamp(left + i * WIDE, left + 0.07, -left - 0.07)
		b:box("SekatLoker", x - 0.07, 0.35, -DEEP + 0.07, x + 0.07, HIGH, -0.08, skin)
	end
	for n = 1, count do
		local x0 = left + (n - 1) * WIDE + 0.06
		local w = WIDE - 0.12
		local rusty = random() < 0.25
		local function door()
			b:box("PintuLoker", 0, 0.45, -0.07, w, HIGH - 0.1, 0, skin)
			for k = 0, 3 do
				b:box("KisiLoker", w * 0.25, HIGH - 0.75 - k * 0.2, -0.12, w * 0.75, HIGH - 0.66 - k * 0.2, -0.07, dark)
			end
			b:box("GagangLoker", w - 0.3, HIGH * 0.46, -0.17, w - 0.2, HIGH * 0.46 + 0.5, -0.07, BESI)
			b:box(
				"NomorLoker",
				w / 2 - 0.25,
				HIGH - 1.75,
				-0.12,
				w / 2 + 0.25,
				HIGH - 1.45,
				-0.07,
				s("#b9b196", "Metal", {
					children = Tulisan.onBox(
						tostring((spec.first or 1) + n - 1),
						v(0.5, 0.3, 0.04),
						"#1a1815",
						"Front"
					),
				})
			)
			if rusty then
				cap(b, "wall", Noda.TEX.awan, w * 0.5, 1.2, w * 0.8, 1.3, random() * 360, 0.1, "#2e1c11", 0.35)
				cap(b, "wall", Noda.TEX.bulat, w * 0.4, 1.1, 0.3, 1.8, 0, 0.105, "#26160c", 0.45)
			end
		end
		if opened[n] then
			b:pose(v(x0, 0, -DEEP + 0.07), v(0, -between(random, 62, 96), 0), door)
			for _, y in { 1, HIGH - 1.1 } do
				b:box("EngselLoker", x0 - 0.01, y, -DEEP - 0.03, x0 + 0.16, y + 0.35, -DEEP + 0.14, BESI)
			end
			b:box(
				"RakLoker",
				math.max(x0 - 0.04, left + 0.05),
				HIGH - 1.3,
				-DEEP + 0.32,
				math.min(x0 + w + 0.04, -left - 0.05),
				HIGH - 1.24,
				-0.08,
				skin
			)
			if random() < 0.7 then
				b:box(
					"BajuLoker",
					x0 + 0.35,
					2.1,
					-1,
					x0 + 0.95,
					HIGH - 1.3,
					-0.5,
					s("#6b6a5d", "Fabric", { canCollide = false })
				)
			end
		else
			b:pose(v(x0, 0, -DEEP + 0.07), v(0, 0, 0), door)
		end
	end
end

-- Kabel putus yang menjuntai dari plafon. `spark`: ujungnya memercik (modul SetHidup).
function Horor.kabelPutus(b, spec, random)
	local drop = spec.drop or 3.5
	for i = 1, math.clamp(spec.count or 4, 1, 10) do
		local a = random() * 6.28
		local x, z = math.cos(a) * between(random, 0, 0.7), math.sin(a) * between(random, 0, 0.7)
		local long = drop * between(random, 0.45, 1)
		local swing = v(math.cos(a + 1), 0, math.sin(a + 1)) * between(random, 0.3, 1.1)
		local last = v(x, 0, z)
		for k = 1, 7 do
			local f = k / 7
			local p = v(x, -long * f, z) + swing * (math.sin(f * 2.6) * 0.6 + f * f * 0.5)
			b:beam("KabelPutus", last, p, 0.09, 0.09, KARET)
			last = p
		end
		b:add(
			"UjungKabel",
			"Block",
			last + v(0, -0.1, 0),
			v(0.05, 0.22, 0.05),
			v(between(random, -20, 20), 0, between(random, -20, 20)),
			s("#b0703a", "Metal", {
				canCollide = false,
				tags = if spec.spark and i == 1 then { "Percik" } else nil,
			})
		)
	end
	b:box("LubangKabel", -0.6, -0.06, -0.5, 0.6, 0.02, 0.5, s("#0b0a09", "SmoothPlastic", { canCollide = false }))
end

-- ── Cahaya dan air ──────────────────────────────────────────────────────────

-- Berkas cahaya dari lubang plafon atau jendela tinggi. Beam asli: memudar di tepi, di pangkal, dan di lantai.
function Horor.berkas(b, spec, _random)
	local wide, lean = spec.width or 3, spec.lean or 2.5
	local drop = (Cari.ray(b.pieces, b:toWorld(v(0, -0.3, 0)), v(0, -1, 0), 60, Cari.solid) or 10) + 0.3
	local color = spec.color or "#c3d2de"
	local here = b:toWorld(v(0, 0, 0))
	local id = string.format("berkas_%d_%d_%d", here.x * 10, here.y * 10, here.z * 10)
	local function flat(value: any): any
		return { { time = 0, value = value[1], envelope = 0 }, { time = 1, value = value[2], envelope = 0 } }
	end
	local children: { any } = { Palette.spot(color, drop * 1.9, spec.brightness or 2.2, true) }
	-- Dua ujungnya dilebihkan: teksturnya memudar ke tepi, jadi yang terlihat bagian tengahnya.
	local long = math.sqrt(drop * drop + lean * lean)
	for n, y in { long * 0.28, -long * 1.12 } do
		table.insert(children, {
			name = `Ujung{n}`,
			className = "Attachment",
			properties = { Position = { 0, y, 0 } },
			attributes = { Rojo_Id = `{id}_{n}` },
		})
	end
	for n, size in { 1, 0.55 } do
		table.insert(children, {
			name = "BerkasCahaya",
			className = "Beam",
			attributes = { Rojo_Target_Attachment0 = `{id}_1`, Rojo_Target_Attachment1 = `{id}_2` },
			properties = {
				Texture = Noda.TEX.bulat,
				TextureMode = "Stretch",
				Width0 = wide * size,
				Width1 = wide * size * 2,
				FaceCamera = true,
				LightEmission = 1,
				LightInfluence = 0,
				Color = {
					ColorSequence = {
						keypoints = {
							{ time = 0, color = Palette.rgb(color) },
							{ time = 1, color = Palette.rgb(color) },
						},
					},
				},
				Transparency = { NumberSequence = { keypoints = flat({ 0.6 + n * 0.06, 0.72 + n * 0.06 }) } },
			},
		})
	end
	b:add(
		"SumberBerkas",
		"Block",
		v(0, -0.2, 0),
		v(0.2, 0.2, 0.2),
		v(math.deg(math.atan2(lean, drop)), 0, 0),
		s(color, "SmoothPlastic", {
			transparency = 1,
			canCollide = false,
			castShadow = false,
			tags = { "SumberBerkas" },
			children = children,
		})
	)
end

-- Genangan di permukaan lantai: basah melebar, air menggenang di tengah. Tidak pernah masuk ke dalam lantainya.
function Horor.genangan(b, spec, shared)
	-- Acakannya dari letaknya sendiri: map lama yang dibangun ulang tidak ikut bergeser serakannya.
	local state = if spec.at
		then math.floor(math.abs(spec.at[1] * 7919 + spec.at[2] * 104729) * 10) % 2147483646 + 1
		else 1
	local random = shared or function(): number
		state = state * 48271 % 2147483647
		return state / 2147483647
	end
	local size = spec.size or 4
	-- Basah melebar di sekelilingnya, air menggenang di tengah.
	cap(b, "floor", Noda.TEX.awan, 0, 0, size * 1.5, size * 1.3, random() * 360, 0.045, "#12161a", 0.5)
	for i = 1, 5 do
		local a = i * 1.26 + random()
		disc(
			b,
			"floor",
			"Genangan",
			math.cos(a) * size * 0.16,
			math.sin(a) * size * 0.12,
			0.055 + i * 0.0003,
			size * between(random, 0.25, 0.45),
			s("#0c1114", "Glass", {
				reflectance = 0.3,
				canCollide = false,
				castShadow = false,
				extra = { CanQuery = false, CanTouch = false },
			})
		)
	end
end

-- Atap bocor: noda di plafon, tetes yang menggantung, genangan tepat di bawahnya.
function Horor.bocor(b, spec, random)
	Noda.lingkarBasah(b, spec.size or 3.4, "#54452b", random)
	local drop = (Cari.ray(b.pieces, b:toWorld(v(0, -0.3, 0)), v(0, -1, 0), 60, Cari.solid) or 9) + 0.3
	local water = s("#8fa3a8", "Glass", {
		transparency = 0.35,
		canCollide = false,
		castShadow = false,
		extra = { CanQuery = false, CanTouch = false },
	})
	for i = 1, 4 do
		local x, z = between(random, -0.4, 0.4), between(random, -0.4, 0.4)
		if i == 1 then
			x, z = 0, 0
		end
		b:post("Tetes", x, z, -between(random, 0.1, 0.28), -0.05, 0.05, water)
	end
	b:add(
		"TitikTetes",
		"Block",
		v(0, -0.25, 0),
		v(0.1, 0.1, 0.1),
		v(0, 0, 0),
		s("#8fa3a8", "SmoothPlastic", {
			transparency = 1,
			canCollide = false,
			castShadow = false,
			children = { Noda.tetes(drop - 0.3) },
			tags = { "Tetes" },
			attributes = { Jatuh = drop - 0.3 },
		})
	)
	if spec.puddle == false then
		return
	end
	b:pose(v(0, -drop, 0), v(0, 0, 0), function()
		Horor.genangan(b, { size = spec.size or 3.4 }, random)
	end)
end

-- Daun kering yang terbawa masuk: lembar tipis bertepi sobek, ada yang melengkung terangkat.
function Horor.daun(b, spec, random)
	local spread = spec.spread or 2.6
	local tones = { "#3a2a16", "#4a3115", "#2e2513", "#35351a" }
	for i = 1, math.clamp(spec.count or 34, 6, 80) do
		local a, far = random() * 6.28, math.sqrt(random()) * spread
		local long = between(random, 0.35, 0.65)
		b:pose(
			v(math.cos(a) * far, 0.03, math.sin(a) * far),
			v(between(random, -14, 14), random() * 360, between(random, -14, 14)),
			function()
				cap(b, "floor", Noda.TEX.awan, 0, 0, long * 0.5, long, 0, 0.05 + (i % 5) * 0.012, tones[i % 4 + 1], 0)
			end
		)
	end
end

return Horor
