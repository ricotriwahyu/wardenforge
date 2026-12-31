--!strict
--[[
	Apa yang masih terbaca di papan. Murni.

	Papannya dua belas tahun tidak dihapus: sebagian nama luntur, dan sebagian nama gaib ditulis dengan kapur
	biasa, bukan merah. Supaya tetap adil, tiap nama yang luntur masih bisa dipastikan dari daftar murid di
	dinding belakang: sisa hurufnya hanya cocok dengan SATU nama di seluruh daftar kelas itu.
]]

export type Sel = { nama: string, luntur: boolean, merah: boolean }
export type Aturan = { luntur: number, merah: number }

local Denah = {}

Denah.HILANG = "_"

-- "Ratna" dan {2, 4} -> "R_t_a"
local function hapus(nama: string, letak: { number }): string
	local huruf = string.split(nama, "")
	for _, i in letak do
		huruf[i] = Denah.HILANG
	end
	return table.concat(huruf)
end

function Denah.cocok(sisa: string, nama: string): boolean
	if #sisa ~= #nama then
		return false
	end
	for i = 1, #nama do
		local h = string.sub(sisa, i, i)
		if h ~= Denah.HILANG and h ~= string.sub(nama, i, i) then
			return false
		end
	end
	return true
end

-- Sebanyak mungkin huruf hilang (paling banyak separuhnya) selama hanya cocok dengan dirinya sendiri di `semua`.
function Denah.lunturkan(nama: string, semua: { string }, acak: () -> number): string
	local urut: { number } = {}
	for i = 1, #nama do
		table.insert(urut, math.floor(acak() * #urut) + 1, i)
	end
	local letak: { number } = {}
	for _, i in urut do
		if #letak >= #nama // 2 then
			break
		end
		table.insert(letak, i)
		local sisa = hapus(nama, letak)
		for _, lain in semua do
			if lain ~= nama and Denah.cocok(sisa, lain) then
				table.remove(letak)
				break
			end
		end
	end
	return hapus(nama, letak)
end

--[[
	Isi papan satu kelas: id kursi -> yang tertulis. Yang sudah pulang tidak pernah luntur (ia sudah dicoret,
	dan coretannya harus bisa dibaca).
]]
function Denah.papan(
	murid: { [string]: string },
	gaib: { [string]: string },
	pulang: { [string]: boolean },
	aturan: Aturan,
	acak: () -> number
): { [string]: Sel }
	local semua: { string }, id: { string } = {}, {}
	for _, daftar in { murid, gaib } do
		for k, nama in daftar do
			table.insert(semua, nama)
			table.insert(id, k)
		end
	end
	table.sort(id) -- urutan tabel Luau tidak tetap; seed yang sama harus memberi papan yang sama
	local hasil: { [string]: Sel } = {}
	for _, k in id do
		local nama = murid[k] or gaib[k]
		local luntur = not pulang[k] and acak() < aturan.luntur
		hasil[k] = {
			nama = if luntur then Denah.lunturkan(nama, semua, acak) else nama,
			luntur = luntur,
			merah = gaib[k] ~= nil and acak() < aturan.merah,
		}
	end
	return hasil
end

return Denah
