-- Prüft Grafikdaten und den Bau aller Roblox-Teile mit echter Eigenschaftsprüfung durch Lune.
local roblox = require("@lune/roblox")
return function(test, eq, Loader)
	local Creatures, Scenes, Anim, Builder = Loader.shared("Creatures"), Loader.shared("Scenes"), Loader.shared("Anim"), Loader.shared("ModelBuilder")
	local Telegraph, RunSim = Loader.shared("TelegraphShape"), Loader.server("RunSim")
	local function check(spec, limit)
		local known = { root = true }
		for _, n in spec.order do
			assert(known[spec.joints[n].parent or "root"], "Gelenk vor Elternteil: " .. n)
			known[n] = true
		end
		for _, p in spec.parts do
			assert(known[p.j], "Gelenk fehlt: " .. tostring(p.j))
			for _, k in { "sx", "sy", "sz" } do assert(p[k] >= 0.05 and p[k] < 2048, k .. " " .. p[k]) end
			for _, k in { "x", "y", "z", "rx", "ry", "rz" } do assert(p[k] == p[k], k) end
		end
		assert(#spec.parts <= limit, #spec.parts .. " Teile")
		return #spec.parts
	end
	test("Alle Modelle und Szenen sind gültig, 12 Formen sehen verschieden aus", function()
		local max, seen = 0, {}
		for _, egg in { "glut", "frost", "shadow" } do
			for _, body in { "wings", "armor" } do
				for _, heart in { "vital", "storm" } do
					for _, style in { "glut", "frost", "shadow" } do
						local spec = Creatures.beast({ egg = egg, body = body, heart = heart, style = style })
						max = math.max(max, check(spec, 170))
						local sig = {}
						for _, p in spec.parts do table.insert(sig, p.s .. p.c .. math.floor(p.x * 100) .. "," .. math.floor(p.y * 100)) end
						local s = table.concat(sig)
						assert(not seen[s], "gleiche Grafik")
						seen[s] = true
					end
				end
			end
			check(Creatures.beast({ egg = egg, boss = true }), 170) check(Creatures.minion(egg), 60) check(Creatures.crystal(egg), 40) check(Creatures.hatchEgg(egg), 90)
			check(Scenes.buildArena(egg), 900)
		end
		check(Creatures.hero(), 60)
		return "Lobby " .. check(Scenes.buildLobby(), 1000) .. " Teile, größter Begleiter " .. max .. " Teile"
	end)
	test("Jede Pose liefert Zahlen für vorhandene Gelenke", function()
		for _, spec in { Creatures.beast({ egg = "glut", boss = true }), Creatures.beast({ egg = "frost", body = "wings", heart = "storm" }), Creatures.beast({ egg = "shadow", body = "armor", heart = "vital" }), Creatures.minion("frost"), Creatures.hatchEgg("glut"), Creatures.hero(), Creatures.crystal("shadow") } do
			for _, act in { "idle", "windup", "strike", "bite", "swing", "dodge" } do
				local out = Anim.pose(spec, { t = 3.3, act = act, p = 0.4, move = 0.7, hit = 0.5, open = 0.8 }, {})
				for name, v in out do
					if type(v) == "table" then for _, n in v do assert(n == n and math.abs(n) < 1e4, name) end else assert(v == v) end
				end
			end
		end
	end)
	test("Warnflächen: sichtbare Blöcke decken sich mit der Trefferprüfung", function()
		local worst = 1
		for _, tg in { { shape = "cone", x = 3, z = 9, dx = 0.6, dz = 0.8, r = 24, half = 32 }, { shape = "ring", x = -2, z = 5, dx = 0, dz = -1, inner = 3, r = 19, half = 34 }, { shape = "line", x = 1, z = 1, dx = 0.8, dz = -0.6, len = 30, half = 4 } } do
			local blocks, same, all = Telegraph.blocks(tg), 0, 0
			for x = -30, 30 do
				for z = -30, 40 do
					local shown = false
					for _, b in blocks do
						local dx, dz = x - b.x, z - b.z
						local c, s = math.cos(b.yaw), math.sin(b.yaw)
						if math.abs(dx * c - dz * s) <= b.sx / 2 and math.abs(dx * s + dz * c) <= b.sz / 2 then shown = true break end
					end
					local hit = RunSim.inside(tg, x, z)
					if hit or shown then all += 1 if hit == shown then same += 1 end end
				end
			end
			worst = math.min(worst, same / all)
			assert(same / all > 0.88, tg.shape .. " nur " .. math.floor(same / all * 100) .. " %")
			assert(#blocks <= 75, tg.shape .. " " .. #blocks .. " Blöcke")
		end
		return "mindestens " .. math.floor(worst * 100) .. " % deckungsgleich"
	end)
end
