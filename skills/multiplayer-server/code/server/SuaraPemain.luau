--!strict
--[[
	Voice chat menurut jarak, bagian server: satu mikrofon per pemain dan siapa yang boleh mendengarnya.
	Yang sedang tidak bermain hanya terdengar oleh sesamanya, jadi ia tidak bisa membocorkan letak monster.
	Butuh VoiceChatService.UseAudioApi = Enabled dan EnableDefaultVoice = false. Klien merakit pengerasnya.
]]

local Players = game:GetService("Players")

local SuaraPemain = {}

local mik: { [Player]: AudioDeviceInput } = {}
local kunciLama = ""

local function pasang(player: Player)
	if mik[player] then
		return
	end
	local m = Instance.new("AudioDeviceInput")
	m.Name = "Mikrofon"
	m.Player = player
	m.AccessType = Enum.AccessModifierType.Deny
	m.Parent = player
	mik[player] = m
	kunciLama = ""
end

function SuaraPemain.mulai()
	Players.PlayerAdded:Connect(pasang)
	Players.PlayerRemoving:Connect(function(player)
		mik[player] = nil
		kunciLama = ""
	end)
	for _, player in Players:GetPlayers() do
		pasang(player)
	end
end

-- Boleh dipanggil sesering apa pun; daftar akses hanya ditulis kalau ada yang berubah.
function SuaraPemain.atur(bermain: (Player) -> boolean)
	local diluar: { number } = {}
	for player in mik do
		if not bermain(player) then
			table.insert(diluar, player.UserId)
		end
	end
	table.sort(diluar)
	local kunci = "#" .. table.concat(diluar, ",")
	if kunci == kunciLama then
		return
	end
	kunciLama = kunci
	for player, m in mik do
		if table.find(diluar, player.UserId) then
			m.AccessType = Enum.AccessModifierType.Allow
			m:SetUserIdAccessList(diluar)
		else
			m.AccessType = Enum.AccessModifierType.Deny
			m:SetUserIdAccessList({})
		end
	end
end

return SuaraPemain
