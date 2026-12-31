--!strict
--[[
	Satu-satunya pintu masuk permintaan klien. Tipe diperiksa, laju dibatasi, pemain mati ditolak,
	dan kesalahan di satu penangan tidak menjatuhkan yang lain.
	  Gerbang.terima(remote, { "boolean" }, { perDetik = 5, puncak = 8 }, hidup, function(player, nyala) ... end)
]]

local Players = game:GetService("Players")

local Laju = require(script.Parent.Laju)

export type Jatah = { perDetik: number, puncak: number }

local Gerbang = {}

local semua: { Laju.Laju } = {}

function Gerbang.terima(
	remote: RemoteEvent,
	tipe: { string },
	jatah: Jatah,
	boleh: (Player) -> boolean,
	tangani: (Player, ...any) -> ()
)
	local laju = Laju.new(jatah.perDetik, jatah.puncak)
	table.insert(semua, laju)
	remote.OnServerEvent:Connect(function(player: Player, ...: any)
		if select("#", ...) ~= #tipe or not laju:boleh(player.UserId, os.clock()) or not boleh(player) then
			return
		end
		for i, t in tipe do
			if not Laju.cocok((select(i, ...)), t) then
				return
			end
		end
		tangani(player, ...)
	end)
end

Players.PlayerRemoving:Connect(function(player)
	for _, laju in semua do
		laju:lupakan(player.UserId)
	end
end)

return Gerbang
