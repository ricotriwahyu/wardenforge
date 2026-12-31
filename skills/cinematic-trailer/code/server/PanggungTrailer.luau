--!strict
-- Saat trailer tidak ada karakter, jadi streaming tidak punya pusat dan klien hanya melihat langit.
-- Pusatnya diganti sebuah titik yang mengikuti awal jalur kamera; klien meminta sisanya sendiri.

local Players = game:GetService("Players")

local PanggungTrailer = {}

function PanggungTrailer.mulai(posisi: Vector3)
	local titik = Instance.new("Part")
	titik.Name = "PusatTrailer"
	titik.Anchored, titik.CanCollide, titik.CanQuery, titik.CanTouch = true, false, false, false
	titik.Transparency = 1
	titik.Size = Vector3.one
	titik.Position = posisi
	titik.Parent = workspace
	local function pasang(player: Player)
		player.ReplicationFocus = titik
	end
	Players.PlayerAdded:Connect(pasang)
	for _, player in Players:GetPlayers() do
		pasang(player)
	end
end

return PanggungTrailer
