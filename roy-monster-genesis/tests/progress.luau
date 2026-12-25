-- Testfälle T01 bis T12 aus dem Konzept, soweit ohne Studio und Gerät prüfbar.
local Loader = require("./Loader")
local process = require("@lune/process")
local fs = require("@lune/fs")
local Bot = require("./Bot")

local Config, Catalog = Loader.shared("Config"), Loader.shared("Catalog")
local FormRules, P, Layout = Loader.shared("FormRules"), Loader.shared("ProfileRules"), Loader.shared("ArenaLayout")
local RunSim, ProfileStore, GameService = Loader.server("RunSim"), Loader.server("ProfileStore"), Loader.server("GameService")
local mods = { Config = Config, ArenaLayout = Layout, RunSim = RunSim, GameService = GameService }

local passed, failed = 0, 0
local report = {}
local function test(name, fn)
	local ok, err = pcall(fn)
	if ok then passed += 1 else failed += 1 end
	local line = (if ok then "OK      " else "FEHLER  ") .. name .. (if ok then (if type(err) == "string" then "  [" .. err .. "]" else "") else "\n        " .. tostring(err))
	print(line)
	table.insert(report, line)
end
local function eq(a, b, what)
	if a ~= b then
		error((what or "Wert") .. ": erwartet " .. tostring(b) .. ", erhalten " .. tostring(a), 2)
	end
end

-- Gemeinsamer Speicher, mehrere "Server" möglich
local function world(o)
	o = o or {}
	local w = { now = 1000, memory = o.memory or {}, sent = {}, placed = {}, open = {}, writes = 0, fail = 0, lateFail = 0 }
	w.backend = { update = function(key, fn)
		if w.fail > 0 then
			w.fail -= 1
			error("DataStore nicht erreichbar")
		end
		local v = fn(P.copy(w.memory[key]))
		if v ~= nil then
			w.memory[key] = P.copy(v)
			w.writes += 1
		end
		if w.lateFail > 0 then
			w.lateFail -= 1
			error("Antwort verloren")
		end
		return v
	end }
	w.service = GameService.new({
		backend = w.backend, clock = function() return w.now end,
		wait = function(s) w.now += s if w.onWait then w.onWait() end end, spawn = function(f) f() end,
		serverId = o.id or "A", storageMode = "DataStore",
		send = function(pid, m)
			w.sent[pid] = w.sent[pid] or {}
			w.sent[pid][m.k] = m
			w.sent[pid].all = w.sent[pid].all or {}
			if m.k ~= "snap" then table.insert(w.sent[pid].all, m.k) end
		end,
		placePlayer = function(pid, slot) w.placed[pid] = slot end,
		openArena = function(slot, egg) assert(not w.open[slot], "Arena doppelt geöffnet") w.open[slot] = egg end,
		closeArena = function(slot) assert(w.open[slot], "Arena war nicht offen") w.open[slot] = nil end,
		setGate = function() end,
	})
	return w
end
local function play(w, pid, plan, limit)
	local pl = w.service.players[pid]
	w.service:handle(pid, { k = "StartRun", egg = plan.egg or "glut", depth = plan.depth or 1 })
	assert(pl.sim, "Run startete nicht: " .. tostring(w.sent[pid].notice and w.sent[pid].notice.text))
	local sim = pl.sim
	for _ = 1, 20 * (limit or 600) do
		if pl.sim ~= sim then break end
		Bot.step(w.service, pid, plan, 0.05, mods)
		w.service:step(0.05)
		w.now += 0.05
	end
	if pl.sim == sim then
		local e = sim.boss or sim.enemies[1]
		error(string.format("%s Tiefe %d hängt in %s/%s: Spieler %.1f %.1f, Gegner %.1f %.1f %s hp%d, t%.0f", sim.egg, sim.depth, sim.phase, sim.sub, sim.player.x, sim.player.z, e and e.x or 0, e and e.z or 0, e and e.act or "", e and e.hp or 0, sim.t))
	end
	return w.sent[pid].result, sim
end
local function send(w, pid, m)
	m.token = m.token or w.service.players[pid].token
	w.service:handle(pid, m)
end

-- Neuer Spieler von Ei 1 bis 100: nur erspielte Begleiter, Gold und Splitter. Bericht über Niederlagen und Zeiten.
local style = process.args[1] or "wings"
local w = world()
w.service:addPlayer(1, "p")
local p = w.service.players[1].session.profile
local runs, losses, seconds, worst, worstEgg, streak = 0, 0, 0, 0, "", 0
local slices = {}
for i, egg in ipairs(Catalog.eggOrder) do
	local own, t0 = 0, 0
	while p.winsByEgg[egg] < 3 do
		runs += 1
		-- Abstand zum Boss wechselt, damit der Bot denselben Fehler nicht endlos wiederholt
		w.now += 1
		local r, sim = play(w, 1, { egg = egg, body = style, crystals = 2, reach = 3 + runs % 5 })
		seconds += sim.t
		t0 += sim.t
		if not r.win then
			losses += 1
			own += 1
			assert(own < 30, egg .. " ist für diesen Spieler nicht zu schaffen")
		end
		-- bestes Wesen verbessern und tragen
		local best
		for id, f in p.forms do
			if best == nil or f.level > p.forms[best].level or (f.level == p.forms[best].level and id > best) then best = id end
		end
		if best then
			if p.equippedFormId ~= best then send(w, 1, { k = "Equip", form = best }) end
			for _ = 1, 10 do send(w, 1, { k = "Upgrade", form = best }) w.now += 1 end
		end
		w.service:step(0.05)
	end
	if own > worst then worst, worstEgg = own, egg end
	if i % 10 == 0 or i == 1 or i == 3 or i == 4 then
		table.insert(slices, string.format("Ei %d: Stufe %d, %d Gold, letzter Schnitt %.0f s je Versuch, %d Niederlagen gesamt", i, p.forms[p.equippedFormId].level, p.gold, t0 / (3 + own), losses))
	end
end
print(style, runs, "Runs", losses, "Niederlagen", string.format("%.1f Stunden reine Kampfzeit", seconds / 3600), "schwerstes Ei", worstEgg, worst)
for _, s in slices do print("  " .. s) end
