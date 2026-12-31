--!strict
--[[
	Catatan belanja satu pemain. Murni. Satu nomor nota dihitung sekali, berapa kali pun Roblox mengirimnya lagi.
	Nyawa yang dibeli selalu masuk cadangan dulu, baru dipakai: kalau malamnya keburu berakhir, tidak ada yang hilang.
]]

export type Data = { total: number, cadangan: number, nota: { string } }
export type Jenis = "donasi" | "nyawa"

local Nota = {}

local SIMPAN = 60

function Nota.baca(lama: any): Data
	local d = if type(lama) == "table" then lama else {}
	return {
		total = tonumber(d.total) or 0,
		cadangan = tonumber(d.cadangan) or 0,
		nota = if type(d.nota) == "table" then table.clone(d.nota) else {},
	}
end

-- true = baru dicatat; false = nota ini sudah pernah.
function Nota.catat(lama: any, nota: string, jenis: Jenis, robux: number): (Data, boolean)
	local d = Nota.baca(lama)
	if table.find(d.nota, nota) then
		return d, false
	end
	table.insert(d.nota, nota)
	while #d.nota > SIMPAN do
		table.remove(d.nota, 1)
	end
	if jenis == "donasi" then
		d.total += robux
	else
		d.cadangan += 1
	end
	return d, true
end

function Nota.pakai(lama: any): (Data, boolean)
	local d = Nota.baca(lama)
	if d.cadangan < 1 then
		return d, false
	end
	d.cadangan -= 1
	return d, true
end

function Nota.kembalikan(lama: any): Data
	local d = Nota.baca(lama)
	d.cadangan += 1
	return d
end

return Nota
