--!strict
-- Interface language with independent voice and caption overrides. English is written in the code.
-- The other language comes from Shared/Words (this game) and Shared/Kit/KitWords (the kit), both written by people who speak it.
--
-- Nothing else has to know about it: this follows every label, button and prompt, and puts the words of the chosen language in.
-- A label that must stay as it is gets the attribute KitKeep, on itself or on anything around it.

local LocalizationService = game:GetService("LocalizationService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local KitWords = require(ReplicatedStorage.Shared.Kit.KitWords)
local Settings = require("./Settings")
local Signal = require(ReplicatedStorage.Shared.Kit.Signal)
local WordRules = require(ReplicatedStorage.Shared.Kit.WordRules)
local Words = require(ReplicatedStorage.Shared.Words) :: { [string]: { [string]: string } }

local PARTS: { [string]: { string } } = { TextLabel = { "Text" }, TextButton = { "Text" }, TextBox = { "PlaceholderText" }, ProximityPrompt = { "ActionText", "ObjectText" } }
local KEEP = { KitPanel = true, Chat = true, BubbleChat = true } -- the owner panel is English, and what people say is theirs
local CODES = { en = "English", id = "Indonesian" } -- what Roblox calls them

local Language = {}
Language.changed = Signal.new() -- (name)
Language.missing = {} :: { [string]: boolean } -- lines that were shown in English because there are no words for them

-- Only a language in which this game can tell its whole story.
local options = { "English" }
local books: { [string]: WordRules.Book } = {}
for name, list in Words do
	if next(list) then
		table.insert(options, name)
		books[name] = WordRules.book({ KitWords[name] or {}, list })
	end
end
if #options == 1 and next(require(ReplicatedStorage.Shared.Dialogue) :: any) then
	table.insert(options, "Indonesian")
	books.Indonesian = WordRules.book({ KitWords.Indonesian })
end
Language.options = options

local function code(): string
	return string.sub(LocalizationService.RobloxLocaleId, 1, 2)
end

-- What this player most likely wants, from the language of their Roblox.
function Language.likely(): string
	local name = (CODES :: any)[code()]
	return if name and table.find(options, name) then name else "English"
end

function Language.now(): string
	local chosen = Settings.get("Language")
	return if table.find(options, chosen) then chosen else Language.likely()
end

-- Empty track preferences follow the interface.
function Language.track(setting: string): string
	local chosen = Settings.get(setting)
	return if table.find(options, chosen) then chosen else Language.now()
end

function Language.open(): boolean
	return #options > 1 and not table.find(options, Settings.get("Language"))
end

-- A line of English in the language of this player.
function Language.of(text: string, language: string?): string
	local book = books[language or Language.now()]
	if not book then
		return text
	end
	local words, found = WordRules.find(book, text)
	if not found and string.find(text, "%a%l%l") then
		Language.missing[text] = true
	end
	return words
end

---------------------------------------------------------------- following everything that can be read

type Seen = { source: string, shown: string }
type Watch = { seen: { [string]: Seen }, connections: { RBXScriptConnection } }
local watched: { [Instance]: Watch } = {}
local layers: { [Instance]: boolean } = {}

local function show(item: any, part: string, seen: Seen)
	local now = item[part]
	if now ~= seen.shown then
		seen.source = now -- the game wrote something new
	end
	local want = Language.of(seen.source)
	seen.shown = want
	if now ~= want then
		item[part] = want
	end
end

-- Roblox translates by machine for people whose language this game does not have. For the others it stays out of it.
local function byMachine(): boolean
	return Language.now() == "English" and (CODES :: any)[code()] == nil
end

local function kept(item: Instance): boolean
	local at: Instance? = item
	while at and at ~= workspace do
		if at:GetAttribute("KitKeep") or KEEP[at.Name] then
			return true
		end
		at = at.Parent
	end
	return false
end

local function follow(item: Instance)
	if item:IsA("LayerCollector") or item:IsA("ProximityPrompt") then
		layers[item] = true;
		(item :: any).AutoLocalize = item.Name ~= "KitCaptions" and byMachine()
	end
	local parts = PARTS[item.ClassName]
	if not parts or watched[item] or not item.Parent or kept(item) then
		return
	end
	local watch: Watch = { seen = {}, connections = {} }
	watched[item] = watch
	for _, part in parts do
		local seen: Seen = { source = (item :: any)[part], shown = (item :: any)[part] }
		watch.seen[part] = seen
		table.insert(watch.connections, item:GetPropertyChangedSignal(part):Connect(function()
			show(item, part, seen)
		end))
		show(item, part, seen)
	end
end

-- Gets its English back, so it can come in again somewhere else.
local function letGo(item: Instance)
	layers[item] = nil
	local watch = watched[item]
	if watch then
		watched[item] = nil
		for _, connection in watch.connections do
			connection:Disconnect()
		end
		for part, seen in watch.seen do
			if (item :: any)[part] == seen.shown then
				(item :: any)[part] = seen.source
			end
		end
	end
end

function Language.start()
	if #options < 2 then
		return -- a game in one language: Roblox translates it as always
	end
	for _, place in { Players.LocalPlayer:WaitForChild("PlayerGui"), workspace } :: { Instance } do
		place.DescendantAdded:Connect(follow)
		place.DescendantRemoving:Connect(letGo)
		for _, item in place:GetDescendants() do
			follow(item)
		end
	end
	local last = Language.now()
	Settings.use({ "Language" }, function()
		if Language.now() == last then
			return
		end
		last = Language.now()
		for item in layers do
			(item :: any).AutoLocalize = item.Name ~= "KitCaptions" and byMachine()
		end
		for item, watch in watched do
			for part, seen in watch.seen do
				show(item, part, seen)
			end
		end
		Language.changed:Fire(last)
	end)
end

return Language
