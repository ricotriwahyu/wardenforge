--!strict
-- true = kurangi gerakan: setelan "Kurangi Gerakan" di Roblox, atau "Guncangan kamera" yang dimatikan di game ini.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")

return function(): boolean
	return GuiService.ReducedMotionEnabled or Players.LocalPlayer:GetAttribute("SetGuncang") == false
end
