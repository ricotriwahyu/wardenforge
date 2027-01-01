--!strict
--[[
	Bangunan bebas dari denah ruangan: lorong, sekolah, rumah sakit, ruko, apa pun.
	Dinding = (selubung luar) dikurangi (ruangan) dikurangi (bukaan), dihitung per lapis
	ketinggian. Ruangan yang berbagi tembok otomatis memakai satu tembok, bukan dua.
]]

local Atap = require("./Atap")
local Builder = require("../Builder")
local Gedung = require("./Gedung")
local Palette = require("../Palette")
local Rects = require("../Rects")

type Rect = Rects.Rect

export type Opening = {
	at: { number },
	along: string,
	width: number,
	bottom: number?,
	height: number,
	glass: boolean?,
	broken: boolean?,
}
export type Spec = {
	id: string,
	at: { number },
	yaw: number?,
	height: number,
	thickness: number?,
	base: number?,
	rooms: { { name: string, rect: { number }, light: any? } },
	doors: { Opening }?,
	windows: { Opening }?,
	wall: any?,
	floor: any?,
	ceiling: any?,
	roof: string?,
	trim: any?,
	upper: any?,
}

local Denah = {}

local ROOF_PITCH = 20

local function finish(value: any, color: string, material: string): Builder.Style
	local v = value or {}
	return Palette.style(v.color or color, v.material or material)
end

local function toRect(list: { number }): Rect
	return { x0 = list[1], y0 = list[2], x1 = list[3], y1 = list[4] }
end

type Layer = { rect: Rect, y0: number, y1: number }

local function walls(
	outer: { Rect },
	rooms: { Rect },
	cuts: { { rect: Rect, y0: number, y1: number } },
	y0: number,
	y1: number
): { Layer }
	local levels = { y0, y1 }
	for _, cut in cuts do
		for _, y in { cut.y0, cut.y1 } do
			if y > y0 and y < y1 and not table.find(levels, y) then
				table.insert(levels, y)
			end
		end
	end
	table.sort(levels)
	local layers: { Layer } = {}
	for i = 1, #levels - 1 do
		local low, high = levels[i], levels[i + 1]
		local remove = table.clone(rooms)
		for _, cut in cuts do
			if cut.y0 <= low and cut.y1 >= high then
				table.insert(remove, cut.rect)
			end
		end
		for _, rect in Rects.combine(outer, remove) do
			-- Sambung ke lapis di bawahnya kalau denahnya sama, supaya part tetap sedikit.
			local joined = false
			for _, layer in layers do
				local r = layer.rect
				if layer.y1 == low and r.x0 == rect.x0 and r.x1 == rect.x1 and r.y0 == rect.y0 and r.y1 == rect.y1 then
					layer.y1 = high
					joined = true
					break
				end
			end
			if not joined then
				table.insert(layers, { rect = rect, y0 = low, y1 = high })
			end
		end
	end
	return layers
end

-- Kaca yang tinggal gerigi di tepi bukaan; tengahnya bolong, angin dan pandangan lewat.
local function pecah(b: Builder.Builder, o: Opening, y0: number)
	local style = Palette.style(
		"#8fa3a6",
		"Glass",
		{ transparency = 0.45, reflectance = 0.1, canCollide = false, castShadow = false }
	)
	local seed = math.floor(o.at[1] * 31 + o.at[2] * 57)
	local function chance(): number
		seed = (seed * 1103515245 + 12345) % 2147483648
		return seed / 2147483648
	end
	local function body()
		-- Tiap sisi: bilah segitiga yang alasnya di kusen dan ujungnya ke tengah.
		for side = 0, 3 do
			local flat = side % 2 == 0
			local long, across = if flat then o.width else o.height, if flat then o.height else o.width
			b:pose(vector.create(0, o.height / 2, 0), vector.create(0, 0, side * 90), function()
				local u = -long / 2
				while u < long / 2 - 0.05 do
					local w = math.min(0.3 + chance() * 0.8, long / 2 - u)
					if chance() > 0.12 then
						local reach = across * (0.08 + chance() ^ 1.7 * 0.36)
						b:add(
							"KacaPecah",
							"Wedge",
							vector.create(u + w / 2, -across / 2 + reach / 2, 0),
							vector.create(0.07, reach, w),
							vector.create(0, if chance() < 0.5 then 90 else 270, 0),
							style
						)
					end
					u += w
				end
			end)
		end
	end
	b:pose(vector.create(o.at[1], y0, o.at[2]), vector.create(0, if o.along == "x" then 0 else 90, 0), body)
end

function Denah.build(b: Builder.Builder, spec: Spec)
	local t = spec.thickness or 1
	local base = spec.base or 0.3
	local top = base + spec.height
	local rooms: { Rect }, outer: { Rect } = {}, {}
	for _, room in spec.rooms do
		local r = toRect(room.rect)
		table.insert(rooms, r)
		table.insert(outer, { x0 = r.x0 - t, y0 = r.y0 - t, x1 = r.x1 + t, y1 = r.y1 + t })
	end

	local cuts = {}
	local function cut(o: Opening, defaultBottom: number)
		local half, deep = o.width / 2, t / 2 + 0.05
		local dx, dz = if o.along == "x" then half else deep, if o.along == "x" then deep else half
		local y0 = base + (o.bottom or defaultBottom)
		local rect = { x0 = o.at[1] - dx, y0 = o.at[2] - dz, x1 = o.at[1] + dx, y1 = o.at[2] + dz }
		table.insert(cuts, { rect = rect, y0 = y0, y1 = y0 + o.height })
		return y0
	end
	for _, door in spec.doors or {} do
		cut(door, 0)
	end
	local glass = Palette.style("#26313a", "Glass", { transparency = 0.45 })
	for _, window in spec.windows or {} do
		local y0 = cut(window, 3)
		if window.broken then
			pecah(b, window, y0)
		elseif window.glass ~= false then
			local x, z, half = window.at[1], window.at[2], window.width / 2
			if window.along == "x" then
				b:box("Glass", x - half, y0, z - 0.08, x + half, y0 + window.height, z + 0.08, glass)
			else
				b:box("Glass", x - 0.08, y0, z - half, x + 0.08, y0 + window.height, z + half, glass)
			end
		end
	end

	-- Kusen, kisi jendela, plin, dan balok plafon. Inilah yang membedakan ruangan dari kotak.
	if spec.trim then
		local wood = finish(spec.trim, "#3a2a1c", "Wood")
		local function frame(o: Opening, y0: number, sill: boolean)
			local half, y1, thick = o.width / 2, y0 + o.height, t / 2 + 0.12
			local function piece(name: string, a0: number, low: number, a1: number, high: number, deep: number)
				if o.along == "x" then
					b:box(name, o.at[1] + a0, low, o.at[2] - deep, o.at[1] + a1, high, o.at[2] + deep, wood)
				else
					b:box(name, o.at[1] - deep, low, o.at[2] + a0, o.at[1] + deep, high, o.at[2] + a1, wood)
				end
			end
			local low = if sill then y0 - 0.25 else base
			piece("Kusen", -half - 0.25, low, -half + 0.1, y1 - 0.1, thick)
			piece("Kusen", half - 0.1, low, half + 0.25, y1 - 0.1, thick)
			piece("AmbangKusen", -half - 0.4, y1 - 0.1, half + 0.4, y1 + 0.25, thick + 0.08)
			if sill then
				piece("AmbangJendela", -half + 0.1, y0 - 0.25, half - 0.1, y0 + 0.08, thick + 0.2)
				local mid = (y0 + y1) / 2
				piece("KisiJendela", -0.07, y0 + 0.08, 0.07, y1 - 0.1, 0.2)
				if o.height >= 2.5 then
					piece("KisiJendela", -half + 0.1, mid - 0.07, half - 0.1, mid + 0.07, 0.15)
				end
			end
		end
		for _, door in spec.doors or {} do
			frame(door, base, false)
		end
		for _, window in spec.windows or {} do
			frame(window, base + (window.bottom or 3), true)
		end
		for i, room in spec.rooms do
			local r = rooms[i]
			local inner = { x0 = r.x0 + 0.12, y0 = r.y0 + 0.12, x1 = r.x1 - 0.12, y1 = r.y1 - 0.12 }
			local gaps = { inner }
			for _, door in spec.doors or {} do
				local half, deep = door.width / 2 + 0.25, t / 2 + 0.3
				local dx, dz = if door.along == "x" then half else deep, if door.along == "x" then deep else half
				table.insert(
					gaps,
					{ x0 = door.at[1] - dx, y0 = door.at[2] - dz, x1 = door.at[1] + dx, y1 = door.at[2] + dz }
				)
			end
			for _, strip in Rects.combine({ r }, gaps) do
				if strip.x1 - strip.x0 > 0.05 and strip.y1 - strip.y0 > 0.05 then
					b:box("Plin", strip.x0, base, strip.y0, strip.x1, base + 0.5, strip.y1, wood)
				end
			end
			if spec.ceiling ~= false then
				-- Balok melintang sisi pendek, menghindari lampu di tengah ruangan.
				local wide, deep = r.x1 - r.x0, r.y1 - r.y0
				local long = math.max(wide, deep)
				local lights = if room.light then room.light.count or 1 else 0
				local beams = math.max(2, math.floor(long / 7))
				for n = 1, beams do
					local shift = (n - 0.5) / beams * long
					local clash = false
					for k = 1, lights do
						clash = clash or math.abs(shift - long * (k - 0.5) / lights) < 1.3
					end
					if clash then
						continue
					end
					if wide >= deep then
						b:box(
							"BalokPlafon",
							r.x0 + shift - 0.25,
							top - 0.45,
							r.y0,
							r.x0 + shift + 0.25,
							top,
							r.y1,
							wood
						)
					else
						b:box(
							"BalokPlafon",
							r.x0,
							top - 0.45,
							r.y0 + shift - 0.25,
							r.x1,
							top,
							r.y0 + shift + 0.25,
							wood
						)
					end
				end
			end
		end
	end

	local wallStyle = finish(spec.wall, "#7d7a70", "Plaster")
	-- Cat bawah tembok: lapisnya dipotong, bukan ditumpuk, jadi tidak ada muka yang berebut.
	local band = spec.wall and spec.wall.band
	local bandTop = if band then base + (band.height or 3.4) else base
	local bandStyle = if band then finish(band, "#41544a", wallStyle.material) else wallStyle
	local layers = if band then walls(outer, rooms, cuts, base, bandTop) else {}
	for _, layer in walls(outer, rooms, cuts, bandTop, top) do
		table.insert(layers, layer)
	end
	for _, layer in layers do
		b:box(
			"Wall",
			layer.rect.x0,
			layer.y0,
			layer.rect.y0,
			layer.rect.x1,
			layer.y1,
			layer.rect.y1,
			if layer.y1 <= bandTop then bandStyle else wallStyle
		)
	end
	local floorStyle = finish(spec.floor, "#56524a", "CeramicTiles")
	for _, r in Rects.combine(outer, {}) do
		b:box("Floor", r.x0, base - 1.3, r.y0, r.x1, base, r.y1, floorStyle)
	end
	if spec.ceiling ~= false then
		local ceilingStyle = finish(spec.ceiling, "#4b4a46", "Concrete")
		local holes = {}
		for _, hole in (spec.ceiling or {}).holes or {} do
			table.insert(holes, toRect(hole))
		end
		-- Plafon jebol: langit pucat di atasnya, cahaya jatuh ke lantai, kayu patah melintang.
		for i, h in holes do
			local x, z = (h.x0 + h.x1) / 2, (h.y0 + h.y1) / 2
			local sky = spec.ceiling.sky or "#9fb4c4"
			local rim = Palette.style("#2b2925", "Wood")
			b:box(
				"LangitJebol",
				h.x0 - 0.3,
				top + 2,
				h.y0 - 0.3,
				h.x1 + 0.3,
				top + 2.2,
				h.y1 + 0.3,
				Palette.style(sky, "Neon", {
					castShadow = false,
					canCollide = false,
					children = { Palette.spot(sky, spec.height * 2.4, 3, true) },
				})
			)
			b:box("TepiJebol", h.x0 - 0.3, top + 0.6, h.y0 - 0.3, h.x1 + 0.3, top + 2, h.y0, rim)
			b:box("TepiJebol", h.x0 - 0.3, top + 0.6, h.y1, h.x1 + 0.3, top + 2, h.y1 + 0.3, rim)
			b:box("TepiJebol", h.x0 - 0.3, top + 0.6, h.y0, h.x0, top + 2, h.y1, rim)
			b:box("TepiJebol", h.x1, top + 0.6, h.y0, h.x1 + 0.3, top + 2, h.y1, rim)
			local wide = h.x1 - h.x0
			b:box("KayuPatah", h.x0, top + 0.1, z - 0.12, h.x0 + wide * 0.6, top + 0.35, z + 0.12, rim)
			b:beam(
				"KayuPatah",
				vector.create(h.x1, top + 0.3, z + 0.5),
				vector.create(x + (i % 2) * 0.6, top - 2.4, z + 0.9),
				0.2,
				0.3,
				rim
			)
		end
		for _, r in Rects.combine(outer, holes) do
			b:box("Ceiling", r.x0, top, r.y0, r.x1, top + 0.6, r.y1, ceilingStyle)
		end
	end

	if spec.upper then
		local r = { x0 = math.huge, y0 = math.huge, x1 = -math.huge, y1 = -math.huge }
		for _, o in outer do
			r.x0, r.y0, r.x1, r.y1 =
				math.min(r.x0, o.x0), math.min(r.y0, o.y0), math.max(r.x1, o.x1), math.max(r.y1, o.y1)
		end
		local deck = top + (if #((spec.ceiling or {}).holes or {}) > 0 then 2.2 else 0.6)
		if deck > top + 0.6 then
			-- Rongga di atas plafon jebol ditutup balok keliling.
			for _, ring in Rects.combine({ r }, { { x0 = r.x0 + 1, y0 = r.y0 + 1, x1 = r.x1 - 1, y1 = r.y1 - 1 } }) do
				b:box(
					"BalokKeliling",
					ring.x0,
					top + 0.6,
					ring.y0,
					ring.x1,
					deck,
					ring.y1,
					Palette.style("#5f5d55", "Concrete")
				)
			end
		end
		b:within("Atas", 0, 0, 0, function()
			Gedung.build(b, spec, r, deck)
		end)
	end

	if spec.roof then
		-- Schema menjamin selubungnya persegi. Nok mengikuti sisi terpanjang.
		local x0, z0, x1, z1 = math.huge, math.huge, -math.huge, -math.huge
		for _, r in outer do
			x0, z0, x1, z1 = math.min(x0, r.x0), math.min(z0, r.y0), math.max(x1, r.x1), math.max(z1, r.y1)
		end
		local along = x1 - x0 > z1 - z0
		local half, deep = (if along then z1 - z0 else x1 - x0) / 2, (if along then x1 - x0 else z1 - z0) / 2
		local eaves = if spec.ceiling == false then top else top + 0.6
		b:within("Atap", (x0 + x1) / 2, (z0 + z1) / 2, if along then 90 else 0, function()
			Atap.gable(b, half, eaves, ROOF_PITCH, -deep, -deep + t, wallStyle)
			Atap.gable(b, half, eaves, ROOF_PITCH, deep - t, deep, wallStyle)
			Atap.build(b, {
				halfWidth = half,
				overhang = 2,
				z0 = -deep - 1.5,
				z1 = deep + 1.5,
				base = eaves,
				pitch = ROOF_PITCH,
				style = Palette.atap[spec.roof :: string],
			})
		end)
	end

	for i, room in spec.rooms do
		local r = rooms[i]
		local x, z = (r.x0 + r.x1) / 2, (r.y0 + r.y1) / 2
		b:target(`ruang {spec.id}/{room.name}`, x, z, math.max(3, math.min(r.x1 - r.x0, r.y1 - r.y0) / 2))
		local light = room.light
		if light and spec.ceiling ~= false then
			local color = light.color or "#ffe2b8"
			-- `count` lampu berjajar di sumbu panjang ruangan; lorong panjang butuh lebih dari satu.
			local count = light.count or 1
			local long, deep = r.x1 - r.x0, r.y1 - r.y0
			for n = 1, count do
				local shift = (n - (count + 1) / 2) / count
				local lx, lz = x, z
				if long >= deep then
					lx += shift * long
				else
					lz += shift * deep
				end
				b:box(
					"RoomLight",
					lx - 0.9,
					top - 0.15,
					lz - 0.35,
					lx + 0.9,
					top,
					lz + 0.35,
					Palette.style(color, "Neon", {
						castShadow = false,
						tags = if light.flicker then { "FlickerLight" } else nil,
						attributes = { Room = room.name },
						children = { Palette.point(color, light.range or 22, light.brightness or 1, true) },
					})
				)
			end
		end
	end
end

return Denah
