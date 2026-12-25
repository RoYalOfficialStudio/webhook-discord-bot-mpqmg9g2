-- Führt Main.server und Main.client aus der Place-Datei gegen eine nachgebaute Roblox-Umgebung aus.
-- Instanzen und Eigenschaften stammen aus Lune (echte API-Beschreibung), Ereignisse, Physik und Spieler sind Attrappen.
local roblox = require("@lune/roblox")
local Bot = require("./Bot")
local V3, CF = roblox.Vector3, roblox.CFrame

return function(test, eq, Loader)
	local real = Loader.game
	local now = 100
	local signals = {}
	local function signal()
		local s = { list = {} }
		function s:Connect(f) table.insert(s.list, f) return { Disconnect = function() end } end
		s.Once = s.Connect
		function s.fire(...) for _, f in s.list do f(...) end end
		return s
	end
	-- Signale je Instanz über ein Attribut wiederfinden
	local ids = 0
	local function sig(inst, name)
		local id = inst:GetAttribute("__id")
		if id == nil then ids += 1 id = ids inst:SetAttribute("__id", id) end
		signals[id] = signals[id] or {}
		signals[id][name] = signals[id][name] or signal()
		return signals[id][name]
	end
	for class, names in { TextButton = { "Activated", "InputBegan", "InputEnded" }, RemoteEvent = { "OnServerEvent", "OnClientEvent" } } do
		for _, n in names do roblox.implementProperty(class, n, function(i) return sig(i, n) end) end
	end
	local camera = roblox.Instance.new("Camera")
	camera.Parent=real:GetService("Workspace")
	camera.ViewportSize=roblox.Vector2.new(915,412)
	roblox.implementMethod("Instance", "GetPropertyChangedSignal", function() return signal() end)
	roblox.implementMethod("Camera", "WorldToScreenPoint", function() return V3.new(0, 0, 10), true end)
	roblox.implementMethod("ParticleEmitter", "Emit", function(_, n) assert(n >= 1) end)
	roblox.implementMethod("StarterGui", "SetCoreGuiEnabled", function() end)
	local moved = 0
	roblox.implementMethod("Workspace", "BulkMoveTo", function(_, parts, frames) eq(#parts, #frames) moved += #parts parts[1].CFrame = frames[1] end)
	real:GetService("Workspace").CurrentCamera = camera

	local function newPlayer(id)
		local root = { Name = "HumanoidRootPart", CFrame = CF.new(0, 3, 30) }
		local humanoid = { Died = signal(), MoveDirection = V3.new(0, 0, 0) }
		local character = {}
		setmetatable(root, { __index = function(_, k) if k == "Position" then return root.CFrame.Position elseif k == "Parent" then return character end return nil end })
		function character:FindFirstChild(n) return if n == "HumanoidRootPart" then root else nil end
		function character:FindFirstChildOfClass() return humanoid end
		function character:WaitForChild(n) return if n == "Humanoid" then humanoid else root end
		function character:PivotTo(cf) root.CFrame = cf end
		local gui = roblox.Instance.new("Folder")
		local attrs = {}
		return { UserId = id, Character = character, CharacterAdded = signal(), root = root, humanoid = humanoid, gui = gui,
			WaitForChild = function() return gui end, SetAttribute = function(_, k, v) attrs[k] = v end, GetAttribute = function(_, k) return attrs[k] end }
	end
	local player = newPlayer(1)
	local Players = { PlayerAdded = signal(), PlayerRemoving = signal(), LocalPlayer = player, GetPlayers = function() return { player } end }
	local Run = { Heartbeat = signal(), RenderStepped = signal(), PreSimulation = signal(), IsStudio = function() return true end }
	local Input = { TouchTap = signal(), InputBegan = signal(), InputEnded = signal(), GetFocusedTextBox = function() return nil end }
	local Prompts = { PromptTriggered = signal() }
	local fake = { Players = Players, RunService = Run, UserInputService = Input, ProximityPromptService = Prompts, GuiService = {}, HttpService = { GenerateGUID = function() return "test" end },
		DataStoreService = {}, Lighting = real:GetService("Lighting"), Workspace = real:GetService("Workspace") }
	local mockOwned, prompts, slowCache = false,0,0
 local completed=signal()
 fake.MarketplaceService={
  PromptGamePassPurchaseFinished=completed,
  UserOwnsGamePassAsync=function(_,id,pass) if mockOwned and slowCache>0 then slowCache-=1 return false end return id==1 and pass==9876 and mockOwned end,
  GetProductInfoAsync=function(_,pass,infoType)
   assert(pass==9876 and infoType==roblox.Enum.InfoType.GamePass)
   return {IsForSale=true,PriceInRobux=37}
  end,
  PromptGamePassPurchase=function(_,who,pass)
   assert(who==player and pass==9876)
   prompts+=1
  end
 }
 local closing
	local fakeGame = { JobId = "", GetService = function(_, n) return fake[n] or real:GetService(n) end, BindToClose = function(_, f) closing = f end }
	local later = {}
	Loader.globals = {
		game = fakeGame, workspace = fake.Workspace,
		task = { spawn = function(f, ...) f(...) end, defer = function(f) table.insert(later, f) end, delay = function(_, f) table.insert(later, f) end, wait = function() end },
		os = { clock = function() return now end, time = function() return math.floor(now) end },
	}
	local G = Loader.require
	local shared, server = real:GetService("ReplicatedStorage").Shared, real:GetService("ServerScriptService").Server
	-- frische Module mit den Attrappen
	Loader.reset()
	local Shop=G(shared.Shop)
	local Catalog = G(shared.Catalog)
 Shop.items.jade.passId=9876 -- ausschließlich in der Attrappe, nie im Place
 local GameService = G(server.GameService)
	local service
	local create = GameService.new
	GameService.new = function(d) service = create(d) return service end
	local mods = { Config = G(shared.Config), ArenaLayout = G(shared.ArenaLayout), RunSim = G(server.RunSim), GameService = GameService }
	local fromClient = {}

	local function frame()
		now += 1 / 30
		local list = later
		later = {}
		for _, f in list do f() end
		Run.PreSimulation.fire(1 / 30)
		Run.RenderStepped.fire(1 / 30)
		Run.Heartbeat.fire(1 / 30)
	end
	local function buttons(text)
		local out = {}
		for _, d in player.gui:GetDescendants() do
			if d:IsA("TextButton") and string.find(d.Text, text, 1, true) then table.insert(out, d) end
		end
		return out
	end
	local function press(text)
		local b = buttons(text)
		assert(#b > 0, "Knopf fehlt: " .. text)
		sig(b[#b], "Activated").fire()
		frame()
	end
	local function has(text)
		for _, d in player.gui:GetDescendants() do
			if (d:IsA("TextLabel") or d:IsA("TextButton")) and string.find(d.Text, text, 1, true) then return true end
		end
		return false
	end

	test("Server- und Clientskript starten ohne Fehler, Lobby und Startknopf sind da", function()
		roblox.implementMethod("RemoteEvent", "FireServer", function(i, m) fromClient[m.k] = (fromClient[m.k] or 0) + 1 sig(i, "OnServerEvent").fire(player, m) end)
		local waiting = {}
		roblox.implementMethod("RemoteEvent", "FireClient", function(i, _, m)
			local s = sig(i, "OnClientEvent")
			if #s.list == 0 then table.insert(waiting, m) else s.fire(m) end
		end)
		Loader.run(server.Main)
		Loader.run(real:GetService("StarterPlayer").StarterPlayerScripts.Client.Main)
		local state = real:GetService("ReplicatedStorage").Remotes.State
		for _, m in waiting do sig(state, "OnClientEvent").fire(m) end
		frame()
		assert(real:GetService("Workspace"):FindFirstChild("Lobby"))
		assert(has("Glut-Ei betreten")) assert(has("hol deinen ersten Drachen")) assert(has("Fortschritt nur in dieser Sitzung"))
	end)
	test("Simulierter Pass: dynamischer Preis, Klick, Abbruch, falsche ID, fehlender und bestätigter Besitz",function()
  local pl=service.players[player]
  press("Shop")
  assert(has("37 Robux"))
  eq(prompts,0)
  press("37 Robux")
  eq(prompts,1)
  completed.fire(player,9876,false)
  completed.fire(player,9876,true)
  assert(not pl.verified or not pl.verified.jade)
  assert(has("noch nicht bestätigt"),"Hinweis nach unbestätigtem Kauf fehlt")
  mockOwned,slowCache=true,4 -- Roblox bestätigt erst bei der fünften Abfrage
  completed.fire(player,123,true)
  assert(not pl.verified or not pl.verified.jade)
  completed.fire(player,9876,true)
  frame()
  assert(pl.verified.jade and not has("37 Robux"))
  service:handle(player,{k="Paint",key="jade"})
  eq(pl.session.profile.paint,"jade")
  eq(pl.session.profile.gold,0)
  service:handle(player,{k="Paint",key="original"})
  press("Schließen")
 end)
 local function playRun(plan)
		for _ = 1, 30 * 300 do
			local pl = service.players[player]
			local sim = pl.sim
			if sim == nil then return end
			Bot.step(service, player, plan, 1 / 30, mods)
			local at = V3.new(sim.player.x + (pl.slot - 1) * 400, 603.4, sim.player.z)
			player.root.CFrame = CF.lookAt(at, at + V3.new(sim.player.dx, 0, sim.player.dz))
			frame()
		end
		error("Run endete nicht")
	end
	test("Zwei Runden über das echte HUD: Start, Wahl, Sieg, Überspringen, Ausrüsten, Verbessern", function()
		press("Glut-Ei betreten")
		assert(service.players[player].sim, "kein Run")
		for _=1,5 do frame() end -- erster Netzwerk-Snapshot vor der Eingabe
		sig(buttons("Angriff")[1], "InputBegan").fire({ UserInputType = roblox.Enum.UserInputType.Touch }) frame()
		sig(buttons("Angriff")[1], "InputEnded").fire({ UserInputType = roblox.Enum.UserInputType.Touch })
		assert(fromClient.Attack, "Angriff nicht gesendet")
		playRun({ body = "armor", crystals = 2 })
		press("Überspringen") frame() frame()
		assert(has("Donnerhorn")) assert(has("Neue Form entdeckt")) assert(has("+100 Gold"))
		press("Ausrüsten")
		eq(service.players[player].session.profile.equippedFormId, "glut_d")
		press("Noch ein Ei")
		assert(service.players[player].sim, "zweiter Run fehlt")
		playRun({ body = "armor", crystals = 2 })
		for _ = 1, 130 do frame() end
		assert(has("+5 Splitter")) press("Zur Insel")
		press("Shop") assert(has("Jadegold")) assert(has("Nur Vorschau")) press("Anlegen") press("Schließen")
  press("Eier") press("›") assert(has("Moos-Ei")) press("‹") press("Schließen")
  press("Sammlung") assert(has("Sammlung 1 von 500"))
		for _, d in player.gui:GetDescendants() do
			if d:IsA("TextLabel") and d.Text == "Donnerhorn" then sig(d.Parent, "Activated").fire() break end
		end
		frame() press("Verbessern")
		local p = service.players[player].session.profile
		eq(p.gold, 175) eq(p.forms.glut_d.level, 2)
		press("Zurück") press("Schließen")
		return moved .. " Teilebewegungen"
	end)
	test("Menüs Eier, Schmiede, Optionen und alle Eier lassen sich öffnen, Frostflügel anlegen", function()
		local p = service.players[player].session.profile
		p.winsByEgg.glut, p.winsByEgg.frost, p.coresByEgg.frost, p.gold = 3, 3, 3, 500
		p.forms.frost_a = { level = 1, shards = 0 }
		press("Optionen") press("Aus") press("Schließen")
		-- Menü springt nach einer Freischaltung zum weitesten offenen Ei
		for i = 3, 49 do p.winsByEgg[Catalog.eggOrder[i]] = 3 end
		service:sendProfile(service.players[player])
		press("Eier") assert(has("Stern-Ei"), "Seite von Ei 50 fehlt") press("Schließen")
		for i = 3, 49 do p.winsByEgg[Catalog.eggOrder[i]] = 0 end
		service:sendProfile(service.players[player])
		press("Schmiede") press("Schmieden")
		eq(p.knownRecipes["frost:wings"], true) press("Schließen")
		press("Sammlung")
		for _, d in player.gui:GetDescendants() do if d:IsA("TextLabel") and d.Text == "Donnerhorn" then sig(d.Parent, "Activated").fire() break end end
		frame() press("Frostflügel") eq(p.equippedBodyByForm.glut_d, "frost:wings") press("Zurück") press("Schließen")
		for _, egg in { "frost", "shadow" } do
			press("Eier") press(if egg == "frost" then "Betreten • 160 Gold" else "Betreten • 240 Gold")
			eq(service.players[player].sim.egg, egg) eq(service.players[player].sim.player.maxHp, 100)
			playRun({ body = "wings", crystals = 1 })
			for _ = 1, 130 do frame() end
			press("Noch ein Ei") press("Aufgeben")
			eq(service.players[player].sim, nil)
		end
	end)
	test("20 Runden im Client ohne liegengebliebene Wesen, Knöpfe oder Teile", function()
		local count = {}
		local function total() return #real:GetService("Workspace"):GetDescendants(), #player.gui:GetDescendants() end
		for i = 1, 20 do
			service:step(2)
			press("-Ei betreten")
			for _ = 1, 40 do frame() end
			press("Aufgeben") frame()
			count[i] = { total() }
		end
		eq(count[20][1], count[2][1], "Workspace") eq(count[20][2], count[2][2], "Oberfläche")
		return "Workspace " .. count[20][1] .. " Objekte, Oberfläche " .. count[20][2]
	end)
	test("Beenden des Servers gibt alles frei", function()
		closing()
		eq(next(service.players), nil)
	end)
end
