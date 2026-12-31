--!strict
-- Draws the game: the banner and timer, voting, live scores, the photo button and results.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Seasons = require(ReplicatedStorage.Shared:WaitForChild("Seasons"))
local Effects = require(script:WaitForChild("Effects"))
local Ui = require(script:WaitForChild("Ui"))

local player = Players.LocalPlayer
local state = ReplicatedStorage:WaitForChild("GameState")
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local voteRemote = remotes:WaitForChild("Vote") :: RemoteEvent
local photoRemote = remotes:WaitForChild("Photo") :: RemoteEvent
local notifyRemote = remotes:WaitForChild("Notify") :: RemoteEvent
local resultsRemote = remotes:WaitForChild("Results") :: RemoteEvent
local fireworkRemote = remotes:WaitForChild("Firework") :: RemoteEvent

local center, top, bottom = Vector2.new(0.5, 0.5), Vector2.new(0.5, 0), Vector2.new(0.5, 1)
local full = UDim2.fromScale(1, 1)
local accent = Color3.fromRGB(214, 48, 58)

local gui = Instance.new("ScreenGui")
gui.Name = "LisaWorld"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")

-- Everything is laid out for a 720 pixel tall screen and scaled from there.
local scaler = Instance.new("UIScale")
scaler.Parent = gui
-- Set further down, once the results panel exists.
local layoutResults: ((small: boolean) -> ())? = nil
local function rescale()
	local camera = workspace.CurrentCamera
	if camera then
		local size = camera.ViewportSize
		scaler.Scale = math.clamp(math.min(size.Y / 720, size.X / 720), 0.5, 1.6)
		if layoutResults then
			layoutResults(size.X < 1300)
		end
		-- Keep the chat window clear of the banner and the live scores.
		local chat = TextChatService:FindFirstChildOfClass("ChatWindowConfiguration")
		if chat then
			local small = size.X < 1300
			chat.WidthScale = if small then 0.5 else 0.8
			chat.HeightScale = if small then 0.5 else 0.7
		end
	end
end
rescale()
if workspace.CurrentCamera then
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
end

------------------------------------------------------------------ banner

local banner = Ui.card(gui, "Banner", UDim2.fromOffset(380, 74), UDim2.new(0.5, 0, 0, 10), top)
local bannerEdge = Ui.stroke(banner, accent, 3)
local seasonText = Ui.label(banner, "", 15, Ui.Muted, UDim2.new(1, -110, 0, 22), UDim2.fromOffset(18, 9))
local titleText = Ui.label(banner, "", 23, Ui.White, UDim2.new(1, -110, 0, 32), UDim2.fromOffset(18, 32))
local timerText = Ui.label(banner, "", 36, Ui.Gold, UDim2.fromOffset(84, 74), UDim2.new(1, -90, 0, 0))
seasonText.TextXAlignment = Enum.TextXAlignment.Left
titleText.TextXAlignment = Enum.TextXAlignment.Left

------------------------------------------------------------------ voting

local votePanel = Instance.new("Frame")
votePanel.Name = "Vote"
votePanel.BackgroundTransparency = 1
votePanel.Size = UDim2.fromOffset(640, 190)
votePanel.Position = UDim2.new(0.5, 0, 1, -20)
votePanel.AnchorPoint = bottom
votePanel.Visible = false
votePanel.Parent = gui
local voteTitle = Ui.label(votePanel, "Vote for the next challenge", 24, Ui.White, UDim2.new(1, 0, 0, 30), UDim2.new())
voteTitle.TextStrokeTransparency = 0.4

type VoteCard = { button: TextButton, icon: TextLabel, title: TextLabel, count: TextLabel, edge: UIStroke }
local voteCards: { VoteCard } = {}
for i = 1, 3 do
	local button = Ui.button(votePanel, `Option{i}`, UDim2.fromOffset(200, 146), UDim2.fromOffset(100 + (i - 1) * 220, 40), top, Ui.Dark)
	local card = {
		button = button,
		icon = Ui.label(button, "", 44, Ui.White, UDim2.new(1, 0, 0, 56), UDim2.fromOffset(0, 8)),
		title = Ui.label(button, "", 19, Ui.White, UDim2.new(1, -20, 0, 44), UDim2.fromOffset(10, 64)),
		count = Ui.label(button, "", 17, Ui.Gold, UDim2.new(1, 0, 0, 24), UDim2.fromOffset(0, 114)),
		edge = Ui.stroke(button, accent, 0),
	}
	voteCards[i] = card
	button.Activated:Connect(function()
		Effects.play("tick")
		voteRemote:FireServer(i)
	end)
end

local function drawVotes()
	for i, card in voteCards do
		local challenge = Seasons.challenge(state:GetAttribute(`Option{i}`) :: any)
		card.button.Visible = challenge ~= nil
		if challenge then
			card.icon.Text = challenge.icon
			card.title.Text = challenge.title
			local votes = state:GetAttribute(`Votes{i}`) :: any or 0
			card.count.Text = if votes == 1 then "1 vote" else `{votes} votes`
		end
		local mine = player:GetAttribute("Vote") == i
		card.edge.Thickness = if mine then 5 else 0
		card.edge.Color = Ui.Gold
	end
end

------------------------------------------------------------------ how to play

local howPanel = Ui.card(gui, "HowTo", UDim2.fromOffset(520, 210), UDim2.fromScale(0.5, 0.45), center)
howPanel.Visible = false
local howIcon = Ui.label(howPanel, "", 58, Ui.White, UDim2.new(1, 0, 0, 70), UDim2.fromOffset(0, 10))
local howTitle = Ui.label(howPanel, "", 32, Ui.Gold, UDim2.new(1, -40, 0, 40), UDim2.fromOffset(20, 82))
local howText = Ui.label(howPanel, "", 20, Ui.White, UDim2.new(1, -50, 0, 70), UDim2.fromOffset(25, 126))

------------------------------------------------------------------ live scores

local ROWS = 5
local scorePanel = Ui.card(gui, "Scores", UDim2.fromOffset(210, 184), UDim2.new(0, 14, 0.42, 0), Vector2.new(0, 0.5))
scorePanel.Visible = false
Ui.label(scorePanel, "Live scores", 17, Ui.Muted, UDim2.new(1, 0, 0, 30), UDim2.fromOffset(0, 4))
local scoreRows: { { name: TextLabel, score: TextLabel } } = {}
for i = 1, ROWS do
	local y = 34 + (i - 1) * 28
	local row = {
		name = Ui.label(scorePanel, "", 18, Ui.White, UDim2.fromOffset(142, 28), UDim2.fromOffset(14, y)),
		score = Ui.label(scorePanel, "", 20, Ui.Gold, UDim2.fromOffset(40, 28), UDim2.fromOffset(156, y)),
	}
	row.name.TextXAlignment = Enum.TextXAlignment.Left
	row.name.TextTruncate = Enum.TextTruncate.AtEnd
	row.name.TextWrapped = false
	row.score.TextXAlignment = Enum.TextXAlignment.Right
	scoreRows[i] = row
end

type Standing = { player: Player, score: number }
local function drawScores()
	local list: { Standing } = {}
	for _, other in Players:GetPlayers() do
		local score = other:GetAttribute("Score")
		if type(score) == "number" then
			table.insert(list, { player = other, score = score })
		end
	end
	table.sort(list, function(a: Standing, b: Standing): boolean
		if a.score ~= b.score then
			return a.score > b.score
		end
		return a.player.UserId < b.player.UserId
	end)
	for i, row in scoreRows do
		local entry = list[i]
		row.name.Text = if entry then `{i}. {entry.player.DisplayName}` else ""
		row.score.Text = if entry then tostring(entry.score) else ""
		row.name.TextColor3 = if entry and entry.player == player then Ui.Gold else Ui.White
	end
end

------------------------------------------------------------------ carrying and photo button

local carryPanel = Ui.card(gui, "Carrying", UDim2.fromOffset(300, 48), UDim2.new(0.5, 0, 1, -24), bottom)
carryPanel.Visible = false
local carryText = Ui.label(carryPanel, "", 20, Ui.White, full, UDim2.new())

local photoButton = Ui.button(gui, "PhotoButton", UDim2.fromOffset(170, 84), UDim2.new(0.5, 0, 1, -24), bottom, Ui.White)
photoButton.Visible = false
local photoEdge = Ui.stroke(photoButton, accent, 4)
Ui.label(photoButton, "📸 Snap!", 28, Ui.Dark, UDim2.new(1, 0, 0, 54), UDim2.fromOffset(0, 6))
Ui.label(photoButton, if UserInputService.TouchEnabled then "Tap" else "Press F", 15, Color3.fromRGB(110, 116, 140), UDim2.new(1, 0, 0, 20), UDim2.fromOffset(0, 56))

local flash = Instance.new("Frame")
flash.Name = "Flash"
flash.Size = UDim2.fromScale(3, 3)
flash.Position = UDim2.fromScale(-1, -1)
flash.BackgroundColor3 = Ui.White
flash.BackgroundTransparency = 1
flash.ZIndex = 50
flash.Parent = gui

local lastSnap = 0
local function snap()
	if not photoButton.Visible or os.clock() - lastSnap < Config.PhotoCooldown then
		return
	end
	lastSnap = os.clock()
	photoRemote:FireServer()
end
photoButton.Activated:Connect(snap)

local plotMarker: Part? = nil
local function drawPlot()
	if plotMarker then
		plotMarker:Destroy()
		plotMarker = nil
	end
	local position = player:GetAttribute("PlotPosition")
	if typeof(position) ~= "Vector3" then
		return
	end
	local marker = Instance.new("Part")
	marker.Name = "MyPlot"
	marker.Anchored = true
	marker.CanCollide = false
	marker.CanQuery = false
	marker.CanTouch = false
	marker.Shape = Enum.PartType.Cylinder
	marker.Color = Color3.fromRGB(255, 160, 0)
	marker.Transparency = 0.45
	marker.Size = Vector3.new(0.3, Config.DeliverDistance * 2, Config.DeliverDistance * 2)
	marker.CFrame = CFrame.new(position + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, 0, math.pi / 2)
	marker.Parent = workspace
	local arrow = Instance.new("BillboardGui")
	arrow.Size = UDim2.fromOffset(130, 50)
	arrow.StudsOffsetWorldSpace = Vector3.new(0, 24, 0)
	arrow.AlwaysOnTop = true
	arrow.Parent = marker
	local text = Ui.label(arrow, "⬇ YOURS", 26, Ui.Gold, full, UDim2.new())
	text.TextStrokeTransparency = 0.2
	plotMarker = marker
end

local function drawCarrying()
	local carrying = player:GetAttribute("Carrying")
	carryPanel.Visible = type(carrying) == "number" and state:GetAttribute("Phase") == "Play"
	if type(carrying) == "number" then
		local challenge = Seasons.challenge(state:GetAttribute("Challenge") :: any)
		local unit = if challenge then challenge.unit else "pieces"
		if player:GetAttribute("PlotPosition") == nil then
			carryText.Text = "All done, great job!"
		elseif carrying >= Config.CarryLimit then
			carryText.Text = "Hands full! Run to your plot"
		else
			carryText.Text = `Carrying {carrying} of {Config.CarryLimit} {unit}`
		end
	end
end

------------------------------------------------------------------ pop-up messages

local function toast(text: string, kind: string)
	local colors: { [string]: Color3 } = { good = Ui.Good, gold = Ui.Gold, bad = Ui.Bad, photo = Ui.Photo }
	local label = Ui.label(gui, text, 32, colors[kind] or Ui.White, UDim2.fromOffset(600, 44), UDim2.fromScale(0.5, 0.62))
	label.AnchorPoint = center
	label.TextStrokeTransparency = 0.3
	local info = TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local tween = TweenService:Create(label, info, {
		Position = UDim2.fromScale(0.5, 0.52),
		TextTransparency = 1,
		TextStrokeTransparency = 1,
	})
	tween.Completed:Once(function()
		label:Destroy()
	end)
	tween:Play()
end

notifyRemote.OnClientEvent:Connect(function(text: string, kind: string)
	toast(text, kind)
	Effects.play(kind)
	if kind == "photo" then
		flash.BackgroundTransparency = 0.1
		TweenService:Create(flash, TweenInfo.new(0.45), { BackgroundTransparency = 1 }):Play()
	end
end)

fireworkRemote.OnClientEvent:Connect(Effects.firework)

------------------------------------------------------------------ results

-- Sits to the side so the podium stays in view.
local resultsPanel = Ui.card(gui, "Results", UDim2.fromOffset(460, 330), UDim2.new(1, -14, 0.55, 0), Vector2.new(1, 0.5))
resultsPanel.Visible = false
Ui.stroke(resultsPanel, Ui.Gold, 3)
local resultsTitle = Ui.label(resultsPanel, "", 28, Ui.Gold, UDim2.new(1, -20, 0, 44), UDim2.fromOffset(10, 10))
local resultsMine = Ui.label(resultsPanel, "", 19, Ui.White, UDim2.new(1, -20, 0, 40), UDim2.new(0, 10, 1, -50))
local resultRows: { { name: TextLabel, score: TextLabel, points: TextLabel } } = {}
for i = 1, ROWS do
	local y = 62 + (i - 1) * 42
	local row = {
		name = Ui.label(resultsPanel, "", 22, Ui.White, UDim2.fromOffset(210, 38), UDim2.fromOffset(24, y)),
		score = Ui.label(resultsPanel, "", 16, Ui.Muted, UDim2.fromOffset(120, 38), UDim2.fromOffset(232, y)),
		points = Ui.label(resultsPanel, "", 22, Ui.Good, UDim2.fromOffset(80, 38), UDim2.fromOffset(356, y)),
	}
	row.name.TextXAlignment = Enum.TextXAlignment.Left
	row.name.TextTruncate = Enum.TextTruncate.AtEnd
	row.name.TextWrapped = false
	row.points.TextXAlignment = Enum.TextXAlignment.Right
	resultRows[i] = row
end

-- In a narrow window there is no room beside the podium, so show the top three
-- along the bottom instead.
layoutResults = function(small: boolean)
	resultsPanel.Size = UDim2.fromOffset(460, if small then 246 else 330)
	resultsPanel.Position = if small then UDim2.new(0.5, 0, 1, -14) else UDim2.new(1, -14, 0.55, 0)
	resultsPanel.AnchorPoint = if small then bottom else Vector2.new(1, 0.5)
	for i, row in resultRows do
		local visible = i <= 3 or not small
		row.name.Visible = visible
		row.score.Visible = visible
		row.points.Visible = visible
	end
end
rescale()

resultsRemote.OnClientEvent:Connect(function(challengeId: string, placed: { any })
	local challenge = Seasons.challenge(challengeId)
	if not challenge then
		return
	end
	resultsTitle.Text = `{challenge.icon} {challenge.title}`
	local medals = { "🥇", "🥈", "🥉", "4.", "5." }
	for i, row in resultRows do
		local entry = placed[i]
		row.name.Text = if entry then `{medals[i]} {entry.name}` else ""
		row.score.Text = if entry then `{entry.score} {challenge.unit}` else ""
		row.points.Text = if entry then `+{entry.points}` else ""
	end
	resultsMine.Text = "You can join in next round!"
	for _, entry in placed do
		if entry.userId == player.UserId then
			if entry.score == 0 then
				resultsMine.Text = "No points this time. You will get it next round!"
			else
				resultsMine.Text = `You came number {entry.place} and earned {entry.points} season points`
			end
		end
	end
	resultsPanel.Visible = true
end)

------------------------------------------------------------------ keeping it all in step

local function drawPhase()
	local phase = state:GetAttribute("Phase")
	local challenge = Seasons.challenge(state:GetAttribute("Challenge") :: any)
	local playingPhoto = phase == "Play" and challenge ~= nil and challenge.mode == "Photo"

	votePanel.Visible = phase == "Vote"
	howPanel.Visible = phase == "Ready"
	scorePanel.Visible = phase == "Play" or phase == "Finish"
	photoButton.Visible = playingPhoto
	if phase ~= "Results" then
		resultsPanel.Visible = false
	end

	if phase == "Vote" then
		titleText.Text = "Pick a challenge"
		drawVotes()
	elseif phase == "Waiting" or not challenge then
		titleText.Text = "Welcome!"
	elseif phase == "Finish" then
		titleText.Text = "Finished!"
	elseif phase == "Results" then
		titleText.Text = "Results"
	else
		titleText.Text = challenge.title
		howIcon.Text = challenge.icon
		howTitle.Text = challenge.title
		howText.Text = challenge.how
	end
	drawCarrying()
end

local function drawSeason()
	local season = Seasons.byId(state:GetAttribute("Season") :: any)
	if season then
		seasonText.Text = `{season.icon} {season.name}`
		accent = season.theme.accent
		bannerEdge.Color = accent
		photoEdge.Color = accent
		Effects.setWeather(season.theme.weather)
	end
end

state.AttributeChanged:Connect(function(name)
	if name == "Phase" or name == "Challenge" then
		drawPhase()
	elseif name == "Season" then
		drawSeason()
	elseif string.match(name, "^Vote") or string.match(name, "^Option") then
		drawVotes()
	end
end)

player.AttributeChanged:Connect(function(name)
	if name == "Vote" then
		drawVotes()
	elseif name == "Carrying" then
		drawCarrying()
	elseif name == "PlotPosition" then
		drawPlot()
		drawCarrying()
	end
end)

UserInputService.InputBegan:Connect(function(input, typing)
	if typing then
		return
	end
	local votes = { [Enum.KeyCode.One] = 1, [Enum.KeyCode.Two] = 2, [Enum.KeyCode.Three] = 3 }
	if input.KeyCode == Enum.KeyCode.F or input.KeyCode == Enum.KeyCode.ButtonX then
		snap()
	elseif votes[input.KeyCode] and votePanel.Visible then
		voteRemote:FireServer(votes[input.KeyCode])
	end
end)

drawSeason()
drawPhase()
drawPlot()

local lastSecond = -1
while true do
	local endsAt = state:GetAttribute("EndsAt")
	local phase = state:GetAttribute("Phase")
	if type(endsAt) == "number" and phase ~= "Waiting" then
		local left = math.max(0, math.ceil(endsAt - workspace:GetServerTimeNow()))
		timerText.Text = if left >= 60 then string.format("%d:%02d", left // 60, left % 60) else tostring(left)
		timerText.TextColor3 = if left <= 10 and phase == "Play" then Ui.Bad else Ui.Gold
		if left ~= lastSecond and left <= 5 and left > 0 and (phase == "Play" or phase == "Ready") then
			Effects.play("tick")
		end
		lastSecond = left
	else
		timerText.Text = ""
	end
	if scorePanel.Visible then
		drawScores()
	end
	task.wait(0.2)
end
