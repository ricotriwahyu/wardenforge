--!strict
--[[
	Noda di tembok, lantai, dan plafon: jamur, rembesan, jelaga, lumut, debu, retakan, cakaran, telapak.

	Tepi yang memudar tidak bisa dibuat dari part polos. Noda di sini adalah Decal bertekstur bawaan Roblox
	(`rbxasset://textures/...`) yang diwarnai lewat Color3, di atas part tak terlihat. Gambarnya ikut terpasang di
	setiap pemain: tidak ada yang diunggah. Satu noda cukup beberapa part, diputar acak supaya tidak berulang.
	Warnanya tanah, jelaga, dan air; jangan dibuat merah.
]]

local Builder = require("../Builder")
local Cari = require("../Cari")
local Palette = require("../Palette")

type B = Builder.Builder
type Style = Builder.Style
type Spec = { [string]: any }
type Random = () -> number
export type Plane = "wall" | "floor" | "ceiling"

local s = Palette.style
local v = vector.create
local THICK = 0.05

local Noda = {}

-- Yang tersedia di pemasangan pemain, dan rupanya.
local TEX = {
	awan = "rbxasset://textures/explosion.png", -- gumpalan pekat bertepi compang-camping
	asap = "rbxasset://textures/particles/smoke_main.dds", -- gumpalan tipis
	jelaga = "rbxasset://textures/particles/explosion01_smoke_main.dds", -- hitam tipis
	bulat = "rbxasset://textures/particles/explosion01_implosion_main.dds", -- titik lembut
	cincin = "rbxasset://textures/particles/explosion01_shockwave_main.dds", -- tepi air yang mengering
	urat = "rbxasset://textures/particles/fire_main.dds", -- bercak berurat, mirip jamur
	bintik = "rbxasset://textures/particles/fire_sparks_main.dds", -- taburan bintik
	pita = "rbxasset://textures/gradient.png", -- pekat di garis tengah, memudar ke atas dan ke bawah
}
Noda.TEX = TEX

local function between(random: Random, low: number, high: number): number
	return low + random() * (high - low)
end

local function spot(plane: Plane, u: number, w: number, out: number): vector
	if plane == "wall" then
		return v(u, w, -out)
	end
	return v(u, if plane == "floor" then out else -out, w)
end

-- Lapisan padat: tipis, tembus badan, tembus sinar.
local function layer(color: string, material: string, transparency: number?): Style
	return s(color, material, {
		transparency = transparency,
		canCollide = false,
		castShadow = false,
		extra = { CanQuery = false, CanTouch = false },
	})
end
Noda.layer = layer

-- Satu cap tekstur, berpusat di (u, w), diputar `turn` derajat pada bidangnya.
local function cap(
	b: B,
	plane: Plane,
	texture: string,
	u: number,
	w: number,
	wide: number,
	high: number,
	turn: number,
	out: number,
	color: string,
	clear: number
)
	local style = layer("#808080", "SmoothPlastic", 1)
	style.children = {
		{
			name = "Noda",
			className = "Decal",
			properties = {
				Texture = texture,
				Face = if plane == "wall" then "Front" elseif plane == "floor" then "Top" else "Bottom",
				Color3 = Palette.rgb(color),
				Transparency = math.clamp(clear, 0, 1),
			},
		},
	}
	b:add(
		"Noda",
		"Block",
		spot(plane, u, w, out - THICK / 2),
		if plane == "wall" then v(wide, high, THICK) else v(wide, THICK, high),
		if plane == "wall" then v(0, 0, turn) else v(0, turn, 0),
		style
	)
end
Noda.cap = cap

local function disc(b: B, plane: Plane, name: string, u: number, w: number, out: number, across: number, style: Style)
	b:add(
		name,
		"Cylinder",
		spot(plane, u, w, out - THICK / 2),
		v(THICK, across, across),
		if plane == "wall" then v(0, 90, 0) else v(0, 0, 90),
		style
	)
end
Noda.disc = disc

local function line(
	b: B,
	plane: Plane,
	name: string,
	from: { number },
	to: { number },
	wide: number,
	out: number,
	style: Style
)
	local p, q = spot(plane, from[1], from[2], out - THICK / 2), spot(plane, to[1], to[2], out - THICK / 2)
	if plane == "wall" then
		b:beam(name, p, q, if math.abs(from[1] - to[1]) < 1e-3 then wide else THICK, wide, style)
	else
		b:beam(name, p, q, wide, THICK, style)
	end
end
Noda.line = line

-- ── Retak ───────────────────────────────────────────────────────────────────

local function crack(b: B, plane: Plane, spec: Spec, random: Random, wide: number, high: number)
	local dark = layer(spec.color or "#15120f", "SmoothPlastic")
	local half, tall = wide / 2, high / 2
	local function walk(u: number, w: number, angle: number, long: number, thick: number, depth: number)
		local steps = math.max(3, math.floor(long / 0.42))
		local bend = angle
		for i = 1, steps do
			bend = angle + between(random, -0.85, 0.85)
			local step = long / steps * between(random, 0.7, 1.3)
			local nu = math.clamp(u + math.cos(bend) * step, -half, half)
			local nw = math.clamp(w + math.sin(bend) * step, -tall, tall)
			if math.abs(nu - u) + math.abs(nw - w) < 0.05 then
				return
			end
			local now = math.max(0.014, thick * (1 - (i - 1) / steps) * between(random, 0.7, 1.35))
			line(b, plane, "Retak", { u, w }, { nu, nw }, now, 0.07, dark)
			if depth == 0 and i % 2 == 0 then
				-- Plester di tepi retakan menggelap dan remuk.
				local size = between(random, 0.7, 1.5)
				cap(b, plane, TEX.awan, nu, nw, size, size * 0.7, random() * 360, 0.05, spec.under or "#3f3a31", 0.62)
			end
			if depth < 2 and i > 1 and random() < (if depth == 0 then 0.5 else 0.22) then
				local side = if random() < 0.5 then -1 else 1
				walk(
					nu,
					nw,
					bend + side * between(random, 0.5, 1.15),
					long * between(random, 0.22, 0.45),
					now * 0.6,
					depth + 1
				)
			end
			u, w = nu, nw
		end
	end
	if plane == "wall" then
		-- Turun dari atas, menyerong; retakan kedua menyusul dari sisi lain kalau lebar.
		local lean = if random() < 0.5 then -1 else 1
		walk(
			-lean * half * 0.7,
			tall,
			-math.pi / 2 + lean * math.atan2(wide * 0.75, high),
			math.sqrt(wide * wide * 0.56 + high * high),
			0.085,
			0
		)
		if wide > 5 then
			walk(lean * half * 0.8, -tall, math.pi / 2 + lean * 0.35, high * 0.6, 0.06, 0)
		end
	else
		for i = 1, 3 do
			walk(0, 0, random() * 0.9 + i * 2.1, math.min(wide, high) * between(random, 0.5, 0.75), 0.1, 0)
		end
	end
end

function Noda.retak(b: B, spec: Spec, random: Random)
	crack(b, "wall", spec, random, spec.width or 5, spec.height or 6)
end

function Noda.retakLantai(b: B, spec: Spec, random: Random)
	local size = spec.size or { 7, 7 }
	crack(b, "floor", spec, random, size[1], size[2])
end

-- ── Lembap ──────────────────────────────────────────────────────────────────

-- Jamur: bayangan basah, bercak berurat di atasnya, lalu bintik hitam yang merambat keluar.
function Noda.jamur(b: B, spec: Spec, random: Random)
	local wide, high, amount = spec.width or 5, spec.height or 4, spec.amount or 0.6
	local nests = math.max(2, math.round(wide * high / 4.5 * (0.5 + amount)))
	for i = 1, nests do
		local r = between(random, 1.5, 2.6) * (0.7 + amount * 0.5)
		local u = (i - 0.5) / nests * wide - wide / 2
		-- Paling lebat di dekat lantai.
		local w = math.max(-high / 2 + r * 0.3, -high / 2 + random() ^ 1.7 * high * 0.9)
		u = math.clamp(u, -wide / 2 + r / 3, wide / 2 - r / 3)
		cap(b, "wall", TEX.awan, u, w, r * 1.3, r * 1.2, random() * 360, 0.046, "#2f3324", 0.66)
		for n = 1, 2 do
			cap(
				b,
				"wall",
				TEX.urat,
				u + between(random, -0.3, 0.3),
				w + between(random, -0.3, 0.3),
				r * between(random, 0.8, 1.15),
				r * between(random, 0.8, 1.15),
				random() * 360,
				0.05 + n * 0.005,
				"#5b6350",
				0.05
			)
		end
		for _ = 1, 2 do
			local size = r * between(random, 0.5, 0.8)
			cap(
				b,
				"wall",
				TEX.bintik,
				u + between(random, -0.6, 0.6) * r,
				w + between(random, -0.5, 0.6) * r,
				size,
				size,
				random() * 360,
				0.066,
				"#101109",
				0
			)
		end
	end
end

-- Rembesan: lidah-lidah panjang turun dari atas, berpangkal di satu noda basah.
function Noda.nodaAir(b: B, spec: Spec, random: Random)
	local wide, high = spec.width or 4, spec.height or 6
	local color = spec.color or "#3d3220"
	local top = high / 2
	for i = 1, 4 do
		local tall = math.min(high, between(random, 1.4, 2.6))
		cap(
			b,
			"wall",
			if i % 2 == 0 then TEX.asap else TEX.bulat,
			between(random, -0.12, 0.12) * wide,
			top - tall / 2,
			wide * between(random, 0.75, 1),
			tall,
			0,
			0.045 + i * 0.001,
			color,
			if i % 2 == 0 then 0 else 0.55
		)
	end
	for i = 1, math.max(4, math.round(wide * 2.6)) do
		local u = between(random, -wide / 2 + 0.2, wide / 2 - 0.2)
		local near = 1 - math.abs(u / (wide / 2)) ^ 2
		local long = high * math.clamp(between(random, 0.5, 1) * (0.55 + near * 0.5), 0.3, 1)
		cap(
			b,
			"wall",
			TEX.bulat,
			u,
			top - long / 2,
			between(random, 0.25, 0.8),
			long,
			0,
			0.05 + i * 0.0006,
			if i % 3 == 0 then "#1d170d" else color,
			between(random, 0.25, 0.5)
		)
	end
end

-- Lingkar basah di plafon: tepi yang mengering lebih tua daripada tengahnya.
function Noda.lingkarBasah(b: B, size: number, color: string, random: Random)
	for n = 1, 3 do
		local r = size * (1.15 - n * 0.22)
		cap(
			b,
			"ceiling",
			TEX.awan,
			between(random, -0.2, 0.2) * size * 0.5,
			between(random, -0.2, 0.2) * size * 0.5,
			r,
			r * between(random, 0.75, 1),
			random() * 360,
			0.045 + n * 0.006,
			if n == 3 then "#1b150c" else color,
			0.45
		)
	end
	cap(b, "ceiling", TEX.cincin, 0, 0, size * 1.5, size * 1.3, random() * 360, 0.07, "#2a200f", 0)
end

function Noda.nodaPlafon(b: B, spec: Spec, random: Random)
	Noda.lingkarBasah(b, spec.size or 5, spec.color or "#54452b", random)
end

local GREENS = { "#28331a", "#1d2612", "#343f20" }

local function moss(b: B, plane: Plane, spec: Spec, random: Random, wide: number, high: number)
	local amount = spec.amount or 0.6
	local nests = math.max(3, math.round(wide * high / 3 * (0.5 + amount)))
	for i = 1, nests do
		local r = between(random, 0.9, 2) * (0.7 + amount * 0.5)
		local u = (i - 0.5) / nests * wide - wide / 2
		local w = -high / 2 + random() ^ (if plane == "wall" then 2 else 1) * high * 0.9
		if plane == "wall" then
			w = math.max(w, -high / 2 + r * 0.3)
		end
		cap(b, plane, TEX.awan, u, w, r * 1.35, r, random() * 360, 0.046, "#20261a", 0.55)
		for n = 1, 2 do
			cap(
				b,
				plane,
				TEX.awan,
				u + between(random, -0.3, 0.3),
				w + between(random, -0.2, 0.2),
				r * between(random, 0.5, 1),
				r * between(random, 0.45, 0.8),
				random() * 360,
				0.05 + n * 0.006,
				GREENS[(i + n) % 3 + 1],
				0.1 + n * 0.1
			)
		end
		cap(b, plane, TEX.urat, u, w, r, r * 0.9, random() * 360, 0.07, "#56663a", 0.15)
	end
end

function Noda.lumut(b: B, spec: Spec, random: Random)
	local size = spec.size or { 4, 4 }
	moss(b, "floor", spec, random, size[1], size[2])
end

function Noda.lumutDinding(b: B, spec: Spec, random: Random)
	moss(b, "wall", spec, random, spec.width or 5, spec.height or 3)
end

-- ── Api dan debu ────────────────────────────────────────────────────────────

-- Jelaga menjilat ke atas: pekat di pangkal, melebar lalu memudar.
function Noda.gosong(b: B, spec: Spec, random: Random)
	local wide, high = spec.width or 4, spec.height or 7
	local count = math.max(6, math.round(high * 2))
	for i = 1, count do
		local f = (i - 0.5) / count
		local span = wide * (0.5 + 0.5 * math.sin(f * 2.4 + 0.5)) * (1 - f * 0.25)
		local r = math.min(span, high * 0.5) * between(random, 0.75, 1)
		cap(
			b,
			"wall",
			if f < 0.55 then TEX.awan else TEX.asap,
			between(random, -0.16, 0.16) * wide * (1 - f * 0.4),
			math.max(-high / 2 + r * 0.25, -high / 2 + f * high * 0.92),
			r,
			r * 1.25,
			between(random, -35, 35),
			0.046 + i * 0.0015,
			if f < 0.3 then "#070605" else "#17120e",
			math.clamp(0.12 + f * 0.62, 0, 0.62)
		)
	end
	-- Lidah api yang meninggalkan garis tegak.
	for i = 1, 5 do
		local u = ((i - 0.5) / 5 - 0.5) * wide * 0.75
		local long = high * between(random, 0.6, 1)
		cap(
			b,
			"wall",
			TEX.bulat,
			u,
			-high / 2 + long / 2,
			wide * 0.3,
			long,
			0,
			0.072,
			"#0b0908",
			between(random, 0.25, 0.5)
		)
	end
end

function Noda.bekasApi(b: B, spec: Spec, random: Random)
	local size = spec.size or 4.5
	for n = 1, 4 do
		cap(
			b,
			"floor",
			if n == 1 then TEX.asap else TEX.awan,
			between(random, -0.06, 0.06) * size,
			between(random, -0.06, 0.06) * size,
			size * (1.5 - n * 0.24),
			size * (1.45 - n * 0.24),
			random() * 360,
			0.045 + n * 0.006,
			if n < 3 then "#1f1812" else "#060505",
			if n == 1 then 0 elseif n == 2 then 0.5 else 0.2
		)
	end
	for _ = 1, 9 do
		-- Sisa kayu arang.
		local a, far = random() * 6.28, random() * size * 0.24
		b:add(
			"Arang",
			"Block",
			v(math.cos(a) * far, 0.14, math.sin(a) * far),
			v(between(random, 0.3, 1.2), 0.13, between(random, 0.1, 0.2)),
			v(between(random, -6, 6), random() * 360, 0),
			s("#12100e", "Wood", { canCollide = false })
		)
	end
end

function Noda.debu(b: B, spec: Spec, random: Random)
	local size = spec.size or { 5, 4 }
	for i = 1, math.max(4, math.round(size[1] * size[2] / 4)) do
		local r = between(random, 2.2, 4)
		cap(
			b,
			"floor",
			TEX.asap,
			between(random, -0.35, 0.35) * size[1],
			between(random, -0.35, 0.35) * size[2],
			r,
			r,
			random() * 360,
			0.045 + i * 0.001,
			spec.color or "#8d8a82",
			0.4
		)
	end
end

-- Kotoran kaki tembok. Satu gradasi per bentang, terputus di bukaan pintu, tepinya dipecah gumpalan.
function Noda.kotor(b: B, spec: Spec, random: Random)
	local wide, high = spec.width or 10, spec.height or 2.4
	local color = spec.color or "#1c1710"
	local STEP = 0.5
	local count = math.max(2, math.round(wide / STEP))
	local from: number? = nil
	local function span(u0: number, u1: number)
		-- Titik lembut lebar yang berpusat di garis lantai: separuh bawahnya tertanam, ujung bentang ikut memudar.
		local long = u1 - u0
		local many = math.max(2, math.round(long / 1.3))
		for i = 1, many do
			local across = math.min(long, between(random, 3, 4.6))
			local u = u0 + across / 2 + (long - across) * (i - 1) / (many - 1)
			cap(
				b,
				"wall",
				if i % 3 == 0 then TEX.asap else TEX.bulat,
				u,
				0,
				across,
				high * between(random, 1.5, 2.4),
				0,
				0.056 + i * 0.0004,
				color,
				if i % 3 == 0 then 0 else between(random, 0.12, 0.35)
			)
		end
	end
	for i = 0, count do
		local u = -wide / 2 + math.min(i, count - 1) * wide / count + wide / count / 2
		local eye = b:toWorld(v(u, 0.9, -1))
		local wall = i < count and Cari.ray(b.pieces, eye, b:toWorld(v(u, 0.9, 0)) - eye, 1.1, Cari.wall) ~= nil
		local edge = -wide / 2 + i * wide / count
		if wall and not from then
			from = edge
		elseif not wall and from then
			span(from, edge)
			from = nil
		end
	end
end

-- ── Bekas orang ─────────────────────────────────────────────────────────────

local function print(b: B, plane: Plane, u: number, w: number, side: number, spec: Spec, clear: number)
	local k = spec.size or 1
	local style = layer(spec.color or "#1d1812", "SmoothPlastic", clear)
	-- `w` ke arah jari kaki. Bagiannya tidak saling menutup, supaya noda beningnya rata.
	local function foot(du: number, dw: number, across: number)
		disc(b, plane, "JejakKaki", u + du * side * k, w + dw * k, 0.064, across * k, style)
	end
	if spec.bare then
		foot(0, 0.42, 0.24)
		foot(-0.03, 0.2, 0.17)
		foot(0.02, -0.04, 0.32)
		for i = 0, 4 do
			foot(-0.15 + i * 0.085, -0.27 + math.abs(i - 1) * 0.035, 0.12 - i * 0.012)
		end
	else
		foot(0, 0.4, 0.3)
		foot(0, -0.17, 0.4)
		line(b, plane, "JejakKaki", { u, w + 0.24 * k }, { u, w + 0.05 * k }, 0.24 * k, 0.064, style)
	end
	cap(b, plane, TEX.asap, u, w, 1 * k, 1.5 * k, 0, 0.055, spec.color or "#1d1812", clear * 0.6)
end

-- Jejak kaki berjalan ke arah `facing`. `climb`: sampai di tembok, lanjut naik; `stop`: dua telapak lalu hilang.
function Noda.jejak(b: B, spec: Spec, _random: Random)
	local stride = 1.15 * (spec.size or 1) ^ 0.7
	local long = spec.length or 9
	local wall: number? = nil
	if spec.climb then
		local from, ahead = b:toWorld(v(0, 1.5, 0)), b:toWorld(v(0, 1.5, -1))
		wall = Cari.ray(b.pieces, from, ahead - from, 60, Cari.wall)
		if wall then
			long = wall
		else
			table.insert(b.problems, "footprints: no wall ahead to climb; turn `facing` toward a wall")
		end
	end
	local steps = math.max(2, math.floor((long - 0.4) / stride))
	local gap = 0.34 * (spec.size or 1)
	for i = 0, steps - 1 do
		local side = if i % 2 == 0 then -1 else 1
		local f = if spec.fade == false then 0 else i / steps
		print(b, "floor", side * gap, -0.5 - i * stride, side, spec, 0.2 + f * (if wall then 0.1 else 0.5))
	end
	if spec.stop then
		local z = -0.5 - steps * stride
		print(b, "floor", -gap * 0.8, z, -1, spec, 0.2)
		print(b, "floor", gap * 0.8, z, 1, spec, 0.2)
	elseif wall then
		b:pose(v(0, 0, -wall), v(0, 180, 0), function()
			for i = 0, math.floor((if type(spec.climb) == "number" then spec.climb else 6) / stride) - 1 do
				local side = if (steps + i) % 2 == 0 then -1 else 1
				-- Di tembok "ke depan" berarti ke atas: telapaknya dibalik.
				b:pose(v(side * gap, 1 + i * stride, 0), v(0, 0, 180), function()
					print(b, "wall", 0, 0, -side, spec, 0.3 + i * 0.05)
				end)
			end
		end)
	end
end

-- Telapak tangan jelaga atau debu. `drag`: jarinya terseret ke bawah.
function Noda.telapak(b: B, spec: Spec, random: Random)
	local wide, high = spec.width or 3, spec.height or 3
	local k = spec.size or 1
	local count = math.clamp(spec.count or 4, 1, 16)
	local color = spec.color or "#14110e"
	local style = layer(color, "SmoothPlastic", 0.1)
	for i = 1, count do
		local u = (i - 0.5) / count * wide - wide / 2
		local w = between(random, -high / 2 + 0.6, high / 2 - 0.6)
		local hand = if i % 2 == 0 then -1 else 1
		b:pose(v(u, w, 0), v(0, 0, between(random, -32, 32)), function()
			local function finger(x0: number, y0: number, x1: number, y1: number, thick: number)
				x0, x1 = x0 * hand, x1 * hand
				line(b, "wall", "TelapakTangan", { x0 * k, y0 * k }, { x1 * k, y1 * k }, thick * k, 0.056, style)
				disc(b, "wall", "TelapakTangan", x1 * k, y1 * k, 0.056, thick * k, style)
			end
			disc(b, "wall", "TelapakTangan", 0, 0.03 * k, 0.056, 0.4 * k, style)
			disc(b, "wall", "TelapakTangan", 0.05 * hand * k, -0.1 * k, 0.0562, 0.32 * k, style)
			finger(-0.12, -0.02, -0.36, 0.17, 0.1)
			finger(-0.13, 0.17, -0.19, 0.47, 0.09)
			finger(-0.03, 0.2, -0.05, 0.56, 0.092)
			finger(0.07, 0.19, 0.09, 0.52, 0.09)
			finger(0.15, 0.14, 0.22, 0.4, 0.078)
			cap(b, "wall", TEX.asap, 0, 0.1 * k, 1.3 * k, 1.5 * k, random() * 360, 0.05, color, 0.1)
			if spec.drag then
				for f = 0, 3 do
					local long = between(random, 1.4, 3.4) * k
					local x = (-0.15 + f * 0.1) * hand * k
					cap(b, "wall", TEX.bulat, x, -long / 2 + 0.5 * k, 0.16 * k, long, 0, 0.066 + f * 0.0005, color, 0.1)
				end
			end
		end)
	end
end

-- Cakaran: alur sejajar yang melengkung dan menipis, plester terang di tepinya.
function Noda.cakaran(b: B, spec: Spec, random: Random)
	local wide, high = spec.width or 2.6, spec.height or 3.6
	local groove = layer("#1b1611", "SmoothPlastic")
	local torn = layer(spec.under or "#9b927e", "Plaster")
	local many = math.clamp(spec.count or 2, 1, 6)
	local way = if random() < 0.5 then -1 else 1
	for set = 1, many do
		local u = if many == 1 then 0 else ((set - 1) / (many - 1) - 0.5) * wide * 0.62
		local top = high / 2 - random() * high * 0.25
		local long = high * between(random, 0.5, 0.75)
		local lean = between(random, 0.12, 0.38) * way
		for claw = 0, 3 do
			local x0 = u + (claw - 1.5) * 0.2
			local start = top - math.abs(claw - 1.3) * 0.16
			local reach = long * (1 - math.abs(claw - 1.3) * 0.13)
			local last: { number } = { x0, start }
			for i = 1, 7 do
				local f = i / 7
				local now = { x0 + lean * reach * (f * 0.55 + f * f * 0.45), start - reach * f }
				local thick = 0.055 * math.sin(math.pi * (0.1 + (f - 1 / 14) * 0.88)) ^ 0.8 + 0.01
				line(b, "wall", "TepiCakar", last, now, thick * 2, 0.045, torn)
				line(b, "wall", "Cakaran", last, now, thick, 0.085, groove)
				last = now
			end
		end
	end
end

-- Tetes air yang jatuh `drop` stud lalu hilang di lantai. Partikel biasa: tidak perlu skrip.
function Noda.tetes(drop: number): any
	local GRAVITY = 60
	local fall = math.sqrt(2 * drop / GRAVITY)
	local function steady(value: number): any
		return {
			NumberSequence = {
				keypoints = { { time = 0, value = value, envelope = 0 }, { time = 1, value = value, envelope = 0 } },
			},
		}
	end
	return {
		name = "Tetesan",
		className = "ParticleEmitter",
		properties = {
			Texture = TEX.bulat,
			EmissionDirection = "Bottom",
			Rate = 1.1,
			Speed = { NumberRange = { 0.05, 0.1 } },
			Lifetime = { NumberRange = { fall, fall } },
			Acceleration = { 0, -GRAVITY, 0 },
			SpreadAngle = { 0, 0 },
			Size = steady(0.13),
			Squash = steady(-1.2),
			Orientation = "VelocityParallel",
			Transparency = steady(0.2),
			LightInfluence = 1,
		},
	}
end

return Noda
