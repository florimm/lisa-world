--!strict
-- What the round system hands to a mode, and what it expects back.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Seasons = require(ReplicatedStorage.Shared.Seasons)

export type Context = {
	challenge: Seasons.Challenge,
	folder: Folder,
	rng: Random,
	playerCount: number,
	-- Where the player's character is, or nil while they are respawning.
	root: (Player) -> BasePart?,
	addScore: (Player, number) -> (),
	notify: (Player, string, string) -> (),
	firework: (Vector3, Color3) -> (),
}

export type Mode = {
	addPlayer: (Player) -> CFrame?,
	removePlayer: (Player) -> (),
	step: (dt: number, now: number, players: { Player }) -> (),
	photo: ((Player, now: number) -> ())?,
	-- True once nobody has anything left to do.
	finished: (players: { Player }) -> boolean,
}

return {}
