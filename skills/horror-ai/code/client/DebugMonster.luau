--!strict
-- Kerucut pandang, jalur, dan state. Nyalakan dari Studio: workspace:SetAttribute("DebugMonster", true)

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local DebugMonster = {}

local WARNA: { [string]: Color3 } = {
	patroli = Color3.fromRGB(110, 200, 120),
	curiga = Color3.fromRGB(240, 210, 90),
	investigasi = Color3.fromRGB(240, 160, 60),
	kejar = Color3.fromRGB(235, 60, 50),
	cari = Color3.fromRGB(210, 110, 230),
	kembali = Color3.fromRGB(100, 170, 240),
}

local function papan(model: Model): TextLabel
	local lama = model:FindFirstChild("PapanDebug")
	if lama then
		return lama:FindFirstChildOfClass("TextLabel") :: TextLabel
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "PapanDebug"
	gui.Size = UDim2.fromOffset(240, 46)
	gui.StudsOffset = Vector3.new(0, 4.6, 0)
	gui.AlwaysOnTop = true
	local teks = Instance.new("TextLabel")
	teks.Size = UDim2.fromScale(1, 1)
	teks.BackgroundColor3 = Color3.new()
	teks.BackgroundTransparency = 0.35
	teks.Font = Enum.Font.Code
	teks.TextScaled = true
	teks.Parent = gui
	gui.Parent = model
	return teks
end

function DebugMonster.mulai(tag: string, jarak: number, sudut: number)
	local garis = Instance.new("WireframeHandleAdornment")
	garis.Name = "DebugMonster"
	garis.Adornee = workspace.Terrain
	garis.AlwaysOnTop = true
	garis.Thickness = 3
	garis.Parent = workspace.Terrain
	RunService.RenderStepped:Connect(function()
		garis:Clear()
		local nyala = workspace:GetAttribute("DebugMonster") == true
		garis.Visible = nyala
		for _, model in CollectionService:GetTagged(tag) do
			local akar = model:FindFirstChild("HumanoidRootPart")
			if not akar or not akar:IsA("BasePart") or not model:IsA("Model") then
				continue
			end
			local gui = model:FindFirstChild("PapanDebug")
			if gui and gui:IsA("BillboardGui") then
				gui.Enabled = nyala
			end
			if not nyala then
				continue
			end
			local state = tostring(model:GetAttribute("State"))
			local warna = WARNA[state] or Color3.new(1, 1, 1)
			local label = papan(model)
			label.TextColor3 = warna
			label.Text = `{state}  sadar {model:GetAttribute("Sadar")}  macet {model:GetAttribute("Macet")}`
			garis.Color3 = warna
			local pusat = akar.Position
			local tatap = model:GetAttribute("Tatap")
			if typeof(tatap) == "Vector3" then
				local arah = CFrame.lookAt(pusat, Vector3.new(tatap.X, pusat.Y, tatap.Z))
				local titik = {}
				for i = 0, 10 do
					local a = math.rad(sudut) * (i / 10 - 0.5)
					table.insert(titik, (arah * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -jarak)).Position)
				end
				garis:AddLine(pusat, titik[1])
				garis:AddLine(pusat, titik[#titik])
				garis:AddPath(titik, false)
			end
			local jalur = model:GetAttribute("Jalur")
			if type(jalur) == "string" and model:GetAttribute("InginGerak") then
				local titik = {}
				for _, bagian in string.split(jalur, ";") do
					local x = string.split(bagian, ",")
					local a, b, c = tonumber(x[1]), tonumber(x[2]), tonumber(x[3])
					if a and b and c then
						table.insert(titik, Vector3.new(a, b + 0.4, c))
					end
				end
				if #titik > 1 then
					garis:AddPath(titik, false)
				end
			end
		end
	end)
end

return DebugMonster
