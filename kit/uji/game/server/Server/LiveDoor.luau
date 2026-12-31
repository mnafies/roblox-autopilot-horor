--!strict
-- Lets the tests ask their questions on real Roblox servers, where Studio cannot reach. A question comes in as a message on the
-- topic KitLiveTest, and the answer goes to the sorted map KitLiveAnswers. Only somebody with the keys of this experience can
-- send there. This belongs to the test game and is never part of the kit.
-- Question: { id, name, value?, who?, server? }, with a Vector3 written as { v = { x, y, z } }. Without server, every server answers.

local HttpService = game:GetService("HttpService")
local LogService = game:GetService("LogService")
local MemoryStoreService = game:GetService("MemoryStoreService")
local MessagingService = game:GetService("MessagingService")
local Players = game:GetService("Players")
local TeleportService = game:GetService("TeleportService")

local KEPT = 3600 -- seconds an answer stays
local PIECE = 24000 -- characters; one item of the map holds 32 KB

local LiveDoor = {}

local function read(value: any): any
	if type(value) ~= "table" then
		return value
	elseif value.v then
		return Vector3.new(value.v[1], value.v[2], value.v[3])
	end
	local new = {}
	for key, item in value do
		new[key] = read(item)
	end
	return new
end

-- JSON cannot hold everything that a question can answer.
local function write(value: any, depth: number): any
	if typeof(value) == "Vector3" then
		return { math.round(value.X * 10) / 10, math.round(value.Y * 10) / 10, math.round(value.Z * 10) / 10 }
	elseif type(value) == "table" and depth < 8 then
		local new = {}
		for key, item in value do
			new[if #value > 0 then key else tostring(key)] = write(item, depth + 1)
		end
		return new
	elseif type(value) == "number" and (value ~= value or math.abs(value) == math.huge) then
		return tostring(value)
	elseif type(value) == "string" or type(value) == "number" or type(value) == "boolean" then
		return value
	end
	return if value == nil then nil else tostring(value)
end

function LiveDoor.start(ask: { [string]: (Player, any) -> any })
	local problems: { string } = {}
	LogService.MessageOut:Connect(function(text, kind)
		if (kind == Enum.MessageType.MessageError or kind == Enum.MessageType.MessageWarning) and #problems < 60 then
			table.insert(problems, `{if kind == Enum.MessageType.MessageError then "error" else "warning"}: {string.sub(text, 1, 300)}`)
		end
	end)

	-- Who is here, and what went wrong since the start.
	function ask.server()
		local here = {}
		for _, player in Players:GetPlayers() do
			table.insert(here, { name = player.Name, id = player.UserId, ready = player:GetAttribute("Ready"), ping = math.round(player:GetNetworkPing() * 1000) })
		end
		return { job = game.JobId, version = game.PlaceVersion, private = game.PrivateServerId ~= "", players = here, problems = problems, age = math.round(workspace.DistributedGameTime) }
	end

	-- Takes one player to a server of their own, so that there are two.
	function ask.split(player)
		local options = Instance.new("TeleportOptions") :: any
		options.ReservedServerId = HttpService:GenerateGUID(false)
		TeleportService:TeleportAsync(game.PlaceId, { player }, options)
		return true
	end

	-- Back to a server that everybody can join, or to the one with this id.
	function ask.join(player, job)
		local options = Instance.new("TeleportOptions") :: any
		if job then
			options.ServerInstanceId = job
		else
			options.ForcePublicServer = true
		end
		TeleportService:TeleportAsync(game.PlaceId, { player }, options)
		return true
	end

	-- Whether this player may write in each channel. Roblox delivers only what a person types, so tests cannot send a message.
	function ask.mayChat(player)
		local channels = {}
		for _, source in game:GetService("TextChatService"):GetDescendants() do
			if source:IsA("TextSource") and source.UserId == player.UserId then
				channels[(source.Parent :: Instance).Name] = source.CanSend
			end
		end
		return channels
	end

	function ask.history(_, userId)
		local pages = Players:GetBanHistoryAsync(userId)
		return pages:GetCurrentPage()
	end

	local answers = MemoryStoreService:GetSortedMap("KitLiveAnswers")
	task.spawn(function()
		local worked, problem = pcall(function()
			MessagingService:SubscribeAsync("KitLiveTest", function(message)
				local question = message.Data
				if type(question) == "string" then
					question = HttpService:JSONDecode(question)
				end
				if question.server and string.sub(game.JobId, 1, #question.server) ~= question.server then
					return
				end
				local since = os.clock()
				local ok, answer = pcall(function()
					local player = if question.who then Players:FindFirstChild(question.who) :: Player else Players:GetPlayers()[1]
					return ask[question.name](player, read(question.value))
				end)
				local text = HttpService:JSONEncode({ ok = ok, answer = write(answer, 0), seconds = math.round((os.clock() - since) * 100) / 100, late = math.round((os.time() - message.Sent) * 10) / 10 })
				local job = if game.JobId == "" then "studio" else string.sub(game.JobId, 1, 8)
				for i = 1, math.ceil(#text / PIECE) do
					answers:SetAsync(`{question.id}_{job}_{i}`, string.sub(text, (i - 1) * PIECE + 1, i * PIECE), KEPT)
				end
			end)
		end)
		if not worked then
			warn(`The door for live tests stays closed: {problem}`)
		end
	end)
end

return LiveDoor
