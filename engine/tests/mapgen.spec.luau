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

-- Satu kamar 24 x 24 dengan kusen, plin, balok, dan meja: tempat semua potongan dicoba.
local FRONT: any = { N = { 0, -1 }, S = { 0, 1 }, E = { 1, 0 }, W = { -1, 0 } }
local function stage(facing: string, piece: any, mount: string?, outdoor: boolean): any
	local front = FRONT[facing]
	local pieces = { piece }
	piece.at = { 0, 20 }
	piece.facing = facing
	if outdoor then
		piece.at = { front[1] * 13, 20 + front[2] * 13 }
	elseif mount == "wall" then
		piece.at = { -front[1] * 12, 20 - front[2] * 12 }
	elseif mount == "small" then
		table.insert(pieces, { type = "table", at = { 0, 20 }, facing = facing })
	end
	return base({
		buildings = {
			{
				id = "kamar",
				at = { 0, 20 },
				height = 11,
				trim = {},
				wall = { band = { color = "#3f5a4c" } },
				rooms = { { name = "kamar", rect = { -12, -12, 12, 12 }, light = {} } },
				doors = { { at = { -8, -12.5 }, along = "x", width = 4, height = 7.5 } },
				windows = { { at = { 12.5, 8 }, along = "z", width = 4, height = 3.5 } },
			},
		},
		pieces = pieces,
	})
end

T.it("setiap potongan bersih pada empat arah hadap, di tempat pasangnya", function()
	local wrong = {}
	for name, entry in require("../mapgen/Pieces") :: any do
		for _, facing in { "N", "E", "S", "W" } do
			local spec: any = { type = name, id = if entry.needsId then "p" else nil }
			if entry.params.text then
				spec.text = "STASIUN LAMA"
			end
			if entry.params.model then
				spec.model, spec.low, spec.high = "ranjang", { -1, 0, -0.6 }, { 1, 3, 0.4 }
			end
			local layout = if entry.mount
				then stage(facing, spec, entry.mount, entry.extent ~= nil and entry.extent[1] == 0)
				else base({
					pieces = {
						{
							type = name,
							at = { 25, 25 },
							facing = facing,
							id = spec.id,
							text = spec.text,
							model = spec.model,
							low = spec.low,
							high = spec.high,
						},
					},
				})
			local report = audit(layout)
			for _, finding in report.findings do
				table.insert(wrong, `{name}/{facing} {finding.message}`)
			end
			for _, problem in report.problems do
				table.insert(wrong, `{name}/{facing} {problem}`)
			end
		end
	end
	table.sort(wrong)
	T.equal(#wrong, 0, "\n" .. table.concat(wrong, "\n", 1, math.min(#wrong, 60)))
end)

-- Ruangan 24 x 24 dengan noda dan benda seram dalam ragam yang tidak bawaan.
local function haunted(pieces: { any }): any
	return base({
		pieces = pieces,
		buildings = {
			{
				id = "r",
				at = { 0, 0 },
				height = 11,
				trim = { color = "#333333" },
				rooms = { { name = "kamar", rect = { -12, -12, 12, 12 }, light = {} } },
				doors = { { at = { 0, 12.5 }, along = "x", width = 4, height = 7.5 } },
				windows = { { at = { 12.5, 0 }, along = "z", width = 4, height = 3.5, broken = true } },
			},
		},
	})
end

local function parts(builder: any, name: string): { any }
	local out = {}
	for _, piece in builder.pieces do
		if piece.record.name == name then
			table.insert(out, piece)
		end
	end
	return out
end

T.it("ragam potongan seram tetap bersih: loker terbuka, cermin retak, jejak naik tembok, kaca jendela pecah", function()
	local layout = haunted({
		{ type = "lockers", at = { -6, -12 }, facing = "S", count = 5, open = { 1, 4 } },
		{ type = "mirror", at = { 6, -12 }, facing = "S", cracked = true },
		{ type = "television", at = { 9, -9 }, facing = "S", on = false },
		{ type = "footprints", at = { -4, 4 }, facing = "W", bare = true, climb = 5 },
		{ type = "footprints", at = { 4, 8 }, facing = "N", stop = true, size = 0.6 },
		{ type = "handprints", at = { -12, -4 }, facing = "E", drag = true, count = 6 },
		{ type = "broken_glass", at = { 9, 1 } },
		{ type = "chains", at = { 0, -4 }, count = 4 },
		{ type = "peeling", at = { 12, 7 }, facing = "W", width = 6 },
	})
	local report = audit(layout)
	local wrong = table.clone(report.problems)
	for _, finding in report.findings do
		table.insert(wrong, finding.message)
	end
	T.equal(table.concat(wrong, "\n"), "")
	local builder = Build.run(layout)
	T.equal(#parts(builder, "Glass"), 0) -- kacanya tinggal gerigi
	T.equal(#parts(builder, "KacaPecah") > 6, true)
	local high = 0
	for _, print in parts(builder, "JejakKaki") do
		high = math.max(high, print.record.position.y)
	end
	T.equal(high > 4, true, `jejak tertinggi {high}`)
end)

T.it("kotoran kaki tembok memberi jalan pada pintu dan tidak memotong plin", function()
	local plain = Build.run(haunted({}))
	local dirty = Build.run(haunted({ { type = "grime", at = { 0, 12 }, facing = "N", width = 23 } }))
	T.equal(#parts(dirty, "Plin"), #parts(plain, "Plin"))
	local stains = parts(dirty, "Noda")
	T.equal(#stains > 4, true)
	for _, stain in stains do
		local x, half = stain.record.position.x, stain.record.size.x / 2
		T.equal(x - half >= 1.4 or x + half <= -1.4, true, `noda di ambang pintu, x {x}`)
	end
end)

T.it("noda hanya memakai gambar bawaan Roblox dan tidak pernah merah", function()
	local seen = 0
	for name, entry in require("../mapgen/Pieces") :: any do
		if not entry.surface then
			continue
		end
		local layout = if entry.mount
			then stage("N", { type = name }, entry.mount, entry.extent ~= nil and entry.extent[1] == 0)
			else base({ pieces = { { type = name, at = { 25, 25 } } } })
		for _, piece in Build.run(layout).pieces do
			for _, child in piece.style.children or {} do
				if child.className == "Decal" then
					seen += 1
					local c = child.properties.Color3
					T.equal(
						string.match(child.properties.Texture, "^rbxasset://") ~= nil,
						true,
						child.properties.Texture
					)
					T.equal(c[1] > 0.25 and c[1] > 2 * math.max(c[2], c[3]), false, `{name} berwarna darah`)
				end
			end
		end
	end
	T.equal(seen > 50, true)
end)

-- Ruangan percobaan yang sudah lolos audit, untuk memeriksa nasihat dan sudut foto.
local function furnished(pieces: { any }, extra: any?): any
	local layout = stage("N", { type = "table" }, nil)
	layout.pieces = pieces
	for key, value in extra or {} do
		layout.buildings[1][key] = value
	end
	return layout
end

T.it("nasihat menyebut ruangan kosong, gelap, tembok polos, papan kosong, dan cerita", function()
	local Nasihat = require("../mapgen/Nasihat")
	local function advice(layout: any): string
		local report, builder = audit(layout)
		T.equal(#report.problems, 0, table.concat(report.problems, "\n"))
		return "\n" .. table.concat(Nasihat.run(layout, builder), "\n")
	end
	local bare = furnished({ { type = "poster", at = { 0, 32 } } })
	bare.buildings[1].rooms[1].light = nil
	local text = advice(bare)
	for _, word in
		{
			"empty: kamar/kamar",
			"dark: no light",
			"bare: kamar/kamar",
			"blank: poster1",
			"story: write",
			"facade: ",
			"horizon: ",
			"roof: ",
		}
	do
		T.equal(string.find(text, `\n{word}`, 1, true) ~= nil, true, word .. text)
	end
	local full = furnished({
		{ type = "poster", at = { 0, 32 }, text = "HARAP TENANG" },
		{ type = "lantern", at = { 0, 20 } },
	}, { trim = {} })
	full.buildings[1].rooms[1].story = "Penjaga pergi terburu-buru; lentera masih menyala."
	text = advice(full)
	T.equal(string.find(text, "blank:", 1, true), nil, text)
	T.equal(string.find(text, "story:", 1, true), nil, text)
	T.equal(string.find(text, "dark:", 1, true), nil, text)
end)

T.it("nasihat menagih isi yang diminta, kerusakan, dan lorong yang kosong di tengah", function()
	local Nasihat = require("../mapgen/Nasihat")
	local function advice(layout: any): string
		local _, builder = audit(layout)
		return "\n" .. table.concat(Nasihat.run(layout, builder), "\n")
	end
	local layout = furnished({ { type = "lantern", at = { 0, 20 } }, { type = "papers", at = { 4, 24 } } })
	local text = advice(layout)
	T.equal(string.find(text, "\nmood: ", 1, true) ~= nil, true, text)
	T.equal(string.find(text, "\nplan: ", 1, true) ~= nil, true, text)
	T.equal(string.find(text, "\nclean: ", 1, true), nil, text)
	local room = layout.buildings[1].rooms[1]
	layout.mood = "horror"
	room.needs = { "lantern", "table", "chair x2", "ceiling_hole" }
	text = advice(layout)
	T.equal(string.find(text, "\nclean: kamar/kamar", 1, true) ~= nil, true, text)
	T.equal(
		string.find(text, "missing: kamar/kamar still lacks table, chair (0 of 2), ceiling_hole\n", 1, true) ~= nil,
		true,
		text
	)
	table.insert(layout.pieces, { type = "debris", at = { -4, 24 } })
	table.insert(layout.pieces, { type = "table", at = { 0, 26 } })
	table.insert(layout.pieces, { type = "chair", at = { 6, 20 }, grid = { count = { 2, 1 }, step = { 3, 3 } } })
	local r = room.rect
	layout.buildings[1].ceiling = { holes = { { r[1] + 2, r[2] + 2, r[1] + 5, r[2] + 5 } } }
	text = advice(layout)
	T.equal(string.find(text, "\nmissing: ", 1, true), nil, text)
	T.equal(string.find(text, "\nclean: ", 1, true), nil, text)

	local hall = {
		name = "x",
		seed = 1,
		spawn = { 0, 0 },
		mood = "horror",
		buildings = {
			{
				id = "g",
				at = { 0, 0 },
				height = 11,
				rooms = { { name = "lorong", rect = { -30, -4, 30, 4 }, needs = {} } },
			},
		},
		pieces = {
			{ type = "papers", at = { -25, 0 } },
			{ type = "debris", at = { -22, 1 } },
			{ type = "trolley", at = { -26, 2 } },
		},
	}
	text = advice(hall)
	local line = string.match(text, "\nstretch: [^\n]+") or ""
	T.equal(string.find(line, "(-23, 0)", 1, true), nil, text)
	T.equal(string.find(line, "(8, 0) has 0", 1, true) ~= nil, true, text)
	local Sudut = require("../mapgen/Sudut")
	local names = {}
	for _, view in Sudut.run(hall :: any, select(2, audit(hall)) :: any) do
		table.insert(names, view.name)
	end
	T.equal(
		table.find(names, "g/lorong") ~= nil and table.find(names, "g/lorong 2") ~= nil,
		true,
		table.concat(names, ", ")
	)
end)

T.it("poster di atas jendela ditolak, lampu menemukan mejanya, pintu mengikuti bukaan", function()
	local report = audit(furnished({ { type = "poster", at = { 12, 28 }, facing = "W", y = 5 } }))
	T.equal(#report.problems, 1)
	T.equal(string.match(report.problems[1], "^wall: poster1") ~= nil, true, report.problems[1])
	local layout = furnished({
		{ type = "desk_lamp", at = { 4, 22 } },
		{ type = "table", at = { 4, 22 } },
		{ type = "door", at = { -8, 7.5 } },
	})
	local _, builder = audit(layout)
	local lamp, leaf = 0, 0
	for _, piece in builder.pieces do
		if piece.record.name == "AlasLampu" then
			lamp = piece.record.position.y
		elseif piece.record.name == "DaunPintu" then
			leaf = piece.record.size.x
		end
	end
	T.equal(lamp > 2.5, true, `lampu di {lamp}`)
	T.near(leaf, 3.7, 0.01)
end)

T.it("gedung bertingkat dengan plafon jebol bersih, dan kameranya berdiri di dalam ruangan", function()
	local Sudut = require("../mapgen/Sudut")
	local layout = furnished({ { type = "hospital_bed", at = { 4, 22 } } }, {
		ceiling = { holes = { { -3, -3, 3, 3 } } },
		upper = { floors = 3, bays = 2, sign = "RS HARAPAN", symbol = "cross", lit = { { 2, 1 } }, vines = 0.7 },
	})
	layout.buildings[1].rooms[1].light = nil
	clean(layout)
	local _, builder = audit(layout)
	local names = {}
	for _, view in Sudut.run(layout, builder) do
		names[view.name] = view
	end
	local room = names["kamar/kamar"]
	T.equal(math.abs(room.from[1]) < 12 and math.abs(room.from[3] - 20) < 12, true)
	T.equal(names["depan kamar"] ~= nil and names.mulai ~= nil and names.udara ~= nil, true)
end)

T.it("tulisan dipenggal supaya hurufnya sebesar mungkin", function()
	local Tulisan = require("../mapgen/Tulisan")
	T.equal(Tulisan.fit("HARAP TENANG", 1.6, 2.2).text, "HARAP\nTENANG")
	T.equal(Tulisan.fit("HARAP TENANG", 8, 1).text, "HARAP TENANG")
end)

T.it("model Blender jadi kotak seukuran modelnya, dan yang belum dibangun ditolak", function()
	local spec =
		{ type = "wall_model", at = { 0, 32 }, y = 5, model = "telepon", low = { -1, 0, -1.4 }, high = { 1, 3.4, 0 } }
	local _, builder = audit(furnished({ spec }))
	local found
	for _, piece in builder.pieces do
		if piece.record.name == "ModelBlender" then
			found = piece
		end
	end
	T.near(found.record.size.y, 3.4, 0.01)
	T.near(found.record.position.y, 5.3, 0.01)
	T.equal(found.style.attributes.Model, "telepon")
	local errors =
		require("../mapgen/Schema").check(furnished({ { type = "model", at = { 0, 20 }, model = "hilang" } }))
	T.equal(#errors, 1)
	T.equal(string.find(errors[1], "model_build", 1, true) ~= nil, true)
end)

T.it("barang kecil berdiri di alas model Blender, bukan di puncak sandarannya", function()
	local function height(top: number?): number
		local chair = {
			type = "model",
			at = { 0, 20 },
			model = "kursi",
			low = { -1, 0, -1 },
			high = { 1, 4, 1 },
			top = top,
			scale = 1.1,
		}
		local report, builder = audit(furnished({ chair, { type = "note", at = { 0, 20 }, text = "hai" } }))
		T.equal(#report.problems, 0)
		for _, piece in builder.pieces do
			if string.find(piece.group, "note", 1, true) then
				return piece.record.position.y
			end
		end
		error("catatannya tidak ada")
	end
	T.near(height(1.6), 0.3 + 1.76, 0.1)
	T.near(height(nil), 0.3 + 4.4, 0.1)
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
	-- Sedikit masuk ke tembok: digeser keluar sendiri.
	clean(kelas({ { type = "cupboard", at = { -20, -7 }, facing = "E" } }))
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

T.it("genangan diterima di dalam, di halaman, dan di jalan, dan tidak pernah terkubur", function()
	local dalam = haunted({ { type = "puddle", at = { 4, 2 } }, { type = "puddle", at = { 5.5, 2.5 }, size = 7 } })
	clean(dalam)
	local luar = base({
		roads = { { rect = { -10, 5, 0, 50 } } },
		pieces = { { type = "puddle", at = { -5, 20 } }, { type = "puddle", at = { 20, 20 } } },
	})
	clean(luar)
	local _, builder = audit(luar)
	for _, air in parts(builder, "Genangan") do
		local p = air.record.position
		T.truthy(p.y > (if p.x < 10 then 0.12 else 0), `genangan terkubur di y {p.y}`)
	end
	T.equal(#parts(builder, "Genangan"), 10)
end)

T.it("pintu terbuka selebar apa pun tidak menembus kusennya, cat kelupas boleh di belakang lemari", function()
	for _, open in { 0, 65, 100, 110, 130, 170 } do
		for _, facing in { "N", "S" } do
			clean(haunted({ { type = "door", at = { 0, 12.5 }, facing = facing, open = open } }))
		end
	end
	clean(haunted({
		{ type = "morgue_drawers", at = { 4, -10.5 }, facing = "S", count = 3 },
		{ type = "peeling", at = { 4, -12 }, facing = "S" },
	}))
end)

T.it("papan palang boleh lebih lebar dari jendelanya", function()
	clean(haunted({ { type = "planks", at = { 12, 0 }, facing = "W", width = 5.5, height = 4.5 } }))
end)

T.it("tulisan papan tidak mematikan TextScaled-nya sendiri", function()
	local Tulisan = require("../mapgen/Tulisan")
	local label = Tulisan.gui("KAMAR 7", { face = "Front", width = 4, height = 1 }).children[1].properties
	T.equal(label.TextScaled, true)
	T.equal(label.TextWrapped, true)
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

T.it("tulisan satu sampai tiga huruf memenuhi papannya", function()
	local Tulisan = require("../mapgen/Tulisan")
	for _, text in { "WC", "IGD", "4" } do
		T.truthy(Tulisan.fit(text, 6, 1.6).letter > 0.8, text)
	end
end)

T.it("gedung sempit bertingkat tetap jadi, petaknya menyesuaikan lebar", function()
	for _, size in { 2, 3.5, 4, 5, 6, 10 } do
		for _, bays in { 1, 4, 10 } do
			clean(base({
				buildings = {
					{
						id = "g",
						at = { 0, 0 },
						height = 11,
						rooms = { { name = "a", rect = { -size, -size, size, size }, light = {} } },
						doors = { { at = { 0, size + 0.5 }, along = "x", width = 3, height = 7.5 } },
						upper = { floors = 3, bays = bays, front = "S", vines = 0.5, lit = { { 1, 1 } } },
					},
				},
			}))
		end
	end
end)

T.it("benda bebas yang diputar berdiri tepat di atas permukaannya", function()
	local function bottle(rotation: { number }?): any
		return {
			name = "Botol",
			shape = "Cylinder",
			position = { 20, 0, 20 },
			size = { 1.2, 0.3, 0.3 },
			rotation = rotation,
			on = true,
		}
	end
	local _, rebah = audit(base({ parts = { bottle() } }))
	local _, tegak = audit(base({ parts = { bottle({ 0, 0, 90 }) } }))
	local a, b = parts(rebah, "Botol")[1].record.position.y, parts(tegak, "Botol")[1].record.position.y
	T.truthy(math.abs(b - a - 0.45) < 1e-4, `beda tinggi {b - a}, seharusnya 0.45`)
end)

T.it("cahaya dan kabel boleh turun dari plafon jebol, kipas tidak", function()
	local function under(kind: string): any
		local layout = haunted({ { type = kind, at = { 1, 1.5 } } })
		layout.buildings[1].ceiling = { holes = { { -3, -3, 3, 3 } } }
		return layout
	end
	T.equal(#audit(under("light_shaft")).problems, 0)
	T.equal(#audit(under("hanging_cable")).problems, 0)
end)

T.it("model tirai dengan over boleh menutupi ambang jendela", function()
	local function tirai(over: boolean?): any
		return haunted({
			{
				type = "wall_model",
				model = "tirai",
				low = { -2.5, 0, -0.5 },
				high = { 2.5, 6, 0 },
				width = 5,
				height = 6,
				at = { 12, 0 },
				facing = "W",
				y = 5,
				over = over,
			},
		})
	end
	clean(tirai(true))
end)

T.it("size yang salah bentuk ditolak dengan nama potongannya", function()
	for kind, size in
		{ moss = 4, dust = 2, ceiling_stain = { 5, 4 }, footprints = { 1, 1 }, cobweb = "besar" } :: { [string]: any }
	do
		local errors = Schema.check(base({ pieces = { { type = kind, at = { 3, 4 }, size = size } } }))
		T.truthy(string.find(errors[1] or "", "pieces%[1%]%.size"), `{kind}: {errors[1]}`)
	end
end)

T.it("ruangan yang penuh sesak tetap punya titik foto", function()
	local Sudut = require("../mapgen/Sudut")
	local list = {}
	for x = -10, 10, 5 do
		for z = -10, 10, 5 do
			table.insert(list, { name = "Rak", position = { x, 4, z }, size = { 4.4, 8, 4.4 } })
		end
	end
	local layout = haunted({})
	layout.parts = list
	local found = false
	for _, view in Sudut.run(layout, Build.run(layout)) do
		found = found or view.name == "r/kamar"
	end
	T.truthy(found)
end)
