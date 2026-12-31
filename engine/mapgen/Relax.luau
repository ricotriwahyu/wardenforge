--!strict
--[[
	Flora diletakkan acak, jadi dua helai daun bisa kebetulan nyaris sebidang.
	Helai yang bentrok diputar sedikit pada sumbu panjangnya. Hanya untuk part yang
	tidak bisa ditabrak: benda bangunan harus benar dari generatornya, bukan ditambal.
]]

local Audit = require("../geometry/Audit")
local Builder = require("./Builder")
local Solid = require("../geometry/Solid")

local ROUNDS = 6
local TWIST = math.rad(4)

local Relax = {}

function Relax.run(builder: Builder.Builder): number
	local records: { Solid.PartRecord } = table.create(#builder.pieces)
	for i, piece in builder.pieces do
		records[i] = piece.record
	end
	local twisted = 0
	for _ = 1, ROUNDS do
		local moved: { [number]: boolean } = {}
		for _, finding in Audit.run(records, { checkFloating = false }) do
			local other = finding.b
			if finding.kind ~= "z-fight" or other == nil or moved[finding.a] or moved[other] then
				continue
			end
			local index = if not records[other].canCollide then other else finding.a
			local record = records[index]
			if record.canCollide or record.shape ~= "Block" then
				continue
			end
			local right, up = record.right, record.up
			record.right = right * math.cos(TWIST) + up * math.sin(TWIST)
			record.up = up * math.cos(TWIST) - right * math.sin(TWIST)
			moved[index] = true
			twisted += 1
		end
		if next(moved) == nil then
			break
		end
	end
	return twisted
end

return Relax
