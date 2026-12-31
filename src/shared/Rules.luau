--!strict
-- Scoring and judging rules. Nothing here touches the game world, so tests can run it.
local Config = require(script.Parent.Config)

export type Entry = { userId: number, name: string, score: number, reachedAt: number }
export type Placed = Entry & { place: number, points: number, won: boolean }

local Rules = {}

-- Highest score first. Equal scores go to whoever got there first, which is
-- also what makes the build races a race.
function Rules.rank(entries: { Entry }): { Placed }
	local order = table.clone(entries)
	table.sort(order, function(a: Entry, b: Entry): boolean
		if a.score ~= b.score then
			return a.score > b.score
		elseif a.reachedAt ~= b.reachedAt then
			return a.reachedAt < b.reachedAt
		end
		return a.userId < b.userId
	end)

	local solo = #order < 2
	local placed: { Placed } = {}
	for place, entry in order do
		local points = 0
		if entry.score > 0 then
			points = Config.PlacePoints[place] or Config.ParticipationPoints
			if solo then
				points = math.floor(points * Config.SoloMultiplier)
			end
		end
		table.insert(placed, {
			userId = entry.userId,
			name = entry.name,
			score = entry.score,
			reachedAt = entry.reachedAt,
			place = place,
			points = points,
			won = place == 1 and entry.score > 0 and not solo,
		})
	end
	return placed
end

-- Up to three challenges to vote on. The one just played sits out when there
-- are enough others.
function Rules.ballot(ids: { string }, lastId: string?, shuffle: ({ string }) -> ()): { string }
	local pool = table.clone(ids)
	if #pool > 3 and lastId then
		local index = table.find(pool, lastId)
		if index then
			table.remove(pool, index)
		end
	end
	shuffle(pool)
	while #pool > 3 do
		table.remove(pool)
	end
	return pool
end

-- Most votes wins. Ties are broken with `pick`, which gets the number of tied options.
function Rules.voteWinner(counts: { number }, pick: (number) -> number): number
	local best, tied = -1, {}
	for index, count in counts do
		if count > best then
			best, tied = count, { index }
		elseif count == best then
			table.insert(tied, index)
		end
	end
	return tied[pick(#tied)]
end

export type PhotoResult = "ok" | "far" | "away"

-- A photo counts when the target is close and roughly in front of the player.
function Rules.photo(position: Vector3, look: Vector3, target: Vector3): PhotoResult
	local dx, dz = target.X - position.X, target.Z - position.Z
	local distance = math.sqrt(dx * dx + dz * dz)
	if distance > Config.PhotoDistance or math.abs(target.Y - position.Y) > 20 then
		return "far"
	end
	local lookLength = math.sqrt(look.X * look.X + look.Z * look.Z)
	if distance < 1 or lookLength < 0.01 then
		return "ok"
	end
	local facing = (dx * look.X + dz * look.Z) / (distance * lookLength)
	return if facing > 0.35 then "ok" else "away"
end

function Rules.near(a: Vector3, b: Vector3, distance: number): boolean
	local dx, dz = a.X - b.X, a.Z - b.Z
	return dx * dx + dz * dz <= distance * distance and math.abs(a.Y - b.Y) < 14
end

return Rules
