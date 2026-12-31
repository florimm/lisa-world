--!strict
-- Stand next to a rocket until the fuse catches. Launch the most.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Rules = require(ReplicatedStorage.Shared.Rules)
local Props = require(script.Parent.Parent.Props)
local World = require(script.Parent.Parent.World)
local Types = require(script.Parent.Types)

type Rocket = {
	model: Model,
	position: Vector3,
	color: Color3,
	holder: Player?,
	progress: number,
}

return function(ctx: Types.Context): Types.Mode
	local rockets: { Rocket } = {}

	local function spawnRocket()
		local avoid = {}
		for _, rocket in rockets do
			table.insert(avoid, rocket.position)
		end
		local position = World.freePoint(ctx.rng, Config.PlazaRadius + 10, 160, 5, avoid, 14)
		local color = Props.randomColor(ctx.rng)
		local model = Props.build(ctx.challenge.prop, ctx.folder, CFrame.new(position), { color = color })
		table.insert(rockets, { model = model, position = position, color = color, holder = nil, progress = 0 })
	end

	for _ = 1, 22 + 4 * ctx.playerCount do
		spawnRocket()
	end

	return {
		addPlayer = function()
			return nil
		end,
		removePlayer = function() end,

		step = function(dt, _, players)
			for index = #rockets, 1, -1 do
				local rocket = rockets[index]
				-- Whoever got here first keeps the rocket until they walk away.
				local holder: Player? = nil
				for _, player in players do
					local root = ctx.root(player)
					if root and Rules.near(root.Position, rocket.position, Config.FireworkDistance) then
						if player == rocket.holder then
							holder = player
							break
						end
						holder = holder or player
					end
				end
				if holder ~= rocket.holder then
					rocket.holder = holder
					rocket.progress = 0
				end
				if holder then
					rocket.progress += dt
					if rocket.progress >= Config.FireworkLightSeconds then
						table.remove(rockets, index)
						rocket.model:Destroy()
						ctx.firework(rocket.position + Vector3.new(0, 60, 0), rocket.color)
						ctx.addScore(holder, 1)
						ctx.notify(holder, "Whoosh! +1", "good")
						spawnRocket()
					end
				end
			end
		end,

		finished = function()
			return false
		end,
	}
end
