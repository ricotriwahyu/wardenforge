--!strict
-- Irisan dua poligon konveks yang sebidang (Sutherland-Hodgman) beserta luasnya.

local Polygon = {}

type Point = { x: number, y: number }

function Polygon.basis(normal: vector): (vector, vector)
	local helper = if math.abs(normal.y) < 0.9 then vector.create(0, 1, 0) else vector.create(1, 0, 0)
	local u = vector.normalize(vector.cross(helper, normal))
	return u, vector.cross(normal, u)
end

local function signedArea(points: { Point }): number
	local sum = 0
	for i, p in points do
		local q = points[i % #points + 1]
		sum += p.x * q.y - q.x * p.y
	end
	return sum / 2
end

local function project(points: { vector }, origin: vector, u: vector, v: vector): { Point }
	local out: { Point } = table.create(#points)
	for i, p in points do
		out[i] = { x = vector.dot(p - origin, u), y = vector.dot(p - origin, v) }
	end
	if signedArea(out) < 0 then
		local reversed: { Point } = table.create(#out)
		for i = #out, 1, -1 do
			table.insert(reversed, out[i])
		end
		return reversed
	end
	return out
end

local function clip(subject: { Point }, clipper: { Point }): { Point }
	local output = subject
	for i, a in clipper do
		if #output == 0 then
			break
		end
		local b = clipper[i % #clipper + 1]
		local function side(p: Point): number
			return (b.x - a.x) * (p.y - a.y) - (b.y - a.y) * (p.x - a.x)
		end
		local input = output
		output = {}
		for j, p in input do
			local q = input[j % #input + 1]
			local sp, sq = side(p), side(q)
			if sp >= 0 then
				table.insert(output, p)
			end
			if (sp > 0 and sq < 0) or (sp < 0 and sq > 0) then
				local t = sp / (sp - sq)
				table.insert(output, { x = p.x + (q.x - p.x) * t, y = p.y + (q.y - p.y) * t })
			end
		end
	end
	return output
end

--[[
	Luas irisan + titik-titiknya di dunia (pada bidang poligon pertama).
	Titik ditarik 5% ke tengah supaya sampel tidak jatuh persis di tepi.
]]
function Polygon.overlap(a: { vector }, b: { vector }, normal: vector): (number, { vector })
	local u, v = Polygon.basis(normal)
	local origin = a[1]
	local shape = clip(project(a, origin, u, v), project(b, origin, u, v))
	if #shape < 3 then
		return 0, {}
	end
	local area = math.abs(signedArea(shape))
	local cx, cy = 0, 0
	for _, p in shape do
		cx += p.x / #shape
		cy += p.y / #shape
	end
	local samples = { origin + u * cx + v * cy }
	for _, p in shape do
		table.insert(samples, origin + u * (cx + (p.x - cx) * 0.95) + v * (cy + (p.y - cy) * 0.95))
	end
	return area, samples
end

return Polygon
