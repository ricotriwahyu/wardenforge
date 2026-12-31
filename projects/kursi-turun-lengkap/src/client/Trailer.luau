--!strict
--[[
	Trailer dari dunia dan aset game yang sebenarnya. Hanya di Studio, saat ronde berjalan:
	  workspace:SetAttribute("UjiAdegan", "trailer:1")   lalu 2, 3. Tiap bagian di bawah 20 detik, batas perekam 30.
	  workspace:SetAttribute("TrailerTegak", true)       untuk 9:16
	Urutannya selalu sama. Menyambungnya: skill cinematic-trailer.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")

local AdeganTakut = require(script.Parent.Hantu.AdeganTakut)
local Antarmuka = require(script.Parent.Antarmuka)
local Cuaca = require(script.Parent.Cuaca)
local EfekAdegan = require(script.Parent.EfekAdegan)
local Kursi = require(script.Parent.Kursi)
local Penutup = require(script.Parent.Penutup)
local RupaHantu = require(script.Parent.Hantu.RupaHantu)
local Sinema = require(script.Parent.Sinema)
local Suara = require(script.Parent.Suara)
local SuasanaHantu = require(script.Parent.Hantu.Suasana)
local Teks = require(ReplicatedStorage.Shared.Teks)

local Trailer = {}

local v = Vector3.new
local LANTAI = 0.3
local DINGIN, PUCAT = Color3.fromRGB(150, 180, 220), Color3.fromRGB(196, 214, 204)
local SERAM = { warna = Color3.fromRGB(206, 224, 214), jenuh = -0.35, kontras = 0.26, terang = -0.03, tepi = 0.6 }
local GELAP = { warna = Color3.fromRGB(180, 200, 205), jenuh = -0.55, kontras = 0.34, terang = -0.1, tepi = 0.9 }
local MERAH = { warna = Color3.fromRGB(255, 176, 160), jenuh = -0.2, kontras = 0.34, terang = -0.06, tepi = 0.9 }

local FAJAR_HITAM = { warna = Color3.fromRGB(176, 196, 214), jenuh = -0.45, kontras = 0.42, terang = -0.2, tepi = 0.8 }

local KURSI_JATUH, KURSI_JELAGA = "4-2-2", "4-3-3"

-- Hantunya berpindah dari a ke b selama `detik`; geraknya sendiri digambar RupaHantu, sama seperti di permainan.
local function hantu(wadah: Instance, a: Vector3, b: Vector3, detik: number, gaya: string, state: string): Model?
	local m = AdeganTakut.sosokDi(a, b)
	if not m then
		return nil
	end
	m:SetAttribute("Gaya", gaya)
	m:SetAttribute("State", state)
	m.Parent = wadah
	local awal, mulai = m:GetPivot(), os.clock()
	local putaran = RunService.Heartbeat:Connect(function()
		m:PivotTo(awal + (b - a) * math.min((os.clock() - mulai) / detik, 1))
	end)
	wadah.Destroying:Once(function()
		putaran:Disconnect()
	end)
	return m
end

local function papan(kelas: string): BasePart
	for _, m in game:GetService("CollectionService"):GetTagged("PapanDenah") do
		if m:GetAttribute("Kelas") == kelas then
			return m:FindFirstChild("Papan") :: BasePart
		end
	end
	error("papan denah tidak ada: " .. kelas)
end

local function tegak(): boolean
	return workspace:GetAttribute("TrailerTegak") == true
end

-- Papan tulis lebar: di layar tegak kameranya mundur supaya tulisannya utuh.
local function jauh(): number
	return if tegak() then 1.75 else 1
end

local function letakKursi(id: string): Vector3
	return (Kursi.dudukan(id) :: BasePart).Position
end

local BAGIAN: { () -> { any } } = {
	function()
		local jatuh, denah = letakKursi(KURSI_JATUH), papan("4").CFrame
		return {
			{
				teks = "Sekolah ini tutup sejak dua belas tahun lalu.",
				lama = 5,
				dari = v(-5, 7, 74),
				ke = v(-5, 5.4, 56),
				lihat = v(-5, 6, 4),
				rupa = FAJAR_HITAM,
				cahaya = { v(-12, 9, 58), DINGIN, 34, 1.1 },
				bunyi = { { "anjing1", v(-60, 3, 70), 0.3 } },
				mulai = function(wadah: Instance)
					task.wait(2.1)
					if wadah.Parent then
						Cuaca.petir(0.15, 180, false)
					end
				end,
			},
			{
				teks = "Tiap malam, penjaga menaikkan semua kursinya.",
				lama = 4.4,
				dari = v(-44, 5.6, 0.4),
				ke = v(-33, 5.2, 0.4),
				lihat = v(10, 4.4, 0),
				rupa = SERAM,
				bunyi = { { "nangis1", v(-6, 5, 0), 0.8 } },
			},
			{
				teks = "Yang turun lagi, masih ada yang menduduki.",
				lama = 5,
				dari = jatuh + v(-7.5, 3.6, 6),
				ke = jatuh + v(-5, 2, 4.2),
				lihat = jatuh,
				sudut = 54,
				rupa = SERAM,
				rupaKe = GELAP,
				cahaya = { jatuh + v(-2, 5, 2), PUCAT, 18, 1.2 },
				mulai = function(wadah: Instance)
					task.wait(2)
					if not wadah.Parent then
						return
					end
					Suara.geser(Kursi.dudukan(KURSI_JATUH) :: BasePart, 1)
					Kursi.turun(KURSI_JATUH)
					SuasanaHantu.guncang(0.4, 0.3)
					task.wait(1.3)
					if wadah.Parent then
						Sinema.kedip(0.16)
						SuasanaHantu.bunyi("stinger")
						EfekAdegan.duduk(wadah, Kursi.tempatDuduk(KURSI_JATUH), jatuh + v(-5, 2, 4.2))
					end
				end,
			},
			{
				teks = "Hafalkan siapa yang belum pulang.",
				lama = 4,
				dari = denah.Position + denah.LookVector * 8 * jauh(),
				ke = denah.Position + denah.LookVector * (if tegak() then 13 else 5.4),
				lihat = denah.Position,
				sudut = 52,
				rupa = SERAM,
				cahaya = { denah.Position + denah.LookVector * 4 + v(0, 2, 0), PUCAT, 16, 1.1 },
				bunyi = { { "bisik", nil, 0.6 }, { "bisik", nil, 2.3 } },
			},
		}
	end,
	function()
		local kursi = Kursi.tempatDuduk(KURSI_JELAGA) :: CFrame
		local bangku = kursi.Position + v(0, 1.9, 0)
		local lemari = v(-31.5, 5, -10)
		return {
			{
				teks = "Yang tidak terdaftar, jangan disentuh.",
				lama = 4.2,
				dari = bangku + v(-5, 3.4, 4),
				ke = bangku + v(-3.2, 2, 2.4),
				lihat = bangku,
				sudut = 50,
				rupa = MERAH,
				rupaKe = GELAP,
				cahaya = { bangku + v(-1, 4.5, 1.5), Color3.fromRGB(255, 150, 130), 14, 1.5 },
				bunyi = { { "bisik", bangku, 0.4 } },
				mulai = function(wadah: Instance)
					local model = (Kursi.dudukan(KURSI_JELAGA) :: BasePart).Parent :: Instance
					model:SetAttribute("Berjelaga", true)
					Kursi.turun(KURSI_JELAGA)
					wadah.Destroying:Once(function()
						model:SetAttribute("Berjelaga", nil)
					end)
				end,
			},
			{
				teks = "Dia sudah melihatmu.",
				lama = 5,
				dari = v(-27, 2.5, 0.5),
				ke = v(-31, 2.1, 0.5),
				lihat = v(10, 2.6, 0.3),
				sudut = 50,
				getar = 4,
				rupa = SERAM,
				rupaKe = GELAP,
				cahaya = { v(-24, 6, 0), PUCAT, 22, 1.2 },
				bunyi = { { "kikik2", v(8, 4, 0), 0.2 } },
				mulai = function(wadah: Instance)
					hantu(wadah, v(2, LANTAI, 0.4), v(-26.5, LANTAI, 0.4), 4.8, "rangkak", "kejar")
					EfekAdegan.lampuMenyusul(wadah, v(-30, 6, 0), 46, 4.2, function(di)
						SuasanaHantu.bunyi("sakelar", di)
					end)
				end,
			},
			{
				teks = "Keluar, Nak. Sudah malam.",
				lama = 4.4,
				dari = lemari,
				ke = lemari,
				lihat = lemari + v(6, 0.1, -3),
				sudut = 58,
				getar = 3,
				rupa = GELAP,
				cahaya = { lemari + v(2.5, 1.6, -0.6), PUCAT, 12, 0.9 },
				bunyi = { { "napas", nil, 0 }, { "ketuk1", nil, 0.5 } },
				mulai = function(wadah: Instance)
					local di = v(lemari.X, LANTAI, lemari.Z) + v(4.2, 0, -2.1)
					local m = hantu(wadah, di + v(6, 0, -5), di, 1.5, "jalan", "curiga")
					task.wait(1.5)
					if m and wadah.Parent then
						m:SetAttribute("IntipKe", lemari)
					end
				end,
			},
			{
				lama = 3,
				dari = v(-2, 4.6, 0.3),
				ke = v(-38, 4.2, 0.3),
				lihat = v(12, 4.6, 0.3),
				lihatKe = v(-24, 4.6, 0.3),
				sudut = 66,
				getar = 7,
				rupa = GELAP,
				cahaya = { v(-14, 7, 0), PUCAT, 30, 1 },
				bunyi = { { "tawa1", nil, 0 }, { "jantung", nil, 0 } },
				mulai = function(wadah: Instance)
					hantu(wadah, v(10, LANTAI, 0.3), v(-31, LANTAI, 0.3), 3.3, "jalan", "kejar")
				end,
			},
		}
	end,
	function()
		local bakar, bel, nama = Penutup.gambar("terbakar"), Penutup.gambar("bel"), Penutup.gambar("denah")
		assert(bakar and bel and nama, "adegan endingnya tidak ada")
		local daftar = { bakar[2], bel[2], nama[1] }
		local tulis = daftar[3].mulai
		daftar[3].mulai = function(wadah: Instance)
			wadah:SetAttribute("Nama", "KAMU") -- videonya untuk umum: bukan nama akun perekamnya
			tulis(wadah)
		end
		for _, sisi in { "dari", "ke" } do
			daftar[3][sisi] = daftar[3].lihat + (daftar[3][sisi] - daftar[3].lihat) * jauh()
		end
		daftar[1].lama, daftar[2].lama, daftar[3].lama = 4, 5.4, 4
		daftar[2].teks, daftar[3].teks = "Yang belum pulang, duduk lagi.", "Malam ini, ada nama baru di denahnya."
		return daftar
	end,
}

local function judul()
	local gui = Instance.new("ScreenGui")
	gui.Name, gui.IgnoreGuiInset, gui.DisplayOrder = "JudulTrailer", true, 50
	Antarmuka.kotak(gui, UDim2.new(), UDim2.fromScale(1, 1), Color3.new(), 0)
	-- Darahnya menetes di belakang tulisan.
	local depan = Instance.new("ScreenGui")
	depan.Name, depan.IgnoreGuiInset, depan.DisplayOrder = "TulisanTrailer", true, 5000
	local besar = Antarmuka.tulis(
		depan,
		UDim2.fromScale(0.08, 0.34),
		UDim2.fromScale(0.84, 0.2),
		130,
		Teks.judulGame,
		nil,
		nil,
		Antarmuka.RESMI
	)
	local kecil = Antarmuka.tulis(
		depan,
		UDim2.fromScale(0.08, 0.56),
		UDim2.fromScale(0.84, 0.08),
		40,
		"10 ending. 1 sampai 4 penjaga malam."
	)
	besar.TextTransparency, kecil.TextTransparency = 1, 1
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	depan.Parent = gui.Parent
	SuasanaHantu.bunyi("stingerBesar")
	TweenService:Create(besar, TweenInfo.new(0.5), { TextTransparency = 0 }):Play()
	task.wait(1.6)
	TweenService:Create(kecil, TweenInfo.new(0.8), { TextTransparency = 0 }):Play()
	task.wait(3.6)
	gui:Destroy()
	depan:Destroy()
	Players.LocalPlayer:SetAttribute("Diterkam", nil)
end

function Trailer.putar(n: number)
	workspace:SetAttribute("Hujan", 1) -- hanya di klien ini
	Sinema.main(BAGIAN[n](), {
		potong = true,
		tahanHitam = n < 3,
		lebar = if tegak() then 18 else 0,
	})
	Kursi.samakan()
	if n == 3 then
		for _, g in Players.LocalPlayer.PlayerGui:GetChildren() do
			if g:IsA("ScreenGui") and g.Name ~= "DarahLayar" and g.Name ~= "Sinema" then
				g.Enabled = false
			end
		end
		task.wait(0.6)
		Players.LocalPlayer:SetAttribute("Diterkam", true)
		RupaHantu.terkam(1.4, "terkam")
		judul()
	end
end

return Trailer
