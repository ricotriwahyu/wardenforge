--!strict
-- Menyambungkan kabar dari server ke suara, layar, dan sosok. Tidak ada aturan main di sini.

local CollectionService = game:GetService("CollectionService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Layar = require(script.Parent:WaitForChild("Layar"))
local Senter = require(script.Parent:WaitForChild("Senter"))
local Sosok = require(script.Parent:WaitForChild("Sosok"))
local Suara = require(script.Parent:WaitForChild("Suara"))
local Teks = require(Shared:WaitForChild("Teks"))

local Remotes = Shared:WaitForChild("Remotes")
local Bunyi = Remotes:WaitForChild("Bunyi") :: RemoteEvent
local Kejadian = Remotes:WaitForChild("Kejadian") :: RemoteEvent
local Peniru = Remotes:WaitForChild("Peniru") :: UnreliableRemoteEvent

type Bambu = { sumber: Suara.Sumber, nada: number }

local gardu: { [string]: Bambu } = {}
local rumah: { [string]: Bambu } = {}

-- Tiap bambu punya nada tetap sendiri, jadi telinga yang jeli bisa mengenali rumahnya.
local function nada(id: string): number
	local jumlah = 0
	for i = 1, #id do
		jumlah = (jumlah * 31 + string.byte(id, i)) % 97
	end
	return 0.62 + jumlah / 97 * 0.24
end

local function daftarkan(tag: string, atribut: string, ke: { [string]: Bambu })
	local function tambah(part: Instance)
		local id = part:GetAttribute(atribut)
		if type(id) == "string" and not ke[id] then
			ke[id] = { sumber = Suara.kentongan(part), nada = nada(id) }
		end
	end
	for _, part in CollectionService:GetTagged(tag) do
		tambah(part)
	end
	CollectionService:GetInstanceAddedSignal(tag):Connect(tambah)
end

local function pukul(bambu: Bambu?, volume: number)
	if bambu then
		bambu.sumber.bunyikan(volume * (0.9 + math.random() * 0.2), bambu.nada)
	end
end

local putaran = 0

local function mainkanPanggilan(rumahId: string, jeda: { number })
	putaran += 1
	local ini = putaran
	task.spawn(function()
		for _ = 1, Config.Panggilan.ulang do
			Layar.takarir(jeda)
			pukul(rumah[rumahId], 1)
			for _, j in jeda do
				task.wait(j)
				if putaran ~= ini then
					return
				end
				pukul(rumah[rumahId], 1)
			end
			task.wait(Config.Panggilan.jedaUlang)
			if putaran ~= ini then
				return
			end
		end
	end)
end

local tangani: { [string]: (...any) -> () } = {}

function tangani.persiapan()
	Layar.kalimat(Teks.persiapan, 9)
end

function tangani.jam(label: string, indeks: number)
	Layar.jam(label)
	if indeks == 1 then
		Layar.kalimat(Teks.bawaan, 6)
	end
end

function tangani.panggilan(rumahId: string, jeda: { number })
	mainkanPanggilan(rumahId, jeda)
end

function tangani.hasil(hasil: string, _rumahId: string, nama: string)
	putaran += 1
	Layar.kalimat(string.format((Teks.hasil :: any)[hasil], nama), 5)
end

function tangani.catatan(hasil: string)
	Layar.kalimat((Teks.hasil :: any)[hasil], 4)
end

function tangani.tertangkap()
	Layar.gelap(2.4)
	Layar.kalimat(Teks.tertangkap, 4)
end

function tangani.selesai(menang: boolean, menyala: number, total: number)
	putaran += 1
	Layar.kalimat(if menang then string.format(Teks.menang, menyala, total) else Teks.kalah, 10)
end

function tangani.peniruHilang()
	Sosok.hilang()
end

Layar.mulai()
Senter.mulai()
Sosok.mulai()
daftarkan("Kentongan", "GarduId", gardu)
daftarkan("PintuRumah", "RumahId", rumah)

Kejadian.OnClientEvent:Connect(function(jenis: string, ...)
	local fungsi = tangani[jenis]
	if fungsi then
		fungsi(...)
	end
end)
Bunyi.OnClientEvent:Connect(function(garduId: string)
	pukul(gardu[garduId], 0.9)
end)
Peniru.OnClientEvent:Connect(Sosok.terima)

ProximityPromptService.PromptTriggered:Connect(function(prompt)
	local bambu = prompt.Parent
	local id = bambu and bambu:GetAttribute("GarduId")
	if type(id) == "string" then
		-- Bunyi sendiri langsung, tanpa menunggu server: irama butuh umpan balik seketika.
		pukul(gardu[id], 0.9)
		Layar.ketuk(os.clock())
	end
end)

if workspace:GetAttribute("Fase") == "persiapan" then
	tangani.persiapan()
end

local function kedipkan(part: Instance)
	local cahaya = part:FindFirstChildWhichIsA("Light")
	if not part:IsA("BasePart") or not cahaya then
		return
	end
	local terang, warna = cahaya.Brightness, part.Color
	task.spawn(function()
		while part.Parent do
			task.wait(1.5 + math.random() * 6)
			for _ = 1, math.random(2, 5) do
				cahaya.Brightness = terang * math.random() * 0.4
				part.Color = warna:Lerp(Color3.new(), 0.7)
				task.wait(0.04 + math.random() * 0.09)
				cahaya.Brightness = terang
				part.Color = warna
				task.wait(0.05 + math.random() * 0.1)
			end
		end
	end)
end
for _, part in CollectionService:GetTagged("FlickerLight") do
	kedipkan(part)
end

RunService.Heartbeat:Connect(function(dt)
	local ancaman = (workspace:GetAttribute("Ancaman") or 0) :: number
	local jarak = Sosok.jarak()
	-- Jangkrik berhenti lebih dulu daripada langkahnya terdengar.
	local dekat = if jarak then math.clamp((jarak - 22) / 45, 0, 1) else 1
	Suara.suasana(dt, 0.32 * dekat, 0.05 + ancaman * 0.06 + (1 - dekat) * 0.25)
end)
