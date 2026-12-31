--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Leaderboard = require(script.Leaderboard)
local PlayerData = require(script.PlayerData)
local Rounds = require(script.Rounds)

Rounds.setup()
Leaderboard.create()

Players.PlayerAdded:Connect(PlayerData.load)
for _, player in Players:GetPlayers() do
	task.spawn(PlayerData.load, player)
end

Players.PlayerRemoving:Connect(function(player)
	Rounds.leave(player)
	PlayerData.release(player)
end)

game:BindToClose(PlayerData.saveAll)

local function refreshBoard()
	Leaderboard.refresh(Rounds.seasonName())
end

task.spawn(function()
	while true do
		refreshBoard()
		task.wait(Config.LeaderboardEverySeconds + math.random() * 15)
	end
end)

task.spawn(function()
	while true do
		task.wait(Config.SaveEverySeconds + math.random() * 15)
		PlayerData.saveAll()
	end
end)

Rounds.loop(refreshBoard)
