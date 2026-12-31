--!strict
--[[
	Di dalam lemari: kepala hanya bisa bergeser sedikit di depan celah pintu, dan napas makin sesak.
	Banyaknya napas (atribut Napas, 0..1) dihitung server; di sini hanya rasanya: tepi layar menutup seirama
	tarikan napas, warna memudar, dan napasnya makin rapat.
]]

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Hantu = script.Parent:WaitForChild("Hantu")
local RupaHantu = require(Hantu:WaitForChild("RupaHantu"))
local SuasanaHantu = require(Hantu:WaitForChild("Suasana"))
local Takut = require(Hantu:WaitForChild("Takut"))
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Tenang = require(script.Parent:WaitForChild("Tenang"))

local SesakNapas = {}

local player = Players.LocalPlayer
local GESER, ANGKAT = math.rad(26), math.rad(13)

function SesakNapas.mulai()
	local warna = Instance.new("ColorCorrectionEffect")
	warna.Name = "SesakNapas"
	warna.Enabled = false
	warna.Parent = Lighting
	local kabur = Instance.new("BlurEffect")
	kabur.Name, kabur.Size, kabur.Enabled = "KaburNapas", 0, false
	kabur.Parent = Lighting
	local sesak, fase, tarikan, terpaku = 0, 0, 0, 0

	-- Sesudah kamera bawaan dan Takut, supaya batasnya yang terakhir bicara.
	RunService:BindToRenderStep("SesakNapas", Enum.RenderPriority.Camera.Value + 2, function(dt)
		local tempat = player:GetAttribute("Sembunyi")
		local lemari = if type(tempat) == "string" then Config.Sembunyi[tempat] else nil
		local kamera = workspace.CurrentCamera
		if lemari and kamera.CameraType ~= Enum.CameraType.Scriptable then
			local x, y, z = kamera.CFrame:ToOrientation()
			local tengah = math.atan2(-lemari.hadap.X, -lemari.hadap.Z)
			local selisih = (y - tengah + math.pi) % (2 * math.pi) - math.pi
			local yaw = tengah + math.clamp(selisih, -GESER, GESER)
			local bebas = CFrame.fromOrientation(math.clamp(x, -ANGKAT, ANGKAT), yaw, z)
			-- Matanya di celah: pandangan tertarik ke sana dan tidak bisa berpaling jauh.
			local mata = kamera.CFrame.Position
			local muka, dekat = RupaHantu.pengintip(mata)
			terpaku += ((if muka then 0.88 * dekat else 0) - terpaku) * (1 - math.exp(-dt * 3))
			if muka and terpaku > 0.01 then
				bebas = bebas:Lerp(CFrame.lookAt(mata, muka).Rotation, terpaku)
			end
			kamera.CFrame = bebas + mata
		end

		local napas = tonumber(player:GetAttribute("Napas")) or 1
		-- Terasa sejak sepertiga pertama, berat di sepertiga terakhir. Di luar lemari cepat lega.
		local tuju = if lemari then math.clamp((0.8 - napas) / 0.8, 0, 1) else 0
		sesak += (tuju - sesak) * (1 - math.exp(-dt * (if tuju > sesak then 2 else 1.4)))
		fase += dt * (0.32 + 0.75 * sesak)
		local tarik = 0.5 - 0.5 * math.cos(fase * math.pi * 2)
		if Tenang() then
			tarik = 0.5
		end
		Takut.sesak(sesak * (0.55 + 0.45 * tarik))
		warna.Enabled, kabur.Enabled = sesak > 0.02, sesak > 0.45
		warna.Saturation, warna.Brightness = -0.75 * sesak, -0.1 * sesak * tarik
		warna.Contrast = 0.12 * sesak
		kabur.Size = math.max(0, sesak - 0.45) * 22 * tarik
		if lemari and math.floor(fase) ~= tarikan then
			tarikan = math.floor(fase)
			SuasanaHantu.bunyi("napas", nil, 0.7 + 1.8 * sesak)
		end
	end)
end

return SesakNapas
