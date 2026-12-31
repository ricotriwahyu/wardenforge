--!strict
--[[
	Semua aset suara dan asalnya. Hanya dari:
	  ProSoundEffects, APMOfficial  mitra resmi Roblox, bebas dipakai di dalam Roblox
	  rbxasset://                   bawaan mesin
	"Gratis" di Creator Store BUKAN bukti lisensi: hasil pencarian "scared breathing" dan "footstep" berisi
	potongan Half-Life 2, SCP, CS:GO, dan FNAF yang diunggah ulang. Jangan menambah dari akun lain kecuali
	kamu yang merekamnya.
]]

export type Bunyi = {
	aset: string,
	volume: number,
	jangkau: number?,
	kecepatan: number?,
	mulai: number?, -- detik di rekaman
	lama: number?, -- detik bunyi, untuk memakai sepotong dari rekaman panjang
	potong: number?, -- Hz; nada di atasnya hilang, seperti datang dari jauh atau balik tembok
	gema: boolean?,
	dari: string,
}

local KatalogSuara = {}

KatalogSuara.sekali = {
	stinger = { aset = "rbxassetid://9126005984", volume = 1, dari = "ProSoundEffects: Sting Striking Metallic Spoke" },
	stingerBesar = { aset = "rbxassetid://1846887425", volume = 0.9, dari = "APMOfficial: Evil Mind 9" },
	bisik = { aset = "rbxassetid://9113586144", volume = 0.9, jangkau = 14, dari = "ProSoundEffects: Breath Exhale 17" },
	pintu = {
		aset = "rbxassetid://9120958658",
		volume = 0.55,
		jangkau = 60,
		kecepatan = 0.72,
		dari = "ProSoundEffects: Wood Screech 3",
	},
	terkunci = {
		aset = "rbxassetid://9118901270",
		volume = 0.4,
		jangkau = 30,
		kecepatan = 1.3,
		dari = "ProSoundEffects: Security Gate 2",
	},
	jatuh = {
		aset = "rbxassetid://9125667869",
		volume = 0.8,
		jangkau = 80,
		dari = "ProSoundEffects: Metal File Cabinet",
	},
	-- Kategori "Ghosts": suara wanita yang sudah diolah. Rekamannya mengalun pelan sebelum memuncak;
	-- `mulai` melompati bagian itu supaya jeritannya langsung menyentak (diukur dari gelombang suaranya).
	jeritan = {
		aset = "rbxassetid://9114569607",
		volume = 2.2,
		mulai = 1.75,
		dari = "ProSoundEffects: Ghastly Screams 15",
	},
	jeritJauh = {
		aset = "rbxassetid://9114568532",
		volume = 2,
		jangkau = 130,
		mulai = 1.7,
		dari = "ProSoundEffects: Ghastly Screams 23",
	},
	-- Dicari dengan AssetService:SearchAudioAsync, disaring ke artis Pro Sound Effects. Volumenya menyamakan puncak
	-- rekaman yang berbeda-beda (diukur AudioAnalyzer); diperlambat supaya tidak terdengar seperti orang hidup.
	nangis1 = {
		aset = "rbxassetid://9114394277",
		volume = 2.5,
		jangkau = 95,
		kecepatan = 0.88,
		gema = true,
		dari = "ProSoundEffects: Female Crying 1",
	},
	nangis2 = {
		aset = "rbxassetid://9114394389",
		volume = 2,
		jangkau = 95,
		kecepatan = 0.88,
		gema = true,
		dari = "ProSoundEffects: Female Crying 3",
	},
	kikik1 = {
		aset = "rbxassetid://9114572131",
		volume = 1.6,
		jangkau = 60,
		kecepatan = 0.92,
		gema = true,
		dari = "ProSoundEffects: Ghost Giggle Breathy Cu Creepy Possessed 18",
	},
	kikik2 = {
		aset = "rbxassetid://9114572004",
		volume = 2.5,
		jangkau = 60,
		kecepatan = 0.92,
		gema = true,
		dari = "ProSoundEffects: Ghost Giggle Breathy Cu Creepy Possessed 16",
	},
	tawa1 = {
		aset = "rbxassetid://9114396740",
		volume = 1.3,
		jangkau = 110,
		kecepatan = 0.76,
		gema = true,
		dari = "ProSoundEffects: Female Laugh 1",
	},
	tawa2 = {
		aset = "rbxassetid://9114572131",
		volume = 2.4,
		jangkau = 110,
		kecepatan = 0.78,
		gema = true,
		dari = "ProSoundEffects: Ghost Giggle Breathy Cu Creepy Possessed 18",
	},
	-- Lingkungan malam. Gonggongannya dipotong dari rekaman peternakan 67 detik: letupan 0,17 detik di sekitar 480 Hz
	-- hanya ada di potongan ini (diukur AudioAnalyzer:GetSpectrum).
	anjing1 = {
		aset = "rbxassetid://9114370187",
		volume = 2.5,
		jangkau = 260,
		kecepatan = 0.86,
		mulai = 0.8,
		lama = 6,
		potong = 2600,
		gema = true,
		dari = "ProSoundEffects: Farm Animals Dog Barking Rooster Crows 1",
	},
	anjing2 = {
		aset = "rbxassetid://9114370187",
		volume = 2.5,
		jangkau = 260,
		kecepatan = 0.8,
		mulai = 35.9,
		lama = 2.6,
		potong = 2600,
		gema = true,
		dari = "ProSoundEffects: Farm Animals Dog Barking Rooster Crows 1",
	},
	lolong = {
		aset = "rbxassetid://9120789309",
		volume = 1.3,
		jangkau = 260,
		kecepatan = 0.9,
		mulai = 1,
		potong = 2400,
		gema = true,
		dari = "ProSoundEffects: Wolf Howl Bay 1",
	},
	burungHantu = {
		aset = "rbxassetid://9117181540",
		volume = 2.2,
		jangkau = 110,
		dari = "ProSoundEffects: Owl Hooting Reverberant Several 1",
	},
	teriakJauh = {
		aset = "rbxassetid://9114568271",
		volume = 2,
		jangkau = 260,
		kecepatan = 0.92,
		mulai = 2.4,
		potong = 1500,
		gema = true,
		dari = "ProSoundEffects: Ghastly Screams 16",
	},
	semak = {
		aset = "rbxassetid://9114518245",
		volume = 0.9,
		jangkau = 70,
		dari = "ProSoundEffects: Foliage Movement 3",
	},
	semakJalan = {
		aset = "rbxassetid://9113594283",
		volume = 0.9,
		jangkau = 70,
		lama = 4.5,
		dari = "ProSoundEffects: Brush Movement 1",
	},
	ranting = {
		aset = "rbxassetid://9119232293",
		volume = 1,
		jangkau = 70,
		mulai = 0.5,
		dari = "ProSoundEffects: Small Branch Break Cracks Snaps 7",
	},
	jatuhKayu = {
		aset = "rbxassetid://9113769181",
		volume = 0.9,
		jangkau = 80,
		kecepatan = 1.25,
		dari = "ProSoundEffects: Chair Drop 2",
	},
	jatuhLogam = {
		aset = "rbxassetid://9117197556",
		volume = 0.8,
		jangkau = 90,
		dari = "ProSoundEffects: Pan Drop Various Metal Pans Hit Wood Floor 4",
	},
	sakelar = {
		aset = "rbxassetid://9119730203",
		volume = 1.2,
		jangkau = 40,
		dari = "ProSoundEffects: Switch Portable Plastic Radio Tape Player 6",
	},
	jepret = {
		aset = "rbxassetid://9116363186",
		volume = 1.4,
		jangkau = 90,
		kecepatan = 0.8,
		dari = "ProSoundEffects: Mack Truck 1",
	},
	mesin = {
		aset = "rbxassetid://9120407189",
		volume = 1.8,
		jangkau = 80,
		kecepatan = 1.3,
		lama = 9,
		dari = "ProSoundEffects: Ventilator Deep Rumble 2",
	},
	ratap = { aset = "rbxassetid://9113123369", volume = 1.1, jangkau = 75, dari = "ProSoundEffects: Angel Wails 1" },
	daging = {
		aset = "rbxassetid://9119560180",
		volume = 2.4,
		dari = "ProSoundEffects: Squishy Bone Cracks 10 (Gore - Rips & Tears)",
	},
	muncrat = {
		aset = "rbxassetid://9113607285",
		volume = 0.9,
		mulai = 0.45,
		dari = "ProSoundEffects: Bubbling Gurgling Gore Juicy 10",
	},
	napas = { aset = "rbxassetid://9114556036", volume = 0.35, dari = "ProSoundEffects: Gasp Trouble Breathing 8" },
} :: { [string]: Bunyi }

KatalogSuara.latar = {
	angin = { aset = "rbxassetid://9125440141", volume = 0.18, dari = "ProSoundEffects: Choral Wind Eerie" },
	jangkrik = { aset = "rbxassetid://9112764573", volume = 0.35, dari = "ProSoundEffects" },
	dengungLampu = { aset = "rbxassetid://9112823813", volume = 0.12, dari = "ProSoundEffects: Light Bulb Buzz 2" },
	gemuruh = { aset = "rbxassetid://9120407189", volume = 0.22, dari = "ProSoundEffects: Ventilator Deep Rumble 2" },
	jantung = { aset = "rbxassetid://9043365842", volume = 0.9, dari = "APMOfficial: HEARTBEAT 02 96BPM" },
} :: { [string]: Bunyi }

-- Satu rekaman langkah bawaan mesin, dibentuk per bahan: nada, keras, dan potongan nada tinggi (Hz).
export type Langkah = { kecepatan: number, volume: number, potong: number }
KatalogSuara.asetLangkah = "rbxasset://sounds/action_footsteps_plastic.mp3"
KatalogSuara.langkah = {
	bawaan = { kecepatan = 1.7, volume = 0.4, potong = 4200 },
	Concrete = { kecepatan = 1.75, volume = 0.45, potong = 5200 },
	CeramicTiles = { kecepatan = 2.05, volume = 0.5, potong = 9000 },
	Wood = { kecepatan = 1.3, volume = 0.55, potong = 2600 },
	WoodPlanks = { kecepatan = 1.25, volume = 0.6, potong = 2400 },
	Metal = { kecepatan = 2.3, volume = 0.6, potong = 12000 },
	Grass = { kecepatan = 1.1, volume = 0.25, potong = 1300 },
	Ground = { kecepatan = 1.15, volume = 0.3, potong = 1500 },
	Fabric = { kecepatan = 1.2, volume = 0.18, potong = 900 },
} :: { [string]: Langkah }

return KatalogSuara
