--!strict
-- Daftar potongan siap pakai. Menambah potongan = satu baris di sini + satu fungsi.

local Builder = require("./Builder")
local Gardu = require("./pieces/Gardu")
local Perabot = require("./pieces/Perabot")
local Properti = require("./pieces/Properti")
local Rumah = require("./pieces/Rumah")

export type Entry = {
	about: string,
	params: { [string]: string },
	needsId: boolean?,
	build: (b: Builder.Builder, spec: any, random: () -> number) -> (),
}

local P = Properti :: any
local I = Perabot :: any

local Pieces: { [string]: Entry } = {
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
		params = { width = "board width, default 10" },
		build = I.papanTulis,
	},
	notice_board = {
		about = "Outdoor board with two posts and a small roof, 8 x 2. The writing surface is a part named Papan, face Front.",
		params = { width = "board width, default 7" },
		build = I.papanPengumuman,
	},
	cupboard = { about = "Metal cupboard, 3.6 x 1.8 x 7. Its back is at `at`.", params = {}, build = I.lemari },
	bed = { about = "Wooden bed, 3.2 x 6.4, pillow at the back.", params = {}, build = I.dipan },
	bench = { about = "Long bench without back, 1.2 deep.", params = { width = "default 6" }, build = I.bangkuPanjang },
	flagpole = { about = "Flagpole on a stepped base, 4 x 4, 24 tall.", params = {}, build = I.tiangBendera },
}

return Pieces
