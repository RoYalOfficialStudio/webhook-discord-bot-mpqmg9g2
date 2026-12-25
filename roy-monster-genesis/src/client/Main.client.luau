--!nonstrict
-- Client: nimmt Serverzustand entgegen, zeichnet Wesen und sendet Eingaben.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Anim = require(Shared.Anim)
local ArenaLayout = require(Shared.ArenaLayout)
local Catalog = require(Shared.Catalog)
local Config = require(Shared.Config)
local Creatures = require(Shared.Creatures)
local FormRules = require(Shared.FormRules)
local ModelBuilder = require(Shared.ModelBuilder)
local Scenes = require(Shared.Scenes)
local Effects = require(script.Parent.Effects)
local Hud = require(script.Parent.Hud)

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local intent, state = remotes:WaitForChild("Intent"), remotes:WaitForChild("State")
local localPlayer = Players.LocalPlayer
local function send(message)
	intent:FireServer(message)
end

local folder = Instance.new("Folder")
folder.Name = "Wesen"
folder.Parent = Workspace
Hud.build(send)
Effects.init()

local run, snap, origin = nil, nil, Vector3.zero
local entities, holograms, eggBosses, mates, blades = {}, {}, {}, {}, {}
local now, dodgeReady, attackReady, holding, tapped, shake = 0, 0, 0, false, 0, 0
local dodge, hatch, swingAt = nil, nil, -9

local function yawOf(dx, dz)
	return math.atan2(-dx, -dz)
end
local function turn(a, b, k)
	return a + ((b - a + math.pi) % (math.pi * 2) - math.pi) * math.min(1, k)
end
local function rig(spec, o)
	local r = ModelBuilder.rig(spec, o)
	r.home = folder
	r.yaw, r.move, r.pose = 0, 0, {}
	r:apply(CFrame.new(0, -340, 0), Anim.pose(spec, { t = 0 }, r.pose))
	r.model.Parent = folder
	return r
end
local function rootPart(player)
	local character = player.Character
	return character and character:FindFirstChild("HumanoidRootPart")
end

local atmosphere = Instance.new("ColorCorrectionEffect")
atmosphere.Saturation, atmosphere.Contrast = 0.08, 0.05
atmosphere.Parent = Lighting
local function setMood(id)
	local m = Scenes.mood[id]
	Lighting.ClockTime = m.clock
	Lighting.FogColor = Color3.fromHex(m.fog)
	Lighting.FogStart, Lighting.FogEnd = m.fogStart, m.fogEnd * 1.6
	Lighting.Ambient = Color3.fromHex(m.ambient)
	Lighting.OutdoorAmbient = Color3.fromHex(m.ambient)
	Lighting.ColorShift_Top = Color3.fromHex(m.sun)
end
setMood("lobby")

for _, egg in ipairs(Catalog.portals) do
	local o = Scenes.lobby.eggs[egg]
	local r = rig(Creatures.beast({ egg = egg, boss = true }), { scale = o.boss })
	r.at = CFrame.new(o.x, o.y - o.boss * 2.6, o.z - o.w * 0.05) * CFrame.Angles(0, math.pi, 0)
	table.insert(eggBosses, r)
end

local function clearRun()
	for _, e in pairs(entities) do
		e.rig:destroy()
	end
	for _, h in ipairs(holograms) do
		h:destroy()
	end
	table.clear(entities)
	table.clear(holograms)
	Effects.clear()
	run, snap, dodge, tapped, holding = nil, nil, nil, 0, false
end

local function endHatch()
	if hatch ~= nil then
		hatch.shell:destroy()
		hatch.baby:destroy()
		hatch = nil
		Workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
		Hud.setSkip(false)
	end
end

local function startHatch(result)
	endHatch()
	local form, n = Catalog.forms[result.formId], Scenes.lobby.nest
	hatch = {
		t = 0, shown = false, burst = false, result = result, at = Vector3.new(n[1], n[2], n[3]),
		shell = rig(Creatures.hatchEgg(result.egg), { scale = 1.15 }),
		baby = rig(Creatures.beast({ egg = form.egg, body = form.body, heart = form.heart }), { scale = 1.25, lights = true }),
	}
	hatch.baby:setVisible(false)
	Hud.setSkip(true)
end

local receive = {}
function receive.profile(m)
	Hud.setProfile(m)
	Effects.reduced = m.profile.settings.reduced
	Lighting.GlobalShadows = not m.profile.settings.reduced
end
function receive.loadFailed(m)
	Hud.blocked(m.text)
end
function receive.notice(m)
	Hud.toast(m.text)
end
function receive.run(m)
	clearRun()
	endHatch()
	Hud.close()
	run = m
	origin = Vector3.new((m.slot - 1) * Config.server.arenaSpacing, Config.server.arenaHeight, 0)
	setMood(m.egg)
	dodgeReady, attackReady = 0, 0
	local altars = ArenaLayout.byEgg[m.egg].altars
	for i, body in ipairs({ "wings", "armor" }) do
		local h = rig(Creatures.beast({ egg = m.egg, body = body }), { scale = 0.95, hologram = Color3.fromHex(Catalog.eggs[m.egg].color) })
		h.at = origin + Vector3.new(altars[i][1], 2.6, altars[i][2])
		table.insert(holograms, h)
	end
	Hud.toast(Catalog.eggs[m.egg].place .. " • Tiefe " .. m.depth)
end
function receive.result(m)
	clearRun()
	setMood("lobby")
	Hud.close()
	if m.win then
		startHatch(m)
	elseif not m.aborted then
		Hud.showResult(m)
	else
		Hud.toast("Durchlauf beendet. Nichts verloren.")
	end
end

local function world(x, y, z)
	return origin + Vector3.new(x, y, z)
end
local CREAM, GREEN = Color3.fromHex("FFF0C8"), Color3.fromHex("A9F5B8")

local handlers = {}
function handlers.telegraph(ev)
	Effects.telegraph(ev, origin)
end
function handlers.strike(ev)
	Effects.clear(ev.id)
end
handlers.cancel = handlers.strike
function handlers.clear()
	Effects.clear()
end
function handlers.phase(ev)
	if ev.sub == "final" or ev.phase == "altar" then
		Effects.clear()
	end
end
function handlers.hit(ev, e)
	if e then
		e.hit = 1
		if ev.n > 0 then
			Effects.number(tostring(ev.n), world(e.x, if e.kind == "boss" then 9 else 4.6, e.z), if ev.crit then Color3.fromHex("FFF27A") else Color3.new(1, 1, 1), if ev.crit then 36 else 26)
		end
		Effects.burst(world(e.x, if e.kind == "boss" then 4 else 2, e.z), CREAM, 5)
	end
end
function handlers.hurt(ev)
	local root = rootPart(localPlayer)
	if root then
		Effects.number("−" .. ev.n, root.Position + Vector3.new(0, 3, 0), Color3.fromHex("FF8F7A"), 32)
	end
	if Hud.view.profile.settings.shake then
		shake = 0.5
	end
end
function handlers.heal(ev)
	local root = rootPart(localPlayer)
	if root then
		Effects.number("+" .. ev.n, root.Position + Vector3.new(0, 3, 0), GREEN, 30)
	end
end
function handlers.evade()
	local root = rootPart(localPlayer)
	if root then
		Effects.number("Ausgewichen!", root.Position + Vector3.new(0, 3, 0), GREEN, 26)
	end
end
function handlers.blink(ev, e)
	if e then
		Effects.burst(world(e.x, 2, e.z), Color3.fromHex("C58BFF"), 8)
		e.x, e.z = ev.x, ev.z
	end
end
function handlers.companion(_, e)
	local mate = mates[localPlayer]
	if e and mate then
		mate.bite, mate.target = 0, world(e.x, 0, e.z)
	end
end
function handlers.crystal(ev)
	Hud.toast(if ev.n == 2 then "Beide Kristalle zerstört: Sturmherz gesichert!" else "1 von 2 Kristallen zerstört")
end
function handlers.bossMove(ev)
	for _, e in pairs(entities) do
		if e.kind == "boss" then
			e.bossMove = ev.move
		end
	end
end

function receive.snap(m)
	if run == nil then
		return
	end
	snap = m.s
	local seen = {}
	for _, s in ipairs(snap.entities) do
		seen[s.id] = true
		local e = entities[s.id]
		if e == nil then
			local spec, scale
			if s.kind == "boss" then
				spec, scale = Creatures.beast({ egg = run.egg, boss = true }), 2.7
			elseif s.kind == "crystal" then
				spec, scale = Creatures.crystal(run.egg), 0.92
			else
				spec, scale = Creatures.minion(run.egg), 1
			end
			e = { rig = rig(spec, { scale = scale, lights = s.kind ~= "minion" }), kind = s.kind, x = s.x, z = s.z, yaw = yawOf(s.dx or 0, s.dz or 1), move = 0, hit = 0, act = "idle", p = 0 }
			entities[s.id] = e
		end
		if e.act ~= s.act or math.abs(e.p - (s.p or 0)) > 0.25 then
			e.act, e.p = s.act, s.p or 0
		end
		e.s = s
	end
	for id, e in pairs(entities) do
		if not seen[id] then
			Effects.burst(world(e.x, if e.kind == "boss" then 6 else 2.5, e.z), Color3.fromHex(Catalog.eggs[run.egg].color), if e.kind == "boss" then 50 else 16)
			e.rig:destroy()
			entities[id] = nil
		end
	end
	for _, ev in ipairs(m.e) do
		local f = handlers[ev.k]
		if f then
			f(ev, entities[ev.id or ev.target or 0])
		end
	end
	if snap.phase ~= "altar" and #holograms > 0 and snap.phase ~= "wave1" then
		for _, h in ipairs(holograms) do
			h:destroy()
		end
		table.clear(holograms)
	end
end
state.OnClientEvent:Connect(function(m)
	local f = receive[m.k]
	if f then
		f(m)
	end
end)

-- ---------- Eingaben ----------
local function nearest(x, z)
	local pick = entities[tapped]
	if pick and not pick.s.sealed and (pick.x - x) ^ 2 + (pick.z - z) ^ 2 < 169 then
		return pick
	end
	local best, bestD = nil, 14
	for _, e in pairs(entities) do
		if not ((e.kind == "crystal" and snap.sub ~= "hunt") or (e.kind == "boss" and snap.sub == "hunt")) then
			local d = math.sqrt((e.x - x) ^ 2 + (e.z - z) ^ 2) - (if e.kind == "boss" then 4 else 1.6)
			if d < bestD then
				best, bestD = e, d
			end
		end
	end
	return best
end

local function attack()
	local root = rootPart(localPlayer)
	if run == nil or snap == nil or root == nil or Hud.blocksInput() or now < attackReady or UserInputService:GetFocusedTextBox() then
		return
	end
	attackReady, swingAt = now + Config.player.attackInterval + 0.01, now
	local p = root.Position - origin
	local e = nearest(p.X, p.Z)
	local look = root.CFrame.LookVector
	local dx, dz = look.X, look.Z
	if e then
		-- Nur die Figur dreht sich zum Ziel, nie die Kamera
		dx, dz = e.x - p.X, e.z - p.Z
		if dx * dx + dz * dz > 0.01 then
			root.CFrame = CFrame.lookAt(root.Position, root.Position + Vector3.new(dx, 0, dz))
		end
	end
	send({ k = "Attack", target = if e then e.s.id else 0, dx = dx, dz = dz })
end

local function startDodge()
	local root = rootPart(localPlayer)
	local humanoid = root and root.Parent:FindFirstChildOfClass("Humanoid")
	if run == nil or snap == nil or humanoid == nil or Hud.blocksInput() or now < dodgeReady or dodge then
		return
	end
	local dir = humanoid.MoveDirection
	if dir.Magnitude < 0.1 then
		dir = root.CFrame.LookVector
	end
	dir = Vector3.new(dir.X, 0, dir.Z).Unit
	local p = root.Position - origin
	dodgeReady = now + snap.dodgeMax
	local x, z = p.X, p.Z
	dodge = { t = 0, x = x, z = z, dx = dir.X, dz = dir.Z }
	Effects.burst(root.Position, Color3.fromHex("8FDCFF"), 8)
	send({ k = "Dodge", dx = dir.X, dz = dir.Z })
end

Hud.onAttack = function(down)
	holding = down
	if down then
		attack()
	end
end
Hud.onDodge = startDodge
Hud.onClose = endHatch
Hud.onSkip = function()
	if hatch then
		hatch.t = 9
	end
end

local function tapAt(x, y)
	if run == nil then
		return
	end
	local camera, best, bestD = Workspace.CurrentCamera, 0, 90
	for id, e in pairs(entities) do
		local v, on = camera:WorldToScreenPoint(world(e.x, if e.kind == "boss" then 5 else 2.5, e.z))
		local d = math.sqrt((v.X - x) ^ 2 + (v.Y - y) ^ 2)
		if on and d < bestD then
			best, bestD = id, d
		end
	end
	if best ~= 0 then
		tapped = best
		local e, root = entities[best], rootPart(localPlayer)
		if e.kind == "crystal" and root and (world(e.x, 0, e.z) - Vector3.new(root.Position.X, origin.Y, root.Position.Z)).Magnitude > 10.8 then
			Hud.toast("Kristall anvisiert. Geh näher heran und greif an.")
		end
	end
end
UserInputService.TouchTap:Connect(function(positions, processed)
	if not processed then
		tapAt(positions[1].X, positions[1].Y)
	end
end)
UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		tapAt(input.Position.X, input.Position.Y)
		holding = true
		attack()
	elseif input.KeyCode == Enum.KeyCode.Q then
		startDodge()
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		holding = false
	end
end)
ProximityPromptService.PromptTriggered:Connect(function(prompt)
	local egg = string.match(prompt.Parent.Name, "^Prompt_(%a+)$")
	if egg and not Hud.blocksInput() then
		Hud.startSelected(egg)
	end
end)

-- ---------- Darstellung ----------
local marker = Instance.new("Part")
marker.Shape, marker.Anchored, marker.CanCollide, marker.CanQuery, marker.CanTouch, marker.CastShadow = Enum.PartType.Cylinder, true, false, false, false, false
marker.Material, marker.Color, marker.Transparency, marker.CFrame = Enum.Material.Neon, Color3.fromHex("FFF3DF"), 0.55, CFrame.new(0, -340, 0)
marker.Parent = folder

local function stepMate(player, dt)
	local key = player:GetAttribute("Companion") or ""
	local mate, root = mates[player], rootPart(player)
	if mate and mate.key ~= key then
		mate.rig:destroy()
		mates[player], mate = nil, nil
	end
	if key == "" or root == nil then
		if mate then
			mate.rig:destroy()
			mates[player] = nil
		end
		return
	end
	if mate == nil then
		local parts = string.split(key, "|")
		local form = Catalog.forms[parts[1]]
		if form == nil then
			return
		end
		local body, style = FormRules.effectiveBody(form.id, parts[2])
		mate = { key = key, rig = rig(Creatures.beast({ egg = form.egg, heart = form.heart, body = body, style = style, paint=parts[3] }), { scale = 0.95, lights = player == localPlayer }), pos = root.Position, yaw = 0, bite = 1, move = 0, floor = root.Position.Y - 3 }
		mates[player] = mate
	end
	local camera = Workspace.CurrentCamera
	-- Begleiter weit entfernter Spieler nicht berechnen
	if player ~= localPlayer and (root.Position - camera.CFrame.Position).Magnitude > 140 then
		if mate.rig.model.Parent then
			mate.rig:setVisible(false)
		end
		return
	elseif mate.rig.model.Parent == nil then
		mate.rig:setVisible(true)
	end
	mate.bite = math.min(1, mate.bite + dt / 0.5)
	local biting = mate.bite < 1 and mate.target ~= nil
	local goal = root.CFrame * Vector3.new(3.4, 0, 2.2)
	if biting then
		goal = mate.target:Lerp(root.Position, 0.25)
	end
	local floor = root.Position.Y - 3
	if (goal - mate.pos).Magnitude > 60 then
		mate.pos = goal
	end
	local d = Vector3.new(goal.X - mate.pos.X, 0, goal.Z - mate.pos.Z)
	mate.pos += d * math.min(1, dt * (if biting then 9 else 4.5))
	mate.floor += (floor - mate.floor) * math.min(1, dt * 8)
	if math.abs(floor - mate.floor) > 30 then
		mate.floor = floor
	end
	local far = d.Magnitude > 0.7
	mate.move += ((if far then 1 else 0) - mate.move) * math.min(1, dt * 8)
	local look = root.CFrame.LookVector
	mate.yaw = turn(mate.yaw, if far then yawOf(d.X, d.Z) else yawOf(look.X, look.Z), dt * 8)
	local hop = if biting then math.sin(mate.bite * math.pi) * 1.4 else 0
	mate.rig:apply(CFrame.new(mate.pos.X, mate.floor + hop, mate.pos.Z) * CFrame.Angles(0, mate.yaw, 0), Anim.pose(mate.rig.spec, { t = now, move = mate.move, act = if biting then "bite" else "idle", p = mate.bite }, mate.rig.pose))
end

local function stepEntities(dt)
	for id, e in pairs(entities) do
		local s = e.s
		local ox, oz, k = e.x, e.z, math.min(1, dt * 12)
		e.x += (s.x - e.x) * k
		e.z += (s.z - e.z) * k
		local v = math.sqrt((e.x - ox) ^ 2 + (e.z - oz) ^ 2) / math.max(dt, 0.001)
		e.move += (math.min(1, v / 5) - e.move) * math.min(1, dt * 8)
		e.hit = math.max(0, e.hit - dt * 5)
		if s.d and s.d > 0 then
			e.p = math.min(1, e.p + dt / s.d)
		end
		if s.dx then
			e.yaw = turn(e.yaw, yawOf(s.dx, s.dz), dt * 9)
		end
		local guard = e.kind == "boss" and (snap.sub == "hunt" or snap.sub == "decision")
		e.rig:flash(if s.sealed then 0 elseif guard then 0.4 else e.hit * 0.7)
		if s.sealed and not e.dimmed then
			e.dimmed = true
			for _, part in ipairs(e.rig.parts) do
				part.Material, part.Color = Enum.Material.Slate, Color3.fromHex("5A5364")
			end
		end
		e.rig:apply(CFrame.new(world(e.x, 0.1, e.z)) * CFrame.Angles(0, if e.kind == "crystal" then 0 else e.yaw, 0), Anim.pose(e.rig.spec, { t = now + id * 0.7, move = e.move, act = e.act, p = e.p, hit = e.hit, bossMove = e.bossMove }, e.rig.pose))
	end
end

local function stepHatch(dt)
	if hatch == nil then
		return
	end
	hatch.t += dt
	local open = math.min(hatch.t / 2.6, 1)
	if open < 1 then
		hatch.shell:apply(CFrame.new(hatch.at), Anim.pose(hatch.shell.spec, { t = now, open = open }, hatch.shell.pose))
	elseif hatch.shell.model.Parent then
		hatch.shell:setVisible(false)
	end
	if hatch.t > 1.6 and not hatch.burst then
		hatch.burst = true
		hatch.baby:setVisible(true)
		Effects.burst(hatch.at + Vector3.new(0, 3, 0), Color3.fromHex(Catalog.eggs[hatch.result.egg].color), 50)
	end
	if hatch.burst then
		local hop = math.max(0, math.sin(math.clamp((hatch.t - 1.6) / 0.7, 0, 1) * math.pi)) * 2
		hatch.baby:apply(CFrame.new(hatch.at + Vector3.new(0, hop, 0)) * CFrame.Angles(0, math.pi + 0.75, 0), Anim.pose(hatch.baby.spec, { t = now, act = if hatch.t < 3.2 then "bite" else "idle", p = math.clamp((hatch.t - 2.4) / 0.8, 0, 1) }, hatch.baby.pose))
	end
	local a = 0.75 + math.sin(hatch.t * 0.4) * 0.12
	local camera = Workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame = CFrame.lookAt(hatch.at + Vector3.new(-math.sin(a) * 11, 5.4, math.cos(a) * 12), hatch.at + Vector3.new(0, 2.4, 0))
	if hatch.t > 3.3 and not hatch.shown then
		hatch.shown = true
		Hud.setSkip(false)
		Hud.showResult(hatch.result)
	end
end

-- Eigene Klinge an der rechten Hand aller Spieler
local heroSpec = Creatures.hero()
local function stepBlade(player)
	local character = player.Character
	local hand = character and (character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm"))
	local blade = blades[player]
	if hand == nil then
		if blade then
			blade:destroy()
			blades[player] = nil
		end
		return
	end
	if blade == nil then
		local spec = { kind = "blade", joints = { blade = { x = 0, y = 0, z = 0, rx = 0, ry = 0, rz = 0, parent = "root" } }, order = { "blade" }, parts = {} }
		for _, p in ipairs(heroSpec.parts) do
			if p.j == "blade" then
				table.insert(spec.parts, p)
			end
		end
		blade = ModelBuilder.rig(spec, {})
		blade:apply(hand.CFrame, {})
		blade.model.Parent = folder
		blades[player] = blade
	end
	blade:apply(hand.CFrame * CFrame.new(0, if hand.Name == "Right Arm" then -1 else -0.1, 0), {})
end

local function lobbyEgg()
	local root = rootPart(localPlayer)
	if root == nil then
		return nil
	end
	for _, egg in ipairs(Catalog.portals) do
		local o = Scenes.lobby.eggs[egg]
		if math.sqrt((root.Position.X - o.x) ^ 2 + (root.Position.Z - o.z) ^ 2) < o.w * 0.62 + 9 then
			return egg
		end
	end
	return nil
end

RunService.RenderStepped:Connect(function(dt)
	dt = math.min(dt, 0.1)
	now += dt
	local root = rootPart(localPlayer)
	if dodge and root and run and snap then
		-- Ausweichsprung: Der Server prüft Abklingzeit und Strecke
		local step = math.min(dt, 0.2 - dodge.t)
		dodge.t += dt
		if step > 0 then
			local d = Config.player.dodgeDistance * step / 0.2
			dodge.x, dodge.z = ArenaLayout.move(run.egg, dodge.x, dodge.z, dodge.dx * d, dodge.dz * d, Config.player.radius, snap.gates)
			local at = Vector3.new(origin.X + dodge.x, root.Position.Y, origin.Z + dodge.z)
			root.CFrame = CFrame.lookAt(at, at + Vector3.new(dodge.dx, 0, dodge.dz))
		end
		if dodge.t >= 0.2 then
			dodge = nil
		end
	end
	if holding then
		attack()
	end
	local humanoid = root and root.Parent:FindFirstChildOfClass("Humanoid")
	if humanoid then
		shake = math.max(0, shake - dt * 1.6)
		humanoid.CameraOffset = if shake > 0 then Vector3.new(math.sin(now * 70), math.cos(now * 83), 0) * shake * 0.6 else Vector3.zero
		-- Während Entscheidungen und Menüs bleibt die Figur stehen
		local stop = hatch ~= nil or (Hud.blocksInput() and (run == nil or (snap and snap.sub == "decision")))
		humanoid.WalkSpeed = if stop then 0 else Config.player.walkSpeed
	end
	for _, player in ipairs(Players:GetPlayers()) do
		stepMate(player, dt)
		stepBlade(player)
	end
	if run and snap then
		stepEntities(dt)
		local p = if root then root.Position - origin else Vector3.zero
		local e = nearest(p.X, p.Z)
		if e then
			local size = if e.kind == "boss" then 11 else 5
			marker.Size = Vector3.new(0.1, size, size)
			marker.CFrame = CFrame.new(world(e.x, 0.25, e.z)) * CFrame.Angles(0, 0, math.rad(90))
		else
			marker.CFrame = CFrame.new(0, -340, 0)
		end
		for _, h in ipairs(holograms) do
			h:apply(CFrame.new(h.at) * CFrame.Angles(0, now * 0.9, 0), Anim.pose(h.spec, { t = now }, h.pose))
		end
	else
		marker.CFrame = CFrame.new(0, -340, 0)
		for i, r in ipairs(eggBosses) do
			r:apply(r.at, Anim.pose(r.spec, { t = now + i * 2 }, r.pose))
		end
	end
	stepHatch(dt)
	Effects.step(dt)
	Hud.update(run, snap, if root then root.Position.Z - origin.Z else 0, math.max(0, dodgeReady - now), hatch ~= nil, if run then nil else lobbyEgg())
end)

-- Schlagbewegung nach der Standardanimation überlagern. Ohne passendes Gelenk entfällt sie.
RunService.PreSimulation:Connect(function()
	local k = (now - swingAt) / 0.32
	local character = localPlayer.Character
	if k >= 1 or character == nil then
		return
	end
	local arm = character:FindFirstChild("RightUpperArm")
	local joint = arm and arm:FindFirstChild("RightShoulder")
	if joint and joint:IsA("Motor6D") then
		local e = 1 - (1 - k) * (1 - k)
		joint.Transform = CFrame.Angles(math.rad(165 - e * 150), 0, math.rad(26 - e * 60))
	end
end)

Players.PlayerRemoving:Connect(function(player)
	if mates[player] then
		mates[player].rig:destroy()
		mates[player] = nil
	end
	if blades[player] then
		blades[player]:destroy()
		blades[player] = nil
	end
end)
