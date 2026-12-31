--!strict
--[[
	Plugin roblox-mcp: menjemput perintah dari server MCP di komputer ini (localhost)
	dan mengembalikan hasilnya. Studio akan sekali meminta izin untuk alamat itu.
]]

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

-- Saat playtest Studio menjalankan plugin ini lagi di sisi server dan klien permainan.
local mode = if RunService:IsEdit() then "Edit" elseif RunService:IsServer() then "Server" else "Client"

local Commands = require(script.Commands)

-- Klien tidak boleh memakai HTTP. Saat playtest, sisi server meneruskan permintaan lewat
-- penghubung ini; ia dibuat di dalam playtest, jadi tidak pernah ikut tersimpan di place.
local LINK = "__RobloxMcpPlaytest"
if mode == "Client" then
	local link = ReplicatedStorage:WaitForChild(LINK, 30)
	if link and link:IsA("RemoteFunction") then
		link.OnClientInvoke = function(args)
			local ok, result = pcall(Commands.text, args)
			return ok, result
		end
	end
	return
end
if mode == "Server" then
	local link = Instance.new("RemoteFunction")
	link.Name = LINK
	link.Archivable = false
	link.Parent = ReplicatedStorage
	Commands.clientText = function(args)
		local player = Players:GetPlayers()[1]
		if player == nil then
			error("the playtest has no player yet", 0)
		end
		local ok, result = link:InvokeClient(player, args)
		if not ok then
			error(result, 0)
		end
		return result
	end
end

local VERSION = "1.0.0"
-- Harus "localhost": Studio menolak 127.0.0.1 sebagai alamat privat walau dokumennya membolehkan.
local URL = "http://localhost:34910"
local HEADERS = { ["Content-Type"] = "application/json", ["X-Roblox-Mcp"] = "1" }
local RETRY = 3

local session = HttpService:GenerateGUID(false)
local enabled = plugin:GetSetting("enabled") ~= false
local alive = true
local connected = false
local lastProblem = ""

print(`[roblox-mcp] plugin {VERSION} loaded ({mode})`)

local button =
	plugin
		:CreateToolbar("Roblox MCP")
		:CreateButton("RobloxMcpToggle", "Connect this place to the roblox-mcp server on this computer", "", "MCP")
button.ClickableWhenViewportHidden = true
button:SetActive(enabled)
button.Click:Connect(function()
	enabled = not enabled
	plugin:SetSetting("enabled", enabled)
	button:SetActive(enabled)
	print(`[roblox-mcp] {if enabled then "on" else "off"}`)
end)
plugin.Unloading:Connect(function()
	alive = false
end)

local function post(path: string, value: any): any
	return HttpService:RequestAsync({
		Url = URL .. path,
		Method = "POST",
		Headers = HEADERS,
		Body = HttpService:JSONEncode(value),
	})
end

local function execute(message: any)
	local command = (Commands :: any)[message.command]
	local ok, result
	if command then
		ok, result = pcall(command, message.args or {})
	else
		ok, result = false, `this plugin does not know "{message.command}"; run plugin_install and restart Studio`
	end
	local answer = if ok
		then { id = message.id, ok = true, result = result }
		else { id = message.id, ok = false, error = tostring(result) }
	local sent, err = pcall(post, "/result", answer)
	if not sent then
		warn(`[roblox-mcp] could not send the result: {err}`)
	end
end

while alive do
	if not enabled then
		connected = false
		task.wait(0.5)
		continue
	end
	local ok, response = pcall(post, "/poll", {
		id = session,
		place = game.Name,
		mode = mode,
		placeId = game.PlaceId,
		version = VERSION,
	})
	if ok and (response.StatusCode == 200 or response.StatusCode == 204) then
		if not connected then
			connected = true
			print("[roblox-mcp] connected")
		end
		if response.StatusCode == 200 then
			local decoded, message = pcall(HttpService.JSONDecode, HttpService, response.Body)
			if decoded then
				execute(message)
			end
		end
	else
		connected = false
		-- Server yang belum jalan itu biasa; masalah lain (izin ditolak, port dipakai) harus terlihat.
		local problem = if ok then `HTTP {response.StatusCode}` else tostring(response)
		if problem ~= lastProblem then
			lastProblem = problem
			if not string.find(problem, "ConnectFail") and not string.find(problem, "NetFail") then
				warn(`[roblox-mcp] cannot reach {URL}: {problem}`)
			end
		end
		task.wait(RETRY)
	end
end
