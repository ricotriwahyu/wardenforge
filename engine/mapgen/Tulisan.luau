--!strict
--[[
	Tulisan pada permukaan part. Baris dipenggal di sini, bukan oleh Roblox, supaya hasilnya
	sama di Studio, di foto map, dan di perhitungan "terbaca atau tidak".
]]

export type Fit = { text: string, letter: number }
export type Options = {
	face: string,
	width: number, -- stud
	height: number,
	color: string?,
	font: string?,
}

local WIDE = 0.56 -- lebar rata-rata satu huruf terhadap tingginya
local LINE = 1.18
local ROOM = 0.9 -- bagian papan yang boleh terisi
local MAX_PIXELS = 100 -- batas TextScaled di Roblox

local Tulisan = {}

local function wrap(text: string, limit: number): { string }
	local out: { string } = {}
	for _, forced in string.split(text, "\n") do
		local line = ""
		for word in string.gmatch(forced, "%S+") do
			local joined = if line == "" then word else `{line} {word}`
			if line ~= "" and utf8.len(joined) :: number > limit then
				table.insert(out, line)
				line = word
			else
				line = joined
			end
		end
		table.insert(out, line)
	end
	return out
end

local function longest(lines: { string }): number
	local most = 1
	for _, line in lines do
		most = math.max(most, utf8.len(line) or #line)
	end
	return most
end

-- Penggalan yang memberi huruf terbesar pada papan seluas `width` x `height`.
function Tulisan.fit(text: string, width: number, height: number): Fit
	local best: Fit = { text = text, letter = 0 }
	-- Tulisan pendek ("WC", "4") tetap diukur sekali.
	local most = longest(string.split(text, "\n"))
	for limit = most, math.min(4, most), -1 do
		local lines = wrap(text, limit)
		local letter = math.min(height * ROOM / (#lines * LINE), width * ROOM / (longest(lines) * WIDE))
		if letter > best.letter + 1e-6 then
			best = { text = table.concat(lines, "\n"), letter = letter }
		end
	end
	return best
end

local function rgb(hex: string): { number }
	local out = {}
	for i = 2, 6, 2 do
		table.insert(out, (tonumber(string.sub(hex, i, i + 1), 16) :: number) / 255)
	end
	return out
end

function Tulisan.gui(text: string, o: Options): any
	local fit = Tulisan.fit(text, o.width, o.height)
	-- Kerapatan piksel dipilih supaya hurufnya tajam tapi tidak melewati batas TextScaled.
	local density = math.clamp(math.floor(MAX_PIXELS / math.max(fit.letter, 0.01)), 10, 300)
	return {
		name = "Papan",
		className = "SurfaceGui",
		properties = {
			Face = o.face,
			SizingMode = "PixelsPerStud",
			PixelsPerStud = density,
			LightInfluence = 1,
		},
		children = {
			{
				name = "Label",
				className = "TextLabel",
				properties = {
					Text = fit.text,
					-- Keduanya harus menyala: TextWrapped yang mati atau tidak ditulis ikut mematikan TextScaled di Studio.
					TextScaled = true,
					TextWrapped = true,
					TextColor3 = rgb(o.color or "#dbd1b3"),
					Font = o.font or "PatrickHand",
					BackgroundTransparency = 1,
					Position = { UDim2 = { { 0.05, 0 }, { 0.05, 0 } } },
					Size = { UDim2 = { { ROOM, 0 }, { ROOM, 0 } } },
				},
			},
		},
	}
end

-- Muka terluas sebuah kotak. Papan tegak ditulisi di dua sisi, jadi tidak pernah menghadap ke arah yang salah.
function Tulisan.faces(size: vector): { string }
	if size.y <= size.x and size.y <= size.z then
		return { "Top" }
	elseif size.z <= size.x then
		return { "Front", "Back" }
	end
	return { "Left", "Right" }
end

function Tulisan.area(size: vector, face: string): (number, number)
	if face == "Top" or face == "Bottom" then
		return size.x, size.z
	elseif face == "Left" or face == "Right" then
		return size.z, size.y
	end
	return size.x, size.y
end

function Tulisan.onBox(text: string, size: vector, color: string?, face: string?, font: string?): { any }
	local out = {}
	for _, side in if face then { face } else Tulisan.faces(size) do
		local width, height = Tulisan.area(size, side)
		table.insert(
			out,
			Tulisan.gui(text, { face = side, width = width, height = height, color = color, font = font })
		)
	end
	return out
end

return Tulisan
