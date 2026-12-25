--!nonstrict
-- Spielt über dieselben Eingaben wie ein Mensch. Läuft in Lune und in der übersetzten Vorschau.
local Bot = {}

local function insideAny(sim, RunSim, x, z)
	for _, tg in ipairs(sim.telegraphs) do
		if RunSim.inside(tg, x, z) then
			return true
		end
	end
	return false
end

-- plan = { body = "wings", crystals = 0..2, passive = bool }
function Bot.step(service, pid, plan, dt, mods)
	local pl = service.players[pid]
	local sim = pl.sim
	if sim == nil then
		return
	end
	local Layout, RunSim, Config = mods.ArenaLayout, mods.RunSim, mods.Config
	local p = sim.player
	if plan.passive then
		return
	end
	local goalX, goalZ, stop = nil, nil, 0
	local targetId = nil
	if sim.phase == "altar" then
		local altar = sim.layout.altars[if plan.body == "wings" then 1 else 2]
		goalX, goalZ, stop = altar[1], altar[2] - 3, 3
		if math.abs(p.z - goalZ) < 5 then
			service:handle(pid, { k = "ChooseBody", body = plan.body })
		end
	elseif sim.sub == "approach" then
		goalX, goalZ, stop = 0, sim.layout.rooms[3][2] + 12, 1
	elseif sim.sub == "decision" then
		service:handle(pid, { k = "ChooseCrystalPath", path = if plan.crystals > sim.crystalsDestroyed then "hunt" else "continue" })
	else
		local best, bestD = nil, 1e9
		if sim.sub == "hunt" and sim.crystalsDestroyed >= plan.crystals then
			service:handle(pid, { k = "ChooseCrystalPath", path = "continue" })
		end
		local list = sim:targets()
		if sim.sub == "hunt" or (sim.sub == "fight" and plan.early and sim.crystalsDestroyed < plan.crystals) then
			list = {}
			for _, c in ipairs(sim.crystals) do
				if not c.dead then
					table.insert(list, c)
				end
			end
		end
		for _, e in ipairs(list) do
			local d = math.sqrt((e.x - p.x) ^ 2 + (e.z - p.z) ^ 2)
			if d < bestD then
				best, bestD = e, d
			end
		end
		if best ~= nil then
			goalX, goalZ, stop = best.x, best.z, best.radius + (plan.reach or 6)
			targetId = best.id
			if bestD - best.radius <= Config.player.attackRange and sim.t >= p.attackAt then
				service:handle(pid, { k = "Attack", target = targetId, dx = best.x - p.x, dz = best.z - p.z })
			end
		end
	end
	if goalX ~= nil then
		local room = Layout.roomAt(sim.egg, p.z - 2)
		if room < 3 and goalZ > sim.layout.rooms[room][3] and sim.gates[room] then
			-- erst durch die Tür
			goalX, goalZ, stop = 0, sim.layout.rooms[room][3] + (if math.abs(p.x) < 5 then 4 else -4), 0
		end
	end
	local step = Config.player.walkSpeed * dt
	local vx, vz = 0, 0
	if insideAny(sim, RunSim, p.x, p.z) and not plan.reckless then
		-- nächsten sicheren Punkt suchen
		local bx, bz, bd = nil, nil, 1e9
		for ring = 1, 5 do
			for i = 0, 11 do
				local a = i / 12 * math.pi * 2
				local x, z = p.x + math.cos(a) * ring * 4, p.z + math.sin(a) * ring * 4
				if ring * 4 < bd and Layout.isFree(sim.egg, x, z, 1.2, sim.gates) and not insideAny(sim, RunSim, x, z) then
					bx, bz, bd = x, z, ring * 4
				end
			end
		end
		if bx ~= nil then
			vx, vz = bx - p.x, bz - p.z
			if bd >= 12 and sim.t >= p.dodgeAt then
				service:handle(pid, { k = "Dodge", dx = vx, dz = vz })
			end
		end
	elseif goalX ~= nil then
		vx, vz = goalX - p.x, goalZ - p.z
		if vx * vx + vz * vz < stop * stop and (sim.phase == "altar" or Layout.lineOfSight(sim.egg, p.x, p.z, goalX, goalZ, sim.gates)) then
			vx, vz = 0, 0
		end
	end
	local d = math.sqrt(vx * vx + vz * vz)
	if d > 0.01 then
		local k = math.min(step, d) / d
		local nx, nz = Layout.move(sim.egg, p.x, p.z, vx * k, vz * k, 1.2, sim.gates)
		if math.abs(nx - p.x) + math.abs(nz - p.z) < step * 0.2 then
			nx, nz = Layout.move(sim.egg, p.x, p.z, -vz * k, vx * k, 1.2, sim.gates)
		end
		service:setPosition(pid, nx, nz)
	end
end

-- Feste Partie für den Vergleich zwischen Lune und Vorschau. Liefert eine Prüfsumme als Text.
function Bot.digest(mods)
	local lines, now = {}, 1000
	local memory = {}
	local service = mods.GameService.new({
		backend = { update = function(key, fn)
			local v = fn(memory[key])
			if v ~= nil then
				memory[key] = v
			end
			return v
		end },
		clock = function() return now end, wait = function() end, spawn = function(f) f() end, serverId = "digest", storageMode = "Memory",
		placePlayer = function() end, openArena = function() end, closeArena = function() end, setGate = function() end,
		send = function(_, m)
			if m.k == "snap" then
				for _, e in ipairs(m.e) do
					table.insert(lines, e.k .. ":" .. tostring(e.id or e.n or ""))
				end
				table.insert(lines, string.format("%.3f %s/%s hp%d n%d", m.s.t, m.s.phase, m.s.sub, m.s.hp, #m.s.entities))
				for _, e in ipairs(m.s.entities) do
					table.insert(lines, string.format("%d %.4f %.4f %d %s", e.id, e.x, e.z, e.hp, e.act or "-"))
				end
			elseif m.k == "result" then
				table.insert(lines, "RESULT " .. tostring(m.win) .. " " .. tostring(m.formId) .. " " .. tostring(m.gold))
			end
		end,
	})
	service:addPlayer(1, "p1")
	local plans = {
		{ egg = "glut", depth = 1, body = "wings", crystals = 2 }, { egg = "glut", depth = 2, body = "armor", crystals = 1 },
		{ egg = "glut", depth = 1, body = "armor", crystals = 2, early = true }, { egg = "frost", depth = 1, body = "wings", crystals = 0 },
		{ egg = "frost", depth = 2, body = "armor", crystals = 2 }, { egg = "frost", depth = 1, body = "wings", crystals = 2 },
		{ egg = "shadow", depth = 1, body = "armor", crystals = 2 },
	}
	for _, plan in ipairs(plans) do
		service:handle(1, { k = "StartRun", egg = plan.egg, depth = plan.depth })
		local pl = service.players[1]
		for _ = 1, 20 * 400 do
			if pl.sim == nil then
				break
			end
			Bot.step(service, 1, plan, 0.05, mods)
			service:step(0.05)
			now += 0.05
		end
		if pl.session.profile.equippedFormId == "" then
			for id in pairs(pl.session.profile.forms) do
				service:handle(1, { k = "Equip", form = id, token = pl.token })
			end
		end
	end
	return lines
end

return Bot
