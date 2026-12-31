-- Loads the game's modules outside Roblox. Lune supplies real Instance, CFrame and
-- Vector3 types; the few services the modules need are faked here.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local task = require("@lune/task")

local Harness = {}

-- Methods Lune leaves out.
roblox.implementMethod("Model", "PivotTo", function(model, cf)
	model.WorldPivot = cf
end)

local FakeRandom = {}
FakeRandom.__index = FakeRandom
function FakeRandom.new(seed)
	return setmetatable({ seed = (seed or 7) % 2147483647 }, FakeRandom)
end
function FakeRandom:NextNumber(low, high)
	self.seed = (self.seed * 48271) % 2147483647
	local value = self.seed / 2147483647
	return if low then low + value * (high - low) else value
end
function FakeRandom:NextInteger(low, high)
	return math.min(high, low + math.floor(self:NextNumber() * (high - low + 1)))
end
function FakeRandom:Shuffle(list)
	for i = #list, 2, -1 do
		local j = self:NextInteger(1, i)
		list[i], list[j] = list[j], list[i]
	end
end
Harness.Random = FakeRandom

function Harness.new(services)
	local cache = {}
	local env = { Random = FakeRandom, task = task, warn = function() end }
	for name, value in roblox :: any do
		env[name] = value
	end
	env.workspace = roblox.Instance.new("Folder")

	local function node(path)
		return setmetatable({}, {
			__index = function(_, key)
				if key == "Parent" then
					return node((string.gsub(path, "/[^/]+$", "")))
				end
				return node(`{path}/{key}`)
			end,
			__call = function()
				return path
			end,
		})
	end

	local all = { Lighting = setmetatable({}, {
		__index = function(self, key)
			if key == "FindFirstChild" then
				return function()
					return nil
				end
			end
			return rawget(self, key)
		end,
	}), ReplicatedStorage = { Shared = node("src/shared") } }
	for name, service in services or {} do
		all[name] = service
	end
	env.game = { GetService = function(_, name)
		return assert(all[name], `No fake for {name}`)
	end }

	local function load(path)
		if cache[path] == nil then
			local scope = table.clone(env)
			scope.script = node(path)
			scope.require = function(target)
				return load(target())
			end
			-- An Atmosphere cannot be parented to the fake Lighting table.
			local source = string.gsub(fs.readFile(path .. ".luau"), "haze%.Parent = Lighting", "haze.Parent = nil")
			cache[path] = luau.load(source, { debugName = path, environment = scope })()
		end
		return cache[path]
	end
	return load, env
end

function Harness.player(id)
	local attributes = {}
	return {
		UserId = id,
		Name = `Player{id}`,
		DisplayName = `Player{id}`,
		attributes = attributes,
		SetAttribute = function(_, key, value)
			attributes[key] = value
		end,
		GetAttribute = function(_, key)
			return attributes[key]
		end,
	}
end

return Harness
