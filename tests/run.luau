-- Run with: lune run tests/run
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local task = require("@lune/task")
local Harness = require("./harness")

local load, env = Harness.new()
local Config = load("src/shared/Config")
local Seasons = load("src/shared/Seasons")
local Rules = load("src/shared/Rules")
local Props = load("src/server/Props")
local BuildTargets = load("src/server/BuildTargets")
local World = load("src/server/World")
local Vector3, CFrame, Instance = roblox.Vector3, roblox.CFrame, roblox.Instance

local passed, failed = 0, 0
local function test(name, body)
	local ok, problem = pcall(body)
	if ok then
		passed += 1
	else
		failed += 1
		print(`FAIL {name}\n     {problem}`)
	end
end
local function equal(actual, expected, what)
	if actual ~= expected then
		error(`{what or "value"}: expected {expected}, got {actual}`, 2)
	end
end

------------------------------------------------------------------ calendar

test("every day of the year has exactly one season and at least three challenges", function()
	local days = { 31, 29, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31 }
	for month, count in days do
		for day = 1, count do
			local matches = 0
			for _, season in Seasons.list do
				if Seasons.inRange(month, day, season.from, season.to) then
					matches += 1
				end
			end
			equal(matches, 1, `seasons on {month}/{day}`)
			local open = Seasons.available(Seasons.forDate(month, day), month, day)
			assert(#open >= 3, `only {#open} challenges on {month}/{day}`)
		end
	end
end)

test("New Year's Eve offers the holiday challenges and fireworks", function()
	local season = Seasons.forDate(12, 31)
	equal(season.id, "holiday")
	equal(#Seasons.available(season, 12, 31), 4)
	equal(#Seasons.available(season, 12, 10), 3)
	equal(Seasons.forDate(1, 7).id, "winter")
	equal(Seasons.forDate(7, 1).id, "summer")
end)

test("the holiday ranking survives midnight on 31 December", function()
	local season = Seasons.byId("holiday")
	equal(Seasons.key(season, 2026, 12, 31), "2026-holiday")
	equal(Seasons.key(season, 2027, 1, 1), "2026-holiday")
	equal(Seasons.key(season, 2027, 12, 1), "2027-holiday")
	equal(Seasons.key(Seasons.byId("summer"), 2027, 7, 1), "2027-summer")
end)

test("every challenge points at things that exist", function()
	local seen = {}
	for _, season in Seasons.list do
		assert(Props.has(season.theme.centerpiece), season.theme.centerpiece)
		for _, tree in season.theme.trees do
			assert(Props.has(tree), tree)
		end
		for _, challenge in season.challenges do
			assert(not seen[challenge.id], `duplicate id {challenge.id}`)
			seen[challenge.id] = true
			assert(Props.has(challenge.prop), challenge.prop)
			equal(challenge.mode == "Build", challenge.target ~= nil, challenge.id)
			assert(not challenge.target or BuildTargets.has(challenge.target), challenge.id)
		end
	end
end)

------------------------------------------------------------------ rules

local function entry(id, score, at)
	return { userId = id, name = `P{id}`, score = score, reachedAt = at }
end

test("ranking goes by score, then by who got there first", function()
	local placed = Rules.rank({ entry(1, 8, 50), entry(2, 8, 40), entry(3, 9, 90), entry(4, 1, 5), entry(5, 0, 0) })
	local order = {}
	for _, item in placed do
		table.insert(order, `{item.userId}:{item.points}`)
	end
	equal(table.concat(order, " "), "3:100 2:70 1:50 4:25 5:0")
	equal(placed[1].won, true)
	equal(placed[2].won, false)
end)

test("playing alone earns half points and no win, and idling earns nothing", function()
	local solo = Rules.rank({ entry(1, 5, 1) })[1]
	equal(solo.points, 50)
	equal(solo.won, false)
	local idle = Rules.rank({ entry(1, 0, 0), entry(2, 0, 0) })
	equal(idle[1].points, 0)
	equal(idle[1].won, false)
end)

test("ballot and votes", function()
	local none = function() end
	equal(table.concat(Rules.ballot({ "a", "b", "c", "d" }, "b", none), ""), "acd")
	equal(table.concat(Rules.ballot({ "a", "b", "c" }, "b", none), ""), "abc")
	local last = function(count)
		return count
	end
	equal(Rules.voteWinner({ 1, 3, 2 }, last), 2)
	equal(Rules.voteWinner({ 2, 0, 2 }, last), 3)
	equal(Rules.voteWinner({ 0, 0, 0 }, last), 3)
end)

test("photos need the player to be close and facing the mascot", function()
	local origin, north = Vector3.new(0, 3, 0), Vector3.new(0, 0, -1)
	equal(Rules.photo(origin, north, Vector3.new(0, 0, -10)), "ok")
	equal(Rules.photo(origin, north, Vector3.new(0, 0, 10)), "away")
	equal(Rules.photo(origin, north, Vector3.new(0, 0, -60)), "far")
end)

------------------------------------------------------------------ map

test("all five seasons build, and pickups never land inside a building", function()
	for _, season in Seasons.list do
		World.build(season)
		local root = env.workspace:FindFirstChild("SeasonWorld")
		local parts, houses = 0, {}
		for _, item in root:GetDescendants() do
			if item:IsA("BasePart") then
				parts += 1
				assert(item.Anchored, `{item:GetFullName()} is not anchored`)
			elseif item.Name == "House" then
				table.insert(houses, item.WorldPivot.Position)
			end
		end
		assert(parts > 300 and parts < 4000, `{season.id} has {parts} parts`)
		equal(#houses, 8)
		local rng = Harness.Random.new(3)
		for _ = 1, 300 do
			local spot = World.freePoint(rng, 50, Config.WorldRadius, 3)
			assert(spot.Magnitude <= Config.WorldRadius + 1, "outside the map")
			for _, house in houses do
				assert((house - spot).Magnitude > 12, "inside a house")
			end
		end
	end
	equal(#env.workspace:GetChildren(), 1, "old seasons left behind")
end)

------------------------------------------------------------------ whole challenges, played by bots

local function playBots(challenge, bots, brain)
	local folder = Instance.new("Folder")
	folder.Parent = env.workspace
	local scores, clock, roots, messages = {}, 0, {}, {}
	local mode = load(`src/server/Modes/{challenge.mode}`)({
		challenge = challenge,
		folder = folder,
		rng = Harness.Random.new(11),
		playerCount = #bots,
		root = function(player)
			return roots[player]
		end,
		addScore = function(player, amount)
			scores[player] = (scores[player] or 0) + amount
		end,
		notify = function(player, text)
			messages[player] = text
		end,
		firework = function() end,
	})
	for index, bot in bots do
		local start = mode.addPlayer(bot) or World.startCFrame(index, #bots)
		roots[bot] = { Position = start.Position, CFrame = start }
	end
	local finishedAt
	while clock < challenge.seconds do
		clock += 0.1
		for index, bot in bots do
			-- Bots walk in a straight line at the default speed, slower for later bots.
			local goal = brain(bot, roots[bot], folder, mode, clock)
			if goal then
				local from = roots[bot].Position
				local flat = Vector3.new(goal.X - from.X, 0, goal.Z - from.Z)
				if flat.Magnitude > 0.5 then
					local stride = math.min(flat.Magnitude, (21 - index) * 0.1)
					local at = from + flat.Unit * stride
					roots[bot] = { Position = at, CFrame = CFrame.lookAt(at, at + flat.Unit) }
				end
			end
		end
		mode.step(0.1, clock, bots)
		if mode.finished(bots) then
			finishedAt = clock
			break
		end
	end
	for _, bot in bots do
		mode.removePlayer(bot)
	end
	folder:Destroy()
	return scores, finishedAt
end

local function nearest(root, folder, name)
	local best, distance = nil, math.huge
	for _, model in folder:GetChildren() do
		if model.Name == name then
			local gap = (model.WorldPivot.Position - root.Position).Magnitude
			if gap < distance then
				best, distance = model.WorldPivot.Position, gap
			end
		end
	end
	return best, distance
end

for _, season in Seasons.list do
	for _, challenge in season.challenges do
		test(`bots can play {challenge.id}`, function()
			World.build(season)
			local bots = { Harness.player(1), Harness.player(2), Harness.player(3) }
			local scores, finishedAt = playBots(challenge, bots, function(bot, root, folder, mode, clock)
				if challenge.mode == "Build" and (bot.attributes.Carrying or 0) >= Config.CarryLimit then
					return bot.attributes.PlotPosition
				end
				local goal, distance = nearest(root, folder, challenge.prop)
				if challenge.mode == "Photo" and distance < 20 then
					mode.photo(bot, clock)
				elseif challenge.mode == "Launch" and distance < 4 then
					return nil
				end
				return goal
			end)
			local summary = {}
			for _, bot in bots do
				table.insert(summary, scores[bot] or 0)
				assert((scores[bot] or 0) >= 3, `{bot.Name} only scored {scores[bot] or 0}`)
				equal(bot.attributes.Carrying, nil, "carrying after the round")
			end
			if challenge.mode == "Build" then
				assert(finishedAt, "nobody finished in time")
				for _, bot in bots do
					equal(scores[bot], BuildTargets.Stages, "pieces placed")
				end
			end
			print(`  {challenge.id}: {table.concat(summary, " / ")}{if finishedAt then ` in {math.floor(finishedAt)}s` else ""}`)
		end)
	end
end

------------------------------------------------------------------ saving

local function fakeStores()
	local data, rankings, outage = {}, {}, { on = false }
	local store = {
		GetAsync = function(_, key)
			return data[key]
		end,
		UpdateAsync = function(_, key, change)
			if outage.on then
				error("offline")
			end
			task.wait(0.05)
			data[key] = change(data[key])
			return data[key]
		end,
	}
	return {
		GetDataStore = function()
			return store
		end,
		GetOrderedDataStore = function(_, _, scope)
			return { SetAsync = function(_, key, value)
				rankings[`{scope}/{key}`] = value
			end }
		end,
	}, data, rankings, outage
end

local function saver(stores)
	local fresh = Harness.new({ DataStoreService = stores, Players = {} })
	return fresh("src/server/PlayerData")
end

local function person(id)
	local player = Instance.new("Folder")
	-- A folder stands in for the Player, with the fields PlayerData reads.
	return setmetatable({}, { __index = function(_, key)
		if key == "UserId" then
			return id
		elseif key == "Name" or key == "DisplayName" then
			return `Player{id}`
		elseif key == "FindFirstChild" then
			return function(_, name)
				return player:FindFirstChild(name)
			end
		end
		return nil
	end }), player
end

test("points add up across servers, and survive points earned during a save", function()
	local stores, data, rankings = fakeStores()
	local one, two = saver(stores), saver(stores)
	local player = person(42)
	-- The stand-in cannot be a real parent, so skip leaderstats.
	for _, server in { one, two } do
		server.setSeason("2026-holiday")
		pcall(server.load, player)
	end
	one.award(player, 100, true)
	two.award(player, 70, false)
	task.spawn(one.save, player)
	one.award(player, 50, false)
	task.wait(0.2)
	two.save(player)
	one.release(player)
	local total = data.User_42.seasons["2026-holiday"]
	equal(total.points, 220)
	equal(total.wins, 1)
	equal(rankings["2026-holiday/42"], 220)
end)

test("previewing another season saves nothing", function()
	local stores, data = fakeStores()
	local server = saver(stores)
	local player = person(7)
	server.setSeason("preview-summer")
	pcall(server.load, player)
	server.award(player, 100, true)
	server.release(player)
	equal(data.User_7, nil)
end)

print(`\n{passed} passed, {failed} failed`)
process.exit(if failed == 0 then 0 else 1)
