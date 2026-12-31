--!strict
-- Mascots pop up around the map. One photo per player per pose, then they move.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Rules = require(ReplicatedStorage.Shared.Rules)
local Kit = require(script.Parent.Parent.Kit)
local Props = require(script.Parent.Parent.Props)
local World = require(script.Parent.Parent.World)
local Types = require(script.Parent.Types)

type Target = {
	model: Model?,
	position: Vector3,
	movesAt: number,
	shotBy: { [Player]: boolean },
}

return function(ctx: Types.Context): Types.Mode
	local targets: { Target } = {}
	local readyAt: { [Player]: number } = {}

	local function pose(target: Target, now: number)
		if target.model then
			target.model:Destroy()
		end
		local others = {}
		for _, other in targets do
			if other ~= target then
				table.insert(others, other.position)
			end
		end
		target.position = World.freePoint(ctx.rng, Config.PlazaRadius + 10, 140, 6, others, 60)
		target.movesAt = now + Config.PhotoPoseSeconds
		target.shotBy = {}
		-- Mascots face the plaza, so most players meet them head on.
		local model = Props.build(ctx.challenge.prop, ctx.folder, CFrame.lookAt(target.position, Vector3.zero))
		local part = model:FindFirstChildWhichIsA("BasePart")
		if part then
			Kit.label(part, `{ctx.challenge.icon} {ctx.challenge.prop}`, Color3.fromRGB(255, 236, 130), 11)
		end
		target.model = model
	end

	return {
		addPlayer = function()
			return nil
		end,
		removePlayer = function(player)
			readyAt[player] = nil
			for _, target in targets do
				target.shotBy[player] = nil
			end
		end,

		step = function(_, now)
			if #targets == 0 then
				for i = 1, Config.PhotoTargets do
					local target: Target = { position = Vector3.zero, movesAt = 0, shotBy = {} }
					pose(target, now)
					-- Stagger the moves so there is always somebody to run to.
					target.movesAt += (i - 1) * Config.PhotoPoseSeconds / Config.PhotoTargets
					table.insert(targets, target)
				end
			end
			for _, target in targets do
				if now >= target.movesAt then
					pose(target, now)
				end
			end
		end,

		photo = function(player, now)
			local root = ctx.root(player)
			if not root or now < (readyAt[player] or 0) then
				return
			end
			readyAt[player] = now + Config.PhotoCooldown

			local best: string = "far"
			for _, target in targets do
				local result = Rules.photo(root.Position, root.CFrame.LookVector, target.position)
				if result == "ok" then
					if not target.shotBy[player] then
						target.shotBy[player] = true
						ctx.addScore(player, 1)
						ctx.notify(player, "Great shot! +1", "photo")
						return
					end
					best = "taken"
				elseif result == "away" and best == "far" then
					best = "away"
				end
			end
			if best == "taken" then
				ctx.notify(player, "You have this one, find the next!", "bad")
			elseif best == "away" then
				ctx.notify(player, `Turn to face the {ctx.challenge.prop}`, "bad")
			else
				ctx.notify(player, `Get closer to a {ctx.challenge.prop}`, "bad")
			end
		end,

		finished = function()
			return false
		end,
	}
end
