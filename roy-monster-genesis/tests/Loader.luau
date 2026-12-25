-- Lädt die Skripte aus der fertig gebauten Place-Datei und führt sie außerhalb von Studio aus.
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local luau = require("@lune/luau")

local Loader = {}
local game = roblox.deserializePlace(fs.readFile("dist/RoY_MG_M7_1.rbxlx"))
Loader.game = game

pcall(function()
	roblox.implementMethod("Instance", "WaitForChild", function(self, name)
		return assert(self:FindFirstChild(name), "WaitForChild: " .. name .. " fehlt in " .. self.Name)
	end)
end)

Loader.globals = {}
local cache = {}
function Loader.reset()
	cache = {}
end
function Loader.require(inst)
	local key = inst:GetFullName()
	if cache[key] == nil then
		cache[key] = { Loader.run(inst) }
	end
	return cache[key][1]
end
function Loader.run(inst)
	local env = {
		game = game, script = inst, require = Loader.require,
		Vector3 = roblox.Vector3, CFrame = roblox.CFrame, Color3 = roblox.Color3, Instance = roblox.Instance,
		UDim2 = roblox.UDim2, UDim = roblox.UDim, Vector2 = roblox.Vector2, Enum = roblox.Enum, NumberRange = roblox.NumberRange,
		ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
		NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint,
	}
	for k, v in Loader.globals do
		env[k] = v
	end
	return luau.load(luau.compile(inst.Source), { debugName = inst:GetFullName(), environment = env, injectGlobals = true })()
end
function Loader.shared(name)
	return Loader.require(game:GetService("ReplicatedStorage").Shared[name])
end
function Loader.server(name)
	return Loader.require(game:GetService("ServerScriptService").Server[name])
end
return Loader
