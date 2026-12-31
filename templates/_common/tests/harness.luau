-- Kerangka tes kecil: describe/it bersarang satu tingkat, lapor semua kegagalan.
local Harness = { passed = 0, failed = {} :: { string } }

function Harness.it(name: string, body: () -> ())
	local ok, err = xpcall(body, function(e)
		return `{e}\n{debug.traceback(nil, 2)}`
	end)
	if ok then
		Harness.passed += 1
	else
		table.insert(Harness.failed, `{name}\n    {err}`)
	end
end

function Harness.equal(actual: any, expected: any, note: string?)
	if actual ~= expected then
		error(`{note or "nilai"}: harusnya {expected}, dapat {actual}`, 2)
	end
end

function Harness.near(actual: number, expected: number, tolerance: number, note: string?)
	if math.abs(actual - expected) > tolerance then
		error(`{note or "nilai"}: harusnya ~{expected}, dapat {actual}`, 2)
	end
end

function Harness.truthy(value: any, note: string?)
	if not value then
		error(note or "harusnya benar", 2)
	end
end

return Harness
