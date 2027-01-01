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
	local TouchPlaces = load("shared/TouchPlaces")
	local MoveRules, RateLimit, Receipts = load("server/MoveRules"), load("server/RateLimit"), load("server/Receipts")

	test("independent dialogue tracks and legacy saves", function()
		local legacy = SettingsSpec.fill({ Language = "Indonesian" })
		same(legacy.VoiceLanguage, "")
		same(legacy.SubtitleLanguage, "")
		local saved = SettingsSpec.fill({ VoiceLanguage = "English", SubtitleLanguage = "Indonesian" })
		same(saved.VoiceLanguage, "English")
		same(saved.SubtitleLanguage, "Indonesian")
		same(SettingsSpec.accepts("VoiceLanguage", 42), false)
		same(SettingsSpec.accepts("SubtitleLanguage", "other"), false)
	end)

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

	test("gestures start and end at rest, and use only joints of R15", function()
		for name, pose in Poses.list do
			local last = -1
			for _, step in pose.steps do
				assert(step.at > last, `{name}: steps out of order`)
				last = step.at
				for key in step do
					assert(key == "at" or key == "Lift" or Poses.PARTS[key], `{name}: {key}`)
				end
			end
			for joint in Poses.PARTS do
				local turn = Poses.at(pose, joint, if pose.hold then 0 else Poses.length(pose))
				if not pose.loop then
					same(math.abs(turn[1]) + math.abs(turn[2]) + math.abs(turn[3]), 0, `{name} {joint}`)
				end
			end
			for t = 0, 3, 0.05 do -- no joint may jump from one frame to the next
				for joint in Poses.PARTS do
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

	---------------------------------------------------------------- the story

	local StoryRules = load("shared/StoryRules")
	local MonsterRules, SenseRules, TensionRules = load("server/Story/MonsterRules"), load("server/Story/SenseRules"), load("server/Story/TensionRules")
	local CHAPTERS = { { name = "One", points = { "Start", "Attic" } }, { name = "Two", points = { "Yard", "Well" } }, { name = "Three", points = { "Road" } } }
	local function v(x: number, z: number): any
		return vector.create(x, 0, z)
	end

	test("progress only goes forward", function()
		local story = StoryRules.new()
		same(StoryRules.reach(story, CHAPTERS, { chapter = 2, point = "Well" }), true)
		same(StoryRules.reach(story, CHAPTERS, { chapter = 1, point = "Attic" }), false, "an earlier chapter")
		same(StoryRules.reach(story, CHAPTERS, { chapter = 9, point = "Start" }), false, "a chapter that is not there")
		StoryRules.finish(story, CHAPTERS, 1)
		same(story.at.point, "Well", "place after playing chapter 1 again")
		StoryRules.finish(story, CHAPTERS, 3)
		same(story.open["3"], true)
	end)

	test("a group plays what one of them has open, and whoever finishes it owns it", function()
		local new, old = StoryRules.new(), StoryRules.new()
		StoryRules.reach(old, CHAPTERS, { chapter = 2, point = "Well" })
		same(StoryRules.isOpen({ new }, 2), false)
		same(StoryRules.isOpen({ new, old }, 2), true)
		same(StoryRules.resume({ new, old }, CHAPTERS).point, "Well")
		same(StoryRules.resume({ new }, CHAPTERS, 3).chapter, 1, "a chapter nobody has")
		same(StoryRules.resume({ new, old }, CHAPTERS, 1).point, "Start", "an earlier chapter from its beginning")
		StoryRules.finish(new, CHAPTERS, 2)
		same(new.open["2"] and new.open["3"], true)
	end)

	test("most of the group is more than half", function()
		for players, needed in { 1, 2, 2, 3 } do
			same(StoryRules.most(players), needed, `{players} players`)
		end
	end)

	test("walls take away sound, and the dark and a crouch take away sight", function()
		assert(SenseRules.hears(45, 30, 0) > 0 and SenseRules.hears(45, 30, 1) == 0)
		local eyes = SenseRules.EYES
		same(SenseRules.sees(eyes, 20, 90, 1, false, false), 0, "behind it")
		assert(SenseRules.sees(eyes, 5, 170, 1, false, false) > 0, "very close, also from behind")
		same(SenseRules.sees(eyes, 20, 0, 0, true, false), 0, "behind a wall")
		assert(SenseRules.sees(eyes, 60, 0, 1, true, false) > 0 and SenseRules.sees(eyes, 60, 0, 1, false, false) == 0, "a lamp is seen from further away")
		assert(SenseRules.sees(eyes, 40, 0, 1, false, true) == 0, "low")
	end)

	-- Plays a monster for a while. at answers what it can notice at a moment. Returns the brain and everything it did.
	local FREE = { kind = "Free" }
	local function play(seconds: number, at: (number) -> any, order: any?, brain: any?): (any, { any })
		local mind, did, here = brain or MonsterRules.new(), {}, v(0, 0)
		for i = 0, seconds * 10 do
			local now = i / 10
			local answer = MonsterRules.step(mind, at(now), if order then order(now) else FREE, here, now, 0.1, MonsterRules.TUNE)
			if answer.goal then -- walks 10 studs a second
				local way = (answer.goal :: any) - here
				local far = vector.magnitude(way)
				here = if far <= 1 then answer.goal else here + way * (1 / far)
			end
			table.insert(did, { now = now, mood = mind.mood, goal = answer.goal, strike = answer.strike, change = answer.change })
		end
		return mind, did
	end

	test("it goes where it heard something, not where the player is", function()
		local _, did = play(6, function(now)
			return if now < 0.05 then { heard = { at = v(30, 0), part = 0.6, kind = "Door" } } else {} -- the player walks on, unheard
		end)
		for _, moment in did do
			if moment.mood == "Suspicious" then
				same(moment.goal, v(30, 0), "goal")
			end
		end
		same(did[#did].mood, "Search", "found nothing and looks around")
	end)

	test("no strike before the warning is over, and none without sight", function()
		local began, struck = nil, nil
		local _, did = play(12, function(now)
			return if now < 3 or now > 6 then { seen = { who = "A", at = v(20, 0), sure = 0.8 } } else {}
		end)
		for _, moment in did do
			began = began or (moment.mood == "Chase" and moment.now)
			if moment.strike then
				struck = struck or moment.now
				assert(moment.now < 3 or moment.now > 6, "struck somebody it did not see")
			end
		end
		assert(began and struck and struck - began >= 2.5, `warning of {(struck or 0) - (began or 0)} seconds`)
	end)

	test("a chase that loses its player turns into a search, and the search ends", function()
		local _, did = play(60, function(now)
			return if now < 4 then { seen = { who = "A", at = v(20 + now * 5, 0), sure = 1 } } else {}
		end)
		local moods, last = {}, ""
		for _, moment in did do
			if moment.mood ~= last then
				last = moment.mood
				table.insert(moods, last)
			end
			if moment.mood == "Search" and moment.goal then
				assert(vector.magnitude((moment.goal :: any) - v(40, 0)) <= 19, "it searches around the last place it knew")
			end
		end
		same(table.concat(moods, " "), "Far Suspicious Chase Search Far")
	end)

	test("it stays away after it caught somebody, whatever it could notice", function()
		local brain = MonsterRules.new()
		MonsterRules.sendAway(brain, 0, 10, "caught somebody")
		local _, did = play(20, function()
			return { seen = { who = "A", at = v(8, 0), sure = 1 }, heard = { at = v(8, 0), part = 1, kind = "Walk" } }
		end, function()
			return { kind = "Come", at = v(0, 0), radius = 40 }
		end, brain)
		for _, moment in did do
			assert(moment.now >= 10 or moment.mood == "Far" and not moment.goal, `did something after {moment.now} seconds`)
		end
	end)

	test("sent away, it does not turn around for every sound", function()
		local _, did = play(12, function(now)
			return { heard = { at = v(20, 0), part = 0.9, kind = "Run" }, seen = if now > 4 and now < 5 then { who = "A", at = v(30, 0), sure = 0.4 } else nil }
		end, function()
			return { kind = "Leave" }
		end)
		for _, moment in did do
			same(moment.mood, "Far", `mood after {moment.now} seconds`)
		end
	end)

	test("it only ever gets gentler: alone, in Story Mode, and after three failed tries", function()
		local usual = MonsterRules.TUNE
		for name, value in usual do
			same(MonsterRules.tune(usual, false, false, 0)[name], value, `{name} for a group in the usual mode`)
			same(MonsterRules.tune(usual, false, false, 2)[name], value, `{name} after two tries`)
		end
		for _, case in { { true, false, 0 }, { false, true, 0 }, { false, false, 3 }, { true, true, 9 } } :: { { any } } do
			local tune = MonsterRules.tune(usual, case[1], case[2], case[3])
			assert(tune.tell > usual.tell and tune.rest > usual.rest, "a shorter sign or rest")
			assert(tune.lose <= usual.lose and tune.search <= usual.search and tune.chase <= usual.chase, "a longer chase")
		end
	end)

	test("it does not wait right at a place where players have to come", function()
		local need = { v(0, 0), v(100, 0) }
		same(MonsterRules.keepOff(v(50, 0), need, 14), v(50, 0), "far enough already")
		same(MonsterRules.keepOff(v(4, 0), need, 14), v(14, 0), "moved away on its own side")
		same(vector.magnitude(MonsterRules.keepOff(v(0, 0), need, 14)), 14, "right on it")
	end)

	test("fear comes in waves, and relief lasts until everybody is calm", function()
		local state, pressure, phases = TensionRules.new(0), 0, {}
		for i = 1, 4000 do
			local now = i / 10
			pressure = TensionRules.fade(pressure, 0.1)
			if state.phase == "Build" and now - state.since > 30 then
				pressure = math.min(1, pressure + 0.05)
			end
			if TensionRules.step(state, pressure, now, 1, TensionRules.TUNE) then
				table.insert(phases, state.phase)
				if state.phase == "Quiet" then
					assert(pressure < 0.5, "quiet while somebody is still under pressure")
				end
			end
		end
		same(table.concat(phases, " ", 1, 5), "Build Peak Relief Quiet Build")
	end)

	test("touch buttons never cover each other, the jump button or the edge", function()
		for _, screen in { { 640, 262 }, { 705, 280 }, { 844, 330 }, { 390, 700 }, { 1180, 760 } } do
			local w, h = screen[1], screen[2]
			local small = math.min(w, h) <= 500
			for _, scale in { 0.8, 1, 1.3 } do
				for _, left in { false, true } do
					local base = (if small then 58 else 72) * scale
					local sizes = { base * 1.25, base, base, base, base }
					local spots = TouchPlaces.of(w, h, sizes, (if small then 88 else 122) * math.max(1, scale), small, left)
					local where = `{w}x{h} scale {scale} left {left}`
					for i, a in spots do
						local half = sizes[i] / 2
						assert(a.x >= half and a.x <= w - half and a.y >= half and a.y <= h - half, `{where}: button {i} leaves the screen`)
						if not left then
							local jump = if small then { x = w - 60, y = h - 55 } else { x = w - 110, y = h - 150 }
							assert(math.sqrt((a.x - jump.x) ^ 2 + (a.y - jump.y) ^ 2) > half + (if small then 35 else 60) - 11, `{where}: button {i} covers the jump button`)
						end
						for j = 1, i - 1 do
							assert(math.sqrt((a.x - spots[j].x) ^ 2 + (a.y - spots[j].y) ^ 2) >= half + sizes[j] / 2, `{where}: {j} and {i} cover each other`)
						end
					end
				end
			end
		end
	end)

	test("the director never names the place of a player", function()
		for i = 1, 200 do
			local at = v(i * 7.3 - 400, i * 3.1 - 200)
			same(TensionRules.area(at, 48), TensionRules.area(TensionRules.area(at, 48), 48), "the grid")
			assert(TensionRules.area(at, 48) ~= at)
		end
	end)

	---------------------------------------------------------------- groups in the lobby

	local GroupRules = load("shared/GroupRules")
	local PARTS = { { name = "One", points = { "Door", "Attic" } }, { name = "Two", points = { "Well" } }, { name = "Three", points = { "Pier" } } }

	test("two people want the last seat, and one of them gets it", function()
		local group = GroupRules.new(1, 11)
		same(GroupRules.join(group, 12), nil)
		same(GroupRules.join(group, 13), nil)
		same(GroupRules.join(group, 14), nil)
		same(GroupRules.join(group, 15), "Full")
		same(GroupRules.join(group, 14), nil, "somebody who is in it already")
		same(#group.people, 4)
		same(GroupRules.join(nil, 15), "Gone")
		GroupRules.leave(group, 14)
		group.moving = true
		same(GroupRules.join(group, 15), "Moving")
	end)

	test("the next one leads, and nobody has to get ready again", function()
		local group = GroupRules.new(1, 11)
		GroupRules.join(group, 12)
		GroupRules.join(group, 13)
		GroupRules.setReady(group, 12, true, 100)
		same(GroupRules.leave(group, 11), false)
		same(GroupRules.leader(group), 12)
		same(group.ready[12], true)
		same(group.ends, 130)
		GroupRules.leave(group, 12)
		same(group.ends, nil, "nobody is ready any more")
		same(GroupRules.leave(group, 13), true, "an empty group")
		same(GroupRules.due(group, 9999), false)
		same(GroupRules.join(group, 14), "Gone")
	end)

	test("it starts when all are ready, or 30 seconds after the first", function()
		local group = GroupRules.new(1, 11)
		GroupRules.join(group, 12)
		same(GroupRules.due(group, 9999), false, "nobody is ready")
		GroupRules.setReady(group, 11, true, 100)
		same(GroupRules.due(group, 129), false)
		same(GroupRules.due(group, 130), true)
		GroupRules.setReady(group, 12, true, 110)
		same(group.ends, 130, "the second one does not start the clock again")
		same(GroupRules.due(group, 111), true)
		GroupRules.setReady(group, 11, false, 112)
		GroupRules.setReady(group, 12, false, 112)
		same(group.ends, nil)
		GroupRules.setReady(group, 99, true, 113)
		same(group.ready[99], nil, "somebody from another group")
		GroupRules.setReady(group, 11, true, 120)
		GroupRules.change(group)
		same(GroupRules.due(group, 9999), false, "another chapter asks everybody again")
	end)

	test("a failed start keeps the group and waits for a new press", function()
		local group = GroupRules.new(1, 11)
		GroupRules.setReady(group, 11, true, 100)
		same(GroupRules.due(group, 100), true, "alone it starts at once")
		group.moving = true
		same(GroupRules.due(group, 9999), false)
		GroupRules.fail(group)
		same(group.ready[11], true)
		same(GroupRules.due(group, 9999), false)
		GroupRules.setReady(group, 11, true, 200)
		same(GroupRules.due(group, 200), true)
	end)

	test("finding a group: the fullest with a seat, in a chapter this player has", function()
		local function group(id, people, kind, chapter)
			local new = GroupRules.new(id, people[1])
			for i = 2, #people do
				GroupRules.join(new, people[i])
			end
			new.kind, new.picked = kind, chapter
			return new
		end
		local function at(item)
			return item.picked or 1
		end
		local function first(chapter)
			return chapter == 1
		end
		local pair, trio, full = group(1, { 1, 2 }, "Open"), group(2, { 3, 4, 5 }, "Open"), group(3, { 6, 7, 8, 9 }, "Open")
		local friends, far = group(4, { 10, 11, 12 }, "Friends"), group(5, { 13, 14, 15 }, "Open", 2)
		same(GroupRules.find({ pair, trio, full, friends, far }, 99, at, first), trio)
		same(GroupRules.find({ full, friends, far }, 99, at, first), nil, "nothing to join")
		same(GroupRules.find({}, 99, at, first), nil)
		trio.moving = true
		same(GroupRules.find({ pair, trio }, 99, at, first), pair)
		same(GroupRules.find({ pair }, 1, at, first), nil, "its own group")
		same(GroupRules.find({ group(8, { 20 }, "Open"), group(7, { 21 }, "Open") }, 99, at, first).id, 7, "the older of two")
	end)

	test("the chapter of a group is one that somebody in it has", function()
		local StoryRules = load("shared/StoryRules")
		local new, far = StoryRules.new(), StoryRules.new()
		StoryRules.reach(far, PARTS, { chapter = 2, point = "Well" })
		local group = GroupRules.new(1, 11)
		same(GroupRules.chapter(group, { new, far }, PARTS), 2, "the furthest")
		group.picked = 1
		same(GroupRules.chapter(group, { new, far }, PARTS), 1)
		group.picked = 3
		same(GroupRules.chapter(group, { new, far }, PARTS), 2, "nobody has that one")
		group.picked = 2
		same(GroupRules.chapter(group, { new }, PARTS), 1, "the one who had it is gone")
		group.picked = 77
		same(GroupRules.chapter(group, { new }, PARTS), 1)
	end)

	test("after a chapter nobody waits for somebody who does not answer", function()
		same(GroupRules.goesOn({ 1, 2, 3 }, { [1] = true, [2] = false }, false), nil, "one is still thinking")
		same(table.concat(GroupRules.goesOn({ 1, 2, 3 }, { [1] = true, [2] = false }, true), " "), "1")
		same(table.concat(GroupRules.goesOn({ 1, 2 }, { [1] = true, [2] = true }, false), " "), "1 2")
		same(#GroupRules.goesOn({ 1, 2 }, { [1] = false, [2] = false }, false), 0)
	end)

	test("who may stay in a story that did not expect them", function()
		same(GroupRules.mayStay("Friends", 2, false, true), true, "one of the group")
		same(GroupRules.mayStay("Friends", 3, true, false), true, "a friend, with a seat")
		same(GroupRules.mayStay("Friends", 3, false, false), false, "a stranger")
		same(GroupRules.mayStay("Open", 4, false, false), true)
		same(GroupRules.mayStay("Open", 5, true, false), false, "no seat")
	end)

	test("a line finds its words in the other language", function()
		local WordRules = load("shared/WordRules")
		local book = WordRules.book({
			{ Saved = "Tersimpan", ready = "siap", you = "kamu", ["Chapter {n}"] = "Bab {n}", ["Chapter {n}: {name}"] = "Bab {n}: {name}", ["{a} and {b}"] = "{a} dan {b}", chases = "kejaran", darkness = "gelap", Captions = "Teks", ["Words (100%)"] = "Kata (100%)" },
			{ Saved = "Aman", ["The well"] = "Sumur", Mother = "Ibu", ["Do not look."] = "Jangan lihat." },
		})
		local function is(text: string, want: string, found: boolean?)
			local words, known = WordRules.find(book, text)
			same(words, want, text)
			same(known, found ~= false, `{text} found`)
		end
		is("Saved", "Aman") -- the game wins over the kit
		is("Chapter 3", "Bab 3")
		is("Chapter 3: The well", "Bab 3: Sumur")
		is("Chapter 3: Bob", "Bab 3: Bob")
		is("Mother: Do not look.", "Ibu: Jangan lihat.")
		is("Bob: Do not look.", "Bob: Jangan lihat.")
		is("\u{2713}  Bob, you, ready", "\u{2713}  Bob, kamu, siap")
		is("darkness, chases and darkness", "gelap, kejaran dan gelap")
		is('Captions\n<font size="14">Saved</font>', 'Teks\n<font size="14">Aman</font>')
		is('Captions\n<font size="14">darkness and chases</font>', 'Teks\n<font size="14">gelap dan kejaran</font>')
		is("\u{1F44B} Saved", "\u{1F44B} Aman")
		is("Words (100%)", "Kata (100%)")
		is("Bob: hello", "Bob: hello", false)
		is("12:30", "12:30", false)
		is("", "", false)
	end)

	test("every line of the kit keeps what is filled in", function()
		for name, list in load("shared/KitWords") do
			assert(table.find(SettingsSpec.LANGUAGES, name), name)
			for from, to in list do
				for part in string.gmatch(from, "{%w+}") do
					assert(string.find(to, part, 1, true), `{from} loses {part}`)
				end
				assert(to ~= "", from)
			end
		end
	end)

	return tests
end
