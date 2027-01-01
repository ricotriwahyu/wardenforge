--!strict
-- Semua angka penyetelan ada di sini. Logika tidak menyimpan angka sendiri.
return {
	hujan = 1,
	kabut = 0.75,
	selaPetir = { 9, 20 }, -- detik
	-- Kotak tiap ruangan (x1, z1, x2, z2): hujan dan kabut luar berhenti di sini.
	ruang = {
		{ -12, -20, 12, -5 },
		{ -27, -20, -13, -5 },
		{ -44, -20, -28, -5 },
		{ 13, -20, 27, -5 },
		{ 28, -20, 44, -5 },
		{ -44, -4, 44, 4 },
		{ -44, 5, -21, 20 },
		{ -20, 5, 4, 20 },
		{ 5, 5, 20, 20 },
		{ 21, 5, 44, 20 },
	},
}
