--!strict
-- Ember token: tiap pemain punya jatah per jenis permintaan. Murni.

local Laju = {}
Laju.__index = Laju

type Ember = { isi: number, waktu: number }
export type Laju = typeof(setmetatable({} :: { perDetik: number, puncak: number, ember: { [number]: Ember } }, Laju))

function Laju.new(perDetik: number, puncak: number): Laju
	return setmetatable({ perDetik = perDetik, puncak = puncak, ember = {} }, Laju)
end

function Laju.boleh(self: Laju, id: number, waktu: number): boolean
	local e = self.ember[id] or { isi = self.puncak, waktu = waktu }
	e.isi = math.min(self.puncak, e.isi + (waktu - e.waktu) * self.perDetik)
	e.waktu = waktu
	self.ember[id] = e
	if e.isi < 1 then
		return false
	end
	e.isi -= 1
	return true
end

function Laju.lupakan(self: Laju, id: number)
	self.ember[id] = nil
end

-- Isi permintaan sesuai tipenya. Batas angkanya bilangan bulat terbesar yang masih tepat: UserId melewati 1e9.
function Laju.cocok(nilai: any, tipe: string): boolean
	if tipe == "number" then
		-- NaN dan tak hingga lolos dari typeof, tapi merusak hitungan sesudahnya.
		return type(nilai) == "number" and nilai == nilai and math.abs(nilai) < 2 ^ 53
	elseif tipe == "string" then
		return type(nilai) == "string" and #nilai <= 200
	end
	return typeof(nilai) == tipe
end

return Laju
