-- Tests of the rules that need no engine. They run in Studio and with the plain luau program.
-- load(name) returns a module: "shared/Check" is src/shared/Shared/Kit/Check.
return function(load: (string) -> any): { { name: string, run: () -> () } }
	local tests = {}
	local function test(name: string, run: () -> ())
		table.insert(tests, { name = name, run = run })
	end
	local function same(a: any, b: any, what: string?)
		assert(a == b, `{what or "value"}: expected {b}, got {a}`)
	end

	local Check, KeyRules, Poses, SettingsSpec = load("shared/Check"), load("shared/KeyRules"), load("shared/Poses"), load("shared/SettingsSpec")
	local MoveRules, RateLimit, Receipts = load("server/MoveRules"), load("server/RateLimit"), load("server/Receipts")

	test("fake numbers are refused", function()
		local check = Check.integer(1, 10)
		for _, bad in { 0 / 0, math.huge, -math.huge, 0, 11, 1.5, "5", true, {} } :: { any } do
			same(check(bad), false, tostring(bad))
		end
		same(check(nil), false, "nil")
		same(check(10), true)
	end)

	test("strings, lists and the number of values are checked", function()
		same(Check.string(3)("abcd"), false)
		same(Check.string(9)("\xff\xfe"), false, "broken text")
		same(Check.oneOf({ "A", "B" })("C"), false)
		same(Check.oneOf({ "A" })(nil), false)
		local checks = { Check.boolean, Check.optional(Check.number(0, 1)) }
		same(Check.all(checks, 1, { true }), true)
		same(Check.all(checks, 3, { true, 1, "more" }), false, "too many")
		same(Check.all(checks, 0, {}), false, "too few")
	end)

	test("a flood is stopped, and a late bunch is not", function()
		local allow = RateLimit.new(5, 10)
		local player = {}
		local passed = 0
		for i = 1, 200 do -- 200 in one second
			passed += if allow(player, i / 200) then 1 else 0
		end
		assert(passed <= 16, `{passed} of 200 came through`)
		local honest, late = {}, 0
		allow(honest, 0)
		for _ = 1, 10 do -- two seconds of messages that arrive in the same moment
			late += if allow(honest, 2) then 1 else 0
		end
		same(late, 10, "late messages")
	end)

	-- Walks for a while and answers how often it was refused. holes: every so many seconds nothing arrives for `lost` seconds.
	local function walk(speed: number, limit: number, ping: number, lost: number, every: number): number
		local budget, refused = MoveRules.new(0), 0
		local shown, good, now = 0, 0, 0
		while now < 60 do
			now += 0.2
			if now % every >= lost then
				shown = now * speed
			end
			if MoveRules.spend(budget, shown - good, now, limit, ping) then
				good = shown
			else
				refused += 1
				good = shown -- so that one long jump counts once
			end
		end
		return refused
	end
	test("honest players are never refused, also on a bad connection", function()
		same(walk(16, 16, 0.02, 0, 10), 0, "good connection")
		same(walk(16, 16, 0.15, 0.6, 4), 0, "300 ms, holes of 0.6 s")
		same(walk(16, 16, 0.3, 1.4, 6), 0, "600 ms, holes of 1.4 s")
		same(walk(24, 24, 0.3, 1.4, 6), 0, "the same, running")
	end)
	test("speed and teleports are refused", function()
		assert(walk(32, 16, 0.05, 0, 10) > 100, "twice the speed")
		assert(walk(22, 16, 0.05, 0, 10) > 20, "a third faster")
		local budget = MoveRules.new(0)
		MoveRules.spend(budget, 0, 30, 16, 0.05) -- stood still for half a minute: no more saved up than the limit
		same(MoveRules.spend(budget, 100, 30.2, 16, 0.05), false, "teleport of 100 studs")
		same(MoveRules.spend(budget, 0 / 0, 31, 16, 0.05), false, "not a number")
		assert(MoveRules.most(16, 5) <= 70, "a claimed ping cannot buy more")
	end)
	test("reach grows a little with a slow connection, not without end", function()
		assert(MoveRules.reach(8, 16, 0) < 10)
		assert(MoveRules.reach(8, 16, 9) <= 16)
	end)

	test("one purchase is given once", function()
		local data, given = { coins = 0, purchases = {} }, 0
		local function grant(save)
			given += 1
			save.coins += 100
		end
		for _ = 1, 5 do
			same(Receipts.apply(data, "A", grant), true)
		end
		same(data.coins, 100)
		same(given, 1, "times given")
		Receipts.apply(data, "B", grant)
		same(data.coins, 200)
	end)
	test("a grant that fails leaves nothing behind", function()
		local data = { coins = 5, owned = {}, purchases = {} } :: any
		same((Receipts.apply(data, "A", function(save)
			save.coins += 100
			save.owned.Hat = true
			error("broken")
		end)), false)
		same(data.coins, 5)
		same(data.owned.Hat, nil)
		same(#data.purchases, 0)
		same((Receipts.apply(data, "B", function()
			coroutine.yield()
		end)), false, "a grant that waits")
	end)

	test("settings only take what they should", function()
		same(SettingsSpec.accepts("Music", 10), true)
		for _, bad in { 11, -1, 2.5, "3", 0 / 0 } :: { any } do
			same(SettingsSpec.accepts("Music", bad), false, tostring(bad))
		end
		same(SettingsSpec.accepts("Coins", 999), false)
		same(SettingsSpec.accepts(nil, 1), false)
		same(SettingsSpec.accepts("Keyboard", { Dash = "Q" }), true)
		same(SettingsSpec.accepts("Keyboard", { Dash = string.rep("Q", 30) }), false)
		local many = {}
		for i = 1, 100 do
			many[`A{i}`] = "Q"
		end
		same(SettingsSpec.accepts("Keyboard", many), false, "too many")
		same(SettingsSpec.accepts("Touch", { Dash = { x = 0.5, y = 0.5, s = 9 } }), false)
		local filled = SettingsSpec.fill({ Music = 99, HudStyle = "Simple" })
		same(filled.Music, 6, "a broken value falls back")
		same(filled.HudStyle, "Simple")
	end)

	local ACTIONS = { { name = "Dash", keyboard = "Q", gamepad = "ButtonX" }, { name = "Open", keyboard = "E", gamepad = "ButtonY" } }
	test("keys: reserved, taken, and wrong device", function()
		same((KeyRules.problem(ACTIONS, "Keyboard", {}, "Dash", "Escape") :: any).kind, "Reserved")
		same((KeyRules.problem(ACTIONS, "Keyboard", {}, "Dash", "E") :: any).by, "Open")
		same((KeyRules.problem(ACTIONS, "Keyboard", {}, "Dash", "ButtonX") :: any).kind, "Wrong")
		same(KeyRules.problem(ACTIONS, "Keyboard", {}, "Dash", "R"), nil)
		same(KeyRules.problem(ACTIONS, "Keyboard", { Open = "T" }, "Dash", "E"), nil, "a freed key")
	end)
	test("taking a key swaps, and the game's own keys are not saved", function()
		local binds = KeyRules.with(ACTIONS, "Keyboard", {}, "Dash", "E")
		same(binds.Dash, "E")
		same(binds.Open, "Q")
		binds = KeyRules.with(ACTIONS, "Keyboard", binds, "Dash", "Q")
		same(next(binds), nil, "back to the start")
	end)

	test("gestures start and end at rest, and use only R6 joints", function()
		for name, pose in Poses.list do
			local last = -1
			for _, step in pose.steps do
				assert(step.at > last, `{name}: steps out of order`)
				last = step.at
				for key in step do
					assert(key == "at" or key == "Lift" or table.find(Poses.JOINTS, key), `{name}: {key}`)
				end
			end
			for _, joint in Poses.JOINTS do
				local turn = Poses.at(pose, joint, if pose.hold then 0 else Poses.length(pose))
				if not pose.loop then
					same(math.abs(turn[1]) + math.abs(turn[2]) + math.abs(turn[3]), 0, `{name} {joint}`)
				end
			end
			for t = 0, 3, 0.05 do -- no joint may jump from one frame to the next
				for _, joint in Poses.JOINTS do
					local a, b = Poses.at(pose, joint, t), Poses.at(pose, joint, t + 1 / 60)
					assert(math.abs(a[1] - b[1]) < 40, `{name} {joint} jumps at {t}`)
				end
			end
		end
	end)

	test("a leap brings doubt, also in pieces, and walking does not", function()
		local function after(steps: { { number } }): number
			local budget, now = MoveRules.new(0), 5
			MoveRules.spend(budget, 0, now, 16, 0.05)
			for _, step in steps do
				now += step[1]
				MoveRules.spend(budget, step[2], now, 16, 0.05)
			end
			return MoveRules.doubt(budget, now, 16)
		end
		local walk = {}
		for i = 1, 50 do
			walk[i] = { 0.2, 3.2 }
		end
		same(after(walk), 0, "walking")
		same(after({ { 0.2, 6 } }), 0, "a push")
		assert(after({ { 0.2, 20 } }) > 0.5, "20 studs at once")
		assert(after({ { 0.2, 10 }, { 0.2, 10 } }) > 0.4, "20 studs in two pieces")
		same(after({ { 0.2, 20 }, { 1, 0 } }), 0, "a second later")
	end)

	test("leaping away after a touch is no walk", function()
		same(MoveRules.couldWalk(3.2, 0.2, 16), true, "walking on")
		same(MoveRules.couldWalk(9, 0.2, 16), true, "a late bunch")
		same(MoveRules.couldWalk(21, 0.6, 16), false, "21 studs away again")
	end)

	test("each player has their own limit, and it is not forgotten", function()
		local allow, a, b = RateLimit.new(1, 2), {}, {}
		allow(a, 0)
		allow(a, 0)
		same(allow(b, 0.1), true, "somebody else")
		same(allow(a, 0.2), false, "still empty after another player came")
		same(allow({}, 0.3), true, "a third")
		same(allow(a, 0.4), false, "and still")
	end)

	local Rules, Gifts = load("server/PanelRules"), load("server/PanelGifts")
	local NOW = 1_800_000_000

	test("panel: every action and page has a role, and roles go up", function()
		for action, role in Rules.ACTIONS do
			assert(Rules.RANK[role], action)
			same(Rules.may(nil, action), false, `nobody: {action}`)
			same(Rules.may("Visitor", action), false, `unknown role: {action}`)
			same(Rules.may("Owner", action), true, `Owner: {action}`)
			same(Rules.may("Moderator", action), role == "Moderator", `Moderator: {action}`)
			same(Rules.may("Admin", action), role ~= "Owner", `Admin: {action}`)
		end
		same(Rules.may("Owner", "Nonsense"), false)
		same(Rules.mayOpen("Admin", "Logs"), false)
		same(Rules.mayOpen("Moderator", "Players"), true)
	end)
	test("panel: nobody acts on the owner, an equal, or themselves", function()
		same(Rules.mayActOn(1, "Admin", 2, "Owner"), false)
		same(Rules.mayActOn(1, "Admin", 2, "Admin"), false)
		same(Rules.mayActOn(1, "Moderator", 2, "Moderator"), false)
		same(Rules.mayActOn(1, "Moderator", 2, "Admin"), false)
		same(Rules.mayActOn(1, "Admin", 1, nil), false)
		same(Rules.mayActOn(1, "Owner", 1, "Owner"), false)
		same(Rules.mayActOn(1, "Admin", 2, "Moderator"), true)
		same(Rules.mayActOn(1, "Moderator", 2, nil), true)
	end)
	test("panel: a role ends, and a frozen or removed member has none", function()
		local member = Rules.member("Admin", "A", NOW, NOW + 10)
		same(Rules.roleOf(member, NOW), "Admin")
		same(Rules.roleOf(member, NOW + 10), nil, "ended")
		same(Rules.spend(member, "Kick", NOW + 10), "NoRole")
		member.ends = nil
		member.frozen = { at = NOW, why = "" }
		same(Rules.spend(member, "Kick", NOW), "Frozen")
		same(Rules.roleOf(nil, NOW), nil)
		same(Rules.roleOf({ role = "Owner" }, NOW), nil, "nobody becomes owner through the team list")
	end)
	test("panel: too many punishments freeze the member, a quiet hour does not", function()
		local member = Rules.member("Moderator", "M", NOW)
		for i = 1, 10 do
			same(Rules.spend(member, "Kick", NOW + i), "Ok", `kick {i}`)
		end
		same(Rules.spend(member, "Kick", NOW + 11), "Limit")
		same(Rules.roleOf(member, NOW + 12), nil)
		same(Rules.spend(member, "Mute", NOW + 9999), "Frozen", "waiting does not help")
		local mixed, verdict = Rules.member("Moderator", "M", NOW), "Ok"
		for i = 1, 21 do
			verdict = Rules.spend(mixed, if i % 2 == 0 then "Kick" else "Mute", NOW + i)
		end
		same(verdict, "Limit", "mixing kinds does not help")
		local calm = Rules.member("Moderator", "M", NOW)
		for i = 1, 60 do
			same(Rules.spend(calm, "Kick", NOW + i * 600), "Ok")
		end
		same(Rules.spend(Rules.member("Moderator", "M", NOW), "Ban", NOW), "NoRole")
	end)
	test("panel: the daily gifts of an admin are limited, and begin again the next day", function()
		local member, limits = Rules.member("Admin", "A", NOW), { coins = 1000, items = 2 }
		same(Rules.spend(member, "Gift", NOW, { coins = 100, people = 9 }, limits), "Ok")
		same(Rules.spend(member, "Gift", NOW, { coins = 101, people = 1 }, limits), "Daily")
		same(Rules.spend(member, "Gift", NOW, { coins = 100, people = 1 }, limits), "Ok")
		same(Rules.spend(member, "Gift", NOW, { item = "Hat", people = 3 }, limits), "Daily")
		same(Rules.spend(member, "Gift", NOW + 86400, { coins = 1000, people = 1 }, limits), "Ok")
		same(member.frozen, nil)
		same(Rules.gaveOften(member, 5, NOW), false)
		same(Rules.gaveOften(member, 5, NOW + 1), false)
		same(Rules.gaveOften(member, 6, NOW + 2), false)
		same(Rules.gaveOften(member, 5, NOW + 3), true)
	end)

	test("a gift is given once, and taking it back never goes below zero", function()
		local data: any = { coins = 10, owned = { Cap = true } }
		same(Gifts.apply(data, "g", { coins = 100, item = "Hat" }, NOW), true)
		same(Gifts.apply(data, "g", { coins = 100, item = "Hat" }, NOW), false)
		same(data.coins, 110)
		data.coins = 30 -- the rest is spent
		same(Gifts.takeBack(data, "g", NOW), true)
		same(data.coins, 0)
		same(data.owned.Hat, nil)
		same(Gifts.takeBack(data, "g", NOW), false)
		Gifts.apply(data, "cap", { item = "Cap" }, NOW)
		Gifts.takeBack(data, "cap", NOW)
		same(data.owned.Cap, true, "what they had before the gift stays")
		same(Gifts.takeBack(data, "late", NOW), false)
		same(Gifts.apply(data, "late", { coins = 5 }, NOW), false, "a gift that was taken back before it came")
	end)
	test("sending a purchase again works once, and only for real purchases", function()
		local products = { Cone = function(data)
			data.cones += 1
		end }
		local data: any = { cones = 0, purchases = {} }
		Receipts.apply(data, "P1", Gifts.bought("Cone", "P1", products.Cone, NOW))
		same(data.cones, 1)
		same((Gifts.resend(data, "P1", products)), true)
		same((Gifts.resend(data, "P1", products)), false)
		same((Gifts.resend(data, "P2", products)), false)
		same(data.cones, 2)
	end)
	test("a restore keeps everything bought since then", function()
		local products = { Cone = function(data)
			data.cones += 1
		end }
		local old: any = { coins = 500, cones = 0, owned = {}, purchases = {}, settings = { a = 1 }, visits = 3, gifts = {} }
		Gifts.apply(old, "g", { coins = 50 }, NOW)
		local now = Receipts.copy(old)
		now.coins, now.visits, now.settings = 2, 9, { a = 2 }
		Receipts.apply(now, "P1", Gifts.bought("Cone", "P1", products.Cone, NOW))
		Gifts.takeBack(now, "g", NOW)
		local new = Gifts.restored(old, now, products)
		same(new.coins, 500, "550 with the gift, and the gift stays taken back")
		same(new.cones, 1)
		same(new.visits, 9)
		same(new.settings.a, 2)
		same(#new.bought, 1)
		same(old.cones, 0, "the old save is not changed")
		same(#Gifts.restored(new, new, products).bought, 1, "twice is the same")
		same((Gifts.resend(now, now.bought[#now.bought].id, products)), true)
		same(Gifts.restored(old, now, products).cones, 2, "what was sent again stays too")
	end)

	return tests
end
