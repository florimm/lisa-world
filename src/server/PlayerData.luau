--!strict
-- Season points and wins, saved between visits.
--
-- We never write a total we read earlier. We keep what was earned since the last
-- save and add it inside UpdateAsync, so two servers cannot overwrite each other.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")

type Tally = { points: number, wins: number }
type Profile = {
	saved: { [string]: Tally },
	pending: { [string]: Tally },
	saving: boolean,
}

local PlayerData = {}

local RETRIES = 4
local profiles: { [Player]: Profile } = {}
local seasonKey = ""

local playerStore: DataStore? = nil
do
	-- Throws in Studio when the place has never been published.
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore("LisaWorldPlayers_v1")
	end)
	if ok then
		playerStore = result
	else
		warn("[Lisa World] Saving is off:", result)
	end
end

local function rankingFor(key: string): OrderedDataStore?
	local ok, result = pcall(function()
		return DataStoreService:GetOrderedDataStore("LisaWorldRanking_v1", key)
	end)
	return if ok then result else nil
end

local function retry(what: string, action: () -> ()): boolean
	local problem
	for attempt = 1, RETRIES do
		local ok, result = pcall(action)
		if ok then
			return true
		end
		problem = result
		if attempt < RETRIES then
			task.wait(2 ^ (attempt - 1) + math.random())
		end
	end
	warn(`[Lisa World] Could not {what}: {problem}`)
	return false
end

local function tally(map: { [string]: Tally }, key: string): Tally
	local found = map[key]
	if not found then
		found = { points = 0, wins = 0 }
		map[key] = found
	end
	return found
end

-- Like tally, but never adds an entry.
local function peek(map: { [string]: Tally }, key: string): Tally
	return map[key] or { points = 0, wins = 0 }
end

local function show(player: Player)
	local profile = profiles[player]
	local stats = player:FindFirstChild("leaderstats")
	if not profile or not stats then
		return
	end
	local saved, pending = peek(profile.saved, seasonKey), peek(profile.pending, seasonKey)
	local points, wins = stats:FindFirstChild("Points") :: IntValue, stats:FindFirstChild("Wins") :: IntValue
	points.Value = saved.points + pending.points
	wins.Value = saved.wins + pending.wins
end

local function keyFor(player: Player): string
	return `User_{player.UserId}`
end

function PlayerData.setSeason(key: string)
	seasonKey = key
	for player in profiles do
		show(player)
	end
end

function PlayerData.load(player: Player)
	if profiles[player] then
		return
	end
	local profile: Profile = { saved = {}, pending = {}, saving = false }
	profiles[player] = profile

	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	for _, name in { "Points", "Wins" } do
		local value = Instance.new("IntValue")
		value.Name = name
		value.Parent = stats
	end
	stats.Parent = player
	show(player)

	local store = playerStore
	if store then
		local data: any
		local loaded = retry(`load {player.Name}`, function()
			data = store:GetAsync(keyFor(player))
		end)
		-- A save may have finished first, and its result is newer.
		if loaded and type(data) == "table" and type(data.seasons) == "table" and next(profile.saved) == nil then
			profile.saved = data.seasons
		end
		show(player)
	end
end

function PlayerData.award(player: Player, points: number, won: boolean)
	local profile = profiles[player]
	if profile then
		local pending = tally(profile.pending, seasonKey)
		pending.points += points
		pending.wins += if won then 1 else 0
		show(player)
	end
end

function PlayerData.save(player: Player)
	local profile = profiles[player]
	local store = playerStore
	if not profile or not store then
		return
	end
	while profile.saving do
		task.wait(0.1)
	end

	local batch: { [string]: Tally } = {}
	for key, earned in profile.pending do
		-- Points from previewing another season are for show only.
		local preview = string.sub(key, 1, 8) == "preview-"
		if not preview and (earned.points ~= 0 or earned.wins ~= 0) then
			batch[key] = { points = earned.points, wins = earned.wins }
		end
	end
	if next(batch) == nil then
		return
	end

	profile.saving = true
	local result: any
	local ok = retry(`save {player.Name}`, function()
		result = store:UpdateAsync(keyFor(player), function(old: any)
			local data = if type(old) == "table" then old else {}
			data.seasons = data.seasons or {}
			for key, earned in batch do
				local total = tally(data.seasons, key)
				total.points += earned.points
				total.wins += earned.wins
			end
			return data
		end)
	end)

	if ok and result then
		-- Points can be earned while the save is in flight, so subtract rather than clear.
		for key, earned in batch do
			local pending = tally(profile.pending, key)
			pending.points -= earned.points
			pending.wins -= earned.wins
		end
		profile.saved = result.seasons
		show(player)
		for key in batch do
			local ranking = rankingFor(key)
			if ranking then
				retry("update the ranking", function()
					ranking:SetAsync(tostring(player.UserId), result.seasons[key].points)
				end)
			end
		end
	end
	profile.saving = false
end

function PlayerData.release(player: Player)
	PlayerData.save(player)
	profiles[player] = nil
end

function PlayerData.saveAll()
	local waiting = 0
	for player in table.clone(profiles) do
		waiting += 1
		task.spawn(function()
			PlayerData.save(player)
			waiting -= 1
		end)
	end
	while waiting > 0 do
		task.wait(0.1)
	end
end

export type Row = { name: string, points: number }

local names: { [number]: string } = {}
local function nameOf(userId: number): string
	local cached = names[userId]
	if cached then
		return cached
	end
	local ok, name = pcall(function()
		return Players:GetNameFromUserIdAsync(userId)
	end)
	if ok then
		names[userId] = name
		return name
	end
	return "Player"
end

-- The best players of the season on every server. When that cannot be read, the
-- people on this server.
function PlayerData.top(count: number): { Row }
	local rows: { Row } = {}
	local ranking = if playerStore then rankingFor(seasonKey) else nil
	if ranking then
		local ok = pcall(function()
			for _, entry in ranking:GetSortedAsync(false, count):GetCurrentPage() do
				table.insert(rows, { name = nameOf(tonumber(entry.key) or 0), points = entry.value })
			end
		end)
		if ok and #rows > 0 then
			return rows
		end
		rows = {}
	end
	for player, profile in profiles do
		local points = peek(profile.saved, seasonKey).points + peek(profile.pending, seasonKey).points
		if points > 0 then
			table.insert(rows, { name = player.DisplayName, points = points })
		end
	end
	table.sort(rows, function(a: Row, b: Row): boolean
		return a.points > b.points
	end)
	while #rows > count do
		table.remove(rows)
	end
	return rows
end

return PlayerData
