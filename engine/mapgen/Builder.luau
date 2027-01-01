--!strict
--[[
	Pengumpul part dengan kerangka lokal. Potongan (rumah, gardu, ...) menulis koordinat
	lokal: X kanan, Y atas, depan = -Z, Y=0 = permukaan tanah.
]]

local Solid = require("../geometry/Solid")

export type Style = {
	color: string, -- "#rrggbb"
	material: string,
	transparency: number?,
	canCollide: boolean?,
	castShadow: boolean?,
	reflectance: number?,
	extra: { [string]: any }?,
	tags: { string }?,
	attributes: { [string]: any }?,
	children: { any }?,
	className: string?,
}

export type Piece = {
	record: Solid.PartRecord,
	style: Style,
	group: string,
}

-- Tag/atribut untuk Model pembungkus satu kelompok.
export type Group = { tags: { string }?, attributes: { [string]: any }? }

-- Titik yang wajib bisa didatangi pemain (diperiksa MapAudit).
export type Target = { label: string, position: vector, reach: number }

type Frame = { origin: vector, right: vector, up: vector, back: vector }

local Builder = {}
Builder.__index = Builder

export type Builder = typeof(setmetatable(
	{} :: {
		pieces: { Piece },
		groups: { [string]: Group },
		targets: { Target },
		problems: { string },
		placed: { [string]: { at: { number }, yaw: number } },
		frame: Frame,
		group: string,
	},
	Builder
))

local WORLD: Frame = {
	origin = vector.zero,
	right = vector.create(1, 0, 0),
	up = vector.create(0, 1, 0),
	back = vector.create(0, 0, 1),
}

local EXACT: { [number]: { number } } = { [0] = { 1, 0 }, [90] = { 0, 1 }, [180] = { -1, 0 }, [270] = { 0, -1 } }

-- Kelipatan 90 dihitung eksak supaya dinding dua rumah tidak meleset sepersekian stud.
local function trig(degrees: number): (number, number)
	local wrapped = degrees % 360
	local exact = EXACT[wrapped]
	if exact then
		return exact[1], exact[2]
	end
	return math.cos(math.rad(wrapped)), math.sin(math.rad(wrapped))
end

local function apply(frame: Frame, v: vector): vector
	return frame.right * v.x + frame.up * v.y + frame.back * v.z
end

-- Rotasi urutan X, Y, Z (setara CFrame.Angles).
local function rotation(rx: number, ry: number, rz: number): (vector, vector, vector)
	local cx, sx = trig(rx)
	local cy, sy = trig(ry)
	local cz, sz = trig(rz)
	return vector.create(cy * cz, cx * sz + cz * sx * sy, sx * sz - cx * cz * sy),
		vector.create(-cy * sz, cx * cz - sx * sy * sz, cz * sx + cx * sy * sz),
		vector.create(sy, -cy * sx, cx * cy)
end

-- Tinggi benda sesudah diputar; silinder tegak setinggi sumbu X-nya.
function Builder.tall(shape: string, size: vector, angles: vector): number
	if shape == "Ball" then
		return size.y
	end
	local r, u, b = rotation(angles.x, angles.y, angles.z)
	return math.abs(r.y) * size.x + math.abs(u.y) * size.y + math.abs(b.y) * size.z
end

function Builder.new(): Builder
	return setmetatable(
		{ pieces = {}, groups = {}, targets = {}, problems = {}, placed = {}, frame = WORLD, group = "" },
		Builder
	)
end

-- Jalankan `body` dalam kerangka & kelompok lain, lalu kembali. `y` mengangkat lantainya.
function Builder.within(self: Builder, group: string, x: number, z: number, yaw: number, body: () -> (), y: number?)
	local frame, previous = self.frame, self.group
	local r, u, b = rotation(0, yaw, 0)
	self.frame = {
		origin = frame.origin + apply(frame, vector.create(x, y or 0, z)),
		right = apply(frame, r),
		up = apply(frame, u),
		back = apply(frame, b),
	}
	self.group = if previous == "" then group else `{previous}/{group}`
	body()
	self.frame, self.group = frame, previous
end

-- Rebahkan atau miringkan sekumpulan part tanpa mengganti kelompoknya (kursi terguling, buku miring).
function Builder.pose(self: Builder, offset: vector, angles: vector, body: () -> ())
	local frame = self.frame
	local r, u, b = rotation(angles.x, angles.y, angles.z)
	self.frame = {
		origin = frame.origin + apply(frame, offset),
		right = apply(frame, r),
		up = apply(frame, u),
		back = apply(frame, b),
	}
	body()
	self.frame = frame
end

function Builder.toWorld(self: Builder, v: vector): vector
	return self.frame.origin + apply(self.frame, v)
end

function Builder.target(self: Builder, label: string, x: number, z: number, reach: number)
	table.insert(self.targets, { label = label, position = self:toWorld(vector.create(x, 0, z)), reach = reach })
end

function Builder.add(
	self: Builder,
	name: string,
	shape: string,
	center: vector,
	size: vector,
	angles: vector,
	style: Style
): Piece
	assert(size.x > 0 and size.y > 0 and size.z > 0, `ukuran {name} harus positif, dapat {size}`)
	local r, u, b = rotation(angles.x, angles.y, angles.z)
	local piece: Piece = {
		record = {
			name = name,
			shape = shape,
			position = self:toWorld(center),
			right = apply(self.frame, r),
			up = apply(self.frame, u),
			back = apply(self.frame, b),
			size = size,
			transparency = style.transparency or 0,
			canCollide = style.canCollide ~= false,
		},
		style = style,
		group = self.group,
	}
	table.insert(self.pieces, piece)
	return piece
end

-- Kotak lewat dua sudut; paling aman untuk benda yang harus menempel rapat.
function Builder.box(
	self: Builder,
	name: string,
	x0: number,
	y0: number,
	z0: number,
	x1: number,
	y1: number,
	z1: number,
	style: Style
): Piece
	return self:add(
		name,
		"Block",
		vector.create((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2),
		vector.create(x1 - x0, y1 - y0, z1 - z0),
		vector.zero,
		style
	)
end

-- Silinder tegak.
function Builder.post(
	self: Builder,
	name: string,
	x: number,
	z: number,
	y0: number,
	y1: number,
	diameter: number,
	style: Style
): Piece
	return self:add(
		name,
		"Cylinder",
		vector.create(x, (y0 + y1) / 2, z),
		vector.create(y1 - y0, diameter, diameter),
		vector.create(0, 0, 90),
		style
	)
end

-- Balok dari titik ke titik (daun, kabel, bambu miring). Sumbu Z lokal = arah balok.
function Builder.beam(
	self: Builder,
	name: string,
	from: vector,
	to: vector,
	width: number,
	height: number,
	style: Style
): Piece
	local delta = to - from
	local length = vector.magnitude(delta)
	local back = delta / length
	local helper = if math.abs(back.y) > 0.99 then vector.create(1, 0, 0) else vector.create(0, 1, 0)
	local right = vector.normalize(vector.cross(helper, back))
	local piece = self:add(name, "Block", (from + to) / 2, vector.create(width, height, length), vector.zero, style)
	piece.record.back = apply(self.frame, back)
	piece.record.right = apply(self.frame, right)
	piece.record.up = apply(self.frame, vector.cross(back, right))
	return piece
end

return Builder
