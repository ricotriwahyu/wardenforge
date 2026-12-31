-- lune run tools/pasang-bot <place.rbxl>: menanam tools/bot.luau di place pratinjau. Tidak pernah dipakai rilis.
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local jalur = process.args[1]
assert(string.find(jalur, "pratinjau"), "hanya untuk place pratinjau")
local place = roblox.deserializePlace(fs.readFile(jalur))
local bot = roblox.Instance.new("ModuleScript")
bot.Name = "Bot"
bot.Source = fs.readFile("tools/bot.luau")
bot.Parent = place:GetService("ReplicatedStorage")
place:GetService("Workspace"):SetAttribute(
	"PratinjauPenuh",
	"penjaga,hantu_muka,hantu_terkam,hantu_tubuh,hantu_kiri,hantu_kanan,hantu_rambut,kursi,meja,papan_tulis,murid_duduk,"
		.. "murid_kepala,pintu,lemari,lonceng,lampu_tl,senter,retak,kelupas,pohon,tas"
)
fs.writeFile(jalur, roblox.serializePlace(place))
