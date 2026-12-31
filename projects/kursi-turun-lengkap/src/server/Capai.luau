--!strict
-- Memberi pencapaian: sekali seumur akun, disimpan bersama ending. Yang berhitung direset tiap sesi.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Pencapaian = require(Shared.Pencapaian)
local Arsip = require(script.Parent.Arsip)
local Kejadian: RemoteEvent = (Shared:WaitForChild("Remotes") :: any).Kejadian

local Capai = {}

local AWALAN = "capai."
local hitungan: { [Player]: { [string]: number } } = {}

local function tulis(player: Player)
	player:SetAttribute("Capai", table.concat(Arsip.capaian(player, AWALAN), ","))
end

function Capai.masuk(player: Player)
	hitungan[player] = {}
	tulis(player)
end

function Capai.keluar(player: Player)
	hitungan[player] = nil
end

function Capai.beri(player: Player, id: string)
	if hitungan[player] and Arsip.tambah(player, AWALAN .. id) then
		tulis(player)
		Kejadian:FireClient(player, "capai", id)
	end
end

-- Diberikan pada kejadian ke-`batas`.
function Capai.hitung(player: Player, apa: string, batas: number)
	local h = hitungan[player]
	if h then
		h[apa] = (h[apa] or 0) + 1
		if h[apa] >= batas then
			Capai.beri(player, apa)
		end
	end
end

-- Laporan klien: hanya id yang memang hanya klien yang tahu.
function Capai.dariKlien(player: Player, id: string)
	local p = Pencapaian.cari(id)
	if p and p.dariKlien then
		Capai.beri(player, id)
	end
end

return Capai
