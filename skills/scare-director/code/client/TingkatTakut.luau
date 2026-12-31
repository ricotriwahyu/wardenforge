--!strict
-- Seberapa takut pemain, 0..1, dan rasa apa yang muncul darinya. Tanpa Roblox, jadi angkanya bisa diuji.

local TingkatTakut = {}

local JAUH, DEKAT = 30, 7

export type Keadaan = {
	jarak: number?, -- ke monster terdekat; kosong = tidak ada monster
	diincar: boolean,
	sembunyi: boolean,
	terhalang: boolean, -- ada tembok di antaranya
}

function TingkatTakut.hitung(k: Keadaan): number
	local d = k.jarak
	if not d then
		return 0
	end
	local x = math.clamp((JAUH - d) / (JAUH - DEKAT), 0, 1)
	local dekat = x * x * (3 - 2 * x)
	if k.sembunyi then
		return dekat -- di dalam lemari temboknya setipis papan
	end
	if k.terhalang then
		dekat *= 0.6
	end
	return if k.diincar then math.max(0.72, dekat) else dekat * 0.85
end

-- Detak per detik.
function TingkatTakut.detak(takut: number): number
	return 1.1 + 1.6 * takut
end

-- Diincar = sudut pandang melebar (berlari buta); hanya dekat = menyempit (terpaku).
function TingkatTakut.sudutPandang(takut: number, diincar: boolean): number
	return if diincar then 9 * takut else -7 * takut
end

return TingkatTakut
