--!strict
-- The test room has no uploaded assets. Every sound is asked for by name (Audio.log), and heard by nobody.
return {
	owner = 0 :: number,
	passes = {} :: { [string]: number },
	products = {} :: { [string]: number },
	badges = {} :: { [string]: number },
	images = {} :: { [string]: string },
	sounds = {} :: { [string]: string },
	animations = {} :: { [string]: string },
}
