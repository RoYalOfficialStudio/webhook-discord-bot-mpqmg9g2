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

test("T01 Zwei Körper × 0/1/2 Kristalle ergeben die vier Formen (im echten Durchlauf)", function()
	local want = { wings = { "a", "a", "b" }, armor = { "c", "c", "d" } }
	for body, letters in want do
		for n = 0, 2 do
			local w = world()
			w.service:addPlayer(1, "p")
			local r = play(w, 1, { body = body, crystals = n })
			assert(r and r.win, "kein Sieg mit " .. body .. n)
			eq(r.crystals, n, "Kristalle")
			eq(r.formId, "glut_" .. letters[n + 1], "Form")
		end
	end
end)
test("T01b Vor der 35-%-Pause zerstörte Kristalle zählen mit", function()
	local w = world()
	w.service:addPlayer(1, "p")
	local r = play(w, 1, { body = "armor", crystals = 2, early = true })
	eq(r.formId, "glut_d")
end)
test("T02 500 eindeutige IDs, jeder Pfad liefert genau eine gültige Form", function()
	local seen, n = {}, 0
	for _, id in Catalog.formOrder do assert(not seen[id]) seen[id] = true n += 1 end
	eq(n, 500)
	local reached = {}
	for _, egg in Catalog.eggOrder do
		for body in Catalog.bodies do
			for c = 0, 2 do
				local id = FormRules.resolve(egg, body, c, 2)
				assert(Catalog.forms[id]) reached[id] = true
			end
		end
	end
	local r = 0
	for _ in reached do r += 1 end
	eq(r, 500)
	eq(FormRules.resolve("glut", "wings", 3), nil) eq(FormRules.resolve("x", "wings", 1), nil)
end)
test("T03 Zwei gleiche Siege und ein Upgrade: 175 Gold, 2 Kerne, 0 Splitter, Level 2, dann Frost offen", function()
	local w = world()
	w.service:addPlayer(1, "p")
	play(w, 1, { body = "wings", crystals = 0 }) play(w, 1, { body = "wings", crystals = 0 })
	local p = w.service.players[1].session.profile
	eq(p.gold, 200) eq(p.coresByEgg.glut, 2) eq(p.forms.glut_a.shards, 5) eq(p.forms.glut_a.level, 1)
	send(w, 1, { k = "Upgrade", form = "glut_a" })
	eq(p.gold, 175) eq(p.coresByEgg.glut, 2) eq(p.forms.glut_a.shards, 0) eq(p.forms.glut_a.level, 2)
	eq(P.isEggUnlocked(p, "frost"), false)
	play(w, 1, { body = "wings", crystals = 0 })
	eq(P.isEggUnlocked(p, "frost"), true)
end)
test("T04 Abbruch, Tod und Verbindungsverlust geben keinen Fund, Neustart funktioniert", function()
	local w = world()
	w.service:addPlayer(1, "p")
	w.service:handle(1, { k = "StartRun", egg = "glut", depth = 1 })
	w.service:step(0.05) w.service:handle(1, { k = "Abort" })
	eq(next(w.open), nil, "offene Arena") eq(w.sent[1].result.win, false)
	local r = play(w, 1, { passive = true })
	eq(r.win, false) eq(r.aborted, false)
	w.service:handle(1, { k = "StartRun", egg = "glut", depth = 1 })
	w.service:removePlayer(1)
	eq(next(w.open), nil, "offene Arena")
	w.service:addPlayer(1, "p")
	local p = w.service.players[1].session.profile
	eq(next(p.forms), nil) eq(p.gold, 0)
	assert(play(w, 1, { body = "armor", crystals = 0 }).win)
end)
test("T05 Doppelte Meldung und verlorene Speicherantwort ergeben eine Gutschrift", function()
	local p = P.new()
	local run = { runId = "r1", egg = "glut", depth = 1, body = "wings", crystals = 2 }
	assert(P.applyVictory(p, run))
	local again, why = P.applyVictory(p, run)
	eq(again, nil) eq(why, "duplicate") eq(p.gold, 100) eq(p.forms.glut_b.shards, 0)
	local w = world()
	w.service:addPlayer(1, "p")
	w.service:handle(1, { k = "StartRun", egg = "glut", depth = 1 })
	local pl = w.service.players[1]
	for _ = 1, 20 * 400 do
		if not pl.sim then break end
		if pl.sim.phase == "boss" then w.lateFail = 2 end
		Bot.step(w.service, 1, { body = "wings", crystals = 0 }, 0.05, mods) w.service:step(0.05)
	end
	eq(w.memory.p.data.gold, 100) eq(w.memory.p.data.winsByEgg.glut, 1) eq(pl.session.status, "saved")
	local seen = {}
	for _, k in w.sent[1].all do seen[k] = true end
	assert(seen.result)
end)
test("T06 Ungültige Käufe ändern keine Bestände", function()
	local p = P.new()
	local function unchanged(fn)
		local rev, gold = p.revision, p.gold
		assert(not fn()) eq(p.revision, rev) eq(p.gold, gold)
	end
	unchanged(function() return P.upgrade(p, "glut_a") end)
	unchanged(function() return P.equip(p, "glut_a") end)
	unchanged(function() return P.equip(p, 5) end)
	p.forms.glut_a = { level = 1, shards = 4 } p.gold = 1000
	unchanged(function() return P.upgrade(p, "glut_a") end)
	p.forms.glut_a.shards = 5 p.gold = 24
	unchanged(function() return P.upgrade(p, "glut_a") end)
	p.forms.glut_a = { level = 10, shards = 50 } p.gold = 1e5
	unchanged(function() return P.upgrade(p, "glut_a") end)
	unchanged(function() return P.forge(p, "frost:wings") end)
	unchanged(function() return P.setBody(p, "glut_a", "frost:wings") end)
	assert(P.convert(p, "glut_a")) eq(p.gold, 1e5 + 50) eq(p.forms.glut_a.shards, 45)
end)
test("T06b Doppelt gesendeter Kauf mit alter Vorgangskennung wirkt nur einmal", function()
	local w = world()
	w.service:addPlayer(1, "p")
	local p = w.service.players[1].session.profile
	p.forms.glut_a = { level = 1, shards = 10 } p.gold = 500
	local token = w.service.players[1].token
	send(w, 1, { k = "Upgrade", form = "glut_a", token = token }) send(w, 1, { k = "Upgrade", form = "glut_a", token = token })
	eq(p.forms.glut_a.level, 2) eq(p.gold, 475)
end)
test("T07 Gesperrtes Ei, falsche Tiefe, Schnellangriffe, Fremd-IDs und Teleport werden abgewiesen", function()
	local w = world()
	w.service:addPlayer(1, "p")
	for _, m in { { egg = "frost", depth = 1 }, { egg = "glut", depth = 2 }, { egg = "glut", depth = 0 }, { egg = "glut", depth = 1.5 }, { egg = {}, depth = 1 }, { egg = "glut", depth = 0 / 0 } } do
		m.k = "StartRun"
		w.service:handle(1, m)
		eq(w.service.players[1].sim, nil)
		w.service:step(1)
	end
	w.service:handle(1, { k = "StartRun", egg = "glut", depth = 1 })
	local sim = w.service.players[1].sim
	w.service:setPosition(1, 0, 150)
	eq(sim.player.z, 7, "Teleport") eq(w.placed[1], 1, "zurückgesetzt")
	w.service:setPosition(1, 0 / 0, 5) w.service:setPosition(1, "x", {})
	eq(sim.player.z, 7)
	local e = sim.enemies[1]
	e.hp, e.maxHp = 1000, 1000
	sim.enemies[2].hp = 1000
	sim:attack(e.id) sim:step(0.05)
	eq(e.hp, 1000, "außer Reichweite")
	e.x, e.z = 0, 12 e.act, e.actFor = "idle", 1000
	for _ = 1, 40 do sim:attack(999) sim:attack(e.id) sim:step(0.05) end
	assert(1000 - e.hp <= 12 * 4, "zu viele Treffer: " .. (1000 - e.hp)) assert(e.hp < 1000)
	w.service:handle(1, { k = "ChooseBody", body = "wings" }) eq(sim.body, nil)
	w.service:handle(1, { k = "ChooseCrystalPath", path = "continue" }) eq(sim.phase, "wave1")
	w.service:handle(1, { k = "Upgrade", form = "glut_a" }) w.service:handle(1, "x") w.service:handle(1, { k = 5 }) w.service:handle(1, { k = "Victory", gold = 1e9 })
	eq(w.service.players[1].session.profile.gold, 0)
end)
test("T08 Zwei Spieler parallel, einer geht, der andere gewinnt. Siebter Spieler bekommt einen Hinweis", function()
	local w = world()
	w.service:addPlayer(1, "p1") w.service:addPlayer(2, "p2")
	for i = 1, 2 do w.service:handle(i, { k = "StartRun", egg = "glut", depth = 1 }) end
	local a, b = w.service.players[1], w.service.players[2]
	assert(a.slot ~= b.slot)
	a.sim:attack(b.sim.enemies[1].id)
	for i = 1, 20 * 400 do
		if not b.sim then break end
		if i == 100 then w.service:removePlayer(1) end
		if i < 100 then Bot.step(w.service, 1, { body = "wings", crystals = 0 }, 0.05, mods) end
		Bot.step(w.service, 2, { body = "armor", crystals = 2 }, 0.05, mods)
		w.service:step(0.05)
	end
	eq(w.sent[2].result.formId, "glut_d") eq(b.session.profile.gold, 100) eq(w.memory.p1.data.gold, 0)
	for i = 10, 16 do w.service:addPlayer(i, "q" .. i) w.service:handle(i, { k = "StartRun", egg = "glut", depth = 1 }) end
	eq(w.service.players[16].state, "lobby") assert(string.find(w.sent[16].notice.text, "belegt"))
	w.service:removePlayer(10) w.service:handle(16, { k = "StartRun", egg = "glut", depth = 1 })
	eq(w.service.players[16].state, "run")
end)
test("T09 Ladefehler überschreibt nichts, Bestand bleibt nach Wiederbeitritt gleich", function()
	local w = world()
	w.service:addPlayer(1, "p")
	play(w, 1, { body = "wings", crystals = 2 })
	send(w, 1, { k = "Equip", form = "glut_b" })
	w.service:removePlayer(1)
	eq(w.memory.p.lock, nil, "Sperre")
	local before = P.copy(w.memory.p.data)
	local w2 = world({ memory = w.memory, id = "B" })
	w2.fail = 1000
	w2.service:addPlayer(1, "p")
	eq(w2.service.players[1].state, "blocked") eq(w2.sent[1].loadFailed.reason, "error")
	w2.service:handle(1, { k = "StartRun", egg = "glut", depth = 1 }) eq(w2.service.players[1].sim, nil)
	eq(w2.memory.p.data.gold, before.gold)
	w2.fail = 0
	w2.service:handle(1, { k = "RetryLoad" })
	local p = w2.service.players[1].session.profile
	eq(p.gold, 100) eq(p.equippedFormId, "glut_b") eq(p.forms.glut_b.level, 1)
end)
test("T09b Zwei kurz aufeinanderfolgende Sitzungen: Sperre hält, Übergabe klappt, alter Server schreibt nicht mehr", function()
	local mem = {}
	local a, b = world({ memory = mem, id = "A" }), world({ memory = mem, id = "B" })
	a.service:addPlayer(1, "p")
	play(a, 1, { body = "armor", crystals = 0 })
	b.now = a.now
	local waits = 0
	b.onWait = function() waits += 1 if waits == 2 then a.now = b.now a.service:removePlayer(1) end end
	b.service:addPlayer(1, "p")
	eq(b.service.players[1].state, "lobby") eq(b.service.players[1].session.profile.gold, 100)
	-- abgestürzter Server: Sperre läuft ab, danach darf er nicht mehr schreiben
	local c = world({ memory = mem, id = "C" })
	c.now = b.now + Config.storage.lockSeconds + 1
	c.service:addPlayer(1, "p") eq(c.service.players[1].state, "lobby")
	local old = b.service.players[1].session
	old.profile.gold = 99999 old.profile.revision += 1
	eq(b.service.store:flush(old), false) eq(old.lost, true)
	eq(mem.p.data.gold, 100)
end)
test("T09c Neuere und beschädigte Daten werden geschützt, Schema 1 wird übernommen", function()
	local mem = { n = { data = { schemaVersion = 99, gold = 5 } }, d = { data = "kaputt" }, o = { data = { schemaVersion = 1, gold = 340, cores = 4, wins = 4, forms = { glut_c = { level = 3, shards = 2 } }, equippedFormId = "glut_c", revision = 9 } } }
	local w = world({ memory = mem })
	for i, k in { "n", "d", "o" } do w.service:addPlayer(i, k) end
	eq(w.sent[1].loadFailed.reason, "newer") eq(w.sent[2].loadFailed.reason, "damaged")
	eq(mem.n.data.schemaVersion, 99) eq(mem.d.data, "kaputt")
	local p = w.service.players[3].session.profile
	eq(p.gold, 340) eq(p.forms.glut_c.level, 3) eq(p.winsByEgg.glut, 4) eq(p.equippedFormId, "glut_c") eq(P.isEggUnlocked(p, "frost"), true) eq(p.schemaVersion, 2)
end)
test("T09d Störung beim Speichern zeigt 'ausstehend' und wird später nachgeholt", function()
	local w = world()
	w.service:addPlayer(1, "p")
	local pl = w.service.players[1]
	pl.session.profile.forms.glut_a = { level = 1, shards = 5 } pl.session.profile.gold = 50
	w.fail = 5
	send(w, 1, { k = "Upgrade", form = "glut_a" })
	eq(pl.session.status, "pending") eq(w.sent[1].profile.save, "pending")
	w.now += Config.storage.saveInterval + 1
	w.service:step(0.05)
	eq(pl.session.status, "saved") eq(w.memory.p.data.forms.glut_a.level, 2)
end)
test("T10 Zehn Rezeptwechsel stapeln nichts, Glutwächter mit Frostflügeln nutzt Flügel statt Panzer", function()
	local w = world()
	w.service:addPlayer(1, "p")
	local p = w.service.players[1].session.profile
	for _ = 1, 3 do assert(play(w, 1, { body = "armor", crystals = 0 }).win) end
	for _ = 1, 3 do assert(play(w, 1, { egg = "frost", body = "wings", crystals = 0 }).win) w.service:step(3) end
	send(w, 1, { k = "Equip", form = "glut_c" })
	eq(P.activeEffects(p).maxHealth, 125) eq(P.activeEffects(p).dodgeCooldown, 3)
	local gold = p.gold
	send(w, 1, { k = "Forge", recipe = "frost:wings" })
	eq(p.coresByEgg.frost, 0) eq(p.gold, gold - 200) eq(p.knownRecipes["frost:wings"], true)
	for i = 1, 10 do w.service:step(1) send(w, 1, { k = "SetBody", form = "glut_c", recipe = if i % 2 == 1 then "frost:wings" else "" }) end
	eq(P.activeEffects(p).maxHealth, 125) eq(P.activeEffects(p).dodgeCooldown, 3)
	send(w, 1, { k = "SetBody", form = "glut_c", recipe = "frost:wings" })
	w.service:handle(1, { k = "StartRun", egg = "glut", depth = 1 })
	local sim = w.service.players[1].sim
	eq(sim.player.maxHp, 100) eq(sim.effects.dodgeCooldown, 2) eq(sim.effects.heart, "vital") eq(sim.effects.companionDamage, 5)
	sim:dodge(1, 0) sim:step(0.05)
	assert(math.abs(sim.player.dodgeAt - sim.t - 2) < 1e-6)
end)
test("T12 Kristalljagd abbrechen, siegen, sofort neu starten", function()
	local w = world()
	w.service:addPlayer(1, "p")
	local r = play(w, 1, { body = "wings", crystals = 1 })
	eq(r.crystals, 1) eq(r.formId, "glut_a")
	w.service:handle(1, { k = "StartRun", egg = "glut", depth = 1 })
	assert(w.service.players[1].sim)
end)
test("Boss bleibt bei der Jagd geschützt, Entscheidung hat keinen Zeitdruck", function()
	local w = world()
	w.service:addPlayer(1, "p")
	w.service:handle(1, { k = "StartRun", egg = "glut", depth = 1 })
	local sim = w.service.players[1].sim
	while sim.sub ~= "decision" do
		Bot.step(w.service, 1, { body = "wings", crystals = 0 }, 0.05, mods)
		if sim.sub == "decision" then break end
		w.service:step(0.05)
	end
	eq(sim.boss.hp, 126) local hp = sim.player.hp
	for _ = 1, 20 * 120 do sim:attack(sim.boss.id) sim:step(0.05) end
	eq(sim.sub, "decision") eq(sim.player.hp, hp) eq(sim.boss.hp, 126)
	sim:chooseCrystalPath("hunt")
	sim.player.x, sim.player.z = sim.boss.x, sim.boss.z - 6
	for _ = 1, 20 do sim:attack(sim.boss.id, 0, 1) sim:step(0.05) end
	eq(sim.boss.hp, 126)
	sim:chooseCrystalPath("continue") sim:step(0.05)
	eq(sim.crystals[1].sealed, true)
	for _ = 1, 20 do sim.player.hp = 100 sim:attack(sim.boss.id, sim.boss.x - sim.player.x, sim.boss.z - sim.player.z) sim:step(0.05) end
	assert(sim.boss.hp < 126)
end)
test("Gleichstand im selben Schritt ist ein Sieg", function()
	local sim = RunSim.new({ egg = "glut", depth = 1, runId = "x", effects = FormRules.effects(nil, 0, nil) })
	sim.enemies = {} sim.phase, sim.sub, sim.body = "boss", "final", "wings" sim:spawnBoss()
	sim.boss.hp = 5 sim.player.hp = 1
	sim.player.x, sim.player.z = sim.boss.x, sim.boss.z - 6
	table.insert(sim.telegraphs, { shape = "circle", x = sim.player.x, z = sim.player.z, r = 5, t1 = 0, owner = 1, damage = 50, id = 1 })
	sim:attack(sim.boss.id, 0, 1) sim:step(0.05)
	eq(sim.phase, "victory")
end)
test("Vitalherz heilt je Welle 15, Sturmherz verdoppelt jeden vierten Treffer", function()
	local function make(form, level)
		local s = RunSim.new({ egg = "glut", depth = 1, runId = "x", effects = FormRules.effects(form, level, nil) })
		return s
	end
	local s = make("glut_a", 1)
	s.player.hp = 50 for _, e in s.enemies do e.dead = true end s:step(0.05) eq(s.player.hp, 65)
	s = make("glut_c", 1) eq(s.player.maxHp, 125)
	s = make("glut_b", 3)
	local e = s.enemies[1] s.enemies[2].dead = true
	e.hp, e.x, e.z, e.act, e.actFor = 1000, 0, 15, "idle", 1e6
	local hits = {}
	for _ = 1, 130 do s:step(0.05) for _, ev in s:drain() do if ev.k == "hit" then table.insert(hits, ev.n) end end end
	eq(table.concat(hits, ","), "9,9,9,18,9")
end)
test("Tiefenwerte nach Formel, Kerne 1/2/3, Tiefe 20 ist das Ende", function()
	eq(FormRules.goldReward("glut", 1), 100) eq(FormRules.goldReward("frost", 6), 240) eq(FormRules.goldReward("shadow", 20), 696)
	eq(FormRules.coreReward(4), 1) eq(FormRules.coreReward(5), 2) eq(FormRules.coreReward(15), 3)
	local s = RunSim.new({ egg = "frost", depth = 11, runId = "x", effects = FormRules.effects(nil, 0, nil) })
	eq(s.enemies[1].maxHp, FormRules.round(36 * 1.4 * 2.2))
	local p = P.new() p.bestDepthByEgg.glut = 20 eq(P.maxDepth(p, "glut"), 20)
end)
test("Raumplan: Start, Altäre, Kristalle, Boss und Gegner stehen frei, Wege sind begehbar", function()
	for _, egg in Catalog.eggOrder do
		local L = Layout.byEgg[egg]
		local open = { true, true }
		assert(Layout.isFree(egg, 0, 7, 1.2, open))
		assert(Layout.isFree(egg, L.boss[1], L.boss[2], 4, open), egg .. " Boss")
		for _, a in L.altars do assert(Layout.isFree(egg, a[1], a[2] - 3, 1.2, open), egg .. " Altar") end
		for _, c in L.crystals do assert(Layout.isFree(egg, c[1], c[2], 1.8, open), egg .. " Kristall") end
		assert(not Layout.isFree(egg, 0, L.rooms[1][3], 1, { false, false }))
		assert(Layout.isFree(egg, 0, L.rooms[1][3], 1, open))
		local x, z = Layout.move(egg, 0, 7, 500, 0, 1.2, open)
		assert(math.abs(x) <= L.rooms[1][1] - 2.1)
	end
end)
test("M4: 60 Durchläufe hintereinander ohne Rückstände (20 je Ei)", function()
	local w = world()
	w.service:addPlayer(1, "p")
	local p = w.service.players[1].session.profile
	local wins, line = 0, {}
	for _, egg in Catalog.portals do
		local total, low, high = 0, 1e9, 0
		for i = 1, 20 do
			local r, sim = play(w, 1, { egg = egg, depth = math.min(P.maxDepth(p, egg), 4), body = if i % 2 == 0 then "wings" else "armor", crystals = i % 3 })
			if r.win then wins += 1 end
			total += sim.t low = math.min(low, sim.t) high = math.max(high, sim.t)
			eq(next(w.open), nil, "offene Arena") eq(w.service.players[1].sim, nil) eq(#sim.telegraphs, 0, "Warnflächen")
			local d = P.convert
			for id, f in p.forms do while P.upgrade(p, id) do end end
			if p.equippedFormId == "" then for id in p.forms do P.equip(p, id) end end
		end
		table.insert(line, string.format("%s %.0f–%.0f s", egg, low, high))
	end
	return wins .. "/60 Siege des Testbots, reine Kampfzeit " .. table.concat(line, ", ")
end)
test("Jede Tiefe 1–20 der drei ursprünglichen Eier läuft fehlerfrei bis zu einem Ende", function()
	local w = world()
	w.service:addPlayer(1, "p")
	local p = w.service.players[1].session.profile
	for _, egg in Catalog.eggOrder do p.bestDepthByEgg[egg] = 19 p.winsByEgg[egg] = 3 end
	p.forms.glut_d = { level = 10, shards = 0 } p.equippedFormId = "glut_d"
	local best = {}
	for _, egg in Catalog.portals do
		best[egg] = 0
		for d = 1, 20 do
			local r = play(w, 1, { egg = egg, depth = d, body = "wings", crystals = 0 })
			assert(r and not r.aborted, egg .. d .. " endete nicht")
			if r.win then best[egg] = d end
		end
	end
	return "höchster Botsieg: Glut " .. best.glut .. ", Frost " .. best.frost .. ", Schatten " .. best.shadow
end)
test("100 Eier: alle 500 Funde, 200 Rezepte, Freischaltungen, Migration und Laden",function()
 local p=assert(P.load({schemaVersion=2,gold=10,forms={},winsByEgg={glut=0}}))
 eq(#Catalog.eggOrder,100)
 local bosses={}
 for _,id in Catalog.eggOrder do
  local e=Catalog.eggs[id]
  assert(not bosses[e.boss],e.boss.." doppelt") bosses[e.boss]=true
  if string.sub(e.boss,-6)=="drache" then eq(e.bossGoal,"den "..e.boss.."n") end
 end
 local seen={}
 for i,egg in ipairs(Catalog.eggOrder) do
  assert(P.isEggUnlocked(p,egg))
  for j,path in ipairs({{"wings",0},{"wings",2},{"armor",0},{"armor",2},{"wings",1}}) do
   local r=assert(P.applyVictory(p,{egg=egg,body=path[1],crystals=path[2],depth=if j==5 then 2 else 1,runId=egg..j}))
   local f=Catalog.forms[r.formId]
   assert(f and not seen[f.name],f.name)
   seen[f.name]=true
   if i<100 then eq(P.isEggUnlocked(p,Catalog.eggOrder[i+1]),j>=3) end
  end
  for _,kind in ipairs({"armor","wings"}) do
   p.coresByEgg[egg]=10
   p.gold=1000
   if egg~="glut" then assert(P.forge(p,egg..":"..kind)) end
  end
 end
 for _,kind in ipairs({"armor","wings"}) do assert(P.forge(p,"glut:"..kind)) end
 local q=assert(P.load(p))
 for _,id in Catalog.formOrder do assert(q.forms[id]) end
 for _,egg in Catalog.eggOrder do for _,k in {"wings","armor"} do assert(q.knownRecipes[egg..":"..k]) end end
end)
test("100 Arenen, Schalen, Bosse und 500 Begleitermodelle",function()
 local B,D=Loader.shared("Creatures"),Loader.shared("Scenes")
 for _,egg in Catalog.eggOrder do
  assert(#D.buildArena(egg).parts>30 and #B.minion(egg).parts>0 and #B.crystal(egg).parts>0 and #B.hatchEgg(egg).parts>0 and #B.beast({egg=egg,boss=true}).parts>0)
 end
 for _,id in Catalog.formOrder do
  local f=Catalog.forms[id]
  local b=B.beast({egg=f.egg,body=f.body,heart=f.heart})
  for _,part in b.parts do assert(part.c and #part.c==6 and b.joints[part.j]) end
 end
end)
test("Echoherz im echten Run: Flügel und genau ein Kristall ab Tiefe 2",function()
 local w=world()
 w.service:addPlayer(1,"p")
 assert(play(w,1,{body="wings",crystals=1}).win)
 local r=play(w,1,{depth=2,body="wings",crystals=1})
 eq(r.formId,"glut_e")
end)
test("Shop: keine Vorteile, kein gefälschter Besitz, keine Fremd-IDs",function()
 local Shop=Loader.shared("Shop")
 local w=world()
 w.service:addPlayer(1,"p")
 local pl=w.service.players[1]
 local p=pl.session.profile
 p.forms.glut_a={level=3,shards=10}
 p.equippedFormId="glut_a"
 local before=P.activeEffects(p)
 for _,key in {"jade","royal","nova","unknown","sun","ice"} do
  send(w,1,{k="Paint",key=key,verified=true})
  eq(p.paint,"original")
 end
 send(w,1,{k="Paint",key="fern"})
 eq(p.paint,"fern")
 eq(assert(P.load(p)).paint,"fern")
 local old=Shop.items.jade.passId
 Shop.items.jade.passId=123
 send(w,1,{k="Paint",key="jade"})
 eq(p.paint,"fern")
 pl.verified={jade=true}
 send(w,1,{k="Paint",key="jade"})
 eq(p.paint,"jade")
 eq(Shop.active(p,nil),"original")
 Shop.items.jade.passId=old
 for k,v in before do eq(P.activeEffects(p)[k],v) end
 eq(p.gold,0) eq(p.forms.glut_a.shards,10)
end)
test("100 vollständige Kämpfe mit dem Testbot auf Tiefe 1",function()
 local w=world()
 w.service:addPlayer(1,"p")
 local p=w.service.players[1].session.profile
 p.forms.glut_d={level=10,shards=0}
 p.equippedFormId="glut_d"
 local wins=0
 for _,egg in ipairs(Catalog.eggOrder) do
  p.winsByEgg[egg]=3
  local r=play(w,1,{egg=egg,body="armor",crystals=0})
  assert(r and not r.aborted,egg)
  if r.win then wins+=1 end
 end
 return wins.."/100 Siege mit Stufe 10"
end)
for _, extra in { "tests/scene.luau", "tests/smoke.luau" } do
	if fs.isFile(extra) then require("./" .. string.gsub(string.gsub(extra, "tests/", ""), ".luau", ""))(test, eq, Loader) end
end
test("Vergleichsdatei für die Vorschau geschrieben", function()
	fs.writeFile("dist/digest-lune.txt", table.concat(Bot.digest(mods), "\n"))
end)
local sum = passed .. " bestanden, " .. failed .. " fehlgeschlagen"
print(sum)
fs.writeFile("dist/testprotokoll-automatisch.txt", table.concat(report, "\n") .. "\n" .. sum .. "\n")
if failed > 0 then process.exit(1) end
