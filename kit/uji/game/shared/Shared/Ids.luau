--!strict
-- Ids of the test game. The product is not a real one: the tests hand in receipts themselves. The picture is broken on purpose,
-- to see that the game opens without it.
return {
	owner = (workspace:GetAttribute("KitTestOwner") or game.CreatorId) :: number, -- a test with several players sets the attribute to -1, the first of them
	passes = {} :: { [string]: number },
	products = { Confetti = 1, Broken = 2 } :: { [string]: number },
	badges = {} :: { [string]: number },
	-- KitTestProblem = "Picture" on Workspace: one picture that cannot load
	images = {
		Star = "rbxassetid://140205949945002",
		StarBurst = "rbxassetid://127407874333310",
		Missing = (if workspace:GetAttribute("KitTestProblem") == "Picture" then "rbxassetid://1" else nil) :: any,
	} :: { [string]: string },
	sounds = { StarGet = "rbxassetid://104586830615225" } :: { [string]: string },
	animations = {} :: { [string]: string }, -- the star has no gesture here: the uploaded one was made for R6
}
