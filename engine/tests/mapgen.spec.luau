local Build = require("../mapgen/Build")
local Emit = require("../mapgen/Emit")
local MapAudit = require("../mapgen/MapAudit")
local Rects = require("../mapgen/Rects")
local Relax = require("../mapgen/Relax")
local Scan = require("../lib/Scan")
local Schema = require("../mapgen/Schema")
local T = require("./harness")

local function base(extra: any): any
	local layout: any = { name = "Uji", seed = 1, spawn = { 0, 0 }, ground = { rect = { -60, -60, 60, 60 } } }
	for k, v in extra do
		layout[k] = v
	end
	return layout
end

local function audit(layout: any): any
	local errors = Schema.check(layout)
	T.equal(#errors, 0, table.concat(errors, "; "))
	local builder = Build.run(layout)
	Relax.run(builder)
	return MapAudit.run(layout, builder), builder
end

local function clean(layout: any)
	local report = audit(layout)
	local first = report.findings[1]
	T.equal(#report.findings, 0, if first then first.message else "temuan")
	T.equal(#report.problems, 0, report.problems[1])
end

-- Dua kamar di kiri-kanan lorong: tembok bersama, pintu, jendela.
local function clinic(doors: any): any
	return {
		id = "klinik",
		at = { 0, 20 },
		height = 10,
		rooms = {
			{ name = "lorong", rect = { -3, -15, 3, 15 }, light = { flicker = true } },
			{ name = "kiri", rect = { -16, -10, -4, 4 } },
			{ name = "kanan", rect = { 4, -10, 16, 4 }, light = {} },
		},
		doors = doors,
		windows = { { at = { -16.5, -3 }, along = "z", width = 4, height = 3 } },
	}
end
local DOORS = {
	{ at = { 0, -15.5 }, along = "x", width = 4, height = 7.5 },
	{ at = { -3.5, 0 }, along = "z", width = 3.5, height = 7.5 },
	{ at = { 3.5, 0 }, along = "z", width = 3.5, height = 7.5 },
}

T.it("Rects.combine: luas benar dan tidak pernah tumpang tindih", function()
	local add = { { x0 = 0, y0 = 0, x1 = 10, y1 = 10 }, { x0 = 5, y0 = 5, x1 = 15, y1 = 15 } }
	local out = Rects.combine(add, { { x0 = 2, y0 = 2, x1 = 4, y1 = 4 } })
	T.equal(Rects.area(out), 175 - 4)
	for i, a in out do
		for j, b in out do
			local overlap = i ~= j and a.x0 < b.x1 and b.x0 < a.x1 and a.y0 < b.y1 and b.y0 < a.y1
			T.truthy(not overlap)
		end
	end
end)

T.it("persimpangan jalan dan selokan bersih", function()
	clean(base({
		roads = {
			{ rect = { -60, -4, 60, 4 } },
			{ rect = { -4, -60, 4, 60 } },
			{ rect = { 4, 10, 20, 14 }, surface = "cement" },
		},
		gutters = { { -60, 4, 60, 5 }, { 4, -60, 5, 60 } },
	}))
end)

T.it("denah ruangan bersih dan semua ruang terjangkau", function()
	clean(base({ buildings = { clinic(DOORS) } }))
end)

T.it("denah tanpa ground juga sah (map interior saja)", function()
	local layout = base({ buildings = { clinic(DOORS) }, spawn = { 0, 20 } })
	layout.ground = nil
	clean(layout)
end)

T.it("ruang tanpa pintu dilaporkan", function()
	local report = audit(base({ buildings = { clinic({ DOORS[1], DOORS[2] }) } }))
	T.equal(#report.problems, 1)
	T.truthy(string.find(report.problems[1], "kanan"))
end)

T.it("setiap potongan bersih pada empat arah hadap", function()
	for _, facing in { "N", "E", "S", "W" } do
		for name, entry in require("../mapgen/Pieces") :: any do
			local spec = { type = name, at = { 25, 25 }, facing = facing, id = if entry.needsId then "p" else nil }
			clean(base({ pieces = { spec } }))
		end
	end
end)

T.it("grid di dalam denah: bersih, berdiri di lantai, kolom dan baris sesuai arah hadap", function()
	local building = clinic(DOORS)
	building.roof = "genteng"
	building.wall = { color = "#a9ab93", band = { color = "#3f5a4c", height = 3.4 } }
	building.rooms = {
		{ name = "lorong", rect = { -3, -15, 3, 15 } },
		{ name = "kiri", rect = { -20, -15, -4, 15 } },
		{ name = "kanan", rect = { 4, -15, 20, 15 } },
	}
	building.windows = nil
	for _, chair in { "down", "up", "none" } do
		local report, builder = audit(base({
			buildings = { building },
			pieces = {
				{
					type = "school_desk",
					at = { -12, 22 },
					facing = "W",
					chair = chair,
					grid = { count = { 3, 2 }, step = { 5, 5 } },
					attributes = { Kelas = "4" },
				},
				{ type = "blackboard", at = { -20, 20 }, facing = "E" },
			},
		}))
		local first = report.findings[1]
		T.equal(#report.findings, 0, if first then first.message else "temuan")
		T.equal(#report.problems, 0, report.problems[1])
		local at: { [string]: vector } = {}
		for _, piece in builder.pieces do
			local attributes = piece.record.name == "DaunMeja" and builder.groups[piece.group].attributes
			if attributes then
				T.equal(attributes.Kelas, "4")
				at[`{attributes.Kolom},{attributes.Baris}`] = piece.record.position
			end
		end
		-- Menghadap barat: baris 1 paling barat, kolom 1 (kiri) paling selatan.
		T.near(at["1,1"].x, -14.5, 1e-6)
		T.near(at["1,1"].z, 27, 1e-6)
		T.near(at["3,2"].x, -9.5, 1e-6)
		T.near(at["3,2"].z, 17, 1e-6)
		T.near(at["1,1"].y, 0.3 + 2.525, 1e-6)
	end
end)

T.it("atap bangunan bersudut ditolak dengan alasan", function()
	local building = clinic(DOORS)
	building.roof = "genteng"
	T.truthy(string.find(Schema.check(base({ buildings = { building } }))[1], "rectangle"))
end)

T.it("potongan yang saling menimpa ditolak", function()
	local a = { type = "house", id = "a", at = { 25, 25 }, facing = "N" }
	local b = { type = "house", id = "b", at = { 28, 25 }, facing = "N" }
	T.truthy(#audit(base({ pieces = { a, b } })).findings > 0)
end)

T.it("tembok batas bocor ketahuan", function()
	local ring = { rect = { -30, -30, 30, 30 }, height = 10 }
	clean(base({ perimeter = ring }))
	local open = base({ perimeter = ring })
	local builder = Build.run(open)
	for i = #builder.pieces, 1, -1 do
		if builder.pieces[i].record.name == "TembokBatas" then
			table.remove(builder.pieces, i)
			break
		end
	end
	T.truthy(string.find(MapAudit.run(open, builder).problems[1], "leak"))
end)

T.it("part bebas ikut diaudit", function()
	local lantai = { name = "panggung", position = { 20, 0.5, 20 }, size = { 10, 1, 10 } }
	local karpet = { name = "karpet", position = { 20, 0.51, 20 }, size = { 4, 1, 4 } }
	local melayang = { name = "drone", position = { 20, 30, 20 }, size = { 1, 1, 1 } }
	clean(base({ parts = { lantai } }))
	T.equal(audit(base({ parts = { lantai, karpet } })).findings[1].kind, "z-fight")
	T.equal(audit(base({ parts = { lantai, melayang } })).findings[1].kind, "melayang")
end)

local function kelas(pieces: { any }, light: any?): any
	return base({
		buildings = {
			{
				id = "k",
				at = { 0, 0 },
				height = 10,
				rooms = { { name = "a", rect = { -20, -8, 20, 8 }, light = light } },
				doors = { { at = { 0, 8.5 }, along = "x", width = 4, height = 7.5 } },
			},
		},
		pieces = pieces,
	})
end

local function satu(layout: any, pola: string)
	local problems = audit(layout).problems
	T.equal(#problems, 1, table.concat(problems, "\n"))
	T.truthy(string.find(problems[1], pola), problems[1])
end

T.it("potongan yang menembus tembok atau potongan lain ditolak", function()
	clean(kelas({ { type = "cupboard", at = { -20, 0 }, facing = "E" } }))
	satu(kelas({ { type = "cupboard", at = { -20, -7 }, facing = "E" } }), "^overlap: cupboard1 cuts into")
	satu(
		kelas({ { type = "table", at = { 10, 0 }, facing = "S" }, { type = "table", at = { 12, 0.5 }, facing = "S" } }),
		"^overlap: table%d cuts into table%d"
	)
	clean(kelas({ { type = "cupboard", at = { -20, -7 }, facing = "E", overlaps = true } }))
end)

T.it("benda di ambang pintu ditolak walau masih bisa diselip", function()
	satu(kelas({ { type = "table", at = { 3, 6 }, facing = "S" } }), "^doorway: table1 stands in the door of k")
	clean(kelas({ { type = "table", at = { 5, 6 }, facing = "S" } }))
end)

T.it("papan yang menghadap tembok ditolak", function()
	clean(kelas({ { type = "blackboard", at = { 0, -8 }, facing = "S", width = 8 } }))
	satu(kelas({ { type = "blackboard", at = { 0, -6.5 }, facing = "N", width = 8 } }), "^sign: nobody can stand")
end)

T.it("light.count menjajarkan lampu di sumbu panjang", function()
	local _, builder = audit(kelas({}, { count = 4 }))
	local x = {}
	for _, piece in builder.pieces do
		if piece.record.name == "RoomLight" then
			table.insert(x, piece.record.position.x)
		end
	end
	T.equal(table.concat(x, " "), "-15 -5 5 15")
	T.equal(#Schema.check(kelas({}, { count = 0 })), 1)
end)

T.it("benda di atas jalan ditolak, di tepinya boleh", function()
	local function papan(x: number, extra: any?): any
		local piece: any = { type = "notice_board", at = { x, 20 }, facing = "S" }
		for k, v in extra or {} do
			piece[k] = v
		end
		return base({ roads = { { rect = { -10, 5, 0, 50 } } }, pieces = { piece } })
	end
	local report = audit(papan(2.8))
	T.equal(#report.problems, 1)
	T.truthy(string.find(report.problems[1], "^road: notice_board1"))
	clean(papan(5.6))
	clean(papan(2.8, { onRoad = true }))
	local peti = { name = "Peti", position = { -5, 1, 20 }, size = { 2, 2, 2 } }
	T.truthy(
		string.find(audit(base({ roads = { { rect = { -10, 5, 0, 50 } } }, parts = { peti } })).problems[1], "Peti")
	)
end)

T.it("skema menyebut letak kesalahan", function()
	local errors = Schema.check(base({
		pieces = { { type = "hous", at = { 0, 0 } } },
		parts = { { name = "x", position = { 0, 0, 0 }, size = { 1, 1, 1 }, material = "Kayu" } },
		rodas = {},
	}))
	local all = table.concat(errors, "\n")
	T.truthy(string.find(all, "pieces%[1%]%.type"))
	T.truthy(string.find(all, "parts%[1%]%.material"))
	T.truthy(string.find(all, "rodas"))
end)

T.it("build deterministik", function()
	local layout =
		base({ pieces = { { type = "bamboo", at = { 20, 20 } }, { type = "banana_tree", at = { -20, 20 } } } })
	local serde = require("@lune/serde")
	T.equal(serde.encode("json", Emit.tree(Build.run(layout))), serde.encode("json", Emit.tree(Build.run(layout))))
end)

T.it("pemindai mengenali pintu belakang, tidak menuduh kode biasa", function()
	T.equal(
		#Scan.source('local m = require(script.Parent.Mod)\nprint("hai")\nlocal n = require(game.ReplicatedStorage.X)'),
		0
	)
	T.equal(Scan.source("require(12345678)")[1].rule, "remote-require")
	T.equal(Scan.source("getfenv()['x']")[1].severity, "high")
	T.equal(Scan.source("print(1)" .. string.rep(" ", 120) .. "evil()")[1].rule, "hidden-offscreen")
end)
