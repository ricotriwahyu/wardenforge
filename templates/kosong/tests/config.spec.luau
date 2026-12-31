local Config = require("../src/shared/Config")
local T = require("./harness")

T.it("jeda ronde masuk akal", function()
	T.truthy(Config.jedaRonde > 0)
end)
