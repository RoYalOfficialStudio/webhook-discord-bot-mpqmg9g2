--!nonstrict
-- Baut Lobby und Arenen beim Start beziehungsweise beim ersten Bedarf und verwendet sie danach wieder.
local Workspace = game:GetService("Workspace")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Catalog = require(Shared.Catalog)
local Scenes = require(Shared.Scenes)
local ArenaLayout = require(Shared.ArenaLayout)
local ModelBuilder = require(Shared.ModelBuilder)

local World = {}
local arenas = {}
local folder

function World.origin(slot)
	return Vector3.new((slot - 1) * Config.server.arenaSpacing, Config.server.arenaHeight, 0)
end

local function wall(parent, size, position)
	local p = Instance.new("Part")
	p.Name = "Grenze"
	p.Size, p.Position = size, position
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, true, false, false
	p.Transparency, p.CastShadow = 1, false
	p.Parent = parent
	return p
end

function World.buildLobby()
	folder = Instance.new("Folder")
	folder.Name = "Arenen"
	folder.Parent = Workspace
	local model = ModelBuilder.static(Scenes.buildLobby(), CFrame.new(), "Lobby")
	local at = Scenes.lobby.spawn
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Spawn"
	spawn.Size, spawn.Transparency, spawn.Anchored, spawn.CanCollide = Vector3.new(8, 1, 8), 1, true, false
	spawn.Neutral, spawn.Duration = true, 0
	spawn.CFrame = CFrame.new(at[1], 0.6, at[3])
	spawn.Parent = model
	for _, egg in ipairs(Catalog.portals) do
		local o = Scenes.lobby.eggs[egg]
		local anchor = wall(model, Vector3.new(1, 1, 1), Vector3.new(o.x, 4.5, o.z + o.w * 0.62 + 1))
		anchor.Name, anchor.CanCollide = "Prompt_" .. egg, false
		local prompt = Instance.new("ProximityPrompt")
		prompt.ObjectText, prompt.ActionText = Catalog.eggs[egg].name, "Betreten"
		prompt.HoldDuration, prompt.MaxActivationDistance, prompt.RequiresLineOfSight = 0, 13, false
		prompt.Parent = anchor
		wall(model, Vector3.new(o.w * 0.9, 14, o.w * 0.9), Vector3.new(o.x, 7, o.z))
	end
	model.Parent = Workspace
	return model
end

local function buildArena(slot, egg)
	local o = World.origin(slot)
	local model, visible = ModelBuilder.static(Scenes.buildArena(egg), CFrame.new(o), "Arena_" .. slot .. "_" .. egg)
	local L, door = ArenaLayout.byEgg[egg], ArenaLayout.doorHalf
	local h = 60
	for _, room in ipairs(L.rooms) do
		local w, z0, z1 = room[1], room[2], room[3]
		for s = -1, 1, 2 do
			wall(model, Vector3.new(2, h, z1 - z0), o + Vector3.new(s * w, h / 2, (z0 + z1) / 2))
		end
	end
	local function cross(z, open)
		if not open then
			wall(model, Vector3.new(80, h, 2), o + Vector3.new(0, h / 2, z))
			return
		end
		for s = -1, 1, 2 do
			wall(model, Vector3.new(40, h, 2), o + Vector3.new(s * (door + 20), h / 2, z))
		end
	end
	cross(0, false)
	cross(L.rooms[1][3], true)
	cross(L.rooms[2][3], true)
	cross(L.rooms[3][3], false)
	local gates = {}
	for i = 1, 2 do
		gates[i] = { parts = visible[i], wall = wall(model, Vector3.new(door * 2, h, 1.6), o + Vector3.new(0, h / 2, L.rooms[i][3])) }
	end
	return { model = model, gates = gates }
end

function World.openArena(slot, egg)
	arenas[slot] = arenas[slot] or {}
	local a = arenas[slot][egg]
	if a == nil then
		a = buildArena(slot, egg)
		arenas[slot][egg] = a
	end
	arenas[slot].active = a
	for i = 1, 2 do
		World.setGate(slot, i, false)
	end
	a.model.Parent = folder
end

function World.closeArena(slot)
	local a = arenas[slot] and arenas[slot].active
	if a ~= nil then
		a.model:Destroy()
  arenas[slot] = {}
		arenas[slot].active = nil
	end
end

function World.setGate(slot, i, open)
	local a = arenas[slot] and arenas[slot].active
	if a == nil then
		return
	end
	a.gates[i].wall.CanCollide = not open
	for _, part in ipairs(a.gates[i].parts) do
		part.Transparency = if open then 1 else 0.25
	end
end

return World
