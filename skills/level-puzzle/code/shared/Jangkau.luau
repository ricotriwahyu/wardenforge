--!strict
--[[
	Boleh tidaknya sebuah prompt dipakai dari tempat pemain berdiri. Dipakai klien (promptnya tidak muncul) dan
	server (permintaannya ditolak), jadi keduanya selalu sepakat.
	  - tidak ada tembok atau pintu tertutup di antara kepala dan bendanya; meja dan perabot rendah tidak dihitung
	  - lemari: hanya dari depannya, dari dekat
	  - pintu: daunnya duduk di dalam bukaan tembok, jadi yang harus terlihat salah satu mukanya
]]

local Jangkau = {}

Jangkau.LEMARI = 5.5 -- stud dari muka lemari

local TINGGI_TEMBOK = 6
-- Potongan tembok di bawah dan di samping jendela pendek-pendek, tapi tetap tembok. Kacanya juga.
local TEMBOK = { Wall = true, Kaca = true, PapanTutup = true }
local LAPIS = 40 -- hiasan dinding yang dilewati sebelum menyerah; menyerah berarti terhalang

function Jangkau.terhalang(dari: Vector3, ke: Vector3, abaikan: { Instance }): boolean
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local lewati = table.clone(abaikan)
	for _ = 1, LAPIS do
		params.FilterDescendantsInstances = lewati
		local kena = workspace:Raycast(dari, ke - dari, params)
		if not kena then
			return false
		end
		local p = kena.Instance
		if p.CanCollide and (TEMBOK[p.Name] or math.max(p.Size.X, p.Size.Y, p.Size.Z) >= TINGGI_TEMBOK) then
			return true
		end
		table.insert(lewati, p)
	end
	return true
end

-- Dari kedua sisi bukaannya boleh; dari ruangan sebelah, terhalang temboknya.
function Jangkau.pintu(dari: Vector3, daun: BasePart, abaikan: { Instance }): boolean
	local lewati = table.clone(abaikan)
	table.insert(lewati, daun)
	local tegak = if daun.Size.X < daun.Size.Z then daun.CFrame.RightVector else daun.CFrame.LookVector
	-- Muka yang di sisi pemain: titiknya sedikit di luar kusen.
	local sisi = if (dari - daun.Position):Dot(tegak) > 0 then 1 else -1
	return not Jangkau.terhalang(dari, daun.Position + tegak * sisi * 0.85, lewati)
end

-- `badan` = bagian utama lemari; mukanya di -Z.
function Jangkau.diDepan(badan: BasePart, posisi: Vector3): boolean
	local di = badan.CFrame:PointToObjectSpace(posisi)
	local muka = -badan.Size.Z / 2
	return di.Z < muka and di.Z > muka - Jangkau.LEMARI and math.abs(di.X) < badan.Size.X / 2 + 2
end

return Jangkau
