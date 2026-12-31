local Katalog = require("../src/shared/KatalogSuara")
local T = require("./harness")

T.it("setiap suara punya asal yang diizinkan", function()
	for _, kelompok in { Katalog.sekali, Katalog.latar } do
		for nama, b in kelompok do
			local resmi = string.find(b.dari, "^ProSoundEffects") or string.find(b.dari, "^APMOfficial")
			T.truthy(resmi, `{nama}: asalnya "{b.dari}"`)
			T.truthy(string.match(b.aset, "^rbxassetid://%d+$"), `{nama}: {b.aset}`)
			-- Rekaman yang pelan boleh diperkuat; AudioLimiter di Suasana menahan jumlahnya.
			T.truthy(b.volume > 0 and b.volume <= 2.5, nama)
		end
	end
end)

T.it("langkah punya bahan bawaan dan bahan yang terdengar berbeda", function()
	T.truthy(Katalog.langkah.bawaan)
	local pernah = {}
	for bahan, l in Katalog.langkah do
		local kunci = `{l.kecepatan}/{l.potong}`
		T.equal(pernah[kunci], nil, `{bahan} terdengar sama dengan {pernah[kunci]}`)
		pernah[kunci] = bahan
	end
end)
