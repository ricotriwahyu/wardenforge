--!strict
--[[
	Lantai-lantai atas gedung beton di atas bangunan yang bisa dimasuki: balkon menjorok, tiang,
	jendela gelap, nama gedung di lisplang, dan benda di atap. Hanya rupa; pemain tidak naik ke sana.
	Tiap sisi digambar dalam sumbunya sendiri: X sepanjang muka, Z=0 muka terluar, ke dalam = +Z.
]]

local Builder = require("../Builder")
local Palette = require("../Palette")
local Rects = require("../Rects")
local Tulisan = require("../Tulisan")

type B = Builder.Builder

local s = Palette.style
local v = vector.create

local DEEP = 2.2 -- cekungan balkon
local PIER = 3 -- tembok padat di tiap ujung
local NARROW = 3 -- petak balkon tersempit

local Gedung = {}

local function shade(hex: string, factor: number): string
	local out = "#"
	for i = 2, 6, 2 do
		local n = tonumber(string.sub(hex, i, i + 1), 16) :: number
		out ..= string.format("%02x", math.clamp(math.round(n * factor), 0, 255))
	end
	return out
end

function Gedung.random(id: string): () -> number
	local state = 7
	for i = 1, #id do
		state = (state * 31 + string.byte(id, i)) % 2147483647
	end
	return function()
		state = (state * 48271) % 2147483647
		return state / 2147483647
	end
end

-- Juntai daun: tiap sulur turun dari tepi atas, daunnya saling menindih dan makin jarang di ujung.
function Gedung.vines(b: B, x0: number, x1: number, y0: number, y1: number, amount: number, random: () -> number)
	local greens = { "#2c3a22", "#36452a", "#222e1b" }
	local strands = math.max(2, math.floor((x1 - x0) * amount * 2.2))
	for i = 1, strands do
		local x = x0 + (x1 - x0) * (i - 0.5 + (random() - 0.5) * 0.7) / strands
		local y, low = y1, y1 - (y1 - y0) * (0.35 + 0.65 * random())
		local size = 1.1 + random() * 0.4
		while y > low do
			local left = (y - low) / (y1 - low + 0.01)
			local wide = size * (0.45 + 0.55 * left)
			b:add(
				"Sulur",
				"Block",
				v(math.clamp(x, x0, x1), y, -0.06 - random() * 0.12),
				v(wide, wide * (0.9 + random() * 0.5), 0.4 + random() * 0.25),
				v((random() - 0.5) * 36, (random() - 0.5) * 44, random() * 180),
				s(greens[math.floor(random() * 3) % 3 + 1], "Grass", { canCollide = false })
			)
			x += (random() - 0.5) * 0.5
			y -= wide * 0.72
		end
	end
end

type Side = { offset: vector, yaw: number, long: number, full: boolean, front: boolean, openings: { { number } } }

local function face(
	b: B,
	spec: any,
	up: any,
	side: Side,
	y0: number,
	floors: number,
	tall: number,
	random: () -> number
)
	local color = up.color or (spec.wall and spec.wall.color) or "#7d7a70"
	local beton, tua = s(color, "Concrete"), s(shade(color, 0.72), "Concrete")
	local half = side.long / 2
	local cut = if side.full then 0 else DEEP -- sudutnya sudah diisi sisi yang penuh
	local y1 = y0 + floors * tall
	for _, x in if half - PIER < NARROW / 2 then {} else { -1, 1 } do
		local a, c = x * (half - cut), x * (half - PIER)
		b:box("TembokUjung", math.min(a, c), y0, 0, math.max(a, c), y1, DEEP, beton)
	end
	local inner = half - PIER
	-- Muka yang terlalu sempit untuk satu balkon jadi tembok polos; selebihnya tiap petak minimal 3 stud.
	local plain = inner * 2 < NARROW
	local bays = if side.front then up.bays or 4 else math.floor(inner * 2 / 9)
	bays = math.clamp(bays, 1, math.max(1, math.floor(inner * 2 / NARROW)))
	local step = inner * 2 / bays
	if plain then
		b:box("TembokUjung", cut - half, y0, 0, half - cut, y1, DEEP, beton)
	end
	for i = 1, if plain then 0 else floors do
		local y = y0 + (i - 1) * tall
		b:box("Balkon", -inner, y, 0, inner, y + 3, DEEP, if i % 2 == 0 then beton else tua)
		b:box("BibirBalkon", -inner, y + 3, -0.12, inner, y + 3.25, 0.5, tua)
		b:box("BalokLantai", -inner, y + tall - 0.7, 0.1, inner, y + tall, DEEP, tua)
		for bay = 1, bays do
			local a, c = -inner + (bay - 1) * step + 0.5, -inner + bay * step - 0.5
			local lit = false
			for _, spot in up.lit or {} do
				lit = lit or (side.front and spot[1] == i and spot[2] == bay)
			end
			local low, high = y + 3.25, y + tall - 0.7
			local pane = if lit
				then s("#e0973c", "Neon", {
					castShadow = false,
					tags = { "JendelaMenyala" },
					children = { Palette.point("#ffb35c", 14, 1.2, true) },
				})
				else s("#15191a", "Glass", { reflectance = 0.05 })
			local mid = (a + c) / 2
			local dark = s("#15191a", "Glass", { reflectance = 0.05 })
			-- Hanya separuh jendela yang menyala: satu kamar, bukan satu lantai.
			b:box("KacaAtas", a, low, DEEP - 0.2, if lit then mid else c, high, DEEP, pane)
			if lit then
				b:box("KacaAtas", mid, low, DEEP - 0.2, c, high, DEEP, dark)
			end
			for _, x in { mid - 0.1, a + 0.05, c - 0.25 } do
				b:box("KusenAtas", x, low, DEEP - 0.35, x + 0.2, high, DEEP - 0.2, s("#2b2a26", "Metal"))
			end
			b:box(
				"KusenAtas",
				a + 0.25,
				low + (high - low) * 0.68,
				DEEP - 0.3,
				c - 0.25,
				low + (high - low) * 0.68 + 0.15,
				DEEP - 0.2,
				s("#2b2a26", "Metal")
			)
			if lit then
				-- Bayangan benda di balik kaca: ada yang masih memakai kamar ini.
				local right = math.min(a + 1.5, mid - 0.2)
				b:box(
					"Siluet",
					math.min(a + 0.7, right - 0.4),
					low,
					DEEP - 0.27,
					right,
					low + (high - low) * 0.5,
					DEEP - 0.2,
					s("#2a1a0c", "Fabric")
				)
			end
		end
	end
	for i = 0, if plain then -1 else bays do
		local x = -inner + i * step
		local clear = true
		for _, o in side.openings do
			clear = clear and (x + 0.5 < o[1] - 0.5 or x - 0.5 > o[2] + 0.5)
		end
		b:box(
			"TiangMuka",
			x - 0.5,
			if clear and side.front then 0 else y0 + 0.06,
			-0.3,
			x + 0.5,
			y1,
			if clear and side.front then 0 else DEEP - 0.4,
			beton
		)
		if clear and side.front then
			b:box("TiangMuka", x - 0.5, y0 + 0.06, 0, x + 0.5, y1, DEEP - 0.4, beton)
		end
	end
	-- Lisplang atap, tempat nama gedung.
	b:box(
		"Lisplang",
		-half + (if side.full then 0 else 1.2),
		y1,
		-0.2,
		half - (if side.full then 0 else 1.2),
		y1 + 5,
		1,
		beton
	)
	b:box(
		"TepiAtap",
		-half + (if side.full then -0.2 else 1.2),
		y1 + 5,
		-0.4,
		half - (if side.full then -0.2 else 1.2),
		y1 + 5.4,
		1.2,
		tua
	)
	-- Bidang yang dipakai nama gedung; noda dan sulur menghindarinya supaya terbaca.
	local shift = if up.symbol == "cross" then 2.8 else 0
	local wide = if side.front and up.sign then math.min(side.long * 0.7, utf8.len(up.sign) :: number * 3) else 0
	for i = 1, math.floor(side.long / 3) do
		local x = -half + (i - 0.5) * 3 + (random() - 0.5)
		if math.abs(x) < half - 1.6 and (wide == 0 or x < shift - wide / 2 - 5 or x > shift + wide / 2 + 0.6) then
			local long = 1.2 + random() * 3.4
			b:box(
				"Rembesan",
				x - 0.2 - random() * 0.3,
				y1 + 5 - long,
				-0.25,
				x + 0.35,
				y1 + 5,
				-0.2,
				s(shade(color, 0.6), "Concrete", { canCollide = false, castShadow = false })
			)
		end
	end
	if side.front and up.sign then
		local size = v(wide, 4, 0.15)
		b:box(
			"NamaGedung",
			shift - wide / 2,
			y1 + 0.5,
			-0.36,
			shift + wide / 2,
			y1 + 4.5,
			-0.2,
			s(color, "Concrete", {
				children = Tulisan.onBox(up.sign, size, up.signColor or "#26282a", "Front", "GothamBold"),
			})
		)
		if up.symbol == "cross" then
			local x = shift - wide / 2 - 2.2
			local merah = s("#6b2a2a", "SmoothPlastic")
			b:box("Lambang", x - 0.55, y1 + 0.7, -0.4, x + 0.55, y1 + 4.3, -0.2, merah)
			for _, w in { -1, 1 } do
				b:box("Lambang", x + w * 1.175 - 0.625, y1 + 1.95, -0.4, x + w * 1.175 + 0.625, y1 + 3.05, -0.2, merah)
			end
		end
	end
	local vines = up.vines or 0
	if vines > 0 and not plain then
		for i = 0, bays do
			if random() < vines + 0.25 then
				b:pose(v(0, 0, -0.3), v(0, 0, 0), function()
					local x = -inner + i * step
					Gedung.vines(b, x - 0.9, x + 0.9, y0 + random() * tall, y1 + 0.3, vines, random)
				end)
			end
		end
		for bay = 1, bays do
			local x = -inner + (bay - 0.5) * step
			if random() < vines then
				Gedung.vines(b, x - step * 0.4, x + step * 0.4, y1 - 0.6, y1 + 0.2, vines, random)
			end
			local floor = math.floor(random() * floors)
			Gedung.vines(
				b,
				x - step * 0.3,
				x + step * 0.3,
				y0 + floor * tall + 0.6,
				y0 + floor * tall + 3.2,
				vines * 0.8,
				random
			)
		end
	end
end

function Gedung.build(b: B, spec: any, r: Rects.Rect, y0: number)
	local up = spec.upper
	local floors, tall = up.floors or 3, up.floorHeight or 10
	local y1 = y0 + floors * tall
	local cx, cz = (r.x0 + r.x1) / 2, (r.y0 + r.y1) / 2
	local wide, deep = r.x1 - r.x0, r.y1 - r.y0
	local random = Gedung.random(spec.id)
	local front = up.front or "N"
	b:box("IntiGedung", r.x0 + DEEP, y0, r.y0 + DEEP, r.x1 - DEEP, y1, r.y1 - DEEP, s("#1b1b19", "Concrete"))
	for name, side in
		{
			N = { offset = v(cx, 0, r.y0), yaw = 0, long = wide, full = true },
			S = { offset = v(cx, 0, r.y1), yaw = 180, long = wide, full = true },
			W = { offset = v(r.x0, 0, cz), yaw = 90, long = deep, full = false },
			E = { offset = v(r.x1, 0, cz), yaw = 270, long = deep, full = false },
		} :: { [string]: any }
	do
		side.front = name == front
		side.openings = {}
		for _, group in { spec.doors or {}, spec.windows or {} } do
			for _, o in group do
				-- Bukaan lantai dasar di muka ini, dalam sumbu mukanya.
				local along = if o.along == "x" then o.at[1] - cx else o.at[2] - cz
				if name == "S" or name == "W" then
					along = if name == "S" then -along else -along
				end
				table.insert(side.openings, { along - o.width / 2, along + o.width / 2 })
			end
		end
		b:pose(side.offset, v(0, side.yaw, 0), function()
			face(b, spec, up, side, y0, floors, tall, random)
		end)
	end
	-- Atap: pelat, rumah tangga, tangki, pipa, dan rumput liar.
	local beton = s(shade(up.color or (spec.wall and spec.wall.color) or "#7d7a70", 0.85), "Concrete")
	b:box("PelatAtap", r.x0 + 1, y1, r.y0 + 1, r.x1 - 1, y1 + 0.6, r.y1 - 1, beton)
	local hx, hz = math.min(6, wide * 0.12), math.min(6, deep * 0.2)
	b:box("RumahTangga", cx - wide * 0.12 - hx, y1 + 0.6, cz - hz, cx - wide * 0.12 + hx, y1 + 12, cz + hz, beton)
	b:box(
		"TutupRumahTangga",
		cx - wide * 0.12 - hx - 0.4,
		y1 + 12,
		cz - hz - 0.4,
		cx - wide * 0.12 + hx + 0.4,
		y1 + 12.6,
		cz + hz + 0.4,
		beton
	)
	-- Di atap kecil mesin dan tangkinya menembus lisplang.
	if wide >= 22 and deep >= 10 then
		b:box("RumahMesin", cx + wide * 0.3 - 4, y1 + 0.6, cz - 3, cx + wide * 0.3 + 4, y1 + 9, cz + 3, beton)
		b:add(
			"TangkiAtap",
			"Cylinder",
			v(cx - wide * 0.36, y1 + 6.4, cz),
			v(5.5, 3.6, 3.6),
			v(0, 0, 0),
			s("#4a4038", "CorrodedMetal")
		)
		for _, x in { -1.6, 1.6 } do
			b:box(
				"DudukanTangki",
				cx - wide * 0.36 + x - 0.25,
				y1 + 0.6,
				cz - 1.2,
				cx - wide * 0.36 + x + 0.25,
				y1 + 5,
				cz + 1.2,
				s("#3a3d3f", "Metal")
			)
		end
	end
	if (up.vines or 0) > 0 and wide >= 12 then
		for i = 1, 7 do
			local size = 2 + random() * 2.5
			b:add(
				"SemakAtap",
				"Ball",
				v(r.x0 + 3 + (wide - 6) * (i - 0.5) / 7, y1 + 0.4 + size * 0.7, r.y0 + 2.6 + random() * 2),
				v(size, size * 1.6, size),
				v(0, 0, 0),
				s("#2c3a22", "Grass", { canCollide = false })
			)
		end
	end
end

return Gedung
