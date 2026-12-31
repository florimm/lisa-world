--!strict
-- The things players race to build. Each one has a base that is always visible
-- and eight stages. A stage is a list of parts that starts out ghosted and turns
-- solid when a piece is delivered.
local Kit = require(script.Parent.Kit)

local rgb = Color3.fromRGB
local new, angles = CFrame.new, CFrame.Angles
local v3 = Vector3.new

local GOLD = rgb(255, 200, 40)
local WHITE = rgb(248, 250, 255)
local BLACK = rgb(28, 28, 34)
local WOOD = rgb(112, 76, 50)
local GREEN = rgb(34, 122, 68)
local NEON: Kit.Look = { material = Enum.Material.Neon, shadow = false }

type Stage = (group: Model) -> ()
type Target = { base: Stage, stages: { Stage } }

local BuildTargets = {}
BuildTargets.Stages = 8

local function ring(group: Model, cf: CFrame, count: number, radius: number, y: number, size: number, color: Color3)
	for i = 1, count do
		Kit.ball(group, size, cf * angles(0, i * math.pi * 2 / count + y, 0) * new(0, y, -radius), color, NEON)
	end
end

local targets: { [string]: (cf: CFrame) -> Target } = {}

targets.ChristmasTree = function(cf: CFrame): Target
	return {
		base = function(g: Model)
			Kit.cylinder(g, 1.8, 3.4, cf * new(0, 1.7, 0), WOOD)
			Kit.cone(g, 11, 5, 4, cf * new(0, 3, 0), GREEN)
		end,
		stages = {
			function(g: Model)
				Kit.cone(g, 8.4, 4.6, 4, cf * new(0, 7, 0), GREEN)
			end,
			function(g: Model)
				Kit.cone(g, 5.6, 4.4, 4, cf * new(0, 10.6, 0), GREEN)
			end,
			function(g: Model)
				ring(g, cf, 8, 5.5, 3.6, 1.1, rgb(228, 60, 70))
			end,
			function(g: Model)
				ring(g, cf, 6, 4.2, 7.6, 1, rgb(80, 160, 250))
			end,
			function(g: Model)
				ring(g, cf, 5, 2.8, 11.2, 0.9, rgb(250, 150, 50))
			end,
			function(g: Model)
				ring(g, cf, 14, 4.4, 5, 0.45, rgb(255, 240, 170))
			end,
			function(g: Model)
				Kit.block(g, v3(2, 1.6, 2), cf * new(4, 0.8, -3.6), rgb(170, 90, 210))
				Kit.block(g, v3(0.4, 1.7, 2.1), cf * new(4, 0.8, -3.6), GOLD)
				Kit.block(g, v3(1.8, 2.2, 1.8), cf * new(-3.8, 1.1, -3.8), rgb(228, 60, 70))
				Kit.block(g, v3(0.4, 2.3, 1.9), cf * new(-3.8, 1.1, -3.8), WHITE)
			end,
			function(g: Model)
				Kit.block(g, v3(1.8, 1.8, 0.6), cf * new(0, 15.8, 0), GOLD, NEON)
				Kit.block(g, v3(1.8, 1.8, 0.6), cf * new(0, 15.8, 0) * angles(0, 0, math.pi / 4), GOLD, NEON)
			end,
		},
	}
end

targets.Snowman = function(cf: CFrame): Target
	return {
		base = function(g: Model)
			Kit.cylinder(g, 9, 0.6, cf * new(0, 0.3, 0), WHITE)
		end,
		stages = {
			function(g: Model)
				Kit.ball(g, 6, cf * new(0, 2.8, 0), WHITE)
			end,
			function(g: Model)
				Kit.ball(g, 4.6, cf * new(0, 6.8, 0), WHITE)
			end,
			function(g: Model)
				Kit.ball(g, 3.4, cf * new(0, 10, 0), WHITE)
			end,
			function(g: Model)
				for _, x in { -1, 1 } do
					Kit.cylinder(g, 0.4, 4, cf * new(x * 3.6, 7.6, 0) * angles(0, 0, -x * 1.1), WOOD)
				end
			end,
			function(g: Model)
				for i = 0, 2 do
					Kit.ball(g, 0.6, cf * new(0, 5.8 + i, -2.25), BLACK)
				end
			end,
			function(g: Model)
				for _, x in { -0.65, 0.65 } do
					Kit.ball(g, 0.55, cf * new(x, 10.6, -1.5), BLACK)
				end
				Kit.cylinder(g, 0.6, 1.8, cf * new(0, 10, -2.3) * angles(math.pi / 2, 0, 0), rgb(250, 130, 40))
			end,
			function(g: Model)
				Kit.cylinder(g, 3.8, 0.8, cf * new(0, 8.6, 0), rgb(214, 60, 70))
				Kit.block(g, v3(0.8, 2.4, 0.4), cf * new(1, 7.4, -2.3), rgb(214, 60, 70))
			end,
			function(g: Model)
				Kit.cylinder(g, 3.8, 0.4, cf * new(0, 11.4, 0), BLACK)
				Kit.cylinder(g, 2.6, 2.2, cf * new(0, 12.6, 0), BLACK)
			end,
		},
	}
end

targets.Garden = function(cf: CFrame): Target
	local colors = { rgb(228, 60, 70), rgb(250, 208, 92), rgb(240, 110, 170), rgb(170, 90, 210) }
	local stages: { Stage } = {}
	for i = 1, 8 do
		table.insert(stages, function(g: Model)
			local column, row = (i - 1) % 4, (i - 1) // 4
			local spot = cf * new(-4.5 + column * 3, 1, 2 - row * 4)
			local height = 3.4 + (i % 3) * 0.6
			Kit.cylinder(g, 0.4, height, spot * new(0, height / 2, 0), rgb(70, 150, 70))
			for petal = 0, 4 do
				Kit.ball(g, 1.1, spot * new(0, height, 0) * angles(0, petal * math.pi * 0.4, 0) * new(0, 0, -0.8), colors[(i - 1) % 4 + 1])
			end
			Kit.ball(g, 1, spot * new(0, height + 0.3, 0), WHITE)
		end)
	end
	return {
		base = function(g: Model)
			Kit.block(g, v3(14, 1, 9), cf * new(0, 0.5, 0), rgb(116, 78, 54))
			for _, z in { -4.7, 4.7 } do
				Kit.block(g, v3(14.8, 1.6, 0.5), cf * new(0, 0.8, z), rgb(190, 150, 106))
			end
			for _, x in { -7.2, 7.2 } do
				Kit.block(g, v3(0.5, 1.6, 9.4), cf * new(x, 0.8, 0), rgb(190, 150, 106))
			end
		end,
		stages = stages,
	}
end

targets.Sandcastle = function(cf: CFrame): Target
	local sand = rgb(222, 184, 116)
	local function tower(x: number, z: number): Stage
		return function(g: Model)
			Kit.cylinder(g, 3.2, 6, cf * new(x, 3.6, z), sand)
			Kit.cone(g, 3.8, 2.4, 4, cf * new(x, 6.6, z), rgb(200, 150, 86))
		end
	end
	return {
		base = function(g: Model)
			Kit.cylinder(g, 15, 0.6, cf * new(0, 0.3, 0), sand)
		end,
		stages = {
			function(g: Model)
				Kit.block(g, v3(8, 3.6, 8), cf * new(0, 2.4, 0), sand)
			end,
			tower(-4, -4),
			tower(4, -4),
			tower(-4, 4),
			tower(4, 4),
			function(g: Model)
				Kit.cylinder(g, 4.4, 5, cf * new(0, 6.7, 0), sand)
				Kit.cone(g, 5.2, 3, 4, cf * new(0, 9.2, 0), rgb(200, 150, 86))
			end,
			function(g: Model)
				Kit.block(g, v3(2.2, 2.8, 0.5), cf * new(0, 2, -4.1), WOOD)
				for _, x in { -2.4, 2.4 } do
					Kit.ball(g, 0.9, cf * new(x, 3, -4), WHITE)
				end
			end,
			function(g: Model)
				Kit.cylinder(g, 0.3, 4, cf * new(0, 14, 0), WHITE)
				Kit.block(g, v3(2.6, 1.6, 0.2), cf * new(1.4, 15.1, 0), rgb(228, 60, 70))
			end,
		},
	}
end

targets.Scarecrow = function(cf: CFrame): Target
	local straw = rgb(240, 204, 96)
	local shirt = rgb(196, 70, 60)
	return {
		base = function(g: Model)
			Kit.cylinder(g, 9, 0.6, cf * new(0, 0.3, 0), rgb(116, 78, 54))
			Kit.cylinder(g, 0.7, 8, cf * new(0, 4, 0.6), WOOD)
			Kit.block(g, v3(9, 0.6, 0.6), cf * new(0, 6.6, 0.6), WOOD)
		end,
		stages = {
			function(g: Model)
				for _, x in { -0.8, 0.8 } do
					Kit.block(g, v3(1.4, 2.8, 1.4), cf * new(x, 2.6, 0), rgb(70, 96, 150))
				end
			end,
			function(g: Model)
				Kit.block(g, v3(3.2, 3.4, 2), cf * new(0, 5.6, 0), shirt)
			end,
			function(g: Model)
				Kit.block(g, v3(2.8, 1.4, 1.5), cf * new(-3, 6.6, 0), shirt)
			end,
			function(g: Model)
				Kit.block(g, v3(2.8, 1.4, 1.5), cf * new(3, 6.6, 0), shirt)
			end,
			function(g: Model)
				for _, x in { -4.7, 4.7 } do
					Kit.ball(g, 1.4, cf * new(x, 6.6, 0), straw)
				end
			end,
			function(g: Model)
				Kit.ball(g, 3, cf * new(0, 8.7, 0), rgb(236, 206, 150))
			end,
			function(g: Model)
				for _, x in { -0.6, 0.6 } do
					Kit.ball(g, 0.5, cf * new(x, 9, -1.35), BLACK)
				end
				Kit.ball(g, 0.5, cf * new(0, 8.6, -1.5), rgb(250, 130, 40))
				Kit.block(g, v3(1.4, 0.25, 0.3), cf * new(0, 8, -1.35), BLACK)
			end,
			function(g: Model)
				Kit.cylinder(g, 4.6, 0.4, cf * new(0, 9.9, 0), straw)
				Kit.cone(g, 2.8, 2.2, 4, cf * new(0, 10, 0), straw)
			end,
		},
	}
end

function BuildTargets.has(name: string): boolean
	return targets[name] ~= nil
end

export type Built = { model: Model, reveal: (stage: number) -> () }

function BuildTargets.build(name: string, parent: Instance, cf: CFrame): Built
	local make = targets[name]
	assert(make, `No build target called {name}`)
	local target = make(cf)
	local model = Kit.model(parent, name, cf)
	target.base(model)

	local groups: { { { part: BasePart, solid: number } } } = {}
	for index, stage in target.stages do
		local group = Kit.model(model, `Stage{index}`, cf)
		stage(group)
		local parts = {}
		for _, child in group:GetChildren() do
			if child:IsA("BasePart") then
				table.insert(parts, { part = child, solid = child.Transparency })
				child.Transparency = 0.88
				child.CastShadow = false
			end
		end
		groups[index] = parts
	end

	return {
		model = model,
		reveal = function(stage: number)
			for _, entry in groups[stage] or {} do
				entry.part.Transparency = entry.solid
				entry.part.CastShadow = true
			end
		end,
	}
end

return BuildTargets
