--!strict
-- Carry pieces back to your own plot. First to finish wins.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Rules = require(ReplicatedStorage.Shared.Rules)
local BuildTargets = require(script.Parent.Parent.BuildTargets)
local Kit = require(script.Parent.Parent.Kit)
local Props = require(script.Parent.Parent.Props)
local World = require(script.Parent.Parent.World)
local Types = require(script.Parent.Types)

type Piece = { model: Model, position: Vector3 }
type Plot = {
	index: number,
	position: Vector3,
	built: BuildTargets.Built,
	placed: number,
	carrying: number,
}

return function(ctx: Types.Context): Types.Mode
	local pieces: { Piece } = {}
	local plots: { [Player]: Plot } = {}
	local taken: { [number]: boolean } = {}
	local finishers = 0

	local function spawnPiece()
		local position = World.freePoint(ctx.rng, 96, 150, 3)
		local model = Props.build(ctx.challenge.prop, ctx.folder, CFrame.new(position), {
			color = Props.randomColor(ctx.rng),
		})
		model:AddTag("Spin")
		table.insert(pieces, { model = model, position = position })
	end

	for _ = 1, 24 + 4 * ctx.playerCount do
		spawnPiece()
	end

	-- Spread players around the ring so nobody is crowded.
	local function freeIndex(): number?
		for _, step in { 4, 2, 1 } do
			for index = 1, Config.MaxPlots, step do
				if not taken[index] then
					return index
				end
			end
		end
		return nil
	end

	local function setCarrying(player: Player, plot: Plot, count: number)
		plot.carrying = count
		player:SetAttribute("Carrying", count)
	end

	return {
		addPlayer = function(player)
			local index = freeIndex()
			local target = ctx.challenge.target
			if not index or not target then
				return nil
			end
			taken[index] = true
			local cf = World.plotCFrame(index)
			local built = BuildTargets.build(target, ctx.folder, cf)
			local base = built.model:FindFirstChildWhichIsA("BasePart")
			if base then
				Kit.label(base, player.DisplayName, Color3.new(1, 1, 1), 17)
			end
			local plot = { index = index, position = cf.Position, built = built, placed = 0, carrying = 0 }
			plots[player] = plot
			setCarrying(player, plot, 0)
			player:SetAttribute("PlotPosition", cf.Position)
			-- Start just outside the plot, facing the pieces.
			return CFrame.lookAt(cf.Position * 1.15, cf.Position * 2) + Vector3.new(0, 4, 0)
		end,

		removePlayer = function(player)
			local plot = plots[player]
			if plot then
				plots[player] = nil
				taken[plot.index] = nil
				plot.built.model:Destroy()
			end
			player:SetAttribute("Carrying", nil)
			player:SetAttribute("PlotPosition", nil)
		end,

		step = function(_, _, players)
			for _, player in players do
				local plot = plots[player]
				local root = ctx.root(player)
				if not plot or not root or plot.placed >= BuildTargets.Stages then
					continue
				end

				if plot.carrying > 0 and Rules.near(root.Position, plot.position, Config.DeliverDistance) then
					local count = math.min(plot.carrying, BuildTargets.Stages - plot.placed)
					for _ = 1, count do
						plot.placed += 1
						plot.built.reveal(plot.placed)
					end
					setCarrying(player, plot, 0)
					ctx.addScore(player, count)
					if plot.placed >= BuildTargets.Stages then
						finishers += 1
						player:SetAttribute("PlotPosition", nil)
						ctx.notify(player, `Finished! You are number {finishers}`, "gold")
						ctx.firework(plot.position + Vector3.new(0, 34, 0), Props.randomColor(ctx.rng))
					else
						ctx.notify(player, `{plot.placed} of {BuildTargets.Stages} done`, "good")
					end
				end

				-- Never carry more than the plot still needs.
				local room = math.min(Config.CarryLimit, BuildTargets.Stages - plot.placed)
				for index = #pieces, 1, -1 do
					if plot.carrying >= room then
						break
					end
					local piece = pieces[index]
					if Rules.near(root.Position, piece.position, Config.PickupDistance) then
						table.remove(pieces, index)
						piece.model:Destroy()
						setCarrying(player, plot, plot.carrying + 1)
						ctx.notify(player, if plot.carrying >= room then "Hands full, run back!" else "Got one!", "good")
						spawnPiece()
					end
				end
			end
		end,

		finished = function(players)
			for _, player in players do
				local plot = plots[player]
				if plot and plot.placed < BuildTargets.Stages then
					return false
				end
			end
			return next(plots) ~= nil
		end,
	}
end
