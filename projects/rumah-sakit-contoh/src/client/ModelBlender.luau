--!strict
--[[
	Mengambil model Blender sebagai MeshPart, dari dua sumber:
	  ReplicatedStorage.ModelBlender.<nama>    MeshPart hasil unggah, untuk game yang diterbitkan.
	                                           Beri atribut Tengah (Vector3) = (low + high) / 2 dari report.json.
	  ReplicatedStorage.PratinjauModel.<nama>  data mentah dari project_build { preview_models: true };
	                                           hanya di Studio, tidak ada yang diunggah.

	Meletakkannya: part.CFrame = tempat * CFrame.new(tengah), dengan `tempat` = lantai model.
]]

local AssetService = game:GetService("AssetService")
local EncodingService = game:GetService("EncodingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ModelBlender = {}

local PETA = { "ColorMap", "RoughnessMap", "MetalnessMap", "NormalMap" } -- urutan di tekstur.bin

local jadi: { [string]: MeshPart } = {}
local rusak: { [string]: boolean } = {}

--[[
	Mesh dan gambar yang bisa diedit berbagi satu jatah memori klien. Benda kecil (tekstur <= 256) dan yang
	terdaftar di sini hanya memakai peta warna yang dibekukan: tidak memakan jatah sama sekali, tapi tanpa relief.
	Hanya berlaku di pratinjau; hasil unggah selalu lengkap.

	Sisa jatahnya diukur sebelum relief dipasang. Kalau tinggal sedikit, modelnya ikut datar: lebih baik tanpa
	relief daripada model yang datang belakangan tidak muncul sama sekali. `utama` boleh memakai cadangannya.
]]
ModelBlender.datar = {} :: { [string]: boolean }
ModelBlender.utama = {} :: { [string]: boolean }

local SEKAT = 1024 * 1024 * 4 -- satu gambar 1024
local CADANGAN, CADANGAN_UTAMA = 6, 3 -- sekat yang harus tetap kosong untuk merakit model berikutnya

local function cukup(byte: number, cadangan: number): boolean
	local uji = {}
	local perlu = math.ceil(byte / SEKAT) + cadangan
	for i = 1, perlu do
		local ok, kanvas = pcall(function()
			return AssetService:CreateEditableImage({ Size = Vector2.new(1024, 1024) })
		end)
		if not ok or not kanvas then
			break
		end
		uji[i] = kanvas
	end
	local dapat = #uji
	for _, kanvas in uji do
		kanvas:Destroy()
	end
	return dapat >= perlu
end

local function mentah(folder: Instance, awalan: string, jumlah: number): buffer
	local potongan = table.create(jumlah)
	for i = 1, jumlah do
		potongan[i] = (folder:WaitForChild(`{awalan}{i}`) :: StringValue).Value
	end
	local padat = EncodingService:Base64Decode(buffer.fromstring(table.concat(potongan)))
	return EncodingService:DecompressBuffer(padat, Enum.CompressionAlgorithm.Zstd)
end

type Tulang = { name: string, parent: string?, at: { number } }

-- mesh.bin: jumlah titik, jumlah segitiga, lalu (posisi, normal, uv) tiap titik dan tiga indeks tiap segitiga.
-- Yang bertulang: ditambah empat indeks tulang dan empat bobot (0..255) tiap titik.
local function bentuk(data: buffer, tengah: Vector3, tulang: { Tulang }?): EditableMesh
	local mesh = AssetService:CreateEditableMesh()
	assert(mesh, "memori mesh pratinjau habis")
	local banyak, segitiga = buffer.readu32(data, 0), buffer.readu32(data, 4)
	local titik, normal, uv = {}, {}, {}
	local function f(di: number): number
		return buffer.readf32(data, di)
	end
	for i = 0, banyak - 1 do
		local di = 8 + i * 32
		titik[i] = mesh:AddVertex(Vector3.new(f(di), f(di + 4), f(di + 8)) - tengah)
		normal[i] = mesh:AddNormal(Vector3.new(f(di + 12), f(di + 16), f(di + 20)))
		uv[i] = mesh:AddUV(Vector2.new(f(di + 24), f(di + 28)))
	end
	for i = 0, segitiga - 1 do
		local di = 8 + banyak * 32 + i * 12
		local a, b, c = buffer.readu32(data, di), buffer.readu32(data, di + 4), buffer.readu32(data, di + 8)
		local muka = mesh:AddTriangle(titik[a], titik[b], titik[c])
		mesh:SetFaceNormals(muka, { normal[a], normal[b], normal[c] })
		mesh:SetFaceUVs(muka, { uv[a], uv[b], uv[c] })
	end
	if tulang then
		local nomor, dari = {}, {}
		for i, t in tulang do
			local letak = Vector3.new(t.at[1], t.at[2], t.at[3]) - tengah
			-- Virtual wajib diisi walau dokumentasinya menyebutnya pilihan.
			local sifat: any = { Name = t.name, CFrame = CFrame.new(letak), Virtual = false }
			if t.parent then
				sifat.ParentId = dari[t.parent]
			end
			nomor[i] = mesh:AddBone(sifat)
			dari[t.name] = nomor[i]
		end
		local ekor = 8 + banyak * 32 + segitiga * 12
		for i = 0, banyak - 1 do
			local siapa, bobot = {}, {}
			for k = 0, 3 do
				local w = buffer.readu8(data, ekor + i * 8 + 4 + k)
				if w > 0 then
					table.insert(siapa, nomor[buffer.readu8(data, ekor + i * 8 + k) + 1])
					table.insert(bobot, w / 255)
				end
			end
			mesh:SetVertexBones(titik[i], siapa)
			mesh:SetVertexBoneWeights(titik[i], bobot)
		end
	end
	return mesh
end

-- Klien hanya boleh memegang sekitar 7 mesh yang masih bisa diedit. Bekukan, lalu buang aslinya.
local function bekukan(mesh: EditableMesh): Content
	local hasil, beku = AssetService:CreateDataModelContentAsync(Content.fromObject(mesh))
	mesh:Destroy()
	assert(hasil == Enum.CreateContentResult.Success, `pratinjau gagal: {hasil}`)
	return beku
end

-- Mesh hanya menyimpan nama tulangnya. Yang digerakkan adalah Bone bernama sama di bawah MeshPart-nya.
local function pasangTulang(part: MeshPart, tengah: Vector3, tulang: { Tulang })
	local ada: { [string]: { bone: Bone, letak: Vector3 } } = {}
	for _, t in tulang do
		local letak = Vector3.new(t.at[1], t.at[2], t.at[3])
		local induk = if t.parent then ada[t.parent] else nil
		local b = Instance.new("Bone")
		b.Name = t.name
		b.CFrame = CFrame.new(letak - (if induk then induk.letak else tengah))
		b.Parent = if induk then induk.bone else part
		ada[t.name] = { bone = b, letak = letak }
	end
end

local function adaLogam(piksel: buffer): boolean
	for di = 0, buffer.len(piksel) - 4, 4 do
		if buffer.readu8(piksel, di) > 3 then
			return true
		end
	end
	return false
end

-- Kasar, logam, dan relief yang besar cukup separuh ukuran: matanya mencari warna dan relief, dan jatah gambar klien terbatas.
local function separuh(piksel: buffer, sisi: number): buffer
	local s = sisi // 2
	local hasil = buffer.create(s * s * 4)
	for y = 0, s - 1 do
		for x = 0, s - 1 do
			buffer.writeu32(hasil, (y * s + x) * 4, buffer.readu32(piksel, (y * 2 * sisi + x * 2) * 4))
		end
	end
	return hasil
end

-- Tanpa peta kasar, SmoothPlastic membuat kulit kayu mengilap seperti logam di bawah senter. Yang kasar memakai
-- bahan yang kasar.
local function bahan(gambar: buffer, sisi: number): Enum.Material
	local jumlah, n = 0, 0
	for di = sisi * sisi * 4, sisi * sisi * 8 - 4, 4 * 61 do
		jumlah += buffer.readu8(gambar, di)
		n += 1
	end
	return if jumlah / n > 150 then Enum.Material.Concrete else Enum.Material.SmoothPlastic
end

-- Peta warna saja, beku.
local function warnai(part: MeshPart, piksel: buffer, sisi: number, material: Enum.Material): boolean
	local kanvas = AssetService:CreateEditableImage({ Size = Vector2.new(sisi, sisi) })
	if not kanvas then
		return false
	end
	kanvas:WritePixelsBuffer(Vector2.zero, Vector2.new(sisi, sisi), piksel)
	local hasil, beku = AssetService:CreateDataModelContentAsync(Content.fromObject(kanvas))
	kanvas:Destroy()
	if hasil ~= Enum.CreateContentResult.Success then
		return false
	end
	part.Material = material
	part.TextureContent = beku
	return true
end

local function pratinjau(folder: Instance): MeshPart
	local info = (require :: any)(folder:WaitForChild("info"))
	local tengah = Vector3.new(info.tengah[1], info.tengah[2], info.tengah[3])
	local part = AssetService:CreateMeshPartAsync(
		bekukan(bentuk(mentah(folder, "mesh", info.mesh), tengah, info.tulang)),
		{ CollisionFidelity = Enum.CollisionFidelity.Box }
	)
	local gambar = mentah(folder, "tekstur", info.tekstur)
	local sisi = info.ukuran
	part:SetAttribute("Tengah", tengah)
	if info.tulang then
		pasangTulang(part, tengah, info.tulang)
	end
	-- Warna penuh, relief setengah untuk yang 1024, kasar dan logam setengah.
	local relief = if sisi >= 1024 then sisi // 2 else sisi
	local byte = (sisi * sisi + relief * relief + sisi * sisi // 2) * 4
	local cadangan = if ModelBlender.utama[folder.Name] then CADANGAN_UTAMA else CADANGAN
	if sisi <= 256 or ModelBlender.datar[folder.Name] or not cukup(byte, cadangan) then
		local warna = buffer.create(sisi * sisi * 4)
		buffer.copy(warna, 0, gambar, 0, sisi * sisi * 4)
		if warnai(part, warna, sisi, bahan(gambar, sisi)) then
			return part
		end
	end
	-- SurfaceAppearance menolak gambar beku, dan jatah klien sekitar 19 gambar 1024: lewati peta yang kosong.
	local peta: { [string]: Content } = {}
	for i, nama in PETA do
		local satu = buffer.create(sisi * sisi * 4)
		buffer.copy(satu, 0, gambar, (i - 1) * sisi * sisi * 4, sisi * sisi * 4)
		if nama ~= "MetalnessMap" or adaLogam(satu) then
			local lebar = sisi
			if nama == "RoughnessMap" or nama == "MetalnessMap" or (nama == "NormalMap" and relief < sisi) then
				satu, lebar = separuh(satu, sisi), sisi // 2
			end
			local kanvas = AssetService:CreateEditableImage({ Size = Vector2.new(lebar, lebar) })
			assert(kanvas, "memori gambar pratinjau habis: kecilkan texture di model_build")
			kanvas:WritePixelsBuffer(Vector2.zero, Vector2.new(lebar, lebar), satu)
			peta[nama] = Content.fromObject(kanvas)
		end
	end
	local permukaan = AssetService:CreateSurfaceAppearanceAsync(peta)
	permukaan.Parent = part
	return part
end

-- Satu per satu: memori mesh yang bisa diedit hanya cukup untuk beberapa sekaligus, dan yang meminta model
-- yang sama bersamaan cukup menunggu rakitan pertama.
local sibuk = false
local function antre()
	while sibuk do
		task.wait()
	end
	sibuk = true
end

-- Salinan baru, atau nil kalau modelnya tidak ada di place ini (pemanggil memakai penggantinya).
function ModelBlender.ambil(nama: string): MeshPart?
	if rusak[nama] then
		return nil
	end
	if not jadi[nama] then
		local unggahan = ReplicatedStorage:FindFirstChild("ModelBlender")
		local asli = unggahan and unggahan:FindFirstChild(nama)
		local data = ReplicatedStorage:FindFirstChild("PratinjauModel")
		local folder = data and data:FindFirstChild(nama)
		if asli and asli:IsA("MeshPart") then
			assert(typeof(asli:GetAttribute("Tengah")) == "Vector3", `{nama} belum punya atribut Tengah`)
			jadi[nama] = asli
		elseif folder and RunService:IsStudio() then
			antre()
			local ok: boolean, hasil: any = true, jadi[nama]
			if rusak[nama] then
				sibuk = false
				return nil
			end
			if not hasil then
				ok, hasil = pcall(pratinjau, folder)
			end
			sibuk = false
			rusak[nama] = not ok
			assert(ok, tostring(hasil))
			jadi[nama] = hasil
		else
			return nil
		end
	end
	local salinan = jadi[nama]:Clone()
	salinan.Name = nama
	salinan.Anchored, salinan.CanCollide, salinan.CanQuery, salinan.CanTouch = true, false, false, false
	return salinan
end

return ModelBlender
