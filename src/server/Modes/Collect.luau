--!strict
-- Run around and pick up the most items.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Rules = require(ReplicatedStorage.Shared.Rules)
local Props = require(script.Parent.Parent.Props)
local World = require(script.Parent.Parent.World)
local Types = require(script.Parent.Types)

type Item = { model: Model, position: Vector3, value: number }

return function(ctx: Types.Context): Types.Mode
	local items: { Item } = {}

	local function spawnItem()
		local position = World.freePoint(ctx.rng, Config.PlazaRadius + 8, Config.WorldRadius, 3)
		local golden = ctx.rng:NextNumber() < Config.GoldenChance
		local model = Props.build(ctx.challenge.prop, ctx.folder, CFrame.new(position), {
			color = Props.randomColor(ctx.rng),
			golden = golden,
		})
		model:AddTag("Spin")
		table.insert(items, { model = model, position = position, value = if golden then Config.GoldenValue else 1 })
	end

	for _ = 1, 40 + 8 * ctx.playerCount do
		spawnItem()
	end

	return {
		addPlayer = function()
			return nil
		end,
		removePlayer = function() end,
		step = function(_, _, players)
			for _, player in players do
				local root = ctx.root(player)
				if root then
					for index = #items, 1, -1 do
						local item = items[index]
						if Rules.near(root.Position, item.position, Config.PickupDistance) then
							table.remove(items, index)
							item.model:Destroy()
							ctx.addScore(player, item.value)
							ctx.notify(player, `+{item.value}`, if item.value > 1 then "gold" else "good")
							spawnItem()
						end
					end
				end
			end
		end,
		finished = function()
			return false
		end,
	}
end
