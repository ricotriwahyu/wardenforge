--!strict
--[[
	Operasi himpunan pada persegi sejajar sumbu. Hasilnya tidak pernah tumpang tindih,
	jadi lantai/dinding yang dibangun darinya mustahil z-fight satu sama lain.
]]

export type Rect = { x0: number, y0: number, x1: number, y1: number }

local Rects = {}

local function cuts(lists: { { Rect } }, low: string, high: string): { number }
	local seen: { [number]: boolean } = {}
	local out = {}
	for _, list in lists do
		for _, r in list do
			for _, value in { (r :: any)[low], (r :: any)[high] } do
				if not seen[value] then
					seen[value] = true
					table.insert(out, value)
				end
			end
		end
	end
	table.sort(out)
	return out
end

local function covers(list: { Rect }, x: number, y: number): boolean
	for _, r in list do
		if x > r.x0 and x < r.x1 and y > r.y0 and y < r.y1 then
			return true
		end
	end
	return false
end

-- (gabungan `add`) dikurangi (gabungan `remove`), sebagai persegi sebanyak mungkin digabung.
function Rects.combine(add: { Rect }, remove: { Rect }): { Rect }
	local xs, ys = cuts({ add, remove }, "x0", "x1"), cuts({ add, remove }, "y0", "y1")
	local columns, rows = #xs - 1, #ys - 1
	local filled: { { boolean } } = {}
	for i = 1, columns do
		filled[i] = {}
		for j = 1, rows do
			local cx, cy = (xs[i] + xs[i + 1]) / 2, (ys[j] + ys[j + 1]) / 2
			filled[i][j] = covers(add, cx, cy) and not covers(remove, cx, cy)
		end
	end

	local out: { Rect } = {}
	for i = 1, columns do
		for j = 1, rows do
			if not filled[i][j] then
				continue
			end
			-- Melar ke Y dulu, lalu ke X selama seluruh kolom terisi.
			local jEnd = j
			while jEnd < rows and filled[i][jEnd + 1] do
				jEnd += 1
			end
			local iEnd = i
			while iEnd < columns do
				local full = true
				for k = j, jEnd do
					full = full and filled[iEnd + 1][k]
				end
				if not full then
					break
				end
				iEnd += 1
			end
			for a = i, iEnd do
				for b = j, jEnd do
					filled[a][b] = false
				end
			end
			table.insert(out, { x0 = xs[i], y0 = ys[j], x1 = xs[iEnd + 1], y1 = ys[jEnd + 1] })
		end
	end
	return out
end

function Rects.area(list: { Rect }): number
	local sum = 0
	for _, r in list do
		sum += (r.x1 - r.x0) * (r.y1 - r.y0)
	end
	return sum
end

return Rects
