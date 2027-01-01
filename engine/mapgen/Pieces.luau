--!strict
-- Daftar potongan siap pakai. Menambah potongan = satu baris di sini + satu fungsi.

local Builder = require("./Builder")
local Gardu = require("./pieces/Gardu")
local Isi = require("./pieces/Isi")
local Lantai = require("./pieces/Lantai")
local Luar = require("./pieces/Luar")
local ModelJadi = require("./pieces/ModelJadi")
local Perabot = require("./pieces/Perabot")
local Properti = require("./pieces/Properti")
local Rusak = require("./pieces/Rusak")
local Rumah = require("./pieces/Rumah")

export type Entry = {
	about: string,
	params: { [string]: string },
	needsId: boolean?,
	-- Cara benda dipasang. "wall": menempel ke tembok terdekat, `y` = tinggi tengahnya di atas lantai.
	-- "ceiling": menggantung di plafon. "small": naik ke atas meja kalau ada meja di bawahnya.
	mount: string?,
	y: number?, -- tinggi bawaan untuk "wall"
	extent: { number }?, -- [lebar, tinggi] bawaan untuk "wall"
	over: boolean?, -- memang dipasang di atas bukaan (tirai, papan palang)
	readable: boolean?, -- papan atau kertas: dinasihati kalau kosong
	build: (b: Builder.Builder, spec: any, random: () -> number) -> (),
}

local P = Properti :: any
local I = Perabot :: any
local N = Isi :: any
local L = Luar :: any
local K = Rusak :: any

local MODEL = {
	model = "name of a model already built with model_build",
	scale = "default 1",
	solid = "false = players walk through it",
}

local Pieces: { [string]: Entry } = {
	model = {
		about = "A Blender model from models/<name>.py standing on the floor, front to `facing`.",
		params = MODEL,
		build = ModelJadi.floor,
	},
	wall_model = {
		about = "A Blender model hung on the nearest wall; its back (+Z) must be flat. y = its middle above the floor.",
		params = MODEL,
		mount = "wall",
		y = 5,
		extent = { 2, 3 },
		build = ModelJadi.wall,
	},
	small_model = {
		about = "A small Blender model that stands on the table below it, or on the floor.",
		params = MODEL,
		mount = "small",
		build = ModelJadi.floor,
	},
	house = {
		about = "Indonesian village house with terrace, sealed interior, lit/unlit windows. Footprint = size + 4 studs of terrace in front.",
		params = {
			size = "[width, depth], min [12, 10], default [14, 14]",
			wall = "tembok | papan | bata",
			roof = "genteng | seng",
			color = "#rrggbb wall",
			band = "#rrggbb lower band",
			empty = "true = boarded up",
			name = "display name",
		},
		needsId = true,
		build = function(b, spec)
			Rumah.build(b, spec)
		end,
	},
	guard_post = {
		about = "Raised open pavilion with blackboard, lamp and slit drum. 10 x 8.",
		params = {},
		needsId = true,
		build = function(b, spec)
			Gardu.pos(b, spec.id)
		end,
	},
	drum_post = {
		about = "Roofed post with a hanging slit drum (kentongan). 3 x 3.",
		params = {},
		needsId = true,
		build = function(b, spec)
			Gardu.build(b, spec.id)
		end,
	},
	banana_tree = { about = "Cluster of 3 stems, ~9 tall, radius 6.", params = {}, build = P.pisang },
	bamboo = { about = "Tall clump, ~20 tall, radius 4.", params = {}, build = P.bambu },
	grass = { about = "14 blades.", params = { spread = "radius, default 2.5" }, build = P.rumput },
	clothesline = { about = "8 wide along X, with hanging cloth.", params = {}, build = P.jemuran },
	well = { about = "Stone well with pulley, 4 x 4.", params = {}, build = P.sumur },
	cart = { about = "Food cart, 4 x 6.", params = {}, build = P.gerobak },
	stall = { about = "Shuttered wooden kiosk, 10 x 8, bench in front.", params = {}, build = P.warung },
	bin = { about = "Metal bin, 2 x 2.", params = {}, build = P.tong },
	school_desk = {
		about = "Pupil desk (2.4 x 1.6) with a chair behind it; 2.4 x 3.1 in all. The chair is a Model tagged Kursi, so scripts can move it. Chair on the desk = its down pose turned 180 degrees about Z at (0, 4.17, -1.3), measured from the desk's floor point.",
		params = { chair = "down (default) | up = upside down on the desk | none" },
		build = I.bangku,
	},
	table = { about = "Teacher or office table, 5 x 2.4, drawers at the back.", params = {}, build = I.meja },
	blackboard = {
		about = "Blackboard on two posts, 10 wide, 7.4 tall. Its back is at `at`, so give a point on the wall. The writing surface is a part named Papan, face Front.",
		params = { width = "board width, default 10", text = "chalk writing" },
		readable = true,
		build = I.papanTulis,
	},
	notice_board = {
		about = "Outdoor board with two posts and a small roof, 8 x 2. The writing surface is a part named Papan, face Front.",
		params = { width = "board width, default 7", text = "what the notice says" },
		readable = true,
		build = I.papanPengumuman,
	},
	cupboard = { about = "Metal cupboard, 3.6 x 1.8 x 7. Its back is at `at`.", params = {}, build = I.lemari },
	bed = { about = "Wooden bed, 3.2 x 6.4, pillow at the back.", params = {}, build = I.dipan },
	bench = { about = "Long bench without back, 1.2 deep.", params = { width = "default 6" }, build = I.bangkuPanjang },
	flagpole = { about = "Flagpole on a stepped base, 4 x 4, 24 tall.", params = {}, build = I.tiangBendera },
	poster = {
		about = "Paper on a wall with readable writing, slightly crooked.",
		params = {
			text = "what it says; \\n breaks lines",
			width = "default 1.6",
			height = "default 2.2",
			color = "#rrggbb paper",
			textColor = "#rrggbb",
			tilt = "degrees",
		},
		mount = "wall",
		y = 5,
		extent = { 1.6, 2.2 },
		readable = true,
		build = N.poster,
	},
	sign = {
		about = "Framed name board on a wall, serif letters.",
		params = {
			text = "e.g. LOKET",
			width = "default 6",
			height = "default 1.6",
			color = "#rrggbb board",
			textColor = "#rrggbb",
		},
		mount = "wall",
		y = 8,
		extent = { 6, 1.6 },
		readable = true,
		build = N.papanNama,
	},
	wall_clock = {
		about = "Round clock with hands, 2 wide.",
		params = { time = "HH:MM, default 11:47" },
		mount = "wall",
		y = 8,
		extent = { 2, 2 },
		build = N.jam,
	},
	picture = {
		about = "Framed old portrait.",
		params = { width = "default 1.3", height = "default 1.7", tilt = "degrees, crooked frame" },
		mount = "wall",
		y = 5.6,
		extent = { 1.3, 1.7 },
		build = N.foto,
	},
	planks = {
		about = "Boards nailed over a window or doorway. Give the size of the opening.",
		params = { width = "default 5", height = "default 4" },
		mount = "wall",
		y = 5,
		extent = { 5, 4 },
		over = true,
		build = N.papanPalang,
	},
	curtain = {
		about = "Torn curtain on a rod, parted. Give the size of the window.",
		params = { width = "default 4", height = "default 4.5", color = "#rrggbb", open = "false = closed" },
		mount = "wall",
		y = 5.4,
		extent = { 4, 4.5 },
		over = true,
		build = N.tirai,
	},
	wall_shelf = {
		about = "Shelf on brackets with books, jars and boxes on it.",
		params = {
			width = "default 4",
			fill = "0 empty to 1 full, default 0.75",
			goods = "medicine = pill bottles and boxes",
		},
		mount = "wall",
		y = 5.2,
		extent = { 4, 1.4 },
		build = N.rakDinding,
	},
	wall_lamp = {
		about = "Small lamp on an arm; gives light.",
		params = {
			lightColor = "#rrggbb",
			brightness = "default 1.1",
			range = "studs",
			flicker = "true = flickers",
			lit = "false = dead lamp",
		},
		mount = "wall",
		y = 7,
		extent = { 0.6, 0.8 },
		build = N.lampuDinding,
	},
	coat_rack = {
		about = "Board with hooks, a hanging coat and a cap.",
		params = { width = "default 3", color = "#rrggbb coat" },
		mount = "wall",
		y = 5.8,
		extent = { 3, 0.4 },
		build = N.gantungan,
	},
	ceiling_fan = {
		about = "Four blades, hangs 1.5 below the ceiling.",
		params = { broken = "true = one blade missing" },
		mount = "ceiling",
		build = N.kipas,
	},
	hanging_lamp = {
		about = "Shade and bulb on a cord; gives light.",
		params = {
			drop = "cord length, default 2",
			color = "#rrggbb shade",
			lightColor = "#rrggbb",
			brightness = "default 1.1",
			range = "studs",
			flicker = "true = flickers",
			lit = "false = dead lamp",
		},
		mount = "ceiling",
		build = N.lampuGantung,
	},
	hanging_sign = {
		about = "Two-sided name board on chains.",
		params = {
			text = "e.g. PERON 1",
			width = "default 5",
			height = "default 1.4",
			drop = "chain length, default 1.2",
			color = "#rrggbb",
		},
		mount = "ceiling",
		readable = true,
		build = N.papanGantung,
	},
	chair = {
		about = "Wooden chair with a slatted back, 1.6 x 1.5.",
		params = { fallen = "true = tipped over", color = "#rrggbb" },
		build = N.kursi,
	},
	bench_back = {
		about = "Slatted bench with back and arms, 1.6 deep.",
		params = { width = "default 6", color = "#rrggbb" },
		build = N.bangkuSandaran,
	},
	sofa = {
		about = "Upholstered sofa, 2.5 deep.",
		params = { width = "default 5, 3 = armchair", color = "#rrggbb" },
		build = N.sofa,
	},
	shelf = {
		about = "Standing shelf filled with books, jars and boxes. Its back is at `at`.",
		params = {
			width = "default 4",
			height = "default 7",
			depth = "default 1.3",
			fill = "0 to 1, default 0.7",
			goods = "medicine = pill bottles and boxes instead of books",
			color = "#rrggbb",
		},
		build = N.rak,
	},
	filing_cabinet = {
		about = "Four-drawer metal cabinet, 1.7 x 2 x 4.6. Its back is at `at`.",
		params = { open = "true = one drawer pulled out", color = "#rrggbb" },
		build = N.lemariArsip,
	},
	counter = {
		about = "Service counter with panels, 1.6 deep, top at 3.28.",
		params = { width = "default 6", color = "#rrggbb" },
		build = N.konter,
	},
	crates = {
		about = "Stack of wooden crates, about 4 x 2.",
		params = { count = "1 to 5, default 3" },
		build = N.peti,
	},
	boxes = {
		about = "Cardboard boxes, about 4 x 2.",
		params = { count = "1 to 5, default 3" },
		build = N.kardus,
	},
	rug = {
		about = "Flat rug.",
		params = { size = "[width, depth], default [6, 4]", color = "#rrggbb" },
		build = N.karpet,
	},
	plant_pot = {
		about = "Potted plant.",
		params = { dead = "true = dried out" },
		build = N.pot,
	},
	bucket_mop = {
		about = "Rusty bucket with a mop.",
		params = {},
		build = N.ember,
	},
	door = {
		about = "Door leaf with panels and handle. Put `at` on a doorway from `doors`: it takes that doorway's size and direction. The leaf swings to the side opposite `facing`; let it swing into the room, not across the corridor. Does not block players; tagged DaunPintu.",
		params = {
			open = "degrees, default 65; 0 = shut",
			color = "#rrggbb",
			width = "only without a doorway",
			height = "only without a doorway",
		},
		build = N.pintu,
	},
	stairs = {
		about = "Concrete staircase with handrails, climbing backwards from `at` to a landing. Total depth = count x 1.15 + 4; put the landing against a wall. The landing is choked with fallen beams, so nobody expects a second floor.",
		params = {
			width = "default 5",
			count = "steps, 3 to 12, default 8",
			blocked = "false = clear landing",
			color = "#rrggbb",
		},
		build = Lantai.tangga,
	},
	elevator = {
		about = "Lift doors on the nearest wall, 5.4 wide, 8.8 tall, stuck ajar over a black shaft. y is ignored.",
		params = { open = "0 shut to 1 wide open, default 0.25", text = "floor display, default 4" },
		mount = "wall",
		y = 0,
		extent = { 0, 0 },
		build = Lantai.lift,
	},
	morgue_drawers = {
		about = "Mortuary cold cabinet, 2 rows of steel doors, one drawer pulled out and empty. Back on the nearest wall. y is ignored.",
		params = { count = "columns, 1 to 6, default 3", open = "false = all shut" },
		mount = "wall",
		y = 0,
		extent = { 0, 0 },
		build = Lantai.laci,
	},
	ladder = {
		about = "Ladder leaning on a wall behind it. Its top rests at `at`, foot 2 in front.",
		params = { height = "default 8" },
		build = N.tangga,
	},
	desk_lamp = {
		about = "Banker's lamp; gives light.",
		params = {
			color = "#rrggbb shade",
			lightColor = "#rrggbb",
			brightness = "default 1.1",
			range = "studs",
			flicker = "true = flickers",
			lit = "false = dead lamp",
		},
		mount = "small",
		build = N.lampuMeja,
	},
	candles = {
		about = "Cluster of candles; gives a little light.",
		params = {
			count = "1 to 7, default 3",
			lightColor = "#rrggbb",
			brightness = "default 1.1",
			range = "studs",
			flicker = "true = flickers",
			lit = "false = dead lamp",
		},
		mount = "small",
		build = N.lilin,
	},
	lantern = {
		about = "Oil lantern; gives light.",
		params = {
			lightColor = "#rrggbb",
			brightness = "default 1.1",
			range = "studs",
			flicker = "true = flickers",
			lit = "false = dead lamp",
		},
		mount = "small",
		build = N.lentera,
	},
	telephone = {
		about = "Old desk telephone.",
		params = { off = "true = receiver off the hook", color = "#rrggbb" },
		mount = "small",
		build = N.telepon,
	},
	typewriter = {
		about = "Typewriter with a sheet in it.",
		params = {},
		mount = "small",
		build = N.mesinTik,
	},
	radio = {
		about = "Old wooden radio.",
		params = {},
		mount = "small",
		build = N.radio,
	},
	books = {
		about = "Crooked pile of books.",
		params = { count = "1 to 9, default 4" },
		mount = "small",
		build = N.buku,
	},
	note = {
		about = "Paper or open book lying flat, with readable writing.",
		params = {
			text = "what it says",
			width = "default 1.1",
			height = "default 0.85",
			color = "#rrggbb",
			textColor = "#rrggbb",
		},
		mount = "small",
		readable = true,
		build = N.catatan,
	},
	bottles = {
		about = "Group of bottles.",
		params = { count = "1 to 8, default 4" },
		mount = "small",
		build = N.botol,
	},
	dishes = {
		about = "Plate with leftovers and a glass.",
		params = {},
		mount = "small",
		build = N.piring,
	},
	doll = {
		about = "Rag doll sitting up.",
		params = { color = "#rrggbb" },
		mount = "small",
		build = N.boneka,
	},
	shoes = {
		about = "Pairs of shoes in a neat row, the last pair a child's.",
		params = { count = "pairs, 1 to 14, default 3" },
		mount = "small",
		build = N.sepatu,
	},
	suitcase = {
		about = "Leather suitcase.",
		params = { fallen = "true = lying flat", color = "#rrggbb" },
		mount = "small",
		build = N.koper,
	},
	bag = {
		about = "Cloth bag.",
		params = { color = "#rrggbb" },
		mount = "small",
		build = N.tas,
	},
	papers = {
		about = "Loose sheets scattered on the floor or a table.",
		params = { count = "1 to 20, default 7", spread = "radius" },
		mount = "small",
		build = N.kertas,
	},
	debris = {
		about = "Fallen plaster and rubble.",
		params = { count = "1 to 24, default 9", spread = "radius", color = "#rrggbb" },
		mount = "small",
		build = N.reruntuh,
	},
	porch = {
		about = "Lean-to roof on posts, against a wall: gives a facade or platform depth and shadow. y is ignored.",
		params = { width = "default 10", depth = "default 5", height = "eaves, default 8", roof = "seng | genteng" },
		mount = "wall",
		y = 0,
		extent = { 0, 0 },
		build = L.teras,
	},
	steps = {
		about = "Concrete steps rising toward the back; the top step ends at `at`.",
		params = { width = "default 5", count = "default 2", rise = "height per step, default 0.5" },
		build = L.undakan,
	},
	gate = {
		about = "Two pillars with a name board across, 9.5 tall.",
		params = { text = "name on the board", width = "opening, default 10", color = "#rrggbb" },
		readable = true,
		build = L.gapura,
	},
	signpost = {
		about = "Outdoor name board on two posts, readable from both sides.",
		params = {
			text = "what it says",
			width = "default 5",
			height = "board, default 2",
			color = "#rrggbb",
			textColor = "#rrggbb",
		},
		readable = true,
		build = L.papanTiang,
	},
	tree = {
		about = "Broad tree, radius 6.",
		params = { height = "default 16", dead = "true = bare branches" },
		build = L.pohon,
	},
	bush = {
		about = "Low shrub, radius 2.",
		params = {},
		build = L.semak,
	},
	undergrowth = {
		about = "Fern and tall weeds bending outwards, radius 2.6. Along walls and fences it shows years of neglect.",
		params = { spread = "radius, default 2.6" },
		build = L.pakis,
	},
	rocks = {
		about = "Three boulders, radius 2.",
		params = {},
		build = L.batu,
	},
	water_tower = {
		about = "Steel tower with a rusty tank, 6 x 6: a landmark.",
		params = { height = "legs, default 18" },
		build = L.menaraAir,
	},
	bicycle = {
		about = "Bicycle on its stand, 1.5 x 5.",
		params = {},
		build = L.sepeda,
	},
	drum = {
		about = "Oil drum.",
		params = { fire = "true = burning, gives light", color = "#rrggbb" },
		build = L.drum,
	},
	grave = {
		about = "Headstone with a mound in front.",
		params = { text = "name and dates", color = "#rrggbb" },
		readable = true,
		build = L.nisan,
	},
	puddle = {
		about = "Reflecting puddle.",
		params = { size = "width, default 4" },
		build = L.genangan,
	},
	vines = {
		about = "Creeper hanging down a wall.",
		params = { width = "default 4", height = "default 7", amount = "0 to 1, default 0.7" },
		mount = "wall",
		y = 5,
		extent = { 4, 7 },
		build = K.sulur,
	},
	peeling = {
		about = "Peeling paint: layered patches and curling flakes on a wall. Large patches make old corridors believable.",
		params = { width = "default 6", height = "default 5", color = "#rrggbb top layer" },
		mount = "wall",
		y = 5,
		extent = { 6, 5 },
		build = K.catKelupas,
	},
	canopy = {
		about = "Flat concrete canopy on two square pillars over an entrance. y is ignored.",
		params = {
			width = "default 14",
			depth = "default 9",
			height = "default 9.5",
			text = "e.g. EMERGENCY, on top",
			color = "#rrggbb",
		},
		mount = "wall",
		y = 0,
		extent = { 0, 0 },
		build = K.kanopi,
	},
	fallen_panels = {
		about = "Ceiling or wall panels lying tilted on the floor, about 5 across.",
		params = { count = "1 to 12, default 5", spread = "default 1.6", color = "#rrggbb" },
		build = K.panelRuntuh,
	},
	lumber = {
		about = "Heap of broken boards.",
		params = { count = "1 to 10, default 5" },
		build = K.kayuBekas,
	},
	hose = {
		about = "Hose or cable snaking over the floor.",
		params = { width = "length, default 8", color = "#rrggbb" },
		build = K.selang,
	},
	trolley = {
		about = "Rusty wheeled metal trolley, 2 x 3.2, frame you can see through.",
		params = { loaded = "false = empty shelves", fallen = "true = on its side", color = "#rrggbb" },
		build = K.troli,
	},
	hospital_bed = {
		about = "Wheeled bed with rails, 3 x 7, head toward the back.",
		params = { straps = "true = leather straps instead of a blanket", color = "#rrggbb" },
		build = K.ranjang,
	},
	wheelchair = {
		about = "Wheelchair, 2.2 x 3.5.",
		params = { color = "#rrggbb" },
		build = K.kursiRoda,
	},
	iv_stand = {
		about = "Drip stand with a bag, 6 tall.",
		params = {},
		build = K.tiangInfus,
	},
}

return Pieces
