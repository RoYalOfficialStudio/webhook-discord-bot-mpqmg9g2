--!nonstrict
-- Ein Durchlauf als reine Simulation ohne Roblox-Instanzen.
-- Ablauf: wave1 -> altar -> wave2 -> boss (approach, fight, decision, hunt, pause, final) -> victory oder dead
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Catalog = require(Shared.Catalog)
local FormRules = require(Shared.FormRules)
local ArenaLayout = require(Shared.ArenaLayout)

local RunSim = {}
RunSim.__index = RunSim

local round = FormRules.round

local function normal(dx: number, dz: number): (number, number, number)
	local d = math.sqrt(dx * dx + dz * dz)
	if d < 1e-6 then
		return 0, 1, 0
	end
	return dx / d, dz / d, d
end

local function finite(n: any): boolean
	return type(n) == "number" and n == n and math.abs(n) < 1e6
end
RunSim.finite = finite

function RunSim.new(o: any): any
	local L = ArenaLayout.byEgg[o.egg]
	local self = setmetatable({
		runId = o.runId, egg = o.egg, depth = o.depth, effects = o.effects, layout = L,
		seed = (o.seed or 1) % 2147483646 + 1,
		t = 0, phase = "wave1", sub = "", body = nil :: string?, crystalsDestroyed = 0,
		gates = { false, false },
		enemies = {}, telegraphs = {}, events = {}, queue = {}, nextId = 1,
		boss = nil :: any, crystals = {}, wantHunt = nil :: any,
		companionAt = 0, companionHits = 0,
		healthScale = FormRules.healthScale(o.egg, o.depth), damageScale = FormRules.damageScale(o.egg, o.depth),
		player = {
			x = ArenaLayout.spawn[1], z = ArenaLayout.spawn[2], dx = 0, dz = 1,
			hp = o.effects.maxHealth, maxHp = o.effects.maxHealth,
			attackAt = 0, dodgeAt = 0, safeUntil = 0, allowance = 6, target = 0,
		},
		stats = { dealt = 0, taken = 0, dodges = 0 },
	}, RunSim) :: any
	self:spawnWave(1)
	return self
end

function RunSim:random(): number
	self.seed = (self.seed * 16807) % 2147483647
	return self.seed / 2147483647
end

function RunSim:emit(event: any)
	table.insert(self.events, event)
end

function RunSim:drain(): { any }
	local list = self.events
	self.events = {}
	return list
end

function RunSim:id(): number
	self.nextId += 1
	return self.nextId
end

function RunSim:spawnWave(n: number)
	local count = Config.waves[n]
	local room = self.layout.rooms[n]
	local z = if n == 1 then room[2] + 33 else room[3] - 10
	local hp = round(Config.minion.health * self.healthScale)
	for i = 1, count do
		local x = (i - (count + 1) / 2) * 9
		if not ArenaLayout.isFree(self.egg, x, z, Config.minion.radius, self.gates) then
			x += 5
		end
		table.insert(self.enemies, {
			id = self:id(), kind = "minion", x = x, z = z, dx = 0, dz = -1, hp = hp, maxHp = hp, radius = Config.minion.radius,
			act = "idle", actAt = self.t, actFor = 0.6 + i * 0.35, nextAttack = self.t + 0.8 + i * 0.5, dead = false,
		})
	end
	self:emit({ k = "wave", n = n })
end

function RunSim:spawnBoss()
	local at = self.layout.boss
	local hp = round(Config.boss.health * self.healthScale)
	self.boss = {
		id = self:id(), kind = "boss", x = at[1], z = at[2], dx = 0, dz = -1, hp = hp, maxHp = hp, radius = Config.boss.radius,
		act = "idle", actAt = self.t, actFor = 0, nextAttack = self.t + 2, pattern = 0, dead = false, leap = nil,
	}
	for i, c in ipairs(self.layout.crystals) do
		self.crystals[i] = { id = self:id(), kind = "crystal", index = i, x = c[1], z = c[2], hp = Config.crystal.health, maxHp = Config.crystal.health, radius = Config.crystal.radius, dead = false, sealed = false }
	end
end

function RunSim:setPhase(phase: string, sub: string?)
	self.phase, self.sub = phase, sub or ""
	self:emit({ k = "phase", phase = self.phase, sub = self.sub })
end

function RunSim:ended(): boolean
	return self.phase == "victory" or self.phase == "dead"
end

-- Prüft die gemeldete Position. false heißt: zurücksetzen auf player.x / player.z.
function RunSim:setPlayer(x: any, z: any): boolean
	local p = self.player
	if not finite(x) or not finite(z) then
		return false
	end
	local dx, dz = x - p.x, z - p.z
	local d = math.sqrt(dx * dx + dz * dz)
	if d > p.allowance then
		return false
	end
	if d < 1e-4 then
		return true
	end
	p.allowance -= d
	if ArenaLayout.isFree(self.egg, x, z, 0.4, self.gates) then
		p.x, p.z = x, z
		return true
	end
	local mx, mz = ArenaLayout.move(self.egg, p.x, p.z, dx, dz, 0.5, self.gates)
	p.x, p.z = mx, mz
	local ex, ez = x - mx, z - mz
	return ex * ex + ez * ez < 4
end

-- Eingaben werden gesammelt und im nächsten Schritt vor den Gegnern ausgewertet.
function RunSim:attack(targetId: any, dx: any, dz: any)
	if #self.queue < 4 then
		table.insert(self.queue, { k = "attack", target = targetId, dx = dx, dz = dz })
	end
end
function RunSim:dodge(dx: any, dz: any)
	if #self.queue < 4 then
		table.insert(self.queue, { k = "dodge", dx = dx, dz = dz })
	end
end

function RunSim:chooseBody(body: any): (boolean, string?)
	if self.phase ~= "altar" or type(body) ~= "string" or Catalog.bodies[body] == nil then
		return false, nil
	end
	local altar = self.layout.altars[if body == "wings" then 1 else 2]
	local dx, dz = altar[1] - self.player.x, altar[2] - self.player.z
	if dx * dx + dz * dz > Config.player.altarRange * Config.player.altarRange then
		return false, "Geh näher an den Altar."
	end
	self.body = body
	self:emit({ k = "body", body = body })
	self:setPhase("wave2")
	self:spawnWave(2)
	return true, nil
end

function RunSim:chooseCrystalPath(path: any): boolean
	if self.phase ~= "boss" then
		return false
	end
	if path == "hunt" and self.sub == "decision" then
		self:setPhase("boss", "hunt")
		self.boss.nextAttack = self.t + 2
		return true
	elseif path == "continue" and (self.sub == "decision" or self.sub == "hunt") then
		self:startFinal()
		return true
	end
	return false
end

function RunSim:startFinal()
	self:setPhase("boss", "final")
	self.boss.nextAttack = math.max(self.boss.nextAttack, self.t + 1.5)
	for _, c in ipairs(self.crystals) do
		if not c.dead then
			c.sealed = true
			self:emit({ k = "sealed", id = c.id })
		end
	end
end

function RunSim:targets(): { any }
	local list = {}
	for _, e in ipairs(self.enemies) do
		if not e.dead then
			table.insert(list, e)
		end
	end
	if self.phase == "boss" and self.boss ~= nil and not self.boss.dead and self.sub ~= "hunt" and self.sub ~= "decision" and self.sub ~= "approach" and self.sub ~= "pause" then
		table.insert(list, self.boss)
	end
	return list
end

function RunSim:inReach(e: any, range: number): (boolean, number)
	local p = self.player
	local dx, dz = e.x - p.x, e.z - p.z
	local d = math.sqrt(dx * dx + dz * dz) - e.radius
	return d <= range and ArenaLayout.lineOfSight(self.egg, p.x, p.z, e.x, e.z, self.gates), d
end

function RunSim:crystalById(id: any): any
	for _, c in ipairs(self.crystals) do
		if c.id == id and not c.dead and not c.sealed then
			return c
		end
	end
	return nil
end

function RunSim:damageEnemy(e: any, amount: number, by: string, crit: boolean)
	if e.kind == "boss" and (self.sub == "fight") then
		local floorHp = math.ceil(e.maxHp * Config.boss.pauseAt)
		amount = math.min(amount, e.hp - floorHp)
	end
	amount = math.min(amount, e.hp)
	e.hp -= amount
	self.stats.dealt += amount
	self:emit({ k = "hit", id = e.id, n = amount, by = by, crit = crit })
	if e.hp > 0 then
		if e.kind == "boss" and self.sub == "fight" and e.hp <= math.ceil(e.maxHp * Config.boss.pauseAt) then
			self:reachThreshold()
		end
		return
	end
	e.dead = true
	self:emit({ k = "down", id = e.id, kind = e.kind })
	if e.kind == "boss" then
		self.telegraphs = {}
		self:setPhase("victory")
	elseif e.kind == "crystal" then
		self.crystalsDestroyed += 1
		self:emit({ k = "crystal", n = self.crystalsDestroyed })
		if self.sub == "hunt" and self.body=="wings" and self.depth>=2 and self.crystalsDestroyed==1 then
   self:reachThreshold()
  elseif self.sub == "hunt" and self.crystalsDestroyed >= Config.crystal.count then
			self:startFinal()
		end
	else
		for _, tg in ipairs(self.telegraphs) do
			if tg.owner == e.id then
				tg.cancelled = true
			end
		end
	end
end

-- Bei 35 % hält der Boss genau einmal inne.
function RunSim:reachThreshold()
	self.telegraphs = {}
	self:emit({ k = "clear" })
	self.boss.act, self.boss.actAt, self.boss.leap = "idle", self.t, nil
	if self.crystalsDestroyed >= Config.crystal.count then
		self:setPhase("boss", "pause")
		self.pauseUntil = self.t + Config.boss.pauseTime
	else
		self:setPhase("boss", "decision")
	end
end

function RunSim:doAttack(q: any)
	local p = self.player
	if self.t + 1e-6 < p.attackAt or self.sub == "decision" then
		return
	end
	if finite(q.dx) and finite(q.dz) and (q.dx ~= 0 or q.dz ~= 0) then
		local nx, nz = normal(q.dx, q.dz)
		p.dx, p.dz = nx, nz
	end
	local best: any = nil
	if q.target ~= nil then
		local c = self:crystalById(q.target)
		if c ~= nil and self:inReach(c, Config.player.attackRange) then
			best = c
		end
	end
	if best == nil then
		local list = self:targets()
		if self.sub == "hunt" then
			for _, c in ipairs(self.crystals) do
				if not c.dead then
					table.insert(list, c)
				end
			end
		end
		local bestD = 1e9
		for _, e in ipairs(list) do
			local ok, d = self:inReach(e, Config.player.attackRange)
			if ok and d < bestD and ((e.x - p.x) * p.dx + (e.z - p.z) * p.dz >= 0 or d < 0.5) then
				best, bestD = e, d
			end
		end
	end
	p.attackAt = self.t + Config.player.attackInterval
	self:emit({ k = "swing", target = if best ~= nil then best.id else 0 })
	if best ~= nil then
		p.target = best.id
		self:damageEnemy(best, Config.player.attackDamage, "player", false)
	end
end

function RunSim:doDodge(q: any)
	local p = self.player
	if self.t + 1e-6 < p.dodgeAt then
		return
	end
	local dx, dz = p.dx, p.dz
	if finite(q.dx) and finite(q.dz) and (q.dx ~= 0 or q.dz ~= 0) then
		dx, dz = normal(q.dx, q.dz)
	end
	p.dodgeAt = self.t + self.effects.dodgeCooldown
	p.safeUntil = self.t + Config.player.dodgeProtection
	p.allowance += Config.player.dodgeDistance + 2
	self.stats.dodges += 1
	self:emit({ k = "dodge", dx = dx, dz = dz })
end

function RunSim:stepCompanion()
	local fx = self.effects
	if fx.formId == nil or self.t < self.companionAt or self.sub == "decision" then
		return
	end
	local best: any, bestD = nil, 1e9
	local list = self:targets()
	if self.sub == "hunt" then
		for _, c in ipairs(self.crystals) do
			if not c.dead then
				table.insert(list, c)
			end
		end
	end
	for _, e in ipairs(list) do
		local ok, d = self:inReach(e, Config.companion.range)
		if ok then
			if e.id == self.player.target then
				d -= 100
			end
			if d < bestD then
				best, bestD = e, d
			end
		end
	end
	if best == nil then
		return
	end
	self.companionAt = self.t + Config.companion.interval
	self.companionHits += 1
	local crit = fx.stormEvery > 0 and self.companionHits % fx.stormEvery == 0
	self:emit({ k = "companion", target = best.id, crit = crit })
	self:damageEnemy(best, fx.companionDamage * (if crit then Config.companion.stormFactor else 1), "companion", crit)
end

function RunSim:telegraph(tg: any): any
	tg.id = self:id()
	tg.t0, tg.t1 = self.t, self.t + tg.warn
	table.insert(self.telegraphs, tg)
	self:emit({
		k = "telegraph", id = tg.id, shape = tg.shape, x = tg.x, z = tg.z, r = tg.r, inner = tg.inner,
		dx = tg.dx, dz = tg.dz, len = tg.len, half = tg.half, warn = tg.warn, owner = tg.owner,
	})
	return tg
end

function RunSim.inside(tg: any, x: number, z: number): boolean
	local dx, dz = x - tg.x, z - tg.z
	local d2 = dx * dx + dz * dz
	if tg.shape == "circle" then
		return d2 <= tg.r * tg.r
	elseif tg.shape == "line" then
		local along = dx * tg.dx + dz * tg.dz
		return along >= -1 and along <= tg.len and math.abs(dx * tg.dz - dz * tg.dx) <= tg.half
	end
	local d = math.sqrt(d2)
	local cos = if d < 1e-6 then 1 else (dx * tg.dx + dz * tg.dz) / d
	if tg.shape == "cone" then
		-- half ist der halbe Öffnungswinkel in Grad
		return d <= tg.r and cos >= math.cos(math.rad(tg.half))
	end
	-- ring: getroffen wird alles zwischen inner und r außerhalb der Lücke
	return d >= tg.inner and d <= tg.r and cos < math.cos(math.rad(tg.half))
end

function RunSim:hurt(amount: number)
	local p = self.player
	if self.t < p.safeUntil then
		self:emit({ k = "evade" })
		return
	end
	amount = round(amount * self.damageScale)
	p.hp = math.max(0, p.hp - amount)
	self.stats.taken += amount
	self:emit({ k = "hurt", n = amount })
end

function RunSim:stepTelegraphs()
	local keep, hitVolley = {}, {} :: { [any]: boolean }
	for _, tg in ipairs(self.telegraphs) do
		if tg.cancelled then
			self:emit({ k = "cancel", id = tg.id })
		elseif self.t + 1e-6 >= tg.t1 then
			self:emit({ k = "strike", id = tg.id })
			if RunSim.inside(tg, self.player.x, self.player.z) and not hitVolley[tg.owner] then
				hitVolley[tg.owner] = true
				self:hurt(tg.damage)
			end
		else
			table.insert(keep, tg)
		end
	end
	self.telegraphs = keep
end

function RunSim:stepMinion(e: any, dt: number)
	local p, M = self.player, Config.minion
	local nx, nz, d = normal(p.x - e.x, p.z - e.z)
	if e.act == "windup" then
		if self.t >= e.actAt + e.actFor then
			e.act, e.actAt, e.actFor = "strike", self.t, 0.35
		end
		return
	end
	if e.act == "strike" or e.act == "idle" then
		if self.t < e.actAt + e.actFor then
			return
		end
		if e.act == "strike" and Catalog.eggs[self.egg].family == "shadow" then
			-- Der Schattenkauz wechselt nach jedem Angriff die Seite.
			local a = self:random() * math.pi * 2
			local tx, tz = p.x + math.cos(a) * 9, p.z + math.sin(a) * 9
			if ArenaLayout.isFree(self.egg, tx, tz, M.radius, self.gates) and ArenaLayout.lineOfSight(self.egg, p.x, p.z, tx, tz, self.gates) then
				self:emit({ k = "blink", id = e.id, x = tx, z = tz })
				e.x, e.z = tx, tz
			end
		end
		e.act, e.actAt, e.actFor = "move", self.t, 0
	end
	e.dx, e.dz = nx, nz
	if d <= M.reach and self.t >= e.nextAttack then
		e.nextAttack = self.t + M.interval
		e.act, e.actAt, e.actFor = "windup", self.t, M.warning
		if Catalog.eggs[self.egg].family == "frost" then
			self:telegraph({ shape = "line", x = e.x, z = e.z, dx = nx, dz = nz, len = 10, half = 1.8, warn = M.warning, owner = e.id, damage = M.damage })
		else
			self:telegraph({ shape = "circle", x = p.x, z = p.z, r = M.hitRadius, warn = M.warning, owner = e.id, damage = M.damage })
		end
		return
	end
	if d > 4.2 then
		local step = math.min(M.speed * dt, d - 4.2)
		local vx, vz = nx, nz
		for _, o in ipairs(self.enemies) do
			if o ~= e and not o.dead then
				local ox, oz, od = normal(e.x - o.x, e.z - o.z)
				if od < 4 then
					vx += ox * 0.8
					vz += oz * 0.8
				end
			end
		end
		vx, vz = normal(vx, vz)
		local mx, mz = ArenaLayout.move(self.egg, e.x, e.z, vx * step, vz * step, M.radius * 0.8, self.gates)
		if math.abs(mx - e.x) + math.abs(mz - e.z) < step * 0.2 then
			-- hängt frontal an einer Säule: seitlich vorbei
			local side = if e.id % 2 == 0 then 1 else -1
			mx, mz = ArenaLayout.move(self.egg, e.x, e.z, -nz * step * side, nx * step * side, M.radius * 0.8, self.gates)
		end
		e.x, e.z = mx, mz
	end
end

function RunSim:bossAttack()
	local b, p, B = self.boss, self.player, Config.boss
	local nx, nz, d = normal(p.x - b.x, p.z - b.z)
	b.dx, b.dz = nx, nz
	b.pattern += 1
	b.nextAttack = self.t + B.interval
	b.act, b.actAt, b.actFor = "windup", self.t, B.warning
	local first = b.pattern % 2 == 1
	local varied, hard = self.depth >= Config.depth.patternFrom, self.depth >= Config.depth.patternHardFrom
	local w = B.warning
 local crest = Catalog.eggs[self.egg].crest
 if crest > 0 and b.pattern % 3 == 0 then
  local a = math.rad(crest*36)
  local ox,oz=math.cos(a)*8,math.sin(a)*8
  self:telegraph({shape="circle",x=p.x+ox,z=p.z+oz,r=5,warn=w+0.35,owner=b.id,damage=B.circleDamage})
 end
	if Catalog.eggs[self.egg].family == "glut" then
		if first then
			b.move = "slam"
			self:telegraph({ shape = "circle", x = p.x, z = p.z, r = 7, warn = w, owner = b.id, damage = B.circleDamage })
			if varied then
				for side = -1, 1, 2 do
					self:telegraph({ shape = "circle", x = p.x - nz * 11 * side, z = p.z + nx * 11 * side, r = 5, warn = w, owner = b.id, damage = B.circleDamage })
				end
			end
		else
			b.move = "breath"
			self:telegraph({ shape = "cone", x = b.x, z = b.z, dx = nx, dz = nz, r = 24, half = 32, warn = w, owner = b.id, damage = B.coneDamage })
			if hard then
				self:telegraph({ shape = "circle", x = p.x, z = p.z, r = 6, warn = w + 0.8, owner = b.id, damage = B.circleDamage })
			end
		end
	elseif Catalog.eggs[self.egg].family == "frost" then
		if first then
			b.move = "leap"
			local len = math.min(30, d + 9)
			self:telegraph({ shape = "line", x = b.x, z = b.z, dx = nx, dz = nz, len = len, half = 4, warn = w, owner = b.id, damage = B.coneDamage })
			local tx, tz = ArenaLayout.move(self.egg, b.x, b.z, nx * (len - 4), nz * (len - 4), 3, self.gates)
			b.leap = { x = tx, z = tz }
			if varied then
				self:telegraph({ shape = "line", x = p.x + nz * 16, z = p.z - nx * 16, dx = -nz, dz = nx, len = 32, half = 2.5, warn = w + 0.7, owner = b.id, damage = B.circleDamage })
			end
			if hard then
				self:telegraph({ shape = "circle", x = tx, z = tz, r = 8, warn = w + 1, owner = b.id, damage = B.circleDamage })
			end
		else
			b.move = "howl"
			self:telegraph({ shape = "circle", x = p.x, z = p.z, r = 7, warn = w, owner = b.id, damage = B.circleDamage })
		end
	else
		if first then
			b.move = "ring"
			local a = math.atan2(nz, nx) + (self:random() - 0.5) * 1.8
			self:telegraph({ shape = "ring", x = b.x, z = b.z, dx = math.cos(a), dz = math.sin(a), inner = 3, r = 19, half = 34, warn = w, owner = b.id, damage = B.coneDamage })
			if varied then
				self:telegraph({ shape = "ring", x = b.x, z = b.z, dx = -math.cos(a), dz = -math.sin(a), inner = 10, r = 24, half = 40, warn = w + 1.1, owner = b.id, damage = B.circleDamage })
			end
		else
			b.move = "sting"
			self:telegraph({ shape = "cone", x = b.x, z = b.z, dx = nx, dz = nz, r = 20, half = 24, warn = w, owner = b.id, damage = B.circleDamage })
			if hard then
				self:telegraph({ shape = "circle", x = p.x, z = p.z, r = 6, warn = w + 0.7, owner = b.id, damage = B.circleDamage })
			end
		end
	end
	self:emit({ k = "bossMove", move = b.move })
end

function RunSim:stepBoss(dt: number)
	local b, p, B = self.boss, self.player, Config.boss
	if b.act == "windup" then
		if self.t >= b.actAt + b.actFor then
			b.act, b.actAt, b.actFor = "strike", self.t, 0.6
			if b.leap ~= nil then
				b.x, b.z = b.leap.x, b.leap.z
				b.leap = nil
			end
		end
		return
	elseif b.act == "strike" then
		if self.t >= b.actAt + b.actFor then
			b.act, b.actAt = "move", self.t
		end
		return
	end
	local nx, nz, d = normal(p.x - b.x, p.z - b.z)
	b.dx, b.dz = nx, nz
	if self.t >= b.nextAttack then
		self:bossAttack()
		return
	end
	if d > B.keepDistance then
		b.act = "move"
		local step = math.min(B.speed * dt, d - B.keepDistance)
		b.x, b.z = ArenaLayout.move(self.egg, b.x, b.z, nx * step, nz * step, 3, self.gates)
	else
		b.act = "idle"
	end
end

function RunSim:step(dt: number)
	if self:ended() then
		return
	end
	self.t += dt
	local p = self.player
	local maxAllowance = Config.player.walkSpeed * Config.server.moveTolerance * 0.5 + Config.server.moveSlack
	p.allowance = math.min(math.max(p.allowance, maxAllowance), p.allowance + Config.player.walkSpeed * Config.server.moveTolerance * dt)

	-- 1. Gültige Treffer des Spielers und Begleiters zuerst: bei Gleichstand gewinnt der Spieler.
	local queue = self.queue
	self.queue = {}
	for _, q in ipairs(queue) do
		if q.k == "attack" then
			self:doAttack(q)
		else
			self:doDodge(q)
		end
		if self:ended() then
			return
		end
	end
	self:stepCompanion()
	if self:ended() then
		return
	end

	-- 2. Gegner
	if self.sub ~= "decision" then
		for _, e in ipairs(self.enemies) do
			if not e.dead then
				self:stepMinion(e, dt)
			end
		end
		if self.phase == "boss" and (self.sub == "fight" or self.sub == "hunt" or self.sub == "final") then
			self:stepBoss(dt)
		end
		self:stepTelegraphs()
		if p.hp <= 0 then
			self.telegraphs = {}
			self:setPhase("dead")
			return
		end
	end

	-- 3. Phasenwechsel
	if self.phase == "wave1" or self.phase == "wave2" then
		local alive = 0
		for _, e in ipairs(self.enemies) do
			if not e.dead then
				alive += 1
			end
		end
		if alive == 0 then
			self.enemies = {}
			if self.effects.waveHeal > 0 and p.hp < p.maxHp then
				local n = math.min(self.effects.waveHeal, p.maxHp - p.hp)
				p.hp += n
				self:emit({ k = "heal", n = n })
			end
			if self.phase == "wave1" then
				self.gates[1] = true
				self:emit({ k = "gate", i = 1, open = true })
				self:setPhase("altar")
			else
				self.gates[2] = true
				self:emit({ k = "gate", i = 2, open = true })
				self:spawnBoss()
				self:setPhase("boss", "approach")
			end
		end
	elseif self.phase == "boss" then
		if self.sub == "approach" and p.z > self.layout.rooms[3][2] + 7 then
			self.gates[2] = false
			self:emit({ k = "gate", i = 2, open = false })
			self.boss.nextAttack = self.t + 2
			self:setPhase("boss", "fight")
		elseif self.sub == "pause" and self.t >= self.pauseUntil then
			self:startFinal()
		end
	end
end

local function pack(e: any, t: number): any
	return {
		id = e.id, kind = e.kind, x = e.x, z = e.z, dx = e.dx, dz = e.dz, hp = e.hp, maxHp = e.maxHp,
		act = e.act, d = e.actFor, p = if (e.actFor or 0) > 0 then math.clamp((t - e.actAt) / e.actFor, 0, 1) else 0, move = e.move,
	}
end

function RunSim:snapshot(): any
	local p = self.player
	local entities = {}
	for _, e in ipairs(self.enemies) do
		if not e.dead then
			table.insert(entities, pack(e, self.t))
		end
	end
	if self.boss ~= nil and not self.boss.dead then
		table.insert(entities, pack(self.boss, self.t))
	end
	for _, c in ipairs(self.crystals) do
		if not c.dead then
			table.insert(entities, { id = c.id, kind = "crystal", index = c.index, x = c.x, z = c.z, hp = c.hp, maxHp = c.maxHp, sealed = c.sealed })
		end
	end
	return {
		t = self.t, phase = self.phase, sub = self.sub, hp = p.hp, maxHp = p.maxHp,
		dodgeIn = math.max(0, p.dodgeAt - self.t), dodgeMax = self.effects.dodgeCooldown,
		crystals = self.crystalsDestroyed, body = self.body, entities = entities,
		gates = { self.gates[1], self.gates[2] },
	}
end

return RunSim
