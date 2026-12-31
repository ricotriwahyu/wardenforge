--!strict
--[[
	Apa yang terjadi di tiap ending, diperlihatkan sebelum judulnya. Semuanya di klien dan selesai dalam
	Config.Ronde.jedaAkhir; kalimatnya di Cerita.adegan. Seramnya mengikuti endingnya:

	semua     damai: hangat, butir cahaya, langit terbuka         duduk    merayap: makin dekat tiap kedip
	subuh     sedih: biru, satu lampu yang akhirnya mati          denah    menuduh: merah, kursi berjatuhan
	kabur     bersalah: siluet murid berdiri di gerbang           dijemput diburu: lampu mati menyusulmu
	terbakar  marah: merah, bergetar, ia berteriak di tengah api
	joget     konyol: ia bingung, lalu joget sampai pemainnya kembali
	genset    terlena: hangat, mengabur, padam                    bel      ganjil: semua menoleh bersamaan
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Bengong = require(script.Parent:WaitForChild("Bengong"))
local Joget = require(script.Parent:WaitForChild("Joget"))
local AdeganTakut = require(script.Parent:WaitForChild("Hantu"):WaitForChild("AdeganTakut"))
local EfekAdegan = require(script.Parent:WaitForChild("EfekAdegan"))
local Kursi = require(script.Parent:WaitForChild("Kursi"))
local Sinema = require(script.Parent:WaitForChild("Sinema"))
local Suara = require(script.Parent:WaitForChild("Suara"))
local Suasana = require(script.Parent:WaitForChild("Suasana"))
local SuasanaHantu = require(script.Parent.Hantu:WaitForChild("Suasana"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Cerita = require(Shared:WaitForChild("Cerita"))
local Config = require(Shared:WaitForChild("Config"))

local Penutup = {}

local HANGAT = Color3.fromRGB(255, 196, 128)
local API = Color3.fromRGB(255, 138, 70)
local PUCAT = Color3.fromRGB(160, 186, 222)
local MERAH = Color3.fromRGB(190, 52, 40)
-- Di antara baris 2 dan 3 kelas 6, menghadap bangku pemain (Config.kursiku).
local DEPAN_BANGKU = Vector3.new(30.2, 5.5, -19)
local LANTAI = 0.3

local DAMAI = { warna = Color3.fromRGB(255, 244, 224), jenuh = 0.08, terang = 0.03 }
local SEDIH = { warna = Color3.fromRGB(206, 220, 246), jenuh = -0.3, tepi = 0.25 }
local SERAM = { warna = Color3.fromRGB(214, 224, 226), jenuh = -0.55, kontras = 0.16, tepi = 0.5 }
local GELAP = { warna = Color3.fromRGB(150, 156, 170), jenuh = -0.8, kontras = 0.3, terang = -0.08, tepi = 1 }

local function v(x: number, y: number, z: number): Vector3
	return Vector3.new(x, y, z)
end

local function papanDenah(kelas: string): BasePart?
	for _, m in CollectionService:GetTagged("PapanDenah") do
		if m:GetAttribute("Kelas") == kelas then
			local p = m:FindFirstChild("Papan")
			return if p and p:IsA("BasePart") then p else nil
		end
	end
	return nil
end

-- Semua kursi murid di satu kelas: id dan dudukannya.
local function kursiKelas(kelas: string): { { id: string, part: BasePart } }
	local daftar = {}
	for baris = 1, 4 do
		for kolom = 1, 5 do
			local id = `{kelas}-{baris}-{kolom}`
			local part = Kursi.dudukan(id)
			if part then
				table.insert(daftar, { id = id, part = part })
			end
		end
	end
	return daftar
end

-- Kursi Bu Sekar terangkat sendiri, lalu dikembalikan sesudah gambarnya habis.
local function kursiGuruNaik(): (number) -> ()
	local asal: { [BasePart]: CFrame } = {}
	for _, p in CollectionService:GetTagged("KursiGuru") do
		if p:IsA("BasePart") then
			asal[p] = p.CFrame
		end
	end
	return function(t: number)
		local naik = math.clamp((t - 0.3) / 0.55, 0, 1)
		naik = naik * naik * (3 - 2 * naik)
		for p, letak in asal do
			p.CFrame = if t >= 0.99 then letak else letak + v(0, naik * 3.1, 0)
		end
	end
end

local function asap(wadah: Instance, di: Vector3)
	local p = Instance.new("Part")
	p.Anchored, p.Transparency, p.Size, p.Position = true, 1, v(3, 0.5, 2), di
	p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(Color3.fromRGB(70, 62, 55))
	e.Rate, e.Lifetime, e.Speed = 26, NumberRange.new(4, 6), NumberRange.new(0.8, 1.8)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 7) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 1) })
	e.SpreadAngle = Vector2.new(50, 50)
	e.LightInfluence = 1
	e.Parent = p
	p.Parent = wadah
	e:Emit(20)
end

-- Hantunya pindah lebih dekat tiap kali gambar berkedip.
local function mendekat(wadah: Instance, titik: { Vector3 }, menghadap: Vector3, jeda: number)
	local sosok: Model? = nil
	for i, di in titik do
		if i > 1 then
			task.wait(jeda)
			Sinema.kedip(0.16)
			SuasanaHantu.bunyi("bisik", di)
		end
		if sosok then
			sosok:Destroy()
		end
		if not wadah.Parent then
			return
		end
		sosok = AdeganTakut.sosokDi(di, menghadap)
		if sosok then
			sosok.Parent = wadah
		end
	end
end

local ADEGAN: { [string]: () -> { any } } = {}

function ADEGAN.semua()
	return {
		{
			lama = 5,
			dari = v(27, 5.6, -13),
			ke = v(24.6, 5, -15.5),
			lihat = v(20.4, 4, -23),
			sudut = 50,
			getar = 0.6,
			rupa = SEDIH,
			rupaKe = DAMAI,
			cahaya = { v(22, 8, -18), HANGAT, 22, 1 },
			hantu = { v(22.6, LANTAI, -22.4), v(29, LANTAI, -14) },
			bunyi = { { "nangis2", v(22, 5, -22), 0.4 } },
		},
		{
			lama = 5,
			dari = v(25, 4.6, -16),
			ke = v(24, 5.4, -17),
			lihat = v(20.1, 2, -23.4),
			lihatKe = v(20.1, 4.6, -23.4),
			sudut = 48,
			getar = 0.4,
			rupa = DAMAI,
			cahaya = { v(22, 9, -19), HANGAT, 26, 1.5 },
			tiap = kursiGuruNaik(),
			mulai = function(wadah: Instance)
				task.wait(1.2)
				EfekAdegan.butirCahaya(wadah, v(21, 2, -22.6), v(5, 1, 4), HANGAT)
			end,
		},
		{
			lama = 6,
			dari = v(-5, 5, 34),
			ke = v(-5, 13, 62),
			lihat = v(-5, 6, 4),
			lihatKe = v(-5, 15, 4),
			getar = 0.3,
			rupa = DAMAI,
			mulai = function(wadah: Instance)
				Suasana.fajar(true, 2.5)
				EfekAdegan.butirCahaya(wadah, v(-5, 4, 14), v(46, 2, 12), HANGAT)
			end,
		},
	}
end

function ADEGAN.subuh()
	return {
		{
			lama = 5.5,
			dari = v(-5, 5.6, 40),
			ke = v(-5, 5.8, 60),
			lihat = v(-5, 6, 4),
			rupa = SEDIH,
			mulai = function()
				Suasana.fajar(true, 5)
			end,
		},
		{
			-- Satu lampu, satu sosok; lalu lampunya menyerah.
			lama = 6.5,
			dari = v(34, 5.4, -43),
			ke = v(31, 5.7, -33),
			lihat = v(30, 5.7, -25),
			sudut = 46,
			getar = 0.5,
			rupa = SEDIH,
			rupaKe = { warna = Color3.fromRGB(170, 190, 230), jenuh = -0.6, terang = -0.06, tepi = 0.8 },
			cahaya = { v(30.4, 7.6, -24.5), HANGAT, 11, 1.5 },
			hantu = { v(30.7, LANTAI, -22.7), v(31, LANTAI, -40) },
			bunyi = { { "nangis1", v(30, 5, -23), 0.6 }, { "sakelar", v(30, 6, -22), 5.6 } },
			redupkan = 5.6,
		},
	}
end

function ADEGAN.duduk()
	local bangku = Kursi.dudukan(Config.kursiku)
	local di = if bangku then bangku.Position else v(33, 1.6, -20)
	local mata = v(di.X, 4, di.Z)
	local depan = v(25, LANTAI, -8)
	local akhir = depan:Lerp(v(di.X, LANTAI, di.Z), 0.62)
	return {
		{
			lama = 4.5,
			dari = mata,
			ke = mata - v(0, 0.2, 0),
			lihat = depan + v(0, 4.6, 0),
			sudut = 40,
			rupa = SERAM,
			cahaya = { depan + v(1, 7, -2), PUCAT, 18, 1.2 },
			hantu = { depan, mata },
			bunyi = { { "bisik", nil, 1.2 } },
		},
		{
			lama = 5,
			dari = mata,
			ke = mata,
			lihat = akhir + v(0, 5, 0),
			sudut = 44,
			getar = 2,
			rupa = SERAM,
			rupaKe = GELAP,
			cahaya = { akhir + v(1.5, 6, 0), PUCAT, 16, 1.3 },
			bunyi = { { "napas", nil, 0.2 }, { "kikik1", nil, 3.9 } },
			mulai = function(wadah: Instance)
				local lantai = v(di.X, LANTAI, di.Z)
				mendekat(wadah, { depan:Lerp(lantai, 0.2), depan:Lerp(lantai, 0.42), akhir }, mata, 1.5)
			end,
		},
		{
			lama = 5,
			dari = DEPAN_BANGKU,
			ke = DEPAN_BANGKU + v(0.6, -0.6, -0.6),
			lihat = v(34.4, 3.2, -21.9),
			sudut = 52,
			rupa = SERAM,
			cahaya = { v(di.X, 7, di.Z), PUCAT, 15, 1.1 },
			mulai = function(wadah: Instance)
				-- Yang duduk di bangku itu sekarang kamu.
				task.wait(2.6)
				Sinema.kedip(0.2)
				SuasanaHantu.bunyi("stinger")
				EfekAdegan.duduk(wadah, Kursi.tempatDuduk(Config.kursiku), DEPAN_BANGKU)
			end,
		},
	}
end

function ADEGAN.kabur()
	return {
		{
			lama = 5,
			dari = v(-5, 5.2, 42),
			ke = v(-5, 5.4, 58),
			lihat = v(-5, 5, 90), -- tidak menoleh
			getar = 3,
			rupa = SEDIH,
			bunyi = { { "napas", nil, 0 }, { "nangis1", v(-5, 5, 30), 1.4 } },
		},
		{
			lama = 6,
			dari = v(-5, 5.4, 76),
			ke = v(-5, 5.8, 81),
			lihat = v(-5, 4, 46),
			sudut = 36,
			rupa = SEDIH,
			rupaKe = GELAP,
			cahaya = { v(-5, 9, 40), PUCAT, 26, 2.2 },
			hantu = { v(-5, 0, 41), v(-5, 0, 80) },
			bunyi = { { "teriakJauh", v(-5, 5, 20), 1 } },
			mulai = function(wadah: Instance)
				-- Dua baris, tidak rapi, setinggi pinggang gurunya.
				for i = 0, 8 do
					local x = -8.6 + (i % 5) * 1.75 + (i // 5) * 0.9
					EfekAdegan.anak(wadah, v(x, 0, 45.4 - (i // 5) * 2 + (i * 7 % 3) * 0.3), v(-5, 0, 80))
				end
			end,
		},
	}
end

function ADEGAN.genset()
	return {
		{
			lama = 4.5,
			dari = v(26, 5.5, -63),
			ke = v(27.5, 4.6, -66),
			lihat = v(31, 2.4, -71.5),
			getar = 4,
			rupa = DAMAI,
			cahaya = { v(29, 6, -68), API, 20, 1.6 },
			bunyi = { { "jepret", v(31, 3, -71), 0.1 }, { "mesin", v(31, 3, -71), 0.4 } },
			mulai = function(wadah: Instance)
				asap(wadah, v(30, 3.6, -71))
			end,
		},
		{
			lama = 5,
			dari = v(35, 5.4, -52.5),
			ke = v(24, 4.6, -52.5),
			lihat = v(-30, 5, -52.5),
			rupa = DAMAI,
			rupaKe = { warna = Color3.fromRGB(255, 226, 180), terang = 0.16, kabur = 7, tepi = 0.3 },
			cahaya = { v(18, 8, -52.5), HANGAT, 40, 1.8 },
			mulai = function(wadah: Instance)
				asap(wadah, v(22, 2, -52.5))
				asap(wadah, v(12, 2, -52.5))
			end,
		},
		{
			-- Rebah: lantai mendekat, semuanya miring dan mengabur.
			lama = 5.5,
			dari = v(12, 4.6, -52.5),
			ke = v(11, 0.9, -52.2),
			lihat = v(-10, 4, -52.5),
			lihatKe = v(-10, 1.4, -51),
			miring = 38,
			rupa = { warna = Color3.fromRGB(255, 226, 180), terang = 0.12, kabur = 6, tepi = 0.3 },
			rupaKe = { warna = Color3.fromRGB(196, 150, 110), jenuh = -0.7, terang = -0.25, kabur = 30, tepi = 1.2 },
			cahaya = { v(4, 7, -52.5), HANGAT, 34, 1.4 },
			bunyi = { { "napas", nil, 0.3 } },
			mulai = function(wadah: Instance)
				asap(wadah, v(5, 1, -52.5))
			end,
		},
	}
end

-- Isi papannya hilang, lalu namamu tertulis huruf demi huruf, merah. Papannya kembali sesudah adegan.
local function tulisNamaku(wadah: Instance, papan: BasePart?)
	local gui = papan and papan:FindFirstChild("Tulisan")
	if not gui or not gui:IsA("SurfaceGui") then
		return
	end
	local terang = gui.LightInfluence
	gui.LightInfluence = 0.15 -- cahaya merah di papan gelap menelan tulisan merah
	local kembali: { GuiObject } = {}
	for _, x in gui:GetChildren() do
		if x:IsA("GuiObject") and x.Position.Y.Scale > 0.15 and x.Visible then
			x.Visible = false
			table.insert(kembali, x)
		end
	end
	local nama = Instance.new("TextLabel")
	nama.Name = "Namamu"
	nama.BackgroundTransparency, nama.Font = 1, Enum.Font.PatrickHand
	nama.Position, nama.Size, nama.Rotation = UDim2.fromScale(0.08, 0.3), UDim2.fromScale(0.84, 0.44), -3
	nama.TextScaled, nama.TextColor3 = true, Color3.fromRGB(232, 34, 22)
	nama.Text = (wadah:GetAttribute("Nama") :: string?) or Players.LocalPlayer.DisplayName
	nama.MaxVisibleGraphemes = 0
	nama.Parent = gui
	wadah.Destroying:Once(function()
		nama:Destroy()
		gui.LightInfluence = terang
		for _, x in kembali do
			x.Visible = true
		end
	end)
	task.wait(1.1)
	local huruf = utf8.len(nama.Text) or #nama.Text
	for i = 1, huruf do
		if not nama.Parent then
			return
		end
		nama.MaxVisibleGraphemes = i
		task.wait(math.min(0.16, 1.8 / huruf))
	end
end

function ADEGAN.denah()
	local papan = papanDenah("6") or papanDenah("4")
	local di = if papan then papan.CFrame else CFrame.new(25, 6, -24)
	local muka, atas = di.LookVector, v(0, 1, 0)
	return {
		{
			lama = 5.5,
			dari = di.Position + muka * 9 + atas * 0.4,
			ke = di.Position + muka * 3.6 - atas * 0.4,
			lihat = di.Position,
			sudut = 50,
			getar = 2,
			rupa = SERAM,
			rupaKe = { warna = Color3.fromRGB(255, 120, 104), jenuh = -0.3, kontras = 0.3, tepi = 0.9 },
			cahaya = { di.Position + muka * 5 + atas, MERAH, 16, 1.6 },
			bunyi = { { "stinger", nil, 0.2 }, { "bisik", nil, 2 }, { "bisik", nil, 3.4 } },
			mulai = function(wadah: Instance)
				tulisNamaku(wadah, papan)
			end,
		},
		{
			-- Kursi sekelas turun beruntun; bangkumu sudah ada yang menduduki.
			lama = 4.4,
			dari = v(16, 6.4, -8),
			ke = v(20, 4.4, -11.5),
			lihat = v(31, 2, -20),
			rupa = SERAM,
			rupaKe = GELAP,
			cahaya = { v(28, 8, -17), PUCAT, 22, 1 },
			mulai = function(wadah: Instance)
				for _, k in kursiKelas("6") do
					if k.id ~= Config.kursiku then
						task.wait(0.26)
						if not wadah.Parent then
							return
						end
						Kursi.turun(k.id)
						Suara.geser(k.part, 1)
						SuasanaHantu.guncang(0.2, 0.15)
					end
				end
			end,
		},
		{
			lama = 3,
			dari = DEPAN_BANGKU,
			ke = DEPAN_BANGKU + v(0.9, -0.9, -0.8),
			lihat = v(34.4, 3.4, -21.9),
			sudut = 48,
			getar = 3,
			rupa = GELAP,
			cahaya = { v(31, 6.5, -19), MERAH, 14, 1.5 },
			bunyi = { { "stingerBesar", nil, 0.15 } },
			mulai = function(wadah: Instance)
				EfekAdegan.duduk(wadah, Kursi.tempatDuduk(Config.kursiku), DEPAN_BANGKU + v(0.9, -0.9, -0.8))
			end,
		},
	}
end

function ADEGAN.dijemput()
	-- Diseret: kamera setinggi lantai, mundur, dan lampu di belakangnya mati satu per satu.
	return {
		{
			lama = 5.5,
			dari = v(20, 1.3, 0.4),
			ke = v(-6, 1.3, 0.2),
			lihat = v(40, 3.5, 0),
			lihatKe = v(20, 3.5, 0),
			miring = -14,
			getar = 4,
			rupa = SERAM,
			rupaKe = GELAP,
			cahaya = { v(14, 6, 0), PUCAT, 20, 0.8 },
			bunyi = { { "kikik2", v(26, 5, 0), 0.6 }, { "napas", nil, 0 } },
			mulai = function(wadah: Instance)
				task.spawn(
					mendekat,
					wadah,
					{ v(33, LANTAI, 0.4), v(22, LANTAI, 0.4), v(9, LANTAI, 0.4) },
					v(-20, LANTAI, 0.4),
					1.6
				)
				EfekAdegan.lampuMenyusul(wadah, v(-8, 6, 0), 48, 4.6, function(di)
					SuasanaHantu.bunyi("sakelar", di)
				end)
			end,
		},
		{
			lama = 5,
			dari = v(16.5, 1.4, -2),
			ke = v(17.5, 1.5, -9),
			lihat = v(28, 3, -20),
			miring = 9,
			getar = 3,
			rupa = SERAM,
			rupaKe = GELAP,
			cahaya = { v(26, 8, -17), PUCAT, 22, 1 },
			bunyi = { { "pintu", v(16.5, 4, -4.5), 0.3 } },
			mulai = function(wadah: Instance)
				task.wait(3.4)
				if wadah.Parent then
					-- Yang terakhir kamu lihat.
					Sinema.kedip(0.22)
					local muka = AdeganTakut.sosokDi(v(20.4, -3.1, -12.2), v(17.3, 0, -8))
					if muka then
						muka.Parent = wadah
					end
					SuasanaHantu.bunyi("stingerBesar")
					SuasanaHantu.bunyi("tawa1", v(20, 2, -12))
				end
			end,
		},
	}
end

function ADEGAN.bel()
	return {
		{
			lama = 4.5,
			dari = v(-9, 5, 1),
			ke = v(-7.4, 5.6, -0.4),
			lihat = v(-4.45, 7.3, -2.85),
			sudut = 44,
			rupa = SEDIH,
			cahaya = { v(-6.5, 7.5, 0), HANGAT, 12, 1.3 },
			mulai = function()
				Suara.bel()
				Suasana.bel(1)
			end,
		},
		{
			-- Kedip pertama mereka duduk. Kedip kedua mereka menoleh.
			lama = 7,
			dari = v(-35, 6.6, -7),
			ke = v(-32.6, 5, -9),
			lihat = v(-22, 3, -18),
			sudut = 56,
			rupa = SEDIH,
			rupaKe = GELAP,
			cahaya = { v(-26, 8.5, -14), PUCAT, 26, 1.3 },
			bunyi = { { "nangis2", v(-17, 5, -22), 0.6 } },
			mulai = function(wadah: Instance)
				Suara.hentikanBel()
				local kursi = kursiKelas("4")
				for _, k in kursi do
					Kursi.turun(k.id)
				end
				Suara.geser(kursi[1].part, 1)
				for kali = 1, 2 do
					task.wait(2.2)
					if not wadah.Parent then
						return
					end
					Sinema.kedip(0.2)
					for _, x in wadah:GetChildren() do
						if x.Name == "SiluetAnak" then
							x:Destroy()
						end
					end
					for _, k in kursi do
						EfekAdegan.duduk(wadah, Kursi.tempatDuduk(k.id), if kali == 1 then nil else v(-33, 5, -8.6))
					end
				end
				SuasanaHantu.bunyi("stinger")
			end,
		},
	}
end

-- Ending rahasia. Gambar kedua adalah teriakannya: kameranya paling bergetar di seluruh permainan.
function ADEGAN.terbakar()
	local MEJA, IA = v(-25.6, 2.4, 33.6), v(-14, 0, 15)
	-- Gelap dan jenuh: apinya yang terang, bukan gambarnya. Warnanya baru mati sesudah apinya mereda.
	local BARA = { warna = Color3.fromRGB(255, 214, 188), jenuh = 0.2, kontras = 0.34, terang = -0.13, tepi = 0.75 }
	return {
		{
			lama = 3.8,
			dari = v(-17.5, 4.4, 37.5),
			ke = v(-20.4, 3.7, 35.6),
			lihat = MEJA,
			sudut = 48,
			rupa = SERAM,
			rupaKe = BARA,
			bunyi = { { "bisik", MEJA, 0.2 }, { "api", MEJA, 1.1 } },
			mulai = function(wadah: Instance)
				task.wait(1.1)
				if wadah.Parent then
					EfekAdegan.api(wadah, MEJA, v(1.6, 0.3, 1.2), 0.8)
					SuasanaHantu.guncang(0.3, 0.6)
				end
			end,
		},
		{
			lama = 4.8,
			dari = v(-13.4, 4.9, 27),
			ke = v(-14, 5.3, 21.6),
			lihat = IA + v(0, 4.6, 0),
			sudut = 54,
			getar = 5,
			rupa = BARA,
			rupaKe = BARA,
			hantu = { IA, v(-14, 0, 40) },
			bunyi = { { "api", IA + v(0, 2, 0) }, { "jeritan", nil, 0.7 }, { "jeritJauh", IA, 2.6 } },
			mulai = function(wadah: Instance)
				local api = EfekAdegan.api(wadah, IA + v(0, 0.4, 0), v(2.6, 0.6, 1.8), 1)
				task.wait(0.7)
				if wadah.Parent then
					api:Destroy()
					EfekAdegan.api(wadah, IA + v(0, 2.2, 0), v(2.4, 4.4, 1.6), 1.25)
					SuasanaHantu.guncang(1.2, 3)
				end
			end,
		},
		{
			lama = 4,
			dari = v(-14, 5.2, 29.4),
			ke = v(-14, 5.2, 28.8),
			lihat = v(-14, 5, 15),
			sudut = 50,
			getar = 2.4,
			rupa = BARA,
			rupaKe = GELAP,
			bunyi = { { "nangis1", IA, 0.2 } },
			mulai = function(wadah: Instance)
				for i, z in { 16, 20.5, 24.6 } do
					if i > 1 then
						task.wait(1.15)
						Sinema.kedip(0.14)
						SuasanaHantu.bunyi("bisik", v(-14, 4, z))
					end
					for _, x in wadah:GetChildren() do
						if x.Name == "Api" or x.Name == "Penampakan" then
							x:Destroy()
						end
					end
					if not wadah.Parent then
						return
					end
					local sosok = AdeganTakut.sosokDi(v(-14, 0, z), v(-14, 0, 60))
					if sosok then
						sosok.Parent = wadah
					end
					EfekAdegan.api(wadah, v(-14, 2.2, z - 0.7), v(2.4, 4.4, 0.6), 1.1)
				end
			end,
		},
		{
			lama = 4.6,
			dari = v(-34.6, 6.2, -8),
			ke = v(-32, 5, -9.6),
			lihat = v(-22, 2.8, -18),
			sudut = 56,
			rupa = SEDIH,
			rupaKe = GELAP,
			cahaya = { v(-26, 8.5, -14), PUCAT, 26, 1.2 },
			bunyi = { { "nangis2", v(-17, 4, -22), 0.8 } },
			mulai = function(wadah: Instance)
				for _, k in kursiKelas("4") do
					Kursi.turun(k.id)
					EfekAdegan.duduk(wadah, Kursi.tempatDuduk(k.id))
				end
			end,
		},
	}
end

-- Semua pemain meninggalkan perangkatnya. Gambar ketiga berulang sampai ada yang menyentuh kendali lagi.
function ADEGAN.joget()
	local IA, KAMU = v(3.2, LANTAI, 0), v(12, 5, 0)
	local PESTA = { warna = Color3.fromRGB(255, 240, 236), jenuh = 0.3, kontras = 0.12, terang = 0.02 }
	local mulai = os.clock()
	local hentikan: (() -> ())? = nil
	return {
		{
			lama = 4,
			dari = v(11.4, 5.1, 0),
			ke = v(10.6, 5.1, 0),
			lihat = v(3.2, 4.3, 0),
			sudut = 46,
			rupa = SERAM,
			cahaya = { v(7.6, 5.6, 1.4), PUCAT, 20, 4.5 },
			bunyi = { { "bisik", IA + v(0, 4, 0), 0.6 } },
			mulai = function(wadah: Instance)
				Joget.bingung(wadah, IA, KAMU, 0)
			end,
		},
		{
			lama = 3.4,
			dari = v(11.4, 5.2, 0),
			ke = v(11.6, 5.2, 0),
			lihat = v(6.6, 4.5, 0),
			sudut = 58,
			rupa = SERAM,
			cahaya = { v(10.4, 5.8, 1.2), PUCAT, 18, 4 },
			mulai = function(wadah: Instance)
				Joget.bingung(wadah, v(6.6, LANTAI, 0), KAMU, 10)
			end,
		},
		{
			lama = 7.4,
			dari = v(13.2, 4.6, 0.6),
			ke = v(12, 4.4, -0.6),
			lihat = v(3, 4, 0),
			sudut = 54,
			rupa = PESTA,
			mulai = function(wadah: Instance)
				hentikan = Joget.mulai(wadah, IA, KAMU)
			end,
			sampai = function()
				local kembali = Bengong.sejak()
				if workspace:GetAttribute("Fase") ~= "akhir" then
					return true
				elseif kembali < mulai or os.clock() - kembali < 1.2 then
					return false -- beri waktu untuk melihat apa yang sedang terjadi
				end
				-- Ketahuan: musiknya putus, semuanya membeku.
				if hentikan then
					hentikan()
					hentikan = nil
					SuasanaHantu.bunyi("stinger")
				end
				return os.clock() - kembali > 2.6
			end,
		},
		{
			lama = 2.6,
			dari = v(10.8, 5.1, 0),
			ke = v(9.4, 5.1, 0),
			lihat = v(3.2, 4.3, 0),
			sudut = 40,
			rupa = SERAM,
			cahaya = { v(7.6, 5.6, 1.4), PUCAT, 20, 4.5 },
			mulai = function(wadah: Instance)
				Joget.bingung(wadah, IA, KAMU, 0)
			end,
		},
	}
end

function Penutup.gambar(id: string): { any }?
	local buat = ADEGAN[id]
	local gambar = buat and buat()
	for i, g in gambar or {} do
		g.teks = Cerita.adegan[id][i]
	end
	return gambar
end

function Penutup.jalankan(id: string)
	local gambar = Penutup.gambar(id)
	if not gambar then
		return
	end
	Sinema.main(gambar, { tahanHitam = true })
	Kursi.samakan()
end

return Penutup
