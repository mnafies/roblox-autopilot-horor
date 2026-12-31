--!strict
-- The one door of the owner panel. Whatever a device sends, the server decides here, in this order: does this person have a
-- role, does the role allow this, are the values fine, may they act on this player, is there a reason, was it done already,
-- and are they still within their limits. Then it happens, and it is written down.
--
-- A tab is a module in Tabs that calls Panel.page and Panel.action. The device only draws what comes back.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Check = require(ReplicatedStorage.Shared.Kit.Check)
local Config = require(ReplicatedStorage.Shared.GameConfig) :: any
local Ids = require(ReplicatedStorage.Shared.Ids)
local Live = require(script.Parent.Parent.Live)
local Log = require(script.Parent.Log)
local PanelRules = require(script.Parent.Parent.PanelRules)
local People = require(script.Parent.People)
local perPlayer = require(script.Parent.Parent.PerPlayer)
local PlayerData = require(script.Parent.Parent.PlayerData)
local Remotes = require(script.Parent.Parent.Remotes)
local Store = require(script.Parent.Store)
local Suspicion = require(script.Parent.Parent.Suspicion)

local Panel = {}
Panel.config = (Config.panel or {}) :: { [string]: any }

export type Actor = { player: Player, id: number, name: string, role: string }
export type Button = { text: string, kind: string?, open: string?, arg: any, act: string?, args: { [string]: any }?, fields: { any }?, confirm: string?, tool: string? }
export type Page = { title: string, items: { any }, back: string?, backArg: any }
export type Action = {
	args: { [string]: Check.Check }?,
	target: boolean?, -- args.target is the user id of a player
	own: boolean?, -- the owner may also do this about themselves
	reason: boolean?, -- args.reason is one of Panel.REASONS
	light: boolean?, -- only looks at something: no limits and no log
	gift: ((args: any) -> PanelRules.Gift)?,
	run: (actor: Actor, args: any, once: string) -> (boolean, string, any?),
}

-- What a punishment can be for. The words in the middle go into the message that the player reads.
Panel.REASONS = {
	{ "Cheating", "Cheating" }, { "Mean", "Being mean to others" }, { "Spam", "Spamming" }, { "Blocking", "Blocking other players" }, { "Scam", "Tricking others out of items" },
}
Panel.APPEAL = Panel.config.appeal or "If this is a mistake, write to us on the page of this game."

local pages: { [string]: { tab: boolean, order: number, draw: (Actor, any) -> Page } } = {}
local actions: { [string]: Action } = {}
local remote: RemoteEvent
local view: Folder
local views: { [Player]: { gui: ScreenGui, role: string } } = {}
local anyTarget = Check.integer(-1e15, 1e15)

function Panel.reasonWords(reason: string): string
	for _, item in Panel.REASONS do
		if item[1] == reason then
			return item[2]
		end
	end
	return "Breaking a rule"
end

function Panel.reasonField(): any
	return { name = "reason", label = "Why?", kind = "choice", options = Panel.REASONS }
end

---------------------------------------------------------------- what the game can tell the panel

local roundOf: (Player) -> any = function()
	return nil
end
local proofOf: (Player) -> { string } = function()
	return {}
end

-- Which round a player is in, or nil. A member of the team cannot act on somebody in their own round.
function Panel.round(ask: (Player) -> any)
	roundOf = ask
end

-- A few lines about what just happened, stored next to a punishment.
function Panel.evidence(ask: (Player) -> { string })
	proofOf = ask
end

---------------------------------------------------------------- roles

function Panel.isOwner(userId: number): boolean
	return Ids.owner ~= 0 and userId == Ids.owner
end

-- The role for showing things. Actions of the team look at the store again.
function Panel.roleOf(userId: number): string?
	if Panel.isOwner(userId) then
		return "Owner"
	end
	return if Store.state.teamFrozen then nil else Store.knownRole(userId)
end

function Panel.page(name: string, options: { tab: boolean?, order: number? }, draw: (Actor, any) -> Page)
	assert(PanelRules.PAGES[name], `{name} is not in PanelRules.PAGES`)
	pages[name] = { tab = options.tab ~= false, order = options.order or 99, draw = draw }
end

function Panel.action(name: string, def: Action)
	assert(PanelRules.ACTIONS[name], `{name} is not in PanelRules.ACTIONS`)
	actions[name] = def
end

function Panel.actionNames(): { [string]: Action }
	return actions
end

-- The tabs this role can open, in order. The game can leave some out.
function Panel.tabsFor(role: string): { string }
	local list: { string } = {}
	for name, page in pages do
		if page.tab and PanelRules.mayOpen(role, name) and not table.find(Panel.config.hide or {}, name) then
			table.insert(list, name)
		end
	end
	table.sort(list, function(a, b)
		return pages[a].order < pages[b].order
	end)
	return list
end

---------------------------------------------------------------- doing something

local answers: { [string]: { at: number, done: boolean, ok: boolean, text: string, extra: any } } = {} -- so that pressing twice does it once

local WORDS = {
	NoRole = "You are not in the team any more",
	Frozen = "Your access is paused until the owner has looked at it",
	Limit = "That was more than your role may do in one hour. Your access is paused, and the owner knows",
	Daily = "That is more than you may give away in one day",
}
Panel.adminLimits = { coins = Panel.config.adminCoins or 1000, items = Panel.config.adminItems or 10 }

local function proof(userId: number): { string }?
	local target = Players:GetPlayerByUserId(userId)
	if not target then
		return nil
	end
	local lines = {}
	local root = target.Character and target.Character.PrimaryPart
	if root then
		table.insert(lines, `At {math.round(root.Position.X)}, {math.round(root.Position.Y)}, {math.round(root.Position.Z)}`)
	end
	table.insert(lines, `Ping {math.round(target:GetNetworkPing() * 1000)} ms, suspicion {math.floor(Suspicion.score(target) * 10) / 10}`)
	local signs = Suspicion.signs(target)
	for i = math.max(1, #signs - 4), #signs do
		table.insert(lines, `{signs[i].kind}: {signs[i].detail}`)
	end
	local worked, more = pcall(proofOf, target)
	if worked and type(more) == "table" then
		for i = 1, math.min(#more, 10) do
			table.insert(lines, string.sub(tostring(more[i]), 1, 120))
		end
	end
	return lines
end

-- Why this member may not do this to this player, or nil.
local function whyNot(actor: Actor, def: Action, target: number, targetRole: string?): string?
	if target == actor.id then
		return if def.own and actor.role == "Owner" then nil else "You cannot do this to yourself"
	elseif not PanelRules.mayActOn(actor.id, actor.role, target, targetRole) then
		return `You cannot do this to {if targetRole == "Owner" then "the owner" else "another member of the team"}`
	end
	return nil
end

local function perform(actor: Actor, name: string, args: any, once: string): (boolean, string, any?)
	local def = actions[name]
	local target: number? = if def and def.target and type(args.target) == "number" then args.target else nil
	local line = {
		by = actor.id, byName = actor.name, role = actor.role, action = name, ok = false, target = target, targetName = nil :: string?,
		reason = nil :: string?, detail = nil :: string?, proof = nil :: { string }?,
	}
	local function refuse(text: string): (boolean, string)
		line.detail = `Refused: {text}`
		if target then
			line.targetName = People.nameAsync(target)
		end
		Log.add(line)
		return false, text
	end
	if not def or not PanelRules.may(actor.role, name) then
		Suspicion.add(actor.player, "PanelNotAllowed", 1, name)
		line.action = string.sub(name, 1, 30)
		return refuse("Your role does not allow this")
	end

	local wanted: { [string]: Check.Check } = table.clone(def.args or {})
	if def.target then
		wanted.target = anyTarget
	end
	if def.reason then
		wanted.reason = function(value)
			for _, item in Panel.REASONS do
				if item[1] == value then
					return true
				end
			end
			return false
		end
	end
	for key in args do
		if not wanted[key] then
			return refuse("Something in this request is wrong")
		end
	end
	for key, check in wanted do
		if not check(args[key]) then
			return refuse(if key == "reason" then "Choose a reason first" else "Something in this request is missing or wrong")
		end
	end
	if target then
		local targetRole = if Panel.isOwner(target) then "Owner" else nil
		if not targetRole and actor.role ~= "Owner" then
			targetRole = PanelRules.roleOf(Store.memberAsync(target), os.time())
		end
		local problem = whyNot(actor, def, target, targetRole)
		if problem then
			return refuse(problem)
		end
		local other = Players:GetPlayerByUserId(target)
		if actor.role ~= "Owner" and other then
			local round = roundOf(actor.player)
			if round ~= nil and round == roundOf(other) then
				return refuse("You are playing against this player. Ask somebody else from the team")
			end
		end
	end

	if actor.role ~= "Owner" and not def.light then
		if Store.stateAsync().teamFrozen then
			return refuse("The owner has paused the team")
		end
		local verdict = "NoRole"
		local gift = if def.gift then def.gift(args) else nil
		local worked, member = Store.changeMemberAsync(actor.id, function(old)
			if not old then
				verdict = "NoRole"
				return nil
			end
			verdict = PanelRules.spend(old, name, os.time(), gift, Panel.adminLimits)
			return old
		end)
		if not worked then
			return refuse("Roblox did not answer, so nothing was done. Try again")
		elseif verdict == "Limit" then
			Store.alert("Frozen", `{actor.name} ({actor.role}) was paused: {member.frozen.why}`, actor.id)
		end
		if verdict ~= "Ok" then
			if verdict ~= "Daily" then
				task.spawn(Store.listMemberAsync, actor.id, member)
			end
			return refuse(WORDS[verdict])
		end
	end

	if def.reason and target then
		line.proof = proof(target) -- before they are gone
	end
	local worked, ok, text, extra = pcall(def.run, actor, args, once)
	if not worked then
		warn(`Owner panel, {name}: {ok}`)
		ok, text, extra = false, "Something went wrong. Look at the log of the server", nil
	end
	if not def.light then
		line.ok, line.detail, line.reason = ok, text, args.reason
		local about = target or (type(extra) == "table" and extra.about) or nil
		if about then
			line.target, line.targetName = about, People.nameAsync(about)
		end
		Log.add(line)
	end
	return ok, text, extra
end

-- Everything a device can ask for ends here. once: a name for this press of a button.
function Panel.run(player: Player, name: string, args: any, once: string): (boolean, string, any?)
	local role = Panel.roleOf(player.UserId)
	if not role then
		Suspicion.add(player, "PanelWithoutRole", 3, string.sub(name, 1, 30))
		return false, "Only for the team"
	end
	local key = `{player.UserId} {once}`
	local before = answers[key]
	if before then -- the same press again: it hears the same answer
		local since = os.clock()
		while not before.done and os.clock() - since < 60 do
			task.wait(0.1)
		end
		return before.ok, before.text, before.extra
	end
	local now = os.clock()
	for old, answer in answers do
		if now - answer.at > 600 then
			answers[old] = nil
		end
	end
	local mine = { at = now, done = false, ok = false, text = "", extra = nil :: any }
	answers[key] = mine
	mine.ok, mine.text, mine.extra = perform({ player = player, id = player.UserId, name = player.Name, role = role }, name, args, once)
	mine.done = true
	return mine.ok, mine.text, mine.extra
end

-- A button that would always be refused is not shown. The action itself is still checked when it comes.
local function fits(actor: Actor, button: Button): boolean
	local def = if button.act then actions[button.act] else nil
	if not button.act then
		return true
	elseif not def or not PanelRules.may(actor.role, button.act) then
		return false
	end
	local target = button.args and button.args.target
	return not def.target or type(target) ~= "number" or whyNot(actor, def, target, if Panel.isOwner(target) then "Owner" else Store.knownRole(target)) == nil
end

local function fitting(actor: Actor, items: { any }): { any }
	local list = {}
	for _, item in items do
		if item.buttons then
			local buttons = {}
			for _, button in item.buttons do
				if fits(actor, button) then
					table.insert(buttons, button)
				end
			end
			item.buttons = buttons
		end
		local empty = item.type == "buttons" and #item.buttons == 0
		if not empty and (not item.button or fits(actor, item.button)) then
			table.insert(list, item)
		end
	end
	return list
end

function Panel.open(player: Player, name: string, arg: any): (boolean, string, Page?)
	local role = Panel.roleOf(player.UserId)
	if not role then
		Suspicion.add(player, "PanelWithoutRole", 3, string.sub(name, 1, 30))
		return false, "Only for the team", nil
	end
	local page = pages[name]
	if not page or not PanelRules.mayOpen(role, name) then
		Suspicion.add(player, "PanelNotAllowed", 1, string.sub(name, 1, 30))
		return false, "Your role does not allow this", nil
	end
	local actor = { player = player, id = player.UserId, name = player.Name, role = role }
	local worked, drawn = pcall(function()
		local new = page.draw(actor, arg)
		new.items = fitting(actor, new.items)
		return new
	end)
	if not worked then
		warn(`Owner panel, page {name}: {drawn}`)
		return false, "This page could not be opened. Try again", nil
	end
	return true, "", drawn
end

-- Remembers what a member did to these players, so the owner can undo it.
function Panel.remember(actor: Actor, kind: string, targets: { number }, id: string)
	if actor.role ~= "Owner" then
		local names = {}
		for i, target in targets do
			names[i] = People.nameAsync(target)
		end
		Store.changeMemberAsync(actor.id, function(member)
			if member then
				for i, target in targets do
					PanelRules.remember(member, { id = id, kind = kind, target = target, name = names[i], at = os.time() })
				end
			end
			return member
		end)
	end
end

-- Buttons the owner can put on the first page.
Panel.pins = {} :: { [string]: Button }
Panel.unseen = perPlayer() :: { [Player]: boolean } -- members who are invisible now

---------------------------------------------------------------- the view, only on devices of the team

local function badge(player: Player)
	local head = player.Character and player.Character:FindFirstChild("Head")
	if not head then
		return
	end
	local old = head:FindFirstChild("KitBadge")
	local role = Panel.roleOf(player.UserId)
	local shown = ((role == "Owner" and not Store.state.quiet) or role == "Admin") and not Panel.unseen[player]
	if old and (not shown or old:GetAttribute("Role") ~= role) then
		old:Destroy()
		old = nil
	end
	if shown and not old then
		-- Made by the server: a device that makes its own is the only one that sees it.
		local gui = Instance.new("BillboardGui")
		gui.Name, gui.Size, gui.StudsOffset, gui.MaxDistance = "KitBadge", UDim2.fromScale(4, 0.9), Vector3.new(0, 2.6, 0), 80
		gui:SetAttribute("Role", role)
		local label = Instance.new("TextLabel")
		label.Size, label.BackgroundTransparency, label.TextScaled, label.Font = UDim2.fromScale(1, 1), 1, true, Enum.Font.BuilderSansBold
		label.Text = if role == "Owner" then "★ Owner" else "Admin"
		label.TextColor3 = if role == "Owner" then Color3.fromRGB(255, 214, 80) else Color3.fromRGB(150, 205, 255)
		label.TextStrokeTransparency = 0.3
		label.Parent = gui
		gui.Parent = head
	end
end

-- Gives the panel to who should have it, and takes it from who should not.
function Panel.refresh(player: Player)
	local role = Panel.roleOf(player.UserId)
	local mine = views[player]
	if mine and mine.role ~= role then
		mine.gui:Destroy()
		views[player] = nil
		mine = nil
	end
	if role and not mine then
		local place = player:FindFirstChildOfClass("PlayerGui")
		if place then
			local gui = Instance.new("ScreenGui")
			gui.Name, gui.ResetOnSpawn, gui.DisplayOrder = "KitPanel", false, 110
			gui.ZIndexBehavior, gui.ScreenInsets = Enum.ZIndexBehavior.Sibling, Enum.ScreenInsets.DeviceSafeInsets
			gui:SetAttribute("Role", role)
			for _, item in view:GetChildren() do
				item:Clone().Parent = gui
			end
			gui.Parent = place
			views[player] = { gui = gui, role = role }
		end
	end
	badge(player)
end

function Panel.refreshAll()
	for _, player in Players:GetPlayers() do
		Panel.refresh(player)
	end
end

-- Tells the panels of everybody with this role something, and lets them draw their page again.
function Panel.push(role: string, text: string)
	for player, mine in views do
		if mine.role == role then
			remote:FireClient(player, "Push", true, text)
		end
	end
end

local function watch(player: Player)
	player.CharacterAdded:Connect(function(character)
		character:WaitForChild("Head", 10)
		badge(player)
	end)
	player:WaitForChild("PlayerGui", 30)
	Panel.refresh(player)
end

function Panel.start()
	view = script.Parent:WaitForChild("View") :: Folder
	remote = Remotes.on("Panel", {
		rate = 4, burst = 16,
		args = { Check.oneOf({ "Open", "Act" }), Check.string(30), function(value)
			return type(value) == "table"
		end, Check.string(40) },
	}, function(player, kind, name, args, once)
		if kind == "Act" then
			local ok, text, extra = Panel.run(player, name, args, once)
			remote:FireClient(player, once, ok, text, extra)
		else
			local arg = args.arg
			if type(arg) ~= "string" and type(arg) ~= "number" then
				arg = nil
			end
			local ok, text, page = Panel.open(player, name, arg)
			local role = Panel.roleOf(player.UserId)
			remote:FireClient(player, once, ok, text, page, if role then Panel.tabsFor(role) else nil)
		end
	end)
	Log.start()
	People.start()
	Store.changed:Connect(function()
		Live.set(Store.state.off, Store.state.emergency == true)
		Panel.refreshAll()
	end)
	Store.start()
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		task.spawn(watch, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		views[player] = nil
	end)
	PlayerData.alsoErase("PanelPeople", People.eraseAsync)
	PlayerData.alsoErase("PanelTeamAndLog", function(userId) -- in this order: the log knows the names
		local all, names, touched = Log.tracesAsync(userId)
		names[People.nameAsync(userId)] = true
		for other in touched do
			all = People.forgetAsync(other, userId) and all
		end
		all = Store.eraseAsync(userId, names) and all
		return Log.eraseAsync(userId, names) and all
	end)
	for _, tab in script.Parent:WaitForChild("Tabs"):GetChildren() do
		local start = (require :: any)(tab)
		if type(start) == "table" and start.start then
			task.spawn(start.start)
		end
	end
end

return Panel
