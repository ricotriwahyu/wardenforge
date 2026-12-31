--!strict
--[[
	Mencari tulisan yang tidak muat: terpotong, keluar dari kotaknya, keluar dari bidang
	(papan SurfaceGui, layar), atau bertumpuk dengan tulisan lain.
	Memakai ukuran yang sudah dihitung mesin, jadi harus dijalankan di tempat teksnya benar-benar
	tampil: Edit, atau Client saat playtest.
]]

export type Finding = { kind: string, path: string, text: string, message: string }

local TextAudit = {}

-- Selisih sekecil ini berasal dari pembulatan huruf, tidak terlihat.
local SLACK = 2

local function shown(object: GuiObject): boolean
	-- Prompt bawaan Roblox mengatur ukurannya sendiri dan terukur salah di tengah animasi bukanya.
	if object:FindFirstAncestor("ProximityPrompts") then
		return false
	end
	local current: Instance? = object
	while current do
		if current:IsA("GuiObject") and not current.Visible then
			return false
		elseif current:IsA("LayerCollector") then
			return current.Enabled
		end
		current = current.Parent
	end
	return false
end

type Placed = { label: TextLabel, low: Vector2, high: Vector2 }

local function overlaps(a: Placed, b: Placed): boolean
	return math.min(a.high.X, b.high.X) - math.max(a.low.X, b.low.X) > SLACK
		and math.min(a.high.Y, b.high.Y) - math.max(a.low.Y, b.low.Y) > SLACK
end

-- Lapisan penuh yang tidak tembus pandang (layar hitam, menu) menutup semua ScreenGui di bawahnya.
local function curtain(root: Instance): number
	local top = -math.huge
	for _, object in root:GetDescendants() do
		if object:IsA("GuiObject") and object.BackgroundTransparency < 0.05 then
			local gui = object.Parent
			if gui and gui:IsA("ScreenGui") and shown(object) and gui.DisplayOrder > top then
				local covers = object.AbsoluteSize / gui.AbsoluteSize
				if covers.X > 0.98 and covers.Y > 0.98 then
					top = gui.DisplayOrder
				end
			end
		end
	end
	return top
end

local function overflow(low: Vector2, high: Vector2, areaLow: Vector2, areaHigh: Vector2): number
	return math.max(areaLow.X - low.X, areaLow.Y - low.Y, high.X - areaHigh.X, high.Y - areaHigh.Y)
end

function TextAudit.run(root: Instance): ({ Finding }, number)
	local findings: { Finding } = {}
	local checked = 0
	local placed: { [any]: { Placed } } = {}
	local hidden = curtain(root)
	for _, object in root:GetDescendants() do
		if not (object:IsA("TextLabel") or object:IsA("TextButton") or object:IsA("TextBox")) then
			continue
		end
		local label = object :: TextLabel
		if label.Text == "" or label.TextTransparency >= 1 or label.AbsoluteSize.Magnitude == 0 or not shown(label) then
			continue
		end
		checked += 1
		local function add(kind: string, message: string)
			table.insert(findings, {
				kind = kind,
				path = label:GetFullName(),
				text = string.sub(label.Text, 1, 80),
				message = message,
			})
		end

		local box, bounds = label.AbsoluteSize, label.TextBounds
		local alignX = if label.TextXAlignment == Enum.TextXAlignment.Left
			then 0
			elseif label.TextXAlignment == Enum.TextXAlignment.Right then 1
			else 0.5
		local alignY = if label.TextYAlignment == Enum.TextYAlignment.Top
			then 0
			elseif label.TextYAlignment == Enum.TextYAlignment.Bottom then 1
			else 0.5
		local low = label.AbsolutePosition + Vector2.new((box.X - bounds.X) * alignX, (box.Y - bounds.Y) * alignY)
		local high = low + bounds

		local canvas = label:FindFirstAncestorWhichIsA("LayerCollector")
		local outside = if canvas then overflow(low, high, Vector2.zero, canvas.AbsoluteSize) else 0
		-- Di layar, posisi dihitung dari bawah bilah atas; tepi sebenarnya bergeser sebesar itu.
		if canvas and canvas:IsA("ScreenGui") then
			outside = overflow(low, high, canvas.AbsolutePosition, canvas.AbsolutePosition + canvas.AbsoluteSize)
		end
		local beyond = overflow(low, high, label.AbsolutePosition, label.AbsolutePosition + box)
		if outside > SLACK then
			add("teks-keluar-bidang", `text runs {math.ceil(outside)} px past the edge of {(canvas :: Instance).Name}`)
		elseif beyond > SLACK then
			add(
				"teks-keluar-kotak",
				`text needs {math.ceil(bounds.X)}x{math.ceil(bounds.Y)} px, its box is {math.floor(box.X)}x{math.floor(
					box.Y
				)}`
			)
		elseif not label.TextFits and not label.TextScaled then
			add("teks-terpotong", "part of the text is cut off")
		end

		if canvas and not (canvas:IsA("ScreenGui") and canvas.DisplayOrder < hidden) then
			-- Semua ScreenGui berbagi satu layar: pesan dan tombol sentuh bisa bertabrakan walau beda ScreenGui.
			local surface: any = if canvas:IsA("ScreenGui") then "layar" else canvas
			local list = placed[surface] or {}
			placed[surface] = list
			-- Tombol dihitung seluas kotaknya, bukan hanya tulisannya.
			local button = label:IsA("TextButton")
			local mine: Placed = {
				label = label,
				low = if button then label.AbsolutePosition else low,
				high = if button then label.AbsolutePosition + box else high,
			}
			for _, other in list do
				-- Tulisan yang sama persis = bayangan yang disengaja.
				local related = label:IsDescendantOf(other.label) or other.label:IsDescendantOf(label)
				if other.label.Text ~= label.Text and not related and overlaps(mine, other) then
					add(
						"teks-bertumpuk",
						`overlaps the text "{string.sub(other.label.Text, 1, 40)}" ({other.label.Name})`
					)
				end
			end
			table.insert(list, mine)
		end
	end
	return findings, checked
end

return TextAudit
