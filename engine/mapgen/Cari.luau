--!strict
-- Mencari permukaan yang sudah terbangun: tembok di belakang poster, meja di bawah lilin, plafon di atas kipas.

local Builder = require("./Builder")

type Piece = Builder.Piece
type Pick = (piece: Piece) -> boolean

local Cari = {}

-- Jarak sinar ke kotak berputar. Sinar yang berawal di dalam kotak tidak dihitung.
local function hit(piece: Piece, origin: vector, direction: vector): number?
	local r = piece.record
	local offset = r.position - origin
	local near, far = -math.huge, math.huge
	for axis, half in { [r.right] = r.size.x / 2, [r.up] = r.size.y / 2, [r.back] = r.size.z / 2 } do
		local e, f = vector.dot(axis, offset), vector.dot(axis, direction)
		if math.abs(f) > 1e-9 then
			local a, b = (e - half) / f, (e + half) / f
			near, far = math.max(near, math.min(a, b)), math.min(far, math.max(a, b))
		elseif math.abs(e) > half then
			return nil
		end
	end
	return if near <= far and near >= 0 then near else nil
end

function Cari.ray(pieces: { Piece }, origin: vector, direction: vector, reach: number, pick: Pick): number?
	local best: number? = nil
	for _, piece in pieces do
		if pick(piece) then
			local d = hit(piece, origin, direction)
			if d and d <= reach and (best == nil or d < best) then
				best = d
			end
		end
	end
	return best
end

local function solid(piece: Piece): boolean
	return piece.record.transparency < 0.9 and piece.record.canCollide
end
Cari.solid = solid

-- Plafon sebenarnya: balok dan lampu di bawahnya ditembus gantungannya.
function Cari.overhead(piece: Piece): boolean
	return solid(piece) and piece.record.name ~= "RoomLight" and piece.record.name ~= "BalokPlafon"
end

function Cari.wall(piece: Piece): boolean
	local area = string.match(piece.group, "^[^/]*")
	return solid(piece)
		and (area == "Bangunan" or area == "Batas" or area == "Rumah" or area == "Bebas")
		and piece.record.shape == "Block"
		and piece.record.name ~= "RoomLight"
		and piece.record.name ~= "Glass"
		and not string.match(piece.record.name, "Kusen$")
		and not string.match(piece.record.name, "Jendela$")
end

-- Papan nama di atas pintu bersandar pada kusennya, bukan menembusnya.
function Cari.wallOrFrame(piece: Piece): boolean
	local name = piece.record.name
	return Cari.wall(piece) or name == "Kusen" or name == "AmbangKusen" or name == "AmbangJendela"
end

-- Tinggi permukaan teratas di bawah satu titik, tidak lebih tinggi dari `high`.
function Cari.surface(pieces: { Piece }, x: number, z: number, low: number, high: number): number
	local d = Cari.ray(pieces, vector.create(x, high, z), vector.create(0, -1, 0), high - low, function(piece)
		return solid(piece) or piece.record.name == "Karpet"
	end)
	return if d then high - d else low
end

return Cari
