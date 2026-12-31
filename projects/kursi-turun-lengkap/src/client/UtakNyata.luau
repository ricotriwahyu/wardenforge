--!strict
--[[
	Gembok dan panel sebagai benda: roda angkanya berputar, tuasnya naik turun, jarumnya bergerak. Yang ditekan
	adalah bagian bendanya sendiri. Mengembalikan nil kalau model Blendernya tidak ada.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Antarmuka = require(script.Parent:WaitForChild("Antarmuka"))
local Pegang = require(script.Parent:WaitForChild("Pegang"))
local SuasanaHantu = require(script.Parent:WaitForChild("Hantu"):WaitForChild("Suasana"))
local UtakDatar = require(script.Parent:WaitForChild("UtakDatar"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Teks = require(Shared:WaitForChild("Teks"))
local Remote = Shared:WaitForChild("Remotes"):WaitForChild("Utak") :: RemoteEvent

local UtakNyata = {}

local KIRI = Enum.TextXAlignment.Left
local LANGKAH = math.rad(40) -- sembilan angka sekeliling roda

local function menuju(kini: number, tujuan: number, laju: number, dt: number): number
	return kini + (tujuan - kini) * (1 - math.exp(-dt * laju))
end

function UtakNyata.gembok(tutup: () -> ()): UtakDatar.Layar?
	local p = Pegang.buat("Gembok", 6.4, 8)
	local DASAR = CFrame.new(0, -1.95, 0)
	local badan = p.model("gembok", DASAR)
	local lengkung = p.model("gembok_lengkung", DASAR)
	if not badan or not lengkung then
		return nil
	end
	local angka, sudut = { 1, 1, 1 }, { 0, 0, 0 }
	local roda: { Pegang.Benda } = {}
	local pertama: TextButton
	for i = 1, 3 do
		local di = DASAR * CFrame.new(2 - i, 1.77, 0.2)
		local r = p.model("gembok_roda", di)
		if not r then
			return nil
		end
		roda[i] = r
		for _, arah in { -1, 1 } do
			local t = p.tombol(di * CFrame.new(0, -arah * 0.52, -0.95), Vector2.new(0.86, 0.66))
			pertama = pertama or t
			t.Activated:Connect(function()
				-- Sudutnya terus bertambah, jadi 9 ke 1 berputar satu langkah, bukan balik sekeliling.
				angka[i] += arah
				SuasanaHantu.bunyi("sakelar")
			end)
		end
	end
	local goyang, lepas, bukaLepas = 0, 0, 0
	local coba = p.tombol(DASAR * CFrame.new(0, 0.44, -0.78), Vector2.new(1.8, 0.6))
	coba.Activated:Connect(function()
		goyang = 1
		local d = {}
		for i, a in angka do
			d[i] = (a - 1) % 9 + 1
		end
		Remote:FireServer("gembok", d[1] * 100 + d[2] * 10 + d[3])
	end)
	Pegang.secarik(p, CFrame.new(1.05, -3.05, -0.4) * CFrame.Angles(0, 0, 0.02), 4.4, Teks.gembokPetunjuk, 28).Interactable =
		false
	local t = Pegang.secarik(
		p,
		CFrame.new(-2.2, -3.1, -0.4) * CFrame.Angles(0, 0, -0.04),
		1.9,
		Teks.tutup,
		34,
		Antarmuka.RESMI
	)
	t.Activated:Connect(function()
		tutup()
	end)

	p.tiap = function(dt)
		goyang = menuju(goyang, 0, 7, dt)
		lepas = menuju(lepas, bukaLepas, 9, dt)
		local g = CFrame.Angles(0, 0, math.sin(goyang * 24) * goyang * 0.05)
		badan.cf = DASAR * g
		for i, r in roda do
			sudut[i] = menuju(sudut[i], (angka[i] - 1) * LANGKAH, 14, dt)
			r.cf = DASAR * g * CFrame.new(2 - i, 1.77, 0.2) * CFrame.Angles(sudut[i], 0, 0)
		end
		-- Kaki panjangnya tetap di badan; yang pendek terayun keluar.
		lengkung.cf = DASAR
			* g
			* CFrame.new(1.2, 3.35 + lepas * 0.62, 0)
			* CFrame.Angles(0, lepas * 0.95, 0)
			* CFrame.new(-1.2, 0, 0)
	end
	return {
		gui = p.gui,
		pertama = pertama,
		buka = function()
			lepas, bukaLepas = 0, 0
			p.buka()
		end,
		tutup = p.tutup,
		berhasil = function()
			bukaLepas = 1
			SuasanaHantu.bunyi("jepret")
			task.wait(1.5)
		end,
	}
end

function UtakNyata.panel(part: BasePart, tutup: () -> ()): UtakDatar.Layar?
	local p = Pegang.buat("PanelListrik", 7.6, 7.4)
	local DASAR = CFrame.new(0, -2.05, 0)
	if not p.model("panel", DASAR) then
		return nil
	end
	local tuas: { { benda: Pegang.Benda, x: number, sudut: number, tujuan: number } } = {}
	local pertama: TextButton
	local _, label = p.tulisan(DASAR * CFrame.new(0, 0.62, -0.06), Vector2.new(6, 0.4), 100)
	local ampere: { TextLabel } = {}
	for i = 1, 6 do
		local x = 2.5 - (i - 1)
		local b = p.model("panel_tuas", DASAR)
		if not b then
			return nil
		end
		tuas[i] = { benda = b, x = x, sudut = -0.65, tujuan = -0.65 }
		local t = p.tombol(DASAR * CFrame.new(x, 1.5, -0.6), Vector2.new(0.94, 2.1))
		t.Activated:Connect(function()
			Remote:FireServer("sakelar", i)
		end)
		pertama = pertama or t
		ampere[i] = Antarmuka.tulis(
			label,
			UDim2.fromOffset(50 + (i - 1) * 100 - 36, 3),
			UDim2.fromOffset(72, 36),
			30,
			"",
			Antarmuka.TINTA,
			nil,
			Antarmuka.RESMI
		)
	end
	local jarum = Instance.new("Part")
	jarum.Material, jarum.Color, jarum.Size =
		Enum.Material.SmoothPlastic, Color3.fromRGB(22, 18, 16), Vector3.new(0.008, 0.15, 0.004)
	local penunjuk = p.bagian(jarum, DASAR)
	local _, kartu = p.tulisan(DASAR * CFrame.new(-1.05, 3.6, -0.06), Vector2.new(3.7, 1.8), 100)
	Antarmuka.tulis(
		kartu,
		UDim2.fromOffset(28, 14),
		UDim2.fromOffset(310, 26),
		24,
		Teks.panelJudul,
		Antarmuka.TINTA,
		KIRI,
		Antarmuka.RESMI
	)
	local butuh =
		Antarmuka.tulis(kartu, UDim2.fromOffset(28, 46), UDim2.fromOffset(310, 36), 32, "", Antarmuka.PENA_MERAH, KIRI)
	local beban =
		Antarmuka.tulis(kartu, UDim2.fromOffset(28, 82), UDim2.fromOffset(310, 32), 28, "", Antarmuka.TINTA, KIRI)
	Antarmuka.tulis(
		kartu,
		UDim2.fromOffset(28, 118),
		UDim2.fromOffset(320, 52),
		21,
		Teks.panelPetunjuk,
		Antarmuka.TINTA,
		KIRI
	)
	local t = Pegang.secarik(
		p,
		CFrame.new(-2.3, -3.0, -0.6) * CFrame.Angles(0, 0, -0.04),
		1.9,
		Teks.tutup,
		34,
		Antarmuka.RESMI
	)
	t.Activated:Connect(function()
		tutup()
	end)

	local isi, isiKini = 0, 0
	local function perbarui()
		local b = tonumber(part:GetAttribute("Beban")) or 0
		local perlu = tonumber(part:GetAttribute("Butuh")) or 1
		local nyala = tonumber(part:GetAttribute("Nyala")) or 0
		butuh.Text, beban.Text = string.format(Teks.panelButuh, perlu), string.format(Teks.panelBeban, b)
		isi = math.clamp(b / perlu, 0, 1)
		for i, s in tuas do
			ampere[i].Text = `{part:GetAttribute(`A{i}`)} A`
			local tujuan = if bit32.btest(nyala, bit32.lshift(1, i - 1)) then 0.65 else -0.65
			if tujuan ~= s.tujuan and p.terbuka() then
				SuasanaHantu.bunyi("sakelar")
			end
			s.tujuan = tujuan
		end
	end
	part.AttributeChanged:Connect(perbarui)
	perbarui()

	p.tiap = function(dt)
		for _, s in tuas do
			s.sudut = menuju(s.sudut, s.tujuan, 22, dt)
			s.benda.cf = DASAR * CFrame.new(s.x, 1.7, -0.4) * CFrame.Angles(s.sudut, 0, 0)
		end
		isiKini = menuju(isiKini, isi, 6, dt)
		-- Jarum bergetar sedikit selama ada arus.
		local getar = math.noise(os.clock() * 9, 2) * 0.03 * math.min(1, isiKini * 4)
		penunjuk.cf = DASAR
			* CFrame.new(2.05, 3.62, -0.4)
			* CFrame.Angles(0, 0, math.rad(-120 + 240 * isiKini) + getar)
			* CFrame.new(0, 0.26, 0)
	end
	return {
		gui = p.gui,
		pertama = pertama,
		buka = p.buka,
		tutup = p.tutup,
		berhasil = function()
			task.wait(0.9)
		end,
	}
end

return UtakNyata
