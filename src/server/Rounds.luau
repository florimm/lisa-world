--!strict
-- The loop everyone plays: vote, get ready, play, results, repeat.
--
-- What clients need to draw is kept in attributes on ReplicatedStorage.GameState,
-- so somebody who joins halfway through sees the right thing straight away.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Rules = require(ReplicatedStorage.Shared.Rules)
local Seasons = require(ReplicatedStorage.Shared.Seasons)
local PlayerData = require(script.Parent.PlayerData)
local World = require(script.Parent.World)
local Types = require(script.Parent.Modes.Types)

local MODES: { [string]: (Types.Context) -> Types.Mode } = {
	Collect = require(script.Parent.Modes.Collect),
	Build = require(script.Parent.Modes.Build),
	Photo = require(script.Parent.Modes.Photo),
	Launch = require(script.Parent.Modes.Launch),
}

local STEP = 0.1

local Rounds = {}

local rng = Random.new()
local state: Configuration
local remotes: { vote: RemoteEvent, photo: RemoteEvent, notify: RemoteEvent, results: RemoteEvent, firework: RemoteEvent }

local season: Seasons.Season? = nil
local lastChallenge: string? = nil
local ballot: { string } = {}
local mode: Types.Mode? = nil
local reachedAt: { [Player]: number } = {}
local playing: { [Player]: boolean } = {}

local function now(): number
	return workspace:GetServerTimeNow()
end

local function rootOf(player: Player): BasePart?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then
		return root
	end
	return nil
end

local function move(player: Player, cf: CFrame)
	local character = player.Character
	if character and rootOf(player) then
		character:PivotTo(cf)
	end
end

local function phase(name: string, seconds: number)
	state:SetAttribute("EndsAt", now() + seconds)
	state:SetAttribute("Phase", name)
end

local function countVotes(): { number }
	local counts = table.create(#ballot, 0)
	for _, player in Players:GetPlayers() do
		local vote = player:GetAttribute("Vote")
		if type(vote) == "number" and counts[vote] then
			counts[vote] += 1
		end
	end
	return counts
end

local function onVote(player: Player, index: unknown)
	if state:GetAttribute("Phase") ~= "Vote" or type(index) ~= "number" or not ballot[index] then
		return
	end
	player:SetAttribute("Vote", index)
	for i, count in countVotes() do
		state:SetAttribute(`Votes{i}`, count)
	end
end

local function onPhoto(player: Player)
	local active = mode
	if active and active.photo and playing[player] and state:GetAttribute("Phase") == "Play" then
		active.photo(player, now())
	end
end

local function join(player: Player): CFrame?
	local active = mode
	if not active or playing[player] then
		return nil
	end
	playing[player] = true
	reachedAt[player] = now()
	player:SetAttribute("Score", 0)
	return active.addPlayer(player)
end

local function leave(player: Player)
	if mode and playing[player] then
		mode.removePlayer(player)
	end
	playing[player] = nil
	reachedAt[player] = nil
end

-- Today's season, or the one named in the workspace's ForceSeason attribute.
local function currentSeason(): (Seasons.Season, string, { Seasons.Challenge })
	local date = os.date("!*t")
	local forced = Seasons.byId(workspace:GetAttribute("ForceSeason") :: any)
	local current = forced or Seasons.forDate(date.month, date.day)
	local key = Seasons.key(current, date.year, date.month, date.day)
	if forced then
		-- Previews never count towards the real ranking.
		key = `preview-{current.id}`
	end
	return current, key, Seasons.available(current, date.month, date.day, forced ~= nil)
end

local function refreshSeason(): { Seasons.Challenge }
	local current, key, challenges = currentSeason()
	if current ~= season then
		season = current
		lastChallenge = nil
		World.build(current)
		state:SetAttribute("Season", current.id)
	end
	PlayerData.setSeason(key)
	return challenges
end

local function vote(challenges: { Seasons.Challenge }): Seasons.Challenge
	local ids = {}
	for _, challenge in challenges do
		table.insert(ids, challenge.id)
	end
	ballot = Rules.ballot(ids, lastChallenge, function(list)
		rng:Shuffle(list)
	end)
	for _, player in Players:GetPlayers() do
		player:SetAttribute("Vote", nil)
	end
	for i = 1, 3 do
		state:SetAttribute(`Option{i}`, ballot[i] or "")
		state:SetAttribute(`Votes{i}`, 0)
	end
	phase("Vote", Config.VoteSeconds)
	task.wait(Config.VoteSeconds)

	local winner = Rules.voteWinner(countVotes(), function(count)
		return rng:NextInteger(1, count)
	end)
	local challenge = Seasons.challenge(ballot[winner])
	assert(challenge, "The ballot held an unknown challenge")
	return challenge
end

local function play(challenge: Seasons.Challenge): { Rules.Placed }
	local folder = Instance.new("Folder")
	folder.Name = "Round"
	folder.Parent = workspace
	World.setClock(challenge.clock)

	local active = MODES[challenge.mode]({
		challenge = challenge,
		folder = folder,
		rng = rng,
		playerCount = #Players:GetPlayers(),
		root = rootOf,
		addScore = function(player, amount)
			player:SetAttribute("Score", (player:GetAttribute("Score") :: number? or 0) + amount)
			reachedAt[player] = now()
		end,
		notify = function(player, text, kind)
			remotes.notify:FireClient(player, text, kind)
		end,
		firework = function(position, color)
			remotes.firework:FireAllClients(position, color)
		end,
	})
	mode = active

	local everyone = Players:GetPlayers()
	for index, player in everyone do
		local start = join(player)
		move(player, start or World.startCFrame(index, #everyone))
	end

	phase("Play", challenge.seconds)
	local endsAt = now() + challenge.seconds
	while now() < endsAt do
		local dt = task.wait(STEP)
		local list = {}
		for _, player in Players:GetPlayers() do
			-- Latecomers join in with a score of zero.
			if not playing[player] and rootOf(player) then
				local start = join(player)
				if start then
					move(player, start)
				end
			end
			if playing[player] then
				table.insert(list, player)
			end
		end
		if #list == 0 then
			break
		end
		active.step(dt, now(), list)
		if active.finished(list) then
			break
		end
	end

	phase("Finish", Config.FinishSeconds)
	task.wait(Config.FinishSeconds)

	local entries: { Rules.Entry } = {}
	local byId: { [number]: Player } = {}
	for player in playing do
		byId[player.UserId] = player
		table.insert(entries, {
			userId = player.UserId,
			name = player.DisplayName,
			score = player:GetAttribute("Score") :: number? or 0,
			reachedAt = reachedAt[player] or 0,
		})
	end
	local placed = Rules.rank(entries)
	for _, entry in placed do
		PlayerData.award(byId[entry.userId], entry.points, entry.won)
	end

	mode = nil
	for player in table.clone(playing) do
		active.removePlayer(player)
		player:SetAttribute("Score", nil)
	end
	playing = {}
	reachedAt = {}

	-- Winners take the podium.
	local steps = { CFrame.new(0, 8, 0), CFrame.new(6, 7, 0), CFrame.new(-6, 6, 0) }
	for index, step in steps do
		local entry = placed[index]
		if entry and entry.score > 0 then
			move(byId[entry.userId], World.PodiumCFrame * step)
			if index == 1 then
				remotes.firework:FireAllClients(World.PodiumCFrame.Position + Vector3.new(0, 45, 0), Color3.fromRGB(255, 200, 40))
			end
		end
	end

	folder:Destroy()
	World.setClock(nil)
	return placed
end

-- One full cycle. Split out so tests can run a single round.
function Rounds.runOnce(afterRound: (() -> ())?)
	local challenges = refreshSeason()
	local challenge = vote(challenges)
	lastChallenge = challenge.id

	state:SetAttribute("Challenge", challenge.id)
	phase("Ready", Config.ReadySeconds)
	task.wait(Config.ReadySeconds)

	local placed = play(challenge)
	remotes.results:FireAllClients(challenge.id, placed)
	phase("Results", Config.ResultsSeconds)
	if afterRound then
		task.spawn(afterRound)
	end
	task.wait(Config.ResultsSeconds)
end

function Rounds.seasonName(): string
	return if season then season.name else "Season"
end

function Rounds.setup()
	state = Instance.new("Configuration")
	state.Name = "GameState"
	state:SetAttribute("Phase", "Waiting")

	local folder = Instance.new("Folder")
	folder.Name = "Remotes"
	local function remote(name: string): RemoteEvent
		local event = Instance.new("RemoteEvent")
		event.Name = name
		event.Parent = folder
		return event
	end
	remotes = {
		vote = remote("Vote"),
		photo = remote("Photo"),
		notify = remote("Notify"),
		results = remote("Results"),
		firework = remote("Firework"),
	}
	remotes.vote.OnServerEvent:Connect(onVote)
	remotes.photo.OnServerEvent:Connect(onPhoto)
	refreshSeason()
	folder.Parent = ReplicatedStorage
	state.Parent = ReplicatedStorage
end

Rounds.leave = leave

function Rounds.loop(afterRound: () -> ())
	while true do
		if #Players:GetPlayers() == 0 then
			state:SetAttribute("Phase", "Waiting")
			task.wait(1)
		else
			local ok, problem = xpcall(function()
				Rounds.runOnce(afterRound)
				return nil
			end, debug.traceback)
			if not ok then
				-- One broken round should not stop the server.
				warn("[Lisa World] Round failed:", problem)
				for player in table.clone(playing) do
					leave(player)
					player:SetAttribute("Score", nil)
				end
				mode = nil
				local leftover = workspace:FindFirstChild("Round")
				if leftover then
					leftover:Destroy()
				end
				task.wait(5)
			end
		end
	end
end

return Rounds
