-- Bot uji. tools/pasang-bot.luau menanamnya di place pratinjau sebagai ReplicatedStorage.Bot; di konsol KLIEN saat
-- playtest: return require(game.ReplicatedStorage.Bot)("semua"). Memainkan satu malam penuh sampai ending itu, hanya memakai yang terlihat pemain: papan denah, daftar murid (dibaca sekali), kursi, angka merah, dan
-- prompt sungguhan. Mengembalikan catatan tiap langkah; baris berawalan "!" berarti langkah itu gagal.
-- semua | subuh | kabur | duduk | genset | terbakar
return function(AKHIR: string)
	local CS = game:GetService("CollectionService")
	local pemain = game.Players.LocalPlayer
	local Utak = game.ReplicatedStorage.Shared.Remotes.Utak
	local mulai, catatan, pulang = os.clock(), {}, {}
	local GESER = {
		Vector3.new(0, 0, 3),
		Vector3.new(0, 0, -3),
		Vector3.new(3, 0, 0),
		Vector3.new(-3, 0, 0),
		Vector3.new(2, 0, 2),
	}

	local function catat(ok, teks)
		table.insert(catatan, `{if ok then " " else "!"} {math.floor(os.clock() - mulai)}s {teks}`)
		return ok
	end
	local function letak(p)
		local i = p.Parent
		return if i:IsA("Attachment") then i.WorldPosition else i.Position
	end
	-- Berdiri di beberapa sisi benda sampai promptnya muncul, menghadapnya, lalu menahan tombolnya.
	local function tekan(prompt)
		if not prompt then
			return false
		end
		local p = letak(prompt)
		for i, geser in GESER do
			-- Gerbang hanya dicapai dari dalam halaman.
			geser = if prompt.Parent:HasTag("Gerbang") and i == 1 then GESER[2] else geser
			if not (prompt.Enabled and prompt:IsDescendantOf(workspace)) then
				return false
			end
			pemain.Character:PivotTo(CFrame.new(Vector3.new(p.X, 3.7, p.Z) + geser))
			task.wait(0.15)
			local sambung = game:GetService("RunService").PreRender:Connect(function()
				local k = workspace.CurrentCamera
				k.CameraType = Enum.CameraType.Scriptable
				k.CFrame = CFrame.lookAt(pemain.Character.Head.Position, p + Vector3.new(0.01, 0, 0.01))
			end)
			task.wait(0.3)
			local kena = false
			if prompt.MaxActivationDistance > 0 then
				local s = prompt.Triggered:Connect(function()
					kena = true
				end)
				prompt:InputHoldBegin()
				local batas = os.clock() + prompt.HoldDuration + 0.6
				while not kena and os.clock() < batas do
					task.wait()
				end
				prompt:InputHoldEnd()
				s:Disconnect()
			end
			sambung:Disconnect()
			workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
			if kena then
				task.wait(0.25)
				return true
			end
		end
		return false
	end
	local function cari(tag, atribut, nilai, aksi)
		for _, x in CS:GetTagged(tag) do
			if x:IsDescendantOf(workspace) and (atribut == nil or x:GetAttribute(atribut) == nilai) then
				for _, p in x:GetDescendants() do
					if p:IsA("ProximityPrompt") and (aksi == nil or p.ActionText == aksi) then
						return p
					end
				end
			end
		end
		return nil
	end
	local function ambil(id)
		for _ = 1, 3 do
			local p = cari("Benda", "BendaId", id)
			if not p then
				return catat(true, `ambil {id}`)
			end
			tekan(p)
			task.wait(0.3)
		end
		return catat(cari("Benda", "BendaId", id) == nil, `ambil {id}`)
	end
	local function pintu(id)
		local p = cari("Pintu", "PintuId", id)
		if p then
			local daun = p.Parent
			if daun:GetAttribute("Terbuka") then
				return
			end
			tekan(p)
			task.wait(0.3)
			catat(daun:GetAttribute("Terbuka") == true, `pintu {id}`)
		else
			catat(false, `pintu {id} tidak ada`)
		end
	end
	local function merah(l)
		return l.TextColor3.R > l.TextColor3.G * 1.7
	end
	-- Daftar murid hanya bisa dibaca sekali, jadi isinya diingat seperti pemain mengingatnya.
	local daftar = {}
	game.ReplicatedStorage.Shared.Remotes.Kejadian.OnClientEvent:Connect(function(nama, _, murid)
		if nama == "daftar" then
			for _, m in murid do
				daftar[m] = true
			end
		end
	end)
	local function baca(kelas)
		catat(tekan(cari("DaftarMurid", "Kelas", kelas)), `baca daftar kelas {kelas}`)
		task.wait(0.4)
		catat(next(daftar) ~= nil, "isi daftar terbaca")
	end
	-- Yang boleh dinaikkan: namanya di denah, tidak merah, tidak dicoret, dan cocok dengan daftar yang dibaca.
	local function denah()
		local hasil = {}
		for _, m in CS:GetTagged("PapanDenah") do
			for _, s in m:GetDescendants() do
				local b, k = string.match(s.Name, "^Sel%-(%d)%-(%d)$")
				local l = b and s:FindFirstChildWhichIsA("TextLabel")
				if l and l.Text ~= "-" and not merah(l) then
					for nama in daftar do
						if string.match(nama, `^{string.gsub(l.Text, "_", ".")}$`) then
							hasil[`{m:GetAttribute("Kelas")}-{b}-{k}`] = nama
						end
					end
				end
			end
		end
		return hasil
	end
	local function babak(n)
		baca(tostring(n + 3))
		-- Menjauh membakar kertasnya lebih cepat; selama masih dipegang tidak ada prompt yang muncul.
		pemain.Character:PivotTo(CFrame.new(letak(cari("LoncengSekolah", nil, nil, nil)) + Vector3.new(0, 0, 3)))
		local batasPegang = os.clock() + 20
		while pemain:GetAttribute("Memegang") and os.clock() < batasPegang do
			task.wait(0.1)
		end
		catat(not pemain:GetAttribute("Memegang"), "daftar terbakar")
		tekan(cari("LoncengSekolah", nil, nil, nil))
		task.wait(1)
		if not catat(workspace:GetAttribute("Fase") == "malam", `bel babak {n}`) then
			return false
		end
		local batas, naik = os.clock() + 75, 0
		while os.clock() < batas and workspace:GetAttribute("Fase") == "malam" do
			local boleh = denah()
			for _, m in CS:GetTagged("Kursi") do
				local id = m:GetAttribute("KursiId")
				local p = m:FindFirstChildWhichIsA("ProximityPrompt", true)
				if id and p and p.Enabled and boleh[id] and not pulang[id] then
					if tekan(p) then
						pulang[id] = true
						naik += 1
					end
				end
			end
			task.wait(0.15)
		end
		return catat(
			workspace:GetAttribute("Fase") == "jelajah",
			`babak {n}: {naik} dinaikkan, fase {workspace:GetAttribute("Fase")}, salah {workspace:GetAttribute("Salah")}`
		)
	end

	ambil("BukuPiket")
	if AKHIR == "kabur" then
		ambil("KunciGerbang")
		catat(tekan(cari("Gerbang")), "pulang lewat gerbang")
	elseif babak(1) then
		ambil("KunciSayap")
		for _, id in { "samping", "uks" } do
			pintu(id)
		end
		ambil("KunciGuru")
		pintu("guru")
		local angka = {}
		for _, a in CS:GetTagged("AngkaKapur") do
			local l = a:FindFirstChildWhichIsA("TextLabel", true)
			angka[a:GetAttribute("Urut")] = l and tonumber(l.Text)
		end
		local peti = CS:GetTagged("PetiAbsen")[1]
		pemain.Character:PivotTo(CFrame.new(peti.Position.X, 3.7, peti.Position.Z + 5))
		task.wait(0.4)
		Utak:FireServer("gembok", (angka[1] or 0) * 100 + (angka[2] or 0) * 10 + (angka[3] or 0))
		task.wait(1.2)
		catat(peti:GetAttribute("Pecah") == true, `gembok {angka[1]}{angka[2]}{angka[3]}`)
		ambil("BukuAbsen")
		if AKHIR == "genset" then
			pintu("kantinSelatan")
			ambil("Bensin")
		end
		if babak(2) then
			ambil("KunciGudang")
			pintu("gudang")
			pintu("genset")
			local p = CS:GetTagged("PanelListrik")[1]
			pemain.Character:PivotTo(CFrame.new(p.Position.X, 3.7, p.Position.Z) + Vector3.new(0, 0, 4))
			task.wait(0.4)
			local pas
			for kombinasi = 1, 63 do
				local n = 0
				for i = 1, 6 do
					n += if bit32.btest(kombinasi, bit32.lshift(1, i - 1)) then p:GetAttribute(`A{i}`) else 0
				end
				pas = if n == p:GetAttribute("Butuh") then kombinasi else pas
			end
			for i = 1, 6 do
				if bit32.btest(pas or 0, bit32.lshift(1, i - 1)) then
					Utak:FireServer("sakelar", i)
					task.wait(0.3)
				end
			end
			catat(p:GetAttribute("Pecah") == true, "panel listrik")
			if AKHIR == "genset" then
				catat(tekan(cari("Genset")), "nyalakan genset")
			else
				ambil("KunciKelas6")
				pintu("kelas6")
				if AKHIR == "duduk" then
					catat(tekan(cari("Kursi", nil, nil, "Duduk")), "duduk di bangku sendiri")
				elseif AKHIR == "terbakar" then
					for _ = 1, 9 do
						local p = cari("Sesajen", nil, nil, "Ambil")
						if p then
							tekan(p)
						end
					end
					catat(cari("Sesajen", nil, nil, "Ambil") == nil, `sesajen {workspace:GetAttribute("Sesajen")}`)
					catat(tekan(cari("Altar")), "bakar di altar")
				elseif babak(3) then
					if AKHIR == "semua" then
						ambil("Surat")
						pintu("aulaSelatan")
						ambil("Foto")
						ambil("Pita")
						catat(tekan(cari("KursiGuru")), "naikkan kursi guru")
					else
						ambil("KunciGerbang")
						catat(tekan(cari("Gerbang")), "pulang lewat gerbang")
					end
				end
			end
		end
	end
	task.wait(2)
	catat(
		workspace:GetAttribute("Fase") == "akhir" or workspace:GetAttribute("Akhir") ~= nil,
		`fase {workspace:GetAttribute("Fase")}`
	)
	return table.concat(catatan, "\n")
end
