local Config = require("../src/shared/Config")
local T = require("./harness")

T.it("petir tidak berkedip beruntun", function()
	T.truthy(Config.selaPetir[1] >= 1 and Config.selaPetir[2] > Config.selaPetir[1])
end)
