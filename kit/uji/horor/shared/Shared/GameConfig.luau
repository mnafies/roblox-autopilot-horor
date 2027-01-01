--!strict
-- The test room of the horror half of the kit: enough of everything to try each part, in boxes and plain colours. It has no
-- story and no looks of its own. Not a game to copy.
local rgb = Color3.fromRGB

export type Effect = any

return {
	title = "Horror Kit Test",
	data = {} :: { [string]: any },
	migrations = {} :: { (any) -> () },
	kickCheaters = false,
	panel = {} :: { [string]: any },
	items = {} :: { [string]: any },
	story = {
		chapters = {
			{ name = "The test room", points = { "Start", "Hall" }, goals = { Start = "Find the key and open the door", Hall = "Pull the lever, then leave" } },
			{ name = "The second part", points = { "End" }, goals = { End = "You are out" } },
		} :: { { name: string, points: { string }, goals: { [string]: string }? } },
	},
	supplies = { Battery = { icon = "🔋", most = 3, least = 1 }, Decoy = { icon = "🍾", most = 3, least = 1 } } :: { [string]: any },
	monsters = {
		Walker = {
			walk = 8, run = 14.5, reach = 5, radius = 2, height = 7,
			sounds = { Far = "WalkerFar", Search = "WalkerSearch", Suspicious = "WalkerSuspicious", Chase = "WalkerChase", Tell = "WalkerTell" },
			captions = { Search = "slow steps", Suspicious = "the steps stop, something listens", Tell = "a rising scream", Chase = "fast steps, coming closer" },
		},
	} :: { [string]: any },
	scares = {
		Slam = { sound = "Slam", shake = 0.6, caption = "a door slams", warning = "a door is about to slam" },
	} :: { [string]: any },
	lines = {
		Wake = { who = "Mother", text = "Do not open that door.", sounds = { English = "WakeEn", Indonesian = "WakeId" }, seconds = 3 },
		Thought = { text = "Something is breathing in here.", draft = "2", seconds = 3 },
		Warn = { who = "Mother", text = "Run!", urgent = true, seconds = 1 },
	} :: { [string]: any },
	warnings = { "darkness", "chases", "sudden scares" } :: { string },
	actions = {
		{ name = "Run", label = "Run", icon = "»", keyboard = "LeftShift", gamepad = "ButtonL3", touch = true, main = true, where = "Story" },
		{ name = "Crouch", label = "Crouch", icon = "⬇", keyboard = "C", gamepad = "ButtonB", touch = true, where = "Story" },
		{ name = "Lamp", label = "Lamp", icon = "🔦", keyboard = "F", gamepad = "ButtonY", touch = true, where = "Story" },
		{ name = "Throw", label = "Throw", icon = "🍾", keyboard = "Q", gamepad = "ButtonR1", touch = true, where = "Story" },
		{ name = "Ping", label = "Look here", icon = "◎", keyboard = "Z", gamepad = "DPadRight", touch = true, where = "Story" },
		{ name = "Group", label = "Group", icon = "👥", keyboard = "T", gamepad = "ButtonY", touch = true, main = true, where = "Lobby" },
		{ name = "Settings", label = "Settings", icon = "⚙", keyboard = "P", gamepad = "DPadUp" },
		{ name = "Photo", label = "Photo", icon = "📷", keyboard = "B", gamepad = "DPadDown" },
		{ name = "Gestures", label = "Gestures", icon = "👋", keyboard = "G", gamepad = "DPadLeft" },
	} :: { any },
	areas = {} :: { [string]: any },
	music = {} :: { [string]: any },
	firstMusic = "",
	sounds = { Click = { "Click" } } :: { [string]: { string } },
	effects = { Pickup = { tier = "small", colors = { rgb(255, 236, 200) }, count = 8, size = 0.5, speed = 5, life = 0.6 } } :: { [string]: any },
}
