--!strict
-- Builds the map for a season and answers "where is there room?" questions.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Seasons = require(ReplicatedStorage.Shared.Seasons)
local Kit = require(script.Parent.Kit)
local Props = require(script.Parent.Props)

local World = {}

type Circle = { x: number, z: number, r: number }

local obstacles: { Circle } = {}
local folder: Folder? = nil
local theme: Seasons.Theme? = nil

World.PodiumCFrame = CFrame.new(0, 1, -30) * CFrame.Angles(0, math.pi, 0)

local function clear(x: number, z: number, radius: number): boolean
	for _, circle in obstacles do
		local dx, dz, gap = circle.x - x, circle.z - z, circle.r + radius
		if dx * dx + dz * dz < gap * gap then
			return false
		end
	end
	return true
end

-- A random spot on the ground between two distances from the plaza, away from
-- scenery and from anything in `avoid`.
function World.freePoint(rng: Random, minRadius: number, maxRadius: number, clearance: number, avoid: { Vector3 }?, gap: number?): Vector3
	local x, z = 0, minRadius
	for _ = 1, 60 do
		local angle = rng:NextNumber(0, math.pi * 2)
		-- Square root keeps the spread even instead of bunching near the middle.
		local radius = math.sqrt(rng:NextNumber(minRadius * minRadius, maxRadius * maxRadius))
		x, z = math.cos(angle) * radius, math.sin(angle) * radius
		local free = clear(x, z, clearance)
		if free and avoid then
			for _, other in avoid do
				local dx, dz = other.X - x, other.Z - z
				if dx * dx + dz * dz < (gap or 0) ^ 2 then
					free = false
					break
				end
			end
		end
		if free then
			break
		end
	end
	return Vector3.new(x, 0, z)
end

-- Build plots sit in a ring around the plaza and face it.
function World.plotCFrame(index: number): CFrame
	local angle = (index - 1) / Config.MaxPlots * math.pi * 2
	local position = Vector3.new(math.sin(angle), 0, math.cos(angle)) * Config.PlotRadius
	return CFrame.lookAt(position, Vector3.zero)
end

-- Starting places in a circle around the plaza, facing out.
function World.startCFrame(index: number, count: number): CFrame
	local angle = (index - 1) / math.max(count, 1) * math.pi * 2
	local position = Vector3.new(math.sin(angle), 0, math.cos(angle)) * (Config.PlazaRadius + 6)
	return CFrame.lookAt(position, position * 2) + Vector3.new(0, 4, 0)
end

local function buildPlaza(parent: Instance, season: Seasons.Season)
	local look = season.theme
	local solid: Kit.Look = { collide = true, material = Enum.Material.Concrete }
	Kit.cylinder(parent, Config.PlazaRadius * 2 + 6, 0.5, CFrame.new(0, 0.25, 0), look.path, solid)
	Kit.cylinder(parent, Config.PlazaRadius * 2, 1, CFrame.new(0, 0.5, 0), look.plaza, solid)
	Kit.cylinder(parent, 26, 1.2, CFrame.new(0, 0.6, 0), look.path, solid)

	-- Clients fade anything tagged Fade that gets between the camera and the player.
	Props.build(look.centerpiece, parent, CFrame.new(0, 1.2, 0)):AddTag("Fade")
	Props.build("Podium", parent, World.PodiumCFrame, { color = look.accent })

	local lisa = CFrame.lookAt(Vector3.new(15, 1, 22), Vector3.new(4, 1, 34))
	local host = Props.build("Lisa", parent, lisa, { color = look.accent })
	local hostPart = host:FindFirstChildWhichIsA("BasePart")
	if hostPart then
		Kit.label(hostPart, "Lisa", Color3.new(1, 1, 1), 9)
	end

	for i = 0, 7 do
		local spot = CFrame.Angles(0, i * math.pi / 4 + math.pi / 8, 0) * CFrame.new(0, 1, -(Config.PlazaRadius - 3))
		Props.build("Lamp", parent, spot, { color = if i % 2 == 0 then look.accent else look.accent2 })
	end
	for i = 0, 3 do
		local spot = CFrame.Angles(0, i * math.pi / 2 + math.pi / 4, 0) * CFrame.new(0, 1, -30)
		Props.build("Bench", parent, spot * CFrame.Angles(0, math.pi, 0), { color = look.accent2 })
	end

	-- The big sign, to the right of the spawn so the centrepiece does not hide it.
	local sign = CFrame.lookAt(Vector3.new(28, 0, -8), Vector3.new(0, 0, 33))
	for _, x in { -14, 14 } do
		Kit.cylinder(parent, 1.6, 18, sign * CFrame.new(x, 9, 0), look.accent2, { collide = true })
	end
	local board = Kit.block(parent, Vector3.new(34, 9, 1), sign * CFrame.new(0, 17, 0), look.accent)
	board.Name = "Sign"
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 30
	gui.Parent = board
	Kit.text(gui, "LISA WORLD", Color3.new(1, 1, 1), UDim2.fromScale(0.94, 0.6), UDim2.fromScale(0.03, 0.04))
	Kit.text(gui, `{season.icon} {season.name}`, Color3.fromRGB(255, 236, 170), UDim2.fromScale(0.94, 0.28), UDim2.fromScale(0.03, 0.66))
end

local function buildScenery(parent: Instance, look: Seasons.Theme, rng: Random)
	-- A cobbled ring that joins up the build plots.
	for i = 1, Config.MaxPlots do
		local cf = World.plotCFrame(i)
		Kit.cylinder(parent, 18, 0.2, cf * CFrame.new(0, 0.1, 0), look.path, { shadow = false })
	end

	for i = 1, 8 do
		local angle = (i + 0.5) / 8 * math.pi * 2
		local position = Vector3.new(math.sin(angle), 0, math.cos(angle)) * 165
		Props.build("House", parent, CFrame.lookAt(position, Vector3.zero), { color = look.roof, rng = rng })
		table.insert(obstacles, { x = position.X, z = position.Z, r = 14 })
	end

	for _ = 1, 85 do
		local position = World.freePoint(rng, 98, Config.WorldRadius + 14, 11)
		if clear(position.X, position.Z, 6) then
			local kind = look.trees[rng:NextInteger(1, #look.trees)]
			local turn = CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)
			local tree = Props.build(kind, parent, CFrame.new(position) * turn, {
				color = look.leaf[rng:NextInteger(1, #look.leaf)],
				rng = rng,
			})
			tree:AddTag("Fade")
			table.insert(obstacles, { x = position.X, z = position.Z, r = 4 })
		end
	end

	-- Soft hills hide the edge, and invisible walls stop anyone falling off.
	for i = 1, 28 do
		local angle = i / 28 * math.pi * 2
		local size = rng:NextNumber(56, 84)
		local position = Vector3.new(math.sin(angle) * 262, -size * 0.18, math.cos(angle) * 262)
		Kit.ball(parent, size, CFrame.new(position), look.ground, { material = look.groundMaterial, shadow = false })
	end
	for i = 0, 3 do
		local cf = CFrame.Angles(0, i * math.pi / 2, 0) * CFrame.new(0, 40, -218)
		Kit.block(parent, Vector3.new(440, 80, 2), cf, look.ground, { transparency = 1, collide = true, shadow = false })
	end
end

local function light(look: Seasons.Theme)
	-- Studio brightens places from older file formats and adds a retro colour
	-- filter when it opens them, which bleaches pale colours. Undo both.
	Lighting.Brightness = 1.4
	local filter = Lighting:FindFirstChild("ColorGrading")
	if filter then
		filter:Destroy()
	end
	Lighting.ClockTime = look.clock
	Lighting.Ambient = look.ambient
	Lighting.OutdoorAmbient = look.ambient
	local found = Lighting:FindFirstChild("SeasonHaze")
	local haze = if found and found:IsA("Atmosphere") then found else Instance.new("Atmosphere")
	haze.Name = "SeasonHaze"
	haze.Color = look.haze
	haze.Density = 0.22
	haze.Offset = 0.1
	haze.Haze = 1
	haze.Parent = Lighting
end

function World.setClock(clock: number?)
	if theme then
		Lighting.ClockTime = clock or theme.clock
	end
end

function World.build(season: Seasons.Season)
	local old = folder
	obstacles = {}
	theme = season.theme

	local root = Instance.new("Folder")
	root.Name = "SeasonWorld"
	folder = root

	local ground = workspace:FindFirstChild("Ground")
	if ground and ground:IsA("BasePart") then
		ground.Color = season.theme.ground
		ground.Material = season.theme.groundMaterial
	end

	buildPlaza(root, season)
	buildScenery(root, season.theme, Random.new(2026))
	light(season.theme)

	root.Parent = workspace
	if old then
		old:Destroy()
	end
end

return World
