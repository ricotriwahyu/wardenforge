--!strict
--[[
	Pembukaan malam pertama: lima gambar dan judul. Badan pemain diam di gerbang dan hantunya belum bangun, jadi
	saat main berempat tiap orang aman melewatinya sendiri-sendiri. Kalimatnya di Cerita.pembuka, urutannya sama.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Sinema = require(script.Parent:WaitForChild("Sinema"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Cerita = require(Shared:WaitForChild("Cerita"))
local Teks = require(Shared:WaitForChild("Teks"))

local Pembuka = {}

local HANGAT = Color3.fromRGB(255, 190, 120)
local DINGIN = Color3.fromRGB(150, 180, 220)

local GAMBAR: { any } = {
	{
		dari = Vector3.new(-5, 6.5, 70),
		ke = Vector3.new(-5, 5.2, 55),
		lihat = Vector3.new(-5, 6, 4),
		cahaya = { Vector3.new(-12, 9, 58), DINGIN, 34, 1.5 },
		bunyi = { { "anjing1", Vector3.new(-60, 3, 70), 0.6 } },
	},
	{
		dari = Vector3.new(16, 7, -7.5),
		ke = Vector3.new(20, 5.6, -10),
		lihat = Vector3.new(31, 3, -21),
		cahaya = { Vector3.new(27, 8, -14), HANGAT, 26, 0.7 },
	},
	{
		dari = Vector3.new(30.5, 2.1, 1.6),
		ke = Vector3.new(27.6, 1.7, 0.6),
		lihat = Vector3.new(25.2, 0.5, -3.3), -- sepatu yang masih berjajar di depan kelasnya
		cahaya = { Vector3.new(26.5, 5, 0), DINGIN, 14, 0.8 },
		bunyi = { { "ranting", Vector3.new(20, 2, 14), 1 } },
	},
	{
		dari = Vector3.new(-44, 5.6, 0.4),
		ke = Vector3.new(-31, 5.2, 0.4),
		lihat = Vector3.new(10, 4.4, 0),
		bunyi = { { "nangis1", Vector3.new(-6, 5, 0), 0.8 } },
		hantu = { Vector3.new(-6, 0.3, 0.4), Vector3.new(-44, 0.3, 0.4) },
	},
	{
		dari = Vector3.new(-39.5, 7, -7),
		ke = Vector3.new(-40.2, 5.4, -16),
		lihat = Vector3.new(-41.4, 3.2, -23),
	},
}

function Pembuka.jalankan()
	local daftar = {}
	for i, baris in Cerita.pembuka do
		local g = table.clone(GAMBAR[i])
		g.teks, g.lama = baris[1], baris[2]
		table.insert(daftar, g)
	end
	Sinema.main(daftar, { judul = Teks.judulGame })
	local player, kamera = Players.LocalPlayer, workspace.CurrentCamera
	local kepala = player.Character and player.Character:FindFirstChild("Head")
	if kepala and kepala:IsA("BasePart") then
		kamera.CFrame = CFrame.lookAt(kepala.Position, kepala.Position - Vector3.zAxis) -- menghadap sekolah
	end
end

return Pembuka
