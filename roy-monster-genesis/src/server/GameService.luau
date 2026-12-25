--!nonstrict
-- Spielablauf für alle Spieler: Profile, Arenen, Eingaben, Belohnungen. Ohne Roblox-Instanzen.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Catalog = require(Shared.Catalog)
local ProfileRules = require(Shared.ProfileRules)
local RunSim = require(script.Parent.RunSim)
local ProfileStore = require(script.Parent.ProfileStore)

local Shop=require(Shared.Shop)
local GameService = {}
GameService.__index = GameService

local loadMessages = {
	locked = "Dein Profil ist noch auf einem anderen Server offen. Bitte versuche es gleich erneut.",
	newer = "Dein Profil stammt aus einer neueren Spielversion. Es bleibt unverändert geschützt.",
	damaged = "Dein Profil konnte nicht gelesen werden. Es bleibt unverändert geschützt.",
	error = "Dein Profil konnte nicht geladen werden. Es wurde nichts überschrieben.",
} :: { [string]: string }

-- deps: backend, clock, wait, spawn, serverId, storageMode, send(pid, message),
--       placePlayer(pid, slot oder 0, x, z), openArena(slot, egg), closeArena(slot), setGate(slot, i, open)
function GameService.new(deps: any): any
	local self = setmetatable({ d = deps, players = {}, slots = {}, runCount = 0, closing = false }, GameService) :: any
	for i = 1, Config.server.arenaSlots do
		self.slots[i] = false
	end
	self.store = ProfileStore.new({
		backend = deps.backend, clock = deps.clock, wait = deps.wait, serverId = deps.serverId,
		onStatus = function(session: any)
			local pl = session.player
			if pl ~= nil and self.players[pl.pid] == pl then
				self:sendProfile(pl)
				if session.status == "lost" then
					self:notice(pl, "Dein Profil wurde auf einem anderen Server geöffnet. Bitte neu beitreten.")
				end
			end
		end,
	})
	return self
end

function GameService:notice(pl: any, text: string)
	self.d.send(pl.pid, { k = "notice", text = text })
end

function GameService:addPlayer(pid: any, key: string)
	if self.players[pid] ~= nil or self.closing then
		return
	end
	local pl = { pid = pid, key = key, state = "loading", session = nil :: any, sim = nil :: any, slot = 0, token = 1, tokens = Config.server.intentBurst, snapAt = 0, result = nil }
	self.players[pid] = pl
	self:load(pl)
end

function GameService:load(pl: any)
	pl.state = "loading"
	self.d.send(pl.pid, { k = "loading" })
	local session, reason = self.store:open(pl.key)
	if self.players[pl.pid] ~= pl then
		-- Spieler ist während des Ladens gegangen: Sperre sofort freigeben
		if session ~= nil then
			self.store:close(session)
		end
		return
	end
	if session == nil then
		pl.state = "blocked"
		self.d.send(pl.pid, { k = "loadFailed", reason = reason, text = loadMessages[reason or "error"] })
		return
	end
	session.player = pl
	pl.session = session
	pl.state = "lobby"
	self:sendProfile(pl)
end

function GameService:removePlayer(pid: any)
	local pl = self.players[pid]
	if pl == nil then
		return
	end
	self:endRun(pl)
	self.players[pid] = nil
	pl.state = "gone"
	if pl.session ~= nil then
		self.store:close(pl.session)
	end
end

function GameService:shutdown()
	self.closing = true
	local waiting = 0
	for pid in pairs(ProfileRules.copy(self:pids())) do
		waiting += 1
		self.d.spawn(function()
			self:removePlayer(pid)
			waiting -= 1
		end)
	end
	local waited = 0
	while waiting > 0 and waited < 25 do
		self.d.wait(0.25)
		waited += 0.25
	end
end

function GameService:pids(): any
	local out = {}
	for pid in pairs(self.players) do
		out[pid] = true
	end
	return out
end

function GameService:sendProfile(pl: any)
	local p = pl.session.profile
	local eggs = {}
	for _, egg in ipairs(Catalog.eggOrder) do
		local open, why = ProfileRules.isEggUnlocked(p, egg)
		eggs[egg] = { open = open, why = why or "", maxDepth = ProfileRules.maxDepth(p, egg) }
	end
	self.d.send(pl.pid, {
		k = "profile", profile = ProfileRules.copy(p), paint = Shop.active(p,pl.verified), owned = ProfileRules.copy(pl.verified or {}), eggs = eggs, forgeOpen = ProfileRules.forgeOpen(p),
		token = pl.token, save = pl.session.status, storage = self.d.storageMode,
	})
end

function GameService:save(pl: any)
	self.d.spawn(function()
		self.store:flush(pl.session)
	end)
end

function GameService:freeSlot(): number
	for i, used in ipairs(self.slots) do
		if not used then
			return i
		end
	end
	return 0
end

function GameService:startRun(pl: any, egg: any, depth: any)
	if pl.state ~= "lobby" then
		return
	end
	if pl.session.lost or self.closing then
		self:notice(pl, "Gerade ist kein Start möglich. Bitte neu beitreten.")
		return
	end
	if type(egg) ~= "string" or Catalog.eggs[egg] == nil then
		return
	end
	local p = pl.session.profile
	local open, why = ProfileRules.isEggUnlocked(p, egg)
	if not open then
		self:notice(pl, why)
		return
	end
	if type(depth) ~= "number" or depth ~= math.floor(depth) or depth < 1 or depth > ProfileRules.maxDepth(p, egg) then
		self:notice(pl, "Diese Tiefe ist noch nicht offen.")
		return
	end
	local slot = self:freeSlot()
	if slot == 0 then
		self:notice(pl, "Alle Arenen sind belegt. Versuche es gleich noch einmal.")
		return
	end
	self.slots[slot] = true
	self.runCount += 1
	pl.slot = slot
	pl.sim = RunSim.new({
		runId = self.d.serverId .. "-" .. self.runCount .. "-" .. math.floor(self.d.clock()),
		egg = egg, depth = depth, seed = self.runCount * 7919 + math.floor(self.d.clock()) % 100000,
		effects = ProfileRules.activeEffects(p),
	})
	pl.state = "run"
	pl.snapAt = 0
	self.d.openArena(slot, egg)
	self.d.send(pl.pid, { k = "run", slot = slot, egg = egg, depth = depth, runId = pl.sim.runId, x = pl.sim.player.x, z = pl.sim.player.z })
	self.d.placePlayer(pl.pid, slot, pl.sim.player.x, pl.sim.player.z)
end

-- Gibt Arena und Simulation frei. Für Sieg, Tod, Abbruch und Verlassen derselbe Weg.
function GameService:endRun(pl: any)
	if pl.sim == nil then
		return
	end
	local slot = pl.slot
	pl.sim, pl.slot = nil, 0
	pl.state = "lobby"
	self.slots[slot] = false
	self.d.closeArena(slot)
end

function GameService:finish(pl: any)
	local sim = pl.sim
	local seconds = math.floor(sim.t)
	if sim.phase == "victory" then
		local result = ProfileRules.applyVictory(pl.session.profile, {
			runId = sim.runId, egg = sim.egg, depth = sim.depth, body = sim.body, crystals = sim.crystalsDestroyed,
		})
		self:endRun(pl)
		self.d.placePlayer(pl.pid, 0, 0, 0)
		if result ~= nil then
			result.k = "result"
			result.win = true
			result.seconds = seconds
			self.d.send(pl.pid, result)
			self:save(pl)
		end
	else
		self:endRun(pl)
		self.d.placePlayer(pl.pid, 0, 0, 0)
		self.d.send(pl.pid, { k = "result", win = false, egg = sim.egg, depth = sim.depth, seconds = seconds, aborted = false })
	end
	self:sendProfile(pl)
end

-- Käufe und Auswahl nur in der Lobby. Jede Änderung verbraucht die aktuelle Vorgangskennung.
local purchases = {
	Equip = function(p: any, m: any)
		return ProfileRules.equip(p, m.form)
	end,
	Upgrade = function(p: any, m: any)
		return ProfileRules.upgrade(p, m.form)
	end,
	Convert = function(p: any, m: any)
		return ProfileRules.convert(p, m.form)
	end,
	Forge = function(p: any, m: any)
		return ProfileRules.forge(p, m.recipe)
	end,
	SetBody = function(p: any, m: any)
		return ProfileRules.setBody(p, m.form, m.recipe)
	end,
} :: { [string]: (any, any) -> (boolean, string?) }

function GameService:handle(pid: any, m: any)
	local pl = self.players[pid]
	if pl == nil or type(m) ~= "table" or type(m.k) ~= "string" then
		return
	end
	if pl.tokens < 1 then
		return
	end
	pl.tokens -= 1
	local k = m.k
	if pl.state == "blocked" then
		if k == "RetryLoad" then
			self:load(pl)
		end
		return
	end
	if pl.session == nil then
		return
	end
	if k == "StartRun" then
		self:startRun(pl, m.egg, m.depth)
	elseif k == "Paint" then
  if pl.state~="lobby" then return end
  local p=pl.session.profile
  if Shop.allowed(p,m.key,pl.verified) and p.paint~=m.key then
   p.paint=m.key
   p.revision+=1
   self:sendProfile(pl)
  end
 elseif k == "Setting" then
		if ProfileRules.setSetting(pl.session.profile, m.key, m.value) then
			self:sendProfile(pl)
		end
	elseif purchases[k] ~= nil then
		if pl.state ~= "lobby" then
			return
		end
		if m.token ~= pl.token then
			self:sendProfile(pl)
			return
		end
		pl.token += 1
		local ok, why = purchases[k](pl.session.profile, m)
		if ok then
			self:save(pl)
		elseif why ~= nil then
			self:notice(pl, why)
		end
		self.d.send(pl.pid, { k = "done", what = k, ok = ok })
		self:sendProfile(pl)
	elseif pl.state == "run" then
		local sim = pl.sim
		if k == "Attack" then
			sim:attack(m.target, m.dx, m.dz)
		elseif k == "Dodge" then
			sim:dodge(m.dx, m.dz)
		elseif k == "ChooseBody" then
			local _, why = sim:chooseBody(m.body)
			if why ~= nil then
				self:notice(pl, why)
			end
		elseif k == "ChooseCrystalPath" then
			sim:chooseCrystalPath(m.path)
		elseif k == "Abort" then
			local egg, depth = sim.egg, sim.depth
			self:endRun(pl)
			self.d.placePlayer(pl.pid, 0, 0, 0)
			self.d.send(pl.pid, { k = "result", win = false, egg = egg, depth = depth, seconds = 0, aborted = true })
			self:sendProfile(pl)
		end
	end
end

-- Lokale Arenaposition. Bei unmöglichen Sprüngen wird der Spieler zurückgesetzt.
function GameService:setPosition(pid: any, x: any, z: any)
	local pl = self.players[pid]
	if pl == nil or pl.sim == nil then
		return
	end
	if not pl.sim:setPlayer(x, z) then
		self.d.placePlayer(pid, pl.slot, pl.sim.player.x, pl.sim.player.z)
	end
end

-- Der Charakter kann auch ohne Gegnertreffer sterben, zum Beispiel durch Zurücksetzen.
function GameService:characterDied(pid: any)
	local pl = self.players[pid]
	if pl ~= nil and pl.sim ~= nil and not pl.sim:ended() then
		pl.sim:setPhase("dead")
		self:finish(pl)
	end
end

function GameService:step(dt: number)
	for _, pl in pairs(self.players) do
		pl.tokens = math.min(Config.server.intentBurst, pl.tokens + Config.server.intentsPerSecond * dt)
		if pl.session ~= nil and pl.state ~= "gone" then
			if not pl.session.writing and self.d.clock() - pl.session.lastWrite >= Config.storage.saveInterval then
				self.d.spawn(function()
					self.store:tick(pl.session)
				end)
			end
		end
		local sim = pl.sim
		if sim ~= nil then
			sim:step(dt)
			local events = sim:drain()
			for _, e in ipairs(events) do
				if e.k == "gate" then
					self.d.setGate(pl.slot, e.i, e.open)
				end
			end
			pl.snapAt -= dt
			if #events > 0 or pl.snapAt <= 0 then
				pl.snapAt = Config.server.snapshotInterval
				self.d.send(pl.pid, { k = "snap", s = sim:snapshot(), e = events })
			end
			if sim:ended() then
				self:finish(pl)
			end
		end
	end
end

return GameService
