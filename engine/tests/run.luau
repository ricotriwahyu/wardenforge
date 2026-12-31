-- lune run engine/tests/run [nama...]  -> tanpa argumen menjalankan semua *.spec.luau
local fs = require("@lune/fs")
local process = require("@lune/process")
local stdio = require("@lune/stdio")
local T = require("./harness")

local DIR = "engine/tests"
local wanted = process.args
for _, file in fs.readDir(DIR) do
	local name = string.match(file, "^(.+)%.spec%.luau$")
	if name and (#wanted == 0 or table.find(wanted, name)) then
		local before = T.passed;
		(require :: any)(`./{name}.spec`)
		print(`  {name}: {T.passed - before} lulus`)
	end
end
if #T.failed > 0 then
	for _, message in T.failed do
		stdio.ewrite(`\nGAGAL  {message}\n`)
	end
	print(`\n{T.passed} lulus, {#T.failed} GAGAL`)
	process.exit(1)
end
print(`{T.passed} tes lulus`)
