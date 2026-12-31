--!strict
-- Everything you can see: scenery, things to pick up, and mascots.
-- Each builder draws into `m` around `cf`, whose origin is on the ground.
local Kit = require(script.Parent.Kit)

local rgb = Color3.fromRGB
local new, angles = CFrame.new, CFrame.Angles
local v3 = Vector3.new

export type Options = { color: Color3?, golden: boolean?, rng: Random? }
type Builder = (m: Model, cf: CFrame, color: Color3, options: Options) -> ()

local GOLD = rgb(255, 200, 40)
local WHITE = rgb(248, 250, 255)
local BLACK = rgb(28, 28, 34)
local WOOD = rgb(112, 76, 50)
local SKIN = rgb(244, 204, 170)
local BRIGHT = {
	rgb(228, 60, 70),
	rgb(60, 140, 230),
	rgb(66, 186, 104),
	rgb(250, 150, 50),
	rgb(170, 90, 210),
	rgb(240, 110, 170),
}

local SOLID: Kit.Look = { collide = true }
local NEON: Kit.Look = { material = Enum.Material.Neon, shadow = false }

local Props = {}
local builders: { [string]: Builder } = {}

------------------------------------------------------------------ scenery

local function fir(m: Model, cf: CFrame, color: Color3, snowy: boolean)
	Kit.cylinder(m, 2.2, 4, cf * new(0, 2, 0), WOOD, SOLID)
	for tier = 0, 2 do
		local width = 13 - tier * 3.4
		local base = 3.2 + tier * 4.4
		Kit.cone(m, width, 5.4, 3, cf * new(0, base, 0), color, { collide = false })
		if snowy then
			Kit.cylinder(m, width * 0.42, 0.7, cf * new(0, base + 5.3, 0), WHITE, { shadow = false })
		end
	end
end

builders.Fir = function(m: Model, cf: CFrame, color: Color3)
	fir(m, cf, color, false)
end

builders.SnowyFir = function(m: Model, cf: CFrame, color: Color3)
	fir(m, cf, color, true)
end

builders.BareTree = function(m: Model, cf: CFrame)
	Kit.cylinder(m, 1.8, 10, cf * new(0, 5, 0), WOOD, SOLID)
	for i = 0, 4 do
		local arm = cf * new(0, 6 + i, 0) * angles(0, i * 2.4, 0) * angles(0, 0, -0.9)
		Kit.cylinder(m, 0.7, 6, arm * new(0, 3, 0), WOOD)
	end
	Kit.ball(m, 2, cf * new(0, 10.2, 0), WHITE)
end

builders.RoundTree = function(m: Model, cf: CFrame, color: Color3)
	Kit.cylinder(m, 2, 8, cf * new(0, 4, 0), WOOD, SOLID)
	Kit.ball(m, 9, cf * new(0, 10, 0), color)
	Kit.ball(m, 6.5, cf * new(3.2, 8.4, 1), color)
	Kit.ball(m, 6, cf * new(-2.8, 9, -1.8), color)
end

builders.FlowerPatch = function(m: Model, cf: CFrame, _: Color3, options: Options)
	local rng = options.rng or Random.new(1)
	for i = 1, 6 do
		local spot = cf * angles(0, i * 1.05, 0) * new(0, 0, rng:NextNumber(1, 4))
		Kit.cylinder(m, 0.3, 2, spot * new(0, 1, 0), rgb(70, 150, 70))
		Kit.ball(m, 1.3, spot * new(0, 2.2, 0), BRIGHT[i])
	end
end

builders.Palm = function(m: Model, cf: CFrame, color: Color3)
	for i = 0, 4 do
		Kit.cylinder(m, 1.9 - i * 0.18, 3, cf * new(i * i * 0.16, 1.5 + i * 2.8, 0) * angles(0, 0, -i * 0.05), rgb(166, 126, 82), SOLID)
	end
	local top = cf * new(2.6, 14.4, 0)
	for i = 0, 6 do
		local frond = top * angles(0, i * math.pi * 2 / 7, 0)
		Kit.block(m, v3(1.8, 0.35, 4.4), frond * angles(0.25, 0, 0) * new(0, 0, -2.2), color)
		Kit.block(m, v3(1.4, 0.35, 4), frond * new(0, -0.1, -4.6) * angles(-0.55, 0, 0) * new(0, 0, -1.4), color)
	end
	Kit.ball(m, 1.3, top * new(0.7, -0.8, 0.5), WOOD)
	Kit.ball(m, 1.3, top * new(-0.6, -0.8, -0.6), WOOD)
end

builders.Umbrella = function(m: Model, cf: CFrame, _: Color3, options: Options)
	local rng = options.rng or Random.new(1)
	local color = BRIGHT[rng:NextInteger(1, #BRIGHT)]
	Kit.cylinder(m, 0.5, 8, cf * new(0, 4, 0), WHITE, SOLID)
	Kit.cone(m, 10, 2, 4, cf * new(0, 7.4, 0), color)
	Kit.block(m, v3(3.4, 0.4, 7), cf * new(4.4, 0.3, 0), WHITE)
	Kit.block(m, v3(1.1, 0.45, 7), cf * new(4.4, 0.3, 0), color)
end

builders.HayBale = function(m: Model, cf: CFrame)
	local straw = rgb(226, 190, 92)
	Kit.block(m, v3(6, 3, 3.6), cf * new(0, 1.5, 0), straw, SOLID)
	Kit.block(m, v3(5, 3, 3.4), cf * new(0.3, 4.5, 0) * angles(0, 0.3, 0), straw, SOLID)
	Kit.block(m, v3(0.4, 3.1, 3.7), cf * new(1.6, 1.5, 0), WOOD)
	Kit.block(m, v3(0.4, 3.1, 3.7), cf * new(-1.6, 1.5, 0), WOOD)
end

builders.House = function(m: Model, cf: CFrame, color: Color3, options: Options)
	local rng = options.rng or Random.new(1)
	local wall = ({ rgb(236, 220, 196), rgb(214, 148, 120), rgb(170, 196, 208), rgb(232, 206, 140) })[rng:NextInteger(1, 4)]
	Kit.block(m, v3(18, 11, 14), cf * new(0, 5.5, 0), wall, SOLID)
	-- Two wedges meet at the ridge.
	Kit.wedge(m, v3(20, 7, 8), cf * new(0, 14.5, -4), color, SOLID)
	Kit.wedge(m, v3(20, 7, 8), cf * new(0, 14.5, 4) * angles(0, math.pi, 0), color, SOLID)
	Kit.block(m, v3(2.4, 7, 2.4), cf * new(6, 17, 3), rgb(150, 86, 76))
	Kit.block(m, v3(4, 7, 0.4), cf * new(0, 3.5, -7.1), WOOD)
	Kit.ball(m, 0.5, cf * new(1.3, 3.5, -7.4), GOLD)
	for _, x in { -6, 6 } do
		Kit.block(m, v3(4.2, 4.2, 0.3), cf * new(x, 6, -7.05), WHITE)
		Kit.block(m, v3(3.5, 3.5, 0.4), cf * new(x, 6, -7.1), rgb(255, 224, 140), NEON)
	end
end

builders.Lamp = function(m: Model, cf: CFrame, color: Color3)
	Kit.cylinder(m, 0.6, 9, cf * new(0, 4.5, 0), BLACK, SOLID)
	Kit.cylinder(m, 1.8, 0.4, cf * new(0, 9, 0), BLACK)
	local bulb = Kit.ball(m, 1.8, cf * new(0, 10, 0), rgb(255, 226, 150), NEON)
	Kit.block(m, v3(0.2, 3, 1.8), cf * new(0, 7, 1.2), color)
	local light = Instance.new("PointLight")
	light.Color = rgb(255, 214, 140)
	light.Range = 26
	light.Brightness = 1.2
	light.Parent = bulb
end

builders.Bench = function(m: Model, cf: CFrame, color: Color3)
	Kit.block(m, v3(7, 0.5, 2), cf * new(0, 1.8, 0), color, SOLID)
	Kit.block(m, v3(7, 1.8, 0.4), cf * new(0, 3.2, 1), color, SOLID)
	Kit.block(m, v3(0.5, 1.8, 1.8), cf * new(-2.8, 0.9, 0), BLACK, SOLID)
	Kit.block(m, v3(0.5, 1.8, 1.8), cf * new(2.8, 0.9, 0), BLACK, SOLID)
end

builders.Podium = function(m: Model, cf: CFrame, color: Color3)
	Kit.block(m, v3(6, 4, 6), cf * new(0, 2, 0), rgb(226, 156, 16), SOLID)
	Kit.block(m, v3(6, 2.8, 6), cf * new(6, 1.4, 0), rgb(200, 208, 220), SOLID)
	Kit.block(m, v3(6, 1.8, 6), cf * new(-6, 0.9, 0), rgb(205, 130, 72), SOLID)
	Kit.block(m, v3(18.4, 0.6, 6.4), cf * new(0, 0.3, 0), color, SOLID)
end

------------------------------------------------------------------ plaza centrepieces

builders.GrandTree = function(m: Model, cf: CFrame)
	Kit.cylinder(m, 4, 5, cf * new(0, 2.5, 0), WOOD, SOLID)
	for tier = 0, 3 do
		local width, base = 20 - tier * 4.2, 4 + tier * 6
		Kit.cone(m, width, 7.4, 4, cf * new(0, base, 0), rgb(30, 112, 62))
		local count = 10 - tier * 2
		for i = 1, count do
			local spot = cf * angles(0, i * math.pi * 2 / count + tier, 0) * new(0, base + 0.6, -width / 2)
			Kit.ball(m, 1.3, spot, BRIGHT[(i + tier) % #BRIGHT + 1], NEON)
		end
	end
	Kit.block(m, v3(3, 3, 0.8), cf * new(0, 31, 0) * angles(0, 0, math.pi / 4), GOLD, NEON)
	Kit.block(m, v3(3, 3, 0.8), cf * new(0, 31, 0), GOLD, NEON)
end

local function snowman(m: Model, cf: CFrame, s: number)
	Kit.ball(m, 6 * s, cf * new(0, 2.6 * s, 0), WHITE, SOLID)
	Kit.ball(m, 4.4 * s, cf * new(0, 6.6 * s, 0), WHITE)
	Kit.ball(m, 3.2 * s, cf * new(0, 9.6 * s, 0), WHITE)
	Kit.cylinder(m, 0.6 * s, 1.8 * s, cf * new(0, 9.6 * s, -2.2 * s) * angles(math.pi / 2, 0, 0), rgb(250, 130, 40))
	for _, x in { -0.6, 0.6 } do
		Kit.ball(m, 0.5 * s, cf * new(x * s, 10.2 * s, -1.4 * s), BLACK)
	end
	Kit.cylinder(m, 3.6 * s, 0.4 * s, cf * new(0, 11 * s, 0), BLACK)
	Kit.cylinder(m, 2.4 * s, 2 * s, cf * new(0, 12 * s, 0), BLACK)
	Kit.cylinder(m, 3.7 * s, 0.8 * s, cf * new(0, 8.3 * s, 0), rgb(214, 60, 70))
end

builders.GrandSnowman = function(m: Model, cf: CFrame)
	snowman(m, cf, 2)
end

builders.GrandFlower = function(m: Model, cf: CFrame)
	Kit.cylinder(m, 14, 1.6, cf * new(0, 0.8, 0), rgb(150, 104, 74), SOLID)
	Kit.cylinder(m, 1.6, 18, cf * new(0, 9, 0), rgb(76, 160, 80), SOLID)
	local top = cf * new(0, 19, 0) * angles(-0.35, 0, 0)
	for i = 1, 8 do
		Kit.ball(m, 5.6, top * angles(0, 0, i * math.pi / 4) * new(0, 5, 0), BRIGHT[6])
	end
	Kit.ball(m, 6.6, top * new(0, 0, -0.4), GOLD)
end

builders.GrandIceCream = function(m: Model, cf: CFrame)
	Kit.cylinder(m, 10, 1.6, cf * new(0, 0.8, 0), rgb(255, 128, 66), SOLID)
	-- An upside-down cone.
	for i = 1, 8 do
		Kit.cylinder(m, 1 + i * 1.05, 1.6, cf * new(0, 1 + i * 1.6, 0), rgb(222, 164, 92), SOLID)
	end
	Kit.ball(m, 10, cf * new(0, 17.6, 0), rgb(250, 170, 196))
	Kit.ball(m, 8.6, cf * new(0, 23.4, 0), rgb(250, 240, 214))
	Kit.ball(m, 2.6, cf * new(0, 28.4, 0), rgb(214, 40, 60))
end

local function pumpkin(m: Model, cf: CFrame, s: number, color: Color3, look: Kit.Look?)
	for i = 0, 5 do
		Kit.ball(m, 2 * s, cf * angles(0, i * math.pi / 3, 0) * new(0, 1 * s, 0.55 * s), color, look)
	end
	Kit.cylinder(m, 0.4 * s, 0.8 * s, cf * new(0, 2.2 * s, 0), rgb(84, 122, 56))
end

builders.GrandPumpkin = function(m: Model, cf: CFrame)
	pumpkin(m, cf, 7, rgb(236, 120, 36), SOLID)
	for _, x in { -3, 3 } do
		Kit.block(m, v3(2.4, 2.4, 1), cf * new(x, 9.4, -10.1) * angles(0, 0, math.pi / 4), GOLD, NEON)
	end
	Kit.block(m, v3(7, 1.4, 1), cf * new(0, 5, -10.4), GOLD, NEON)
end

------------------------------------------------------------------ things to pick up

builders.Present = function(m: Model, cf: CFrame, color: Color3, options: Options)
	local box = if options.golden then GOLD else color
	local ribbon = if options.golden then WHITE else GOLD
	Kit.block(m, v3(2.4, 2, 2.4), cf * new(0, 1, 0), box)
	Kit.block(m, v3(2.6, 0.5, 2.6), cf * new(0, 2.1, 0), box)
	Kit.block(m, v3(0.5, 2.45, 2.7), cf * new(0, 1.2, 0), ribbon)
	Kit.block(m, v3(2.7, 2.45, 0.5), cf * new(0, 1.2, 0), ribbon)
	Kit.ball(m, 0.8, cf * new(0.4, 2.7, 0), ribbon)
	Kit.ball(m, 0.8, cf * new(-0.4, 2.7, 0), ribbon)
end

builders.Snowflake = function(m: Model, cf: CFrame, _: Color3, options: Options)
	local color = if options.golden then GOLD else rgb(150, 214, 255)
	for i = 0, 2 do
		Kit.block(m, v3(0.45, 3.6, 0.45), cf * new(0, 2.2, 0) * angles(0, 0, i * math.pi / 3), color, NEON)
	end
	Kit.ball(m, 1, cf * new(0, 2.2, 0), WHITE, NEON)
end

builders.Egg = function(m: Model, cf: CFrame, color: Color3, options: Options)
	local shell = if options.golden then GOLD else color
	Kit.ball(m, 2, cf * new(0, 1, 0), shell)
	Kit.ball(m, 1.6, cf * new(0, 1.65, 0), shell)
	Kit.cylinder(m, 2.06, 0.35, cf * new(0, 1.05, 0), WHITE)
end

builders.Shell = function(m: Model, cf: CFrame, color: Color3, options: Options)
	local shade = if options.golden then GOLD else color:Lerp(WHITE, 0.55)
	for i = -2, 2 do
		Kit.block(m, v3(0.55, 2.2 - math.abs(i) * 0.25, 0.5), cf * new(0, 0.3, 0) * angles(-0.3, 0, i * 0.36) * new(0, 1.1, 0), shade)
	end
	Kit.ball(m, 0.9, cf * new(0, 0.45, 0), WHITE)
end

builders.Pumpkin = function(m: Model, cf: CFrame, _: Color3, options: Options)
	pumpkin(m, cf, 1, if options.golden then GOLD else rgb(236, 120, 36))
end

builders.Bauble = function(m: Model, cf: CFrame, color: Color3)
	Kit.ball(m, 1.8, cf * new(0, 1.2, 0), color, { material = Enum.Material.Glass })
	Kit.cylinder(m, 0.6, 0.4, cf * new(0, 2.2, 0), GOLD)
end

builders.Snowball = function(m: Model, cf: CFrame)
	Kit.ball(m, 2.2, cf * new(0, 1.1, 0), rgb(196, 226, 255))
end

builders.Seedling = function(m: Model, cf: CFrame, color: Color3)
	Kit.cylinder(m, 1.5, 1.1, cf * new(0, 0.55, 0), rgb(190, 104, 70))
	Kit.cylinder(m, 0.25, 1.2, cf * new(0, 1.6, 0), rgb(70, 150, 70))
	Kit.ball(m, 0.9, cf * new(0, 2.4, 0), color)
end

builders.Bucket = function(m: Model, cf: CFrame, color: Color3)
	Kit.cylinder(m, 1.7, 1.7, cf * new(0, 0.85, 0), color)
	Kit.cylinder(m, 1.5, 0.4, cf * new(0, 1.8, 0), rgb(226, 196, 130))
end

builders.Straw = function(m: Model, cf: CFrame)
	local straw = rgb(240, 204, 96)
	Kit.cylinder(m, 1.2, 2.6, cf * new(0, 1.3, 0), straw)
	Kit.cylinder(m, 1.4, 0.4, cf * new(0, 1.3, 0), rgb(196, 70, 60))
end

builders.Rocket = function(m: Model, cf: CFrame, color: Color3)
	Kit.cylinder(m, 5, 0.4, cf * new(0, 0.2, 0), rgb(60, 62, 84))
	Kit.cylinder(m, 1.4, 4, cf * new(0, 3, 0), color)
	Kit.cylinder(m, 1.5, 0.6, cf * new(0, 3, 0), GOLD, NEON)
	Kit.cone(m, 1.8, 1.6, 4, cf * new(0, 5, 0), WHITE)
	Kit.cylinder(m, 0.3, 1.2, cf * new(0, 0.8, 0), WOOD)
end

------------------------------------------------------------------ mascots, facing -Z

local function eyes(m: Model, cf: CFrame, y: number, z: number, gap: number)
	for _, x in { -gap, gap } do
		Kit.ball(m, 0.4, cf * new(x, y, z), BLACK)
	end
end

local function person(m: Model, cf: CFrame, skin: Color3, top: Color3, bottom: Color3)
	for _, x in { -0.75, 0.75 } do
		Kit.block(m, v3(1.3, 2.4, 1.4), cf * new(x, 1.2, 0), bottom)
	end
	Kit.block(m, v3(3, 3, 1.8), cf * new(0, 3.9, 0), top)
	Kit.block(m, v3(1, 2.9, 1.2), cf * new(-2, 3.9, 0), top)
	-- One arm up, waving.
	Kit.block(m, v3(1, 2.9, 1.2), cf * new(2.2, 5.8, 0) * angles(0, 0, -0.35), top)
	Kit.ball(m, 1.1, cf * new(2.8, 7.4, 0), skin)
	Kit.block(m, v3(2.1, 2, 2), cf * new(0, 6.4, 0), skin)
	eyes(m, cf, 6.7, -1, 0.5)
end

builders.Santa = function(m: Model, cf: CFrame)
	local red = rgb(208, 36, 44)
	person(m, cf, SKIN, red, red)
	Kit.ball(m, 3.4, cf * new(0, 3.7, -0.5), red)
	Kit.block(m, v3(3.2, 0.6, 2), cf * new(0, 2.8, 0), BLACK)
	Kit.block(m, v3(0.9, 0.9, 0.3), cf * new(0, 2.8, -2.0), GOLD)
	Kit.block(m, v3(2.2, 1.4, 0.6), cf * new(0, 5.6, -1.1), WHITE)
	Kit.block(m, v3(1.4, 0.8, 0.6), cf * new(0, 4.7, -1.2), WHITE)
	Kit.ball(m, 0.5, cf * new(0, 6.35, -1.15), rgb(240, 150, 130))
	Kit.block(m, v3(2.5, 0.6, 2.4), cf * new(0, 7.5, 0), WHITE)
	Kit.cone(m, 2.2, 2, 4, cf * new(0, 7.7, 0), red)
	Kit.ball(m, 0.9, cf * new(0, 9.8, 0), WHITE)
	for _, x in { -0.75, 0.75 } do
		Kit.block(m, v3(1.4, 0.8, 1.7), cf * new(x, 0.4, -0.1), BLACK)
	end
end

-- Lisa hosts the game from the plaza.
builders.Lisa = function(m: Model, cf: CFrame, color: Color3)
	local hair = rgb(120, 70, 40)
	person(m, cf, SKIN, color, rgb(60, 84, 140))
	Kit.block(m, v3(2.4, 0.8, 2.3), cf * new(0, 7.6, 0), hair)
	Kit.block(m, v3(2.4, 3.2, 0.8), cf * new(0, 6, 1.1), hair)
	for _, x in { -1, 1 } do
		-- Long hair down each side, rosy cheeks, and the corners of a smile.
		Kit.block(m, v3(0.5, 3, 1.6), cf * new(x * 1.2, 6.1, 0.4), hair)
		Kit.cylinder(m, 0.45, 0.1, cf * new(x * 0.72, 6.2, -1) * angles(math.pi / 2, 0, 0), rgb(255, 160, 160))
		Kit.block(m, v3(0.35, 0.18, 0.1), cf * new(x * 0.38, 5.98, -1.02) * angles(0, 0, x * 0.7), rgb(190, 60, 70))
		-- A bow on top.
		Kit.block(m, v3(0.9, 0.8, 0.4), cf * new(x * 0.6, 8.3, -0.6) * angles(0, 0, x * 0.35), GOLD)
	end
	Kit.block(m, v3(0.6, 0.18, 0.1), cf * new(0, 5.86, -1.02), rgb(190, 60, 70))
	Kit.ball(m, 0.6, cf * new(0, 8.2, -0.7), rgb(255, 236, 150))
end

builders.Penguin = function(m: Model, cf: CFrame)
	local orange = rgb(250, 160, 50)
	Kit.ball(m, 4.4, cf * new(0, 2.6, 0), BLACK)
	Kit.ball(m, 3.8, cf * new(0, 2.5, -0.75), WHITE)
	Kit.ball(m, 3, cf * new(0, 5.4, 0), BLACK)
	for _, x in { -0.55, 0.55 } do
		Kit.ball(m, 1, cf * new(x, 5.9, -1), WHITE)
	end
	eyes(m, cf, 5.9, -1.42, 0.55)
	Kit.block(m, v3(0.8, 0.4, 1), cf * new(0, 5.4, -1.8), orange)
	for _, x in { -1, 1 } do
		Kit.block(m, v3(1.2, 0.4, 1.8), cf * new(x, 0.2, -0.6), orange)
		Kit.block(m, v3(0.4, 2.8, 1.4), cf * new(x * 2.3, 3, 0) * angles(0, 0, x * 0.35), BLACK)
	end
	Kit.cylinder(m, 2.9, 0.7, cf * new(0, 4.3, 0), rgb(214, 60, 70))
end

builders.Bunny = function(m: Model, cf: CFrame)
	local pink = rgb(250, 180, 200)
	Kit.ball(m, 4, cf * new(0, 2, 0), WHITE)
	Kit.ball(m, 2.6, cf * new(0, 2, -0.9), pink)
	Kit.ball(m, 3, cf * new(0, 5, -0.2), WHITE)
	eyes(m, cf, 5.4, -1.55, 0.6)
	Kit.ball(m, 0.5, cf * new(0, 4.9, -1.7), rgb(240, 110, 150))
	for _, x in { -0.8, 0.8 } do
		Kit.block(m, v3(0.9, 3.2, 0.5), cf * new(x, 7.6, 0) * angles(0, 0, -x * 0.2), WHITE)
		Kit.block(m, v3(0.5, 2.4, 0.2), cf * new(x, 7.6, -0.26) * angles(0, 0, -x * 0.2), pink)
		Kit.ball(m, 1.4, cf * new(x * 1.4, 0.6, -1.4), WHITE)
	end
	Kit.ball(m, 1.3, cf * new(0, 1.6, 2), WHITE)
end

builders.Flamingo = function(m: Model, cf: CFrame)
	local pink = rgb(250, 120, 160)
	for _, x in { -0.6, 0.6 } do
		Kit.cylinder(m, 0.3, 3.4, cf * new(x, 1.7, 0.4), rgb(236, 90, 120))
	end
	Kit.ball(m, 3.4, cf * new(0, 4.4, 0.4), pink)
	Kit.block(m, v3(3.8, 1.6, 2.6), cf * new(0, 4.7, 0.8), rgb(255, 150, 184))
	Kit.cylinder(m, 0.8, 4, cf * new(0, 6.6, -1.2) * angles(-0.2, 0, 0), pink)
	Kit.ball(m, 1.7, cf * new(0, 8.6, -1.7), pink)
	Kit.block(m, v3(0.5, 0.5, 1.2), cf * new(0, 8.4, -2.9), BLACK)
	-- Sunglasses.
	Kit.block(m, v3(1.8, 0.6, 0.3), cf * new(0, 8.9, -2.5), BLACK)
end

builders.Ghost = function(m: Model, cf: CFrame)
	local sheet: Kit.Look = { transparency = 0.15, shadow = false }
	Kit.ball(m, 4.4, cf * new(0, 6, 0), WHITE, sheet)
	Kit.cylinder(m, 4.4, 4, cf * new(0, 4, 0), WHITE, sheet)
	for i = 0, 5 do
		Kit.ball(m, 1.6, cf * angles(0, i * math.pi / 3, 0) * new(0, 2, -1.4), WHITE, sheet)
	end
	for _, x in { -0.8, 0.8 } do
		Kit.ball(m, 0.9, cf * new(x, 6.4, -1.9), BLACK)
		Kit.ball(m, 0.7, cf * new(x * 1.6, 5.5, -1.75), rgb(255, 170, 190))
	end
	Kit.ball(m, 0.7, cf * new(0, 5.4, -2.1), BLACK)
end

function Props.has(name: string): boolean
	return builders[name] ~= nil
end

function Props.randomColor(rng: Random): Color3
	return BRIGHT[rng:NextInteger(1, #BRIGHT)]
end

function Props.build(name: string, parent: Instance, cf: CFrame, options: Options?): Model
	local o: Options = options or {}
	local builder = builders[name]
	assert(builder, `No prop called {name}`)
	local model = Kit.model(parent, name, cf)
	builder(model, cf, o.color or BRIGHT[1], o)
	return model
end

return Props
