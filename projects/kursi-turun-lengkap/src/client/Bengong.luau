--!strict
--[[
	Kapan terakhir pemain menyentuh sesuatu: tombol, tetikus, stik, atau layar. Server yang memutuskan akibatnya.
	Bengong.mulai(remote)   melapor tiap beberapa detik selama ditinggal, dan sekali saat kembali
	Bengong.sejak()         os.clock() masukan terakhir
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")).Bengong

local Bengong = {}

local terakhir = os.clock()
local dilaporkan = false
local remote: RemoteEvent? = nil

function Bengong.sejak(): number
	return terakhir
end

local function sentuh()
	terakhir = os.clock()
	if dilaporkan and remote then
		dilaporkan = false
		remote:FireServer(false)
	end
end

function Bengong.mulai(r: RemoteEvent)
	remote = r
	UserInputService.InputBegan:Connect(sentuh)
	UserInputService.InputChanged:Connect(function(input)
		-- Stik yang aus melayang sendiri, dan tetikus di meja goyang bisa bergeser satu piksel.
		if input.UserInputType == Enum.UserInputType.MouseMovement then
			if input.Delta.Magnitude > 2 then
				sentuh()
			end
		elseif input.UserInputType ~= Enum.UserInputType.Gamepad1 or input.Position.Magnitude > 0.35 then
			if string.find(input.UserInputType.Name, "^Gamepad") or input.UserInputType == Enum.UserInputType.Touch then
				sentuh()
			end
		end
	end)
	task.spawn(function()
		while true do
			task.wait(Config.lapor)
			if os.clock() - terakhir >= Config.lapor then
				dilaporkan = true
				r:FireServer(true)
			end
		end
	end)
end

return Bengong
