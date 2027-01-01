--!strict
-- Titik masuk klien: bentuk asli model Blender, hujan, kabut, dan petir di layar pemain. Tidak ada aturan main di sini.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Cuaca = require(script.Parent:WaitForChild("Cuaca"))
local ModelMap = require(script.Parent:WaitForChild("ModelMap"))

ModelMap.mulai()
local acak = Random.new()
Cuaca.mulai({ ruang = Config.ruang })
Cuaca.ingat()
Cuaca.atur(Config.hujan, Config.kabut, true)
while true do
	task.wait(acak:NextNumber(Config.selaPetir[1], Config.selaPetir[2]))
	Cuaca.petir(acak:NextNumber(0.1, 0.9), acak:NextNumber(0, math.pi * 2))
end
