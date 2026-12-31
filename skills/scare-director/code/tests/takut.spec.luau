local TingkatTakut = require("../src/client/TingkatTakut")
local T = require("./harness")

local function takut(jarak: number?, diincar: boolean, terhalang: boolean?): number
	return TingkatTakut.hitung({ jarak = jarak, diincar = diincar, sembunyi = false, terhalang = terhalang == true })
end

T.it("takut: makin dekat makin takut, dan nol tanpa monster", function()
	T.equal(takut(nil, false), 0)
	T.equal(takut(60, false), 0)
	local lalu = -1
	for d = 30, 5, -1 do
		local n = takut(d, false)
		T.truthy(n >= lalu and n <= 1)
		lalu = n
	end
	T.truthy(lalu > 0.8)
end)

T.it("takut: diincar terasa dari jauh, tembok meredam, lemari tidak", function()
	T.truthy(takut(50, true) >= 0.7)
	T.truthy(takut(12, false, true) < takut(12, false))
	T.truthy(takut(12, true) > takut(12, false))
	local dalam = TingkatTakut.hitung({ jarak = 8, diincar = false, sembunyi = true, terhalang = true })
	T.truthy(dalam > takut(8, false, true))
	T.truthy(TingkatTakut.detak(1) > TingkatTakut.detak(0) * 2)
	T.truthy(TingkatTakut.sudutPandang(1, true) > 0 and TingkatTakut.sudutPandang(1, false) < 0)
end)
