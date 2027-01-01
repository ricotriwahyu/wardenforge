--!strict
-- Warna & bahan kampung malam. Satu tempat, supaya seluruh map senada.

local Builder = require("./Builder")

type Style = Builder.Style

local Palette = {}

function Palette.style(color: string, material: string, extra: { [string]: any }?): Style
	local style: any = { color = color, material = material }
	for key, value in extra or {} do
		style[key] = value
	end
	return style
end

local s = Palette.style

Palette.tanah = s("#3b3226", "Ground")
Palette.semen = s("#6d6a63", "Concrete")
Palette.paving = s("#5c5752", "Cobblestone")
Palette.selokan = s("#1d211d", "Slate")
Palette.kayu = s("#4b3524", "WoodPlanks")
Palette.kayuTua = s("#33251a", "Wood")
Palette.bambu = s("#8a7a45", "Wood")
Palette.bambuTua = s("#5a4d2b", "Wood")
Palette.besi = s("#3a3d3f", "Metal")
Palette.tali = s("#6b5a3c", "Fabric")
Palette.kabel = s("#121212", "SmoothPlastic", { canCollide = false, castShadow = false })
Palette.daun = s("#2c4a24", "Grass", { canCollide = false })
Palette.daunKering = s("#5d5227", "Grass", { canCollide = false })
Palette.batang = s("#5e6a3a", "Wood")
Palette.gelap = s("#0b0a09", "SmoothPlastic")
Palette.tembokKampung = s("#57534c", "Brick")

Palette.dinding = { tembok = "Plaster", papan = "WoodPlanks", bata = "Brick" } :: { [string]: string }

Palette.atap = {
	genteng = s("#5a2f22", "ClayRoofTiles"),
	seng = s("#5f5a54", "CorrodedMetal"),
} :: { [string]: Style }

local function rgb(hex: string): { number }
	local out = {}
	for i = 2, 6, 2 do
		table.insert(out, tonumber(string.sub(hex, i, i + 1), 16) :: number / 255)
	end
	return out
end

Palette.rgb = rgb

function Palette.point(color: string, range: number, brightness: number, enabled: boolean): any
	return {
		name = "Cahaya",
		className = "PointLight",
		properties = { Color = rgb(color), Range = range, Brightness = brightness, Enabled = enabled, Shadows = false },
	}
end

function Palette.spot(color: string, range: number, brightness: number, shadows: boolean): any
	return {
		name = "Cahaya",
		className = "SpotLight",
		properties = {
			Color = rgb(color),
			Range = range,
			Brightness = brightness,
			Angle = 110,
			Face = "Bottom",
			Shadows = shadows,
		},
	}
end

return Palette
