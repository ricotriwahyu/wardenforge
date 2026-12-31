--!strict
--[[
	Perbaikan otomatis untuk map impor. Hanya perubahan kecil yang aman:
	  duplikat -> salinan dibuang
	  z-fight  -> muka part yang lebih kecil ditarik masuk INSET stud
	  celah    -> part yang lebih kecil dipanjangkan sampai menempel
	Yang tidak bisa diperbaiki dilaporkan apa adanya, bukan disembunyikan.
]]

local Audit = require("./Audit")
local Solid = require("./Solid")

type PartRecord = Solid.PartRecord

export type Result = {
	records: { PartRecord },
	removed: { [number]: boolean },
	changed: { [number]: boolean },
	remaining: { Audit.Finding },
	rounds: number,
}

local INSET = 0.05
local MAX_ROUNDS = 10

local AXES: { [string]: { axis: string, sign: number } } = {
	["+X"] = { axis = "x", sign = 1 },
	["-X"] = { axis = "x", sign = -1 },
	["+Y"] = { axis = "y", sign = 1 },
	["-Y"] = { axis = "y", sign = -1 },
	["+Z"] = { axis = "z", sign = 1 },
	["-Z"] = { axis = "z", sign = -1 },
}

local Fix = {}

local function volume(r: PartRecord): number
	return r.size.x * r.size.y * r.size.z
end

-- Geser satu muka sejauh `amount` (positif = keluar). nil kalau muka itu tak bisa digeser aman.
local function moveFace(record: PartRecord, label: string, amount: number): PartRecord?
	local info = AXES[label]
	if not info or record.shape == "Ball" or record.shape == "Mesh" then
		return nil
	end
	-- Mengubah Y/Z wedge ikut mengubah kemiringannya, jadi hanya X yang boleh.
	if (record.shape == "Wedge" or record.shape == "CornerWedge") and info.axis ~= "x" then
		return nil
	end
	local direction = if info.axis == "x" then record.right elseif info.axis == "y" then record.up else record.back
	local s = record.size
	local grow = vector.create(
		if info.axis == "x" then amount else 0,
		if info.axis == "y" then amount else 0,
		if info.axis == "z" then amount else 0
	)
	local size = s + grow
	if size.x < 0.05 or size.y < 0.05 or size.z < 0.05 then
		return nil
	end
	local copy = table.clone(record)
	copy.size = size
	copy.position = record.position + direction * (info.sign * amount / 2)
	return copy
end

function Fix.run(source: { PartRecord }, options: Audit.Options?): Result
	local records = table.clone(source)
	local removed: { [number]: boolean } = {}
	local changed: { [number]: boolean } = {}
	-- Muka yang sudah ditarik masuk tidak boleh dipanjangkan lagi, supaya tidak bolak-balik.
	local inset: { [string]: boolean } = {}
	local remaining: { Audit.Finding } = {}
	local rounds = 0

	for round = 1, MAX_ROUNDS do
		rounds = round
		local live, map = {}, {}
		for i, record in records do
			if not removed[i] then
				table.insert(live, record)
				table.insert(map, i)
			end
		end
		remaining = Audit.run(live, options)
		local touched: { [number]: boolean } = {}
		local progress = false

		for _, finding in remaining do
			finding.a = map[finding.a]
			finding.b = if finding.b then map[finding.b] else nil
			local b = finding.b
			if not b or touched[finding.a] or touched[b] or removed[finding.a] or removed[b] then
				continue
			end
			if finding.kind == "duplikat" then
				removed[b] = true
				touched[b] = true
				progress = true
				continue
			end

			local faceA, faceB = finding.faceA :: string, finding.faceB :: string
			local order = { { finding.a, faceA }, { b, faceB } }
			if volume(records[b]) < volume(records[finding.a]) then
				order = { order[2], order[1] }
			end
			for _, target in order do
				local index, label = target[1] :: number, target[2] :: string
				local key = `{index}{label}`
				local amount = if finding.kind == "z-fight" then -INSET else finding.gap :: number
				if inset[key] then
					continue
				end
				local moved = moveFace(records[index], label, amount)
				if moved then
					records[index] = moved
					inset[key] = finding.kind == "z-fight"
					changed[index] = true
					touched[index] = true
					progress = true
					break
				end
			end
		end
		if not progress then
			break
		end
	end

	return { records = records, removed = removed, changed = changed, remaining = remaining, rounds = rounds }
end

return Fix
