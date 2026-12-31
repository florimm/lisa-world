--!strict
-- The big season ranking board in the plaza.
local Kit = require(script.Parent.Kit)
local PlayerData = require(script.Parent.PlayerData)

local ROWS = 10
local WHITE = Color3.new(1, 1, 1)
local MEDALS = { "🥇", "🥈", "🥉" }

local Leaderboard = {}
local heading: TextLabel? = nil
local lines: { { name: TextLabel, points: TextLabel } } = {}

function Leaderboard.create()
	local cf = CFrame.lookAt(Vector3.new(-31, 1, 10), Vector3.new(0, 1, 33))
	local folder = Instance.new("Folder")
	folder.Name = "Leaderboard"
	Kit.block(folder, Vector3.new(17, 19, 0.8), cf * CFrame.new(0, 11, 0.3), Color3.fromRGB(112, 76, 50), { collide = true })
	local screen = Kit.block(folder, Vector3.new(16, 18, 0.4), cf * CFrame.new(0, 11, -0.2), Color3.fromRGB(30, 34, 52))
	for _, x in { -7, 7 } do
		Kit.block(folder, Vector3.new(1, 3, 1), cf * CFrame.new(x, 1.5, 0.3), Color3.fromRGB(112, 76, 50), { collide = true })
	end

	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.Parent = screen
	heading = Kit.text(gui, "Season ranking", Color3.fromRGB(255, 220, 110), UDim2.fromScale(0.9, 0.1), UDim2.fromScale(0.05, 0.02))
	for row = 1, ROWS do
		local y = 0.14 + (row - 1) * 0.084
		local name = Kit.text(gui, "", WHITE, UDim2.fromScale(0.62, 0.065), UDim2.fromScale(0.05, y))
		local points = Kit.text(gui, "", WHITE, UDim2.fromScale(0.25, 0.065), UDim2.fromScale(0.7, y))
		name.TextXAlignment = Enum.TextXAlignment.Left
		points.TextXAlignment = Enum.TextXAlignment.Right
		lines[row] = { name = name, points = points }
	end
	folder.Parent = workspace
end

function Leaderboard.refresh(seasonName: string)
	local rows = PlayerData.top(ROWS)
	if heading then
		heading.Text = `{seasonName} top {ROWS}`
	end
	for index, line in lines do
		local row = rows[index]
		line.name.Text = if row then `{MEDALS[index] or `{index}.`} {row.name}` else ""
		line.points.Text = if row then tostring(row.points) else ""
	end
	if #rows == 0 and lines[1] then
		lines[1].name.Text = "Be the first!"
	end
end

return Leaderboard
