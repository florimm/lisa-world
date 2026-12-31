--!strict
-- Things only this player needs to see: weather, spinning pickups, fireworks, sounds.
local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Effects = {}

local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"

local function invisiblePart(position: Vector3, size: Vector3): Part
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Transparency = 1
	part.Size = size
	part.Position = position
	part.Parent = workspace
	return part
end

------------------------------------------------------------------ weather

local sky = invisiblePart(Vector3.new(0, 60, 0), Vector3.new(130, 1, 130))
sky.Name = "Weather"
local flakes = Instance.new("ParticleEmitter")
flakes.Texture = SPARKLE
flakes.EmissionDirection = Enum.NormalId.Bottom
flakes.Rate = 0
flakes.Rotation = NumberRange.new(0, 360)
flakes.SpreadAngle = Vector2.new(20, 20)
flakes.Parent = sky

local WEATHER: { [string]: { color: Color3, rate: number, size: number, speed: number, life: number } } = {
	Snow = { color = Color3.new(1, 1, 1), rate = 160, size = 0.55, speed = 9, life = 6 },
	Petals = { color = Color3.fromRGB(255, 176, 208), rate = 45, size = 0.7, speed = 6, life = 8 },
	Leaves = { color = Color3.fromRGB(232, 128, 44), rate = 45, size = 0.9, speed = 7, life = 7 },
}

function Effects.setWeather(name: string)
	local weather = WEATHER[name]
	if not weather then
		flakes.Rate = 0
		return
	end
	flakes.Rate = weather.rate
	flakes.Color = ColorSequence.new(weather.color)
	flakes.Size = NumberSequence.new(weather.size)
	flakes.Speed = NumberRange.new(weather.speed * 0.7, weather.speed)
	flakes.Lifetime = NumberRange.new(weather.life)
end

------------------------------------------------------------------ spinning pickups

local spinning: { [Model]: { home: CFrame, offset: number } } = {}

local function addSpin(instance: Instance)
	if instance:IsA("Model") then
		spinning[instance] = { home = instance:GetPivot(), offset = math.random() * 6 }
	end
end

CollectionService:GetInstanceAddedSignal("Spin"):Connect(addSpin)
CollectionService:GetInstanceRemovedSignal("Spin"):Connect(function(instance)
	spinning[instance :: Model] = nil
end)
for _, instance in CollectionService:GetTagged("Spin") do
	addSpin(instance)
end

RunService.RenderStepped:Connect(function()
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local eye = camera.CFrame.Position
	sky.Position = eye + Vector3.new(0, 34, 0)
	local t = os.clock()
	for model, spin in spinning do
		-- Far away ones can sit still.
		if (spin.home.Position - eye).Magnitude < 130 then
			local bob = 0.6 + math.sin(t * 2.4 + spin.offset) * 0.4
			model:PivotTo(spin.home * CFrame.new(0, bob, 0) * CFrame.Angles(0, t * 1.6 + spin.offset, 0))
		end
	end
end)

------------------------------------------------------------------ see-through trees

type Fading = { parts: { BasePart }, position: Vector3, radius: number, faded: boolean }
local fading: { [Model]: Fading } = {}

local function addFade(instance: Instance)
	if instance:IsA("Model") then
		local parts = {}
		for _, item in instance:GetDescendants() do
			if item:IsA("BasePart") then
				table.insert(parts, item)
			end
		end
		local size = instance:GetExtentsSize()
		fading[instance] = {
			parts = parts,
			position = instance:GetPivot().Position,
			radius = math.max(size.X, size.Z) / 2 + 1,
			faded = false,
		}
	end
end

CollectionService:GetInstanceAddedSignal("Fade"):Connect(function(instance)
	-- The parts of a new tree can arrive just after the tree itself.
	task.delay(1, function()
		if instance.Parent then
			addFade(instance)
		end
	end)
end)
CollectionService:GetInstanceRemovedSignal("Fade"):Connect(function(instance)
	fading[instance :: Model] = nil
end)
for _, instance in CollectionService:GetTagged("Fade") do
	addFade(instance)
end

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

task.spawn(function()
	while true do
		task.wait(0.1)
		local camera = workspace.CurrentCamera
		local character = Players.LocalPlayer.Character
		if not camera or not character then
			continue
		end
		local from = flat(camera.CFrame.Position)
		local line = flat(character:GetPivot().Position) - from
		local length = line:Dot(line)
		for _, tree in fading do
			local along = if length > 0.01 then math.clamp((tree.position - from):Dot(line) / length, 0, 1) else 0
			local gap = (flat(tree.position) - (from + line * along)).Magnitude
			local blocked = gap < tree.radius
			if blocked ~= tree.faded then
				tree.faded = blocked
				for _, part in tree.parts do
					part.LocalTransparencyModifier = if blocked then 0.75 else 0
				end
			end
		end
	end
end)

------------------------------------------------------------------ fireworks

function Effects.firework(position: Vector3, color: Color3)
	local shell = invisiblePart(position - Vector3.new(0, 50, 0), Vector3.one)
	shell.Shape = Enum.PartType.Ball
	shell.Material = Enum.Material.Neon
	shell.Color = color
	shell.Transparency = 0
	local rise = TweenService:Create(shell, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = position })
	rise:Play()
	rise.Completed:Once(function()
		shell.Transparency = 1
		local burst = Instance.new("ParticleEmitter")
		burst.Texture = SPARKLE
		burst.Color = ColorSequence.new(color)
		-- Additive light looks great at night and washes out by day.
		local dark = Lighting.ClockTime > 19 or Lighting.ClockTime < 6
		burst.LightEmission = if dark then 1 else 0.2
		burst.Rate = 0
		burst.Speed = NumberRange.new(22, 34)
		burst.SpreadAngle = Vector2.new(180, 180)
		burst.Lifetime = NumberRange.new(1.2, 1.8)
		burst.Drag = 1.6
		burst.Acceleration = Vector3.new(0, -8, 0)
		burst.Size = NumberSequence.new(2.4, 0)
		burst.Parent = shell
		burst:Emit(120)
		local glow = Instance.new("PointLight")
		glow.Color = color
		glow.Range = 40
		glow.Brightness = 1.5
		glow.Parent = shell
		TweenService:Create(glow, TweenInfo.new(1.2), { Brightness = 0 }):Play()
	end)
	Debris:AddItem(shell, 4)
end

------------------------------------------------------------------ sounds that ship with Roblox

local function sound(id: string, volume: number, speed: number): Sound
	local made = Instance.new("Sound")
	made.SoundId = id
	made.Volume = volume
	made.PlaybackSpeed = speed
	made.Parent = SoundService
	return made
end

local sounds = {
	good = sound("rbxasset://sounds/electronicpingshort.wav", 0.5, 1),
	gold = sound("rbxasset://sounds/electronicpingshort.wav", 0.7, 1.5),
	photo = sound("rbxasset://sounds/snap.mp3", 0.8, 1),
	tick = sound("rbxasset://sounds/clickfast.wav", 0.5, 1),
}

function Effects.play(name: string)
	local found = (sounds :: { [string]: Sound })[name]
	if found then
		SoundService:PlayLocalSound(found)
	end
end

return Effects
