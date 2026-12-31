--!strict
--[[
	Pemindai skrip di dalam aset dari luar. Model gratis sering membawa pintu belakang;
	temuan "high" berarti aset tidak boleh masuk game sebelum skrip itu dibuang.
]]

export type Hit = { severity: string, rule: string, line: number, text: string, why: string }

local Scan = {}

local RULES: { { severity: string, rule: string, pattern: string, why: string } } = {
	{
		severity = "high",
		rule = "remote-require",
		pattern = "require%s*%(%s*%d%d%d%d%d+",
		why = "runs a module from the Roblox cloud that its owner can change at any time",
	},
	{ severity = "high", rule = "dynamic-code", pattern = "loadstring%s*%(", why = "executes text as code" },
	{ severity = "high", rule = "environment", pattern = "[gs]etfenv", why = "common way to hide what a script calls" },
	{
		severity = "high",
		rule = "char-decoding",
		pattern = "string%.char%s*%(%s*%d+%s*,%s*%d+%s*,%s*%d+%s*,%s*%d+",
		why = "builds hidden text from numbers",
	},
	{
		severity = "high",
		rule = "escaped-text",
		pattern = "\\%d%d%d?\\%d%d%d?\\%d%d%d?\\%d%d%d?\\%d%d%d?",
		why = "hidden text written as escapes",
	},
	{ severity = "medium", rule = "http", pattern = "HttpService", why = "can send game data outside Roblox" },
	{ severity = "medium", rule = "teleport", pattern = "TeleportService", why = "can move players to another game" },
	{
		severity = "medium",
		rule = "purchase",
		pattern = "Prompt%w*Purchase",
		why = "can sell someone else's products in your game",
	},
	{ severity = "medium", rule = "insert", pattern = "InsertService", why = "can load more assets at runtime" },
}

function Scan.source(source: string): { Hit }
	local hits: { Hit } = {}
	local number = 0
	for line in string.gmatch(source .. "\n", "(.-)\n") do
		number += 1
		for _, rule in RULES do
			if string.find(line, rule.pattern) then
				table.insert(hits, {
					severity = rule.severity,
					rule = rule.rule,
					line = number,
					text = string.sub((string.gsub(line, "^%s+", "")), 1, 160),
					why = rule.why,
				})
			end
		end
		-- Kode yang didorong jauh ke kanan supaya tak terlihat di editor.
		if string.find(line, string.rep("%s", 80) .. "%S") then
			table.insert(hits, {
				severity = "high",
				rule = "hidden-offscreen",
				line = number,
				text = string.sub((string.gsub(line, "%s%s+", " … ")), 1, 160),
				why = "code pushed far to the right so it is not seen in the editor",
			})
		end
	end
	return hits
end

return Scan
