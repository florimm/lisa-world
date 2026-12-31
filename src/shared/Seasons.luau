--!strict
-- The calendar. Each season has a date range, a look, and a list of challenges.
-- To add a challenge, add an entry here that uses one of the existing modes:
--   Collect : pick up the most items
--   Build   : carry pieces to your own plot, first to finish wins
--   Photo   : take the most photos with a mascot
--   Launch  : light the most fireworks
-- Dates are { month, day } in UTC, and both ends are included.

export type MonthDay = { number }

export type Challenge = {
	id: string,
	mode: string,
	title: string,
	icon: string,
	how: string,
	seconds: number,
	unit: string,
	-- Name of the prop to collect, carry, or pose with (see server/Props).
	prop: string,
	-- Build mode: what is being built (see server/BuildTargets).
	target: string?,
	-- Only offered between these dates, when set.
	from: MonthDay?,
	to: MonthDay?,
	-- Overrides the time of day while the challenge runs.
	clock: number?,
}

export type Theme = {
	ground: Color3,
	groundMaterial: Enum.Material,
	plaza: Color3,
	path: Color3,
	accent: Color3,
	accent2: Color3,
	trees: { string },
	leaf: { Color3 },
	roof: Color3,
	centerpiece: string,
	clock: number,
	ambient: Color3,
	haze: Color3,
	weather: string,
}

export type Season = {
	id: string,
	name: string,
	icon: string,
	from: MonthDay,
	to: MonthDay,
	theme: Theme,
	challenges: { Challenge },
}

local rgb = Color3.fromRGB

local Seasons = {}

Seasons.list = {
	{
		id = "holiday",
		name = "Christmas & New Year",
		icon = "🎄",
		from = { 12, 1 },
		to = { 1, 6 },
		theme = {
			ground = rgb(236, 243, 252),
			groundMaterial = Enum.Material.Snow,
			plaza = rgb(176, 72, 72),
			path = rgb(205, 214, 228),
			accent = rgb(214, 48, 58),
			accent2 = rgb(36, 150, 84),
			trees = { "SnowyFir", "SnowyFir", "Fir" },
			leaf = { rgb(38, 110, 68), rgb(48, 128, 78) },
			roof = rgb(240, 246, 255),
			centerpiece = "GrandTree",
			clock = 17.2,
			ambient = rgb(128, 128, 156),
			haze = rgb(196, 206, 232),
			weather = "Snow",
		},
		challenges = {
			{
				id = "fix_tree",
				mode = "Build",
				title = "Fix the Christmas Tree",
				icon = "🎄",
				how = "Grab decorations and run them back to your tree. First finished tree wins!",
				seconds = 150,
				unit = "decorations",
				prop = "Bauble",
				target = "ChristmasTree",
			},
			{
				id = "santa_photos",
				mode = "Photo",
				title = "Photos with Santa",
				icon = "📸",
				how = "Find a Santa, face him and snap a photo. He moves on after every pose!",
				seconds = 90,
				unit = "photos",
				prop = "Santa",
			},
			{
				id = "present_hunt",
				mode = "Collect",
				title = "Present Hunt",
				icon = "🎁",
				how = "Pick up as many presents as you can. Golden ones count for 3!",
				seconds = 75,
				unit = "presents",
				prop = "Present",
			},
			{
				id = "new_year_fireworks",
				mode = "Launch",
				title = "New Year Fireworks",
				icon = "🎆",
				how = "Stand next to a rocket until it lights. Launch the most to win!",
				seconds = 75,
				unit = "rockets",
				prop = "Rocket",
				from = { 12, 26 },
				to = { 1, 6 },
				clock = 21,
			},
		},
	},
	{
		id = "winter",
		name = "Snow Days",
		icon = "❄️",
		from = { 1, 7 },
		to = { 2, 29 },
		theme = {
			ground = rgb(228, 240, 252),
			groundMaterial = Enum.Material.Snow,
			plaza = rgb(108, 156, 206),
			path = rgb(190, 212, 234),
			accent = rgb(58, 134, 214),
			accent2 = rgb(150, 210, 245),
			trees = { "SnowyFir", "BareTree" },
			leaf = { rgb(70, 118, 112), rgb(84, 134, 126) },
			roof = rgb(240, 246, 255),
			centerpiece = "GrandSnowman",
			clock = 11,
			ambient = rgb(140, 150, 170),
			haze = rgb(214, 230, 246),
			weather = "Snow",
		},
		challenges = {
			{
				id = "build_snowman",
				mode = "Build",
				title = "Snowman Race",
				icon = "⛄",
				how = "Carry snowballs back to your plot. First finished snowman wins!",
				seconds = 150,
				unit = "pieces",
				prop = "Snowball",
				target = "Snowman",
			},
			{
				id = "snowflakes",
				mode = "Collect",
				title = "Snowflake Rush",
				icon = "❄️",
				how = "Grab as many snowflakes as you can. Golden ones count for 3!",
				seconds = 75,
				unit = "snowflakes",
				prop = "Snowflake",
			},
			{
				id = "penguin_photos",
				mode = "Photo",
				title = "Penguin Paparazzi",
				icon = "🐧",
				how = "Find a penguin, face it and snap a photo before it waddles off!",
				seconds = 90,
				unit = "photos",
				prop = "Penguin",
			},
		},
	},
	{
		id = "spring",
		name = "Spring Bloom",
		icon = "🌷",
		from = { 3, 1 },
		to = { 5, 31 },
		theme = {
			ground = rgb(122, 190, 96),
			groundMaterial = Enum.Material.Grass,
			plaza = rgb(236, 196, 214),
			path = rgb(222, 204, 170),
			accent = rgb(232, 108, 160),
			accent2 = rgb(250, 208, 92),
			trees = { "RoundTree", "RoundTree", "FlowerPatch" },
			leaf = { rgb(246, 170, 200), rgb(250, 196, 216), rgb(140, 200, 110) },
			roof = rgb(196, 104, 92),
			centerpiece = "GrandFlower",
			clock = 10,
			ambient = rgb(150, 150, 150),
			haze = rgb(220, 236, 246),
			weather = "Petals",
		},
		challenges = {
			{
				id = "egg_hunt",
				mode = "Collect",
				title = "Egg Hunt",
				icon = "🥚",
				how = "Find as many painted eggs as you can. Golden ones count for 3!",
				seconds = 75,
				unit = "eggs",
				prop = "Egg",
			},
			{
				id = "plant_garden",
				mode = "Build",
				title = "Garden Race",
				icon = "🌷",
				how = "Carry seedlings back to your garden. First garden in full bloom wins!",
				seconds = 150,
				unit = "flowers",
				prop = "Seedling",
				target = "Garden",
			},
			{
				id = "bunny_photos",
				mode = "Photo",
				title = "Bunny Photos",
				icon = "🐰",
				how = "Find a bunny, face it and snap a photo before it hops away!",
				seconds = 90,
				unit = "photos",
				prop = "Bunny",
			},
		},
	},
	{
		id = "summer",
		name = "Summer Beach",
		icon = "🏖️",
		from = { 6, 1 },
		to = { 8, 31 },
		theme = {
			ground = rgb(240, 218, 164),
			groundMaterial = Enum.Material.Sand,
			plaza = rgb(98, 190, 206),
			path = rgb(206, 176, 128),
			accent = rgb(255, 128, 66),
			accent2 = rgb(38, 172, 200),
			trees = { "Palm", "Palm", "Umbrella" },
			leaf = { rgb(64, 162, 84), rgb(84, 180, 92) },
			roof = rgb(62, 160, 190),
			centerpiece = "GrandIceCream",
			clock = 13.5,
			ambient = rgb(160, 156, 146),
			haze = rgb(206, 234, 246),
			weather = "None",
		},
		challenges = {
			{
				id = "sandcastle",
				mode = "Build",
				title = "Sandcastle Race",
				icon = "🏰",
				how = "Carry buckets of sand back to your plot. First finished castle wins!",
				seconds = 150,
				unit = "buckets",
				prop = "Bucket",
				target = "Sandcastle",
			},
			{
				id = "seashells",
				mode = "Collect",
				title = "Seashell Scramble",
				icon = "🐚",
				how = "Pick up as many seashells as you can. Golden ones count for 3!",
				seconds = 75,
				unit = "shells",
				prop = "Shell",
			},
			{
				id = "flamingo_photos",
				mode = "Photo",
				title = "Flamingo Selfies",
				icon = "🦩",
				how = "Find a flamingo, face it and snap a photo before it moves on!",
				seconds = 90,
				unit = "photos",
				prop = "Flamingo",
			},
		},
	},
	{
		id = "autumn",
		name = "Autumn Harvest",
		icon = "🍂",
		from = { 9, 1 },
		to = { 11, 30 },
		theme = {
			ground = rgb(158, 150, 84),
			groundMaterial = Enum.Material.Grass,
			plaza = rgb(172, 116, 74),
			path = rgb(140, 112, 80),
			accent = rgb(232, 118, 34),
			accent2 = rgb(150, 70, 160),
			trees = { "RoundTree", "RoundTree", "HayBale" },
			leaf = { rgb(222, 116, 40), rgb(200, 70, 44), rgb(236, 176, 56) },
			roof = rgb(120, 66, 54),
			centerpiece = "GrandPumpkin",
			clock = 16.6,
			ambient = rgb(146, 130, 122),
			haze = rgb(240, 214, 184),
			weather = "Leaves",
		},
		challenges = {
			{
				id = "pumpkins",
				mode = "Collect",
				title = "Pumpkin Patch",
				icon = "🎃",
				how = "Pick as many pumpkins as you can. Golden ones count for 3!",
				seconds = 75,
				unit = "pumpkins",
				prop = "Pumpkin",
			},
			{
				id = "scarecrow",
				mode = "Build",
				title = "Scarecrow Race",
				icon = "🌾",
				how = "Carry straw back to your plot. First finished scarecrow wins!",
				seconds = 150,
				unit = "pieces",
				prop = "Straw",
				target = "Scarecrow",
			},
			{
				id = "ghost_photos",
				mode = "Photo",
				title = "Ghost Spotting",
				icon = "👻",
				how = "Find a friendly ghost, face it and snap a photo before it vanishes!",
				seconds = 90,
				unit = "photos",
				prop = "Ghost",
			},
		},
	},
} :: { Season }

local function code(month: number, day: number): number
	return month * 100 + day
end

-- Works for ranges that cross New Year, such as 1 December to 6 January.
function Seasons.inRange(month: number, day: number, from: MonthDay, to: MonthDay): boolean
	local now, first, last = code(month, day), code(from[1], from[2]), code(to[1], to[2])
	if first <= last then
		return now >= first and now <= last
	end
	return now >= first or now <= last
end

function Seasons.byId(id: string?): Season?
	for _, season in Seasons.list do
		if season.id == id then
			return season
		end
	end
	return nil
end

function Seasons.forDate(month: number, day: number): Season
	for _, season in Seasons.list do
		if Seasons.inRange(month, day, season.from, season.to) then
			return season
		end
	end
	error(`No season covers {month}/{day}`)
end

-- One leaderboard per season per year. A season that crosses New Year keeps
-- the year it started in, so scores do not reset at midnight on 31 December.
function Seasons.key(season: Season, year: number, month: number, day: number): string
	local crosses = code(season.from[1], season.from[2]) > code(season.to[1], season.to[2])
	if crosses and code(month, day) <= code(season.to[1], season.to[2]) then
		year -= 1
	end
	return `{year}-{season.id}`
end

-- Challenges on offer today. `ignoreDates` is for previewing a season out of season.
function Seasons.available(season: Season, month: number, day: number, ignoreDates: boolean?): { Challenge }
	local open = {}
	for _, challenge in season.challenges do
		local from, to = challenge.from, challenge.to
		if ignoreDates or not from or not to or Seasons.inRange(month, day, from, to) then
			table.insert(open, challenge)
		end
	end
	return open
end

function Seasons.challenge(id: string?): Challenge?
	for _, season in Seasons.list do
		for _, challenge in season.challenges do
			if challenge.id == id then
				return challenge
			end
		end
	end
	return nil
end

return Seasons
