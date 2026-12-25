--!nonstrict
-- Startpunkt des Servers: verbindet den Spielablauf mit Roblox.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Scenes = require(Shared.Scenes)
local DataStoreBackend = require(script.Parent.DataStoreBackend)
local GameService = require(script.Parent.GameService)
local World = require(script.Parent.World)

Players.RespawnTime = 1.5
World.buildLobby()

local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
local intent, state = Instance.new("RemoteEvent"), Instance.new("RemoteEvent")
intent.Name, state.Name = "Intent", "State"
intent.Parent, state.Parent = remotes, remotes
remotes.Parent = ReplicatedStorage

local mode = if RunService:IsStudio() then Config.storage.studio else Config.storage.live
local backend = if mode == "Memory" then DataStoreBackend.memory() else DataStoreBackend.dataStore(Config.storage.names[Config.storage.environment])
local placedAt = {} -- Player -> Zeitpunkt der letzten Versetzung

local function place(player, slot, x, z)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root == nil then
		return
	end
	placedAt[player] = os.clock()
	if slot == 0 then
		local nest = Scenes.lobby.nest
		character:PivotTo(CFrame.lookAt(Vector3.new(14, 3.4, 13), Vector3.new(nest[1], 3.4, nest[3])))
	else
		local at = World.origin(slot) + Vector3.new(x, 3.4, z)
		character:PivotTo(CFrame.lookAt(at, at + Vector3.new(0, 0, 1)))
	end
	root.AssemblyLinearVelocity = Vector3.zero
end

local service = GameService.new({
	backend = backend, clock = os.time, wait = task.wait, spawn = task.spawn, storageMode = mode,
	serverId = if game.JobId ~= "" then game.JobId else HttpService:GenerateGUID(false),
	send = function(player, message)
		if message.k == "profile" then
			-- Begleiter für alle sichtbar machen
			local id = message.profile.equippedFormId
			player:SetAttribute("Companion", if id == "" then "" else id .. "|" .. (message.profile.equippedBodyByForm[id] or "") .. "|" .. message.paint)
		end
		state:FireClient(player, message)
	end,
	placePlayer = place, openArena = World.openArena, closeArena = World.closeArena, setGate = World.setGate,
})

local Shop=require(Shared.Shop)
local Market=game:GetService("MarketplaceService")
-- Nach einem Kauf kann Roblox den Besitz kurz noch verneinen (Zwischenspeicher). Darum dann mehrfach nachfragen.
-- Der Client kann die Kaufmeldung fälschen, deshalb zählt immer nur die Besitzabfrage.
local checking = setmetatable({}, { __mode = "k" })
local function verify(player,key,bought)
	local pl, item = service.players[player], Shop.items[key]
	if not pl or not item or not item.passId or item.passId <= 0 or (pl.verified and pl.verified[key]) then
		return
	end
	if bought then
		checking[pl] = checking[pl] or {}
		if checking[pl][key] then
			return
		end
		checking[pl][key] = true
	end
	for attempt = 1, (if bought then 8 else 3) do
		local ok, owned = pcall(function() return Market:UserOwnsGamePassAsync(player.UserId, item.passId) end)
		if service.players[player] ~= pl then
			return
		end
		if ok and owned then
			pl.verified = pl.verified or {}
			pl.verified[key] = true
			if pl.session then service:sendProfile(pl) end
			break
		end
		if ok and not bought then
			break
		end
		task.wait(attempt * 2)
	end
	if bought and service.players[player] == pl then
		checking[pl][key] = nil
		if not (pl.verified and pl.verified[key]) then
			state:FireClient(player, { k = "notice", text = "Kauf noch nicht bestätigt. Bitte später neu beitreten." })
		end
	end
end
for _,key in ipairs(Shop.order) do
 local passId=Shop.items[key].passId
 if passId and passId>0 then
  Market.PromptGamePassPurchaseFinished:Connect(function(player,id,success)
   if id==passId and success then task.spawn(verify,player,key,true) end
  end)
 end
end

local function onCharacter(player, character)
	local humanoid = character:WaitForChild("Humanoid", 10)
	character:WaitForChild("HumanoidRootPart", 10)
	if humanoid == nil then
		return
	end
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.Died:Once(function()
		service:characterDied(player)
	end)
end

local function onPlayer(player)
	player.CharacterAdded:Connect(function(character)
		onCharacter(player, character)
	end)
	if player.Character then
		task.spawn(onCharacter, player, player.Character)
	end
	service:addPlayer(player, "player_" .. player.UserId)
 for _,key in ipairs(Shop.order) do
  if (Shop.items[key].passId or 0)>0 then task.spawn(verify,player,key) end
 end
end

Players.PlayerAdded:Connect(onPlayer)
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(onPlayer, player)
end
Players.PlayerRemoving:Connect(function(player)
	placedAt[player] = nil
	service:removePlayer(player)
end)
intent.OnServerEvent:Connect(function(player, message)
	service:handle(player, message)
end)
game:BindToClose(function()
	service:shutdown()
end)

local pending = 0
RunService.Heartbeat:Connect(function(dt)
	for player, pl in pairs(service.players) do
		if pl.sim ~= nil then
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if root ~= nil then
				local p = root.Position - World.origin(pl.slot)
				local sp = pl.sim.player
				local far = math.abs(p.X - sp.x) + math.abs(p.Z - sp.z) > 12 or math.abs(p.Y) > 60
				-- Nach einer Versetzung kommt die neue Position erst mit etwas Verzögerung vom Client zurück.
				local waiting = os.clock() - (placedAt[player] or 0) < 0.8
				if math.abs(p.Y) > 60 then
					if not waiting then
						place(player, pl.slot, sp.x, sp.z)
					end
				elseif not (far and waiting) then
					service:setPosition(player, p.X, p.Z)
				end
			end
		end
	end
	pending = math.min(pending + dt, 0.25)
	while pending >= Config.server.tick do
		pending -= Config.server.tick
		service:step(Config.server.tick)
	end
end)
