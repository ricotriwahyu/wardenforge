local Sandi = require("../src/shared/Sandi")
local T = require("./harness")

local function acak(seed: number)
	local s = seed
	return function()
		s = (s * 48271) % 2147483647
		return s / 2147483647
	end
end

T.it("gembok: tiga angka 1-9 yang berbeda, dan berubah tiap malam", function()
	local lain = {}
	for seed = 1, 200 do
		local a = Sandi.gembok(acak(seed * 7919))
		T.equal(#a, 3)
		T.truthy(a[1] ~= a[2] and a[2] ~= a[3] and a[1] ~= a[3], "ada angka kembar")
		for _, n in a do
			T.truthy(n >= 1 and n <= 9)
		end
		lain[Sandi.bilangan(a)] = true
	end
	local n = 0
	for _ in lain do
		n += 1
	end
	T.truthy(n > 100, `hanya {n} kombinasi dari 200 malam`)
end)

T.it("panel: selalu tepat satu jawaban, dan mulai dari nol belum terjawab", function()
	for seed = 1, 300 do
		local p = Sandi.panel(acak(seed * 104729))
		T.equal(#p.ampere, 6)
		T.equal(#Sandi.jawaban(p), 1, `seed {seed}`)
		T.truthy(Sandi.beban(p, 0) ~= p.butuh)
	end
end)
