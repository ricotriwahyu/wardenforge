--!strict
--[[
	Gelap yang melengkung dari tepi layar, seperti lensa. Gambarnya dihitung sekali; tidak ada yang diunggah.
	EditableImage mati di game yang baru terbit: isi `Vinyet.unggahan` dengan gambar yang sudah diunggah sebelum
	memakai modul ini. Tanpa keduanya `buat` mengembalikan nil; pemanggil punya cadangannya.

	local g = Vinyet.buat(gui)
	Vinyet.atur(g, tebal 0..1, warna, tembus 0..1)
]]

local AssetService = game:GetService("AssetService")

local Vinyet = {}

Vinyet.unggahan = ""

local SISI = 128
local gambar: EditableImage? = nil
local gagal = false

local function lukis(): EditableImage?
	if gambar or gagal then
		return gambar
	end
	local ok, hasil = pcall(function()
		return AssetService:CreateEditableImage({ Size = Vector2.new(SISI, SISI) })
	end)
	if not ok or not hasil then
		gagal = true
		return nil
	end
	local titik = buffer.create(SISI * SISI * 4)
	for y = 0, SISI - 1 do
		for x = 0, SISI - 1 do
			local dx, dy = (x + 0.5) / SISI * 2 - 1, (y + 0.5) / SISI * 2 - 1
			-- Di antara lingkaran dan kotak: sudutnya paling gelap, sisi tengahnya masih terbuka.
			local jauh = (math.abs(dx) ^ 2.6 + math.abs(dy) ^ 2.6) ^ (1 / 2.6)
			local t = math.clamp((jauh - 0.42) / 0.66, 0, 1)
			local gelap = t * t * (3 - 2 * t)
			-- Sedikit acak supaya gradasinya tidak bergaris-garis.
			local a = math.clamp(gelap * 255 + math.random() * 2 - 1, 0, 255)
			buffer.writeu32(titik, (y * SISI + x) * 4, 0x00FFFFFF + bit32.lshift(math.floor(a + 0.5), 24))
		end
	end
	-- Membuatnya bisa berhasil di tempat yang melarangnya; menulisnya yang menggagalkan.
	if not pcall(hasil.WritePixelsBuffer, hasil, Vector2.zero, Vector2.new(SISI, SISI), titik) then
		gagal = true
		return nil
	end
	gambar = hasil
	return hasil
end

function Vinyet.buat(induk: Instance): ImageLabel?
	local isi = if Vinyet.unggahan == "" then lukis() else nil
	if not isi and Vinyet.unggahan == "" then
		return nil
	end
	local l = Instance.new("ImageLabel")
	l.Name = "Vinyet"
	l.BackgroundTransparency, l.Active = 1, false
	l.AnchorPoint, l.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
	l.Size = UDim2.fromScale(1, 1)
	if isi then
		l.ImageContent = Content.fromObject(isi)
	else
		l.Image = Vinyet.unggahan
	end
	l.ImageColor3 = Color3.new()
	l.Parent = induk
	return l
end

-- Makin tebal, gambarnya mengecil sehingga gelapnya masuk ke tengah; di luar gambarnya sudah gelap penuh.
function Vinyet.atur(l: ImageLabel, tebal: number, warna: Color3, tembus: number)
	l.Visible = tebal > 0.005
	local s = 1.75 - 0.75 * math.clamp(tebal, 0, 1)
	l.Size = UDim2.fromScale(s, s)
	l.ImageColor3, l.ImageTransparency = warna, tembus
end

return Vinyet
