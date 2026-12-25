--!nonstrict
-- HUD und Menüs. Der Zustand kommt vom Server, hier werden nur Absichten gesendet.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
local Workspace = game:GetService("Workspace")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Catalog = require(Shared.Catalog)
local Config = require(Shared.Config)
local FormRules = require(Shared.FormRules)
local ProfileRules = require(Shared.ProfileRules)
local ArenaLayout = require(Shared.ArenaLayout)
local Ui = require(script.Parent.Ui)

local Hud = { menu = "", view = nil, selected = { egg = "glut" }, onAttack = nil, onDodge = nil, onSkip = nil, onClose = nil, onStart = nil }
local C = Ui.color
local send
local gui, top, hpFill, hpText, goal, goldText, bossBox, bossFill, bossName, bossNote, act, dodgeCover, lobby, hint, enter, panel, toast, abort, skip, mode
local panelKind, toastUntil, lastResult = "", 0, nil

local function buy(message)
	message.token = Hud.view.token
	send(message)
end

function Hud.toast(text)
	toast.Text = text
	toast.Visible = true
	toastUntil = os.clock() + 3
end

local function stopScroll()
	GuiService.SelectedObject = nil
end

function Hud.close()
	for _, child in ipairs(panel:GetChildren()) do
		child:Destroy()
	end
	panel.Visible = false
	Hud.menu, panelKind = "", ""
end

-- small: Auswahl am unteren Rand während eines Runs, sonst abgedunkeltes Fenster
local function card(width, small)
	for _, child in ipairs(panel:GetChildren()) do
		child:Destroy()
	end
	panel.Visible = true
	panel.BackgroundTransparency = if small then 1 else 0.35
	panel.Active = not small
	toast.Visible = false
	stopScroll()
	local screen = Workspace.CurrentCamera.ViewportSize
	return Ui.new("ScrollingFrame", {
		AnchorPoint = if small then Vector2.new(0.5, 1) else Vector2.new(0.5, 0.5),
		Position = if small then UDim2.new(0.5, 0, 1, -8) else UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(0, math.min(width, screen.X - 24), 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 6, ScrollingDirection = Enum.ScrollingDirection.Y,
		BackgroundColor3 = C.paper, BorderSizePixel = 0, Parent = panel,
	}, { Ui.corner(18), Ui.pad(12), Ui.list(8), Ui.new("UISizeConstraint", { MaxSize = Vector2.new(4000, math.max(200, screen.Y - 60)) }) })
end

local function row(parent, order, height)
	return Ui.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, height or 52), LayoutOrder = order, Parent = parent }, { Ui.list(10, true) })
end

local function head(parent, title, back)
	local f = Ui.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 52), LayoutOrder = 0, Parent = parent })
	Ui.title(title, 26, { Size = UDim2.new(1, -140, 1, 0), AutomaticSize = Enum.AutomaticSize.None, Parent = f })
	Ui.button(if back then "Zurück" else "Schließen", function()
		if back then
			Hud.open(back)
		else
			Hud.close()
		end
	end, { Position = UDim2.new(1, -126, 0, 0), Size = UDim2.fromOffset(126, 52), BackgroundColor3 = C.paper2, Parent = f })
end

local menus = {}
local Shop=require(Shared.Shop)
local Market=game:GetService("MarketplaceService")
local page, furthestSeen = 1, 0
-- Springt beim ersten Öffnen und nach jeder Freischaltung zum weitesten offenen Ei.
local function jumpToFurthest()
	local furthest = 1
	for i, egg in ipairs(Catalog.eggOrder) do
		if Hud.view.eggs[egg].open then
			furthest = i
		end
	end
	if furthest ~= furthestSeen then
		furthestSeen, page = furthest, math.ceil(furthest / 3)
	end
end
local function pager(c,id)
 local r=row(c,1)
 local function turn(label,by)
  Ui.button(label,function()
   page=math.clamp(page+by,1,math.ceil(#Catalog.eggOrder/3))
   Hud.menu=""
   Hud.open(id)
  end,{Size=UDim2.new(0.15,-8,0,52),BackgroundColor3=C.paper2,Parent=r},page+by>=1 and page+by<=math.ceil(#Catalog.eggOrder/3))
 end
 turn("−5",-5)
 turn("‹",-1)
 Ui.text("Eier " .. (page*3-2) .. " – " .. math.min(100,page*3) .. " / 100",16,{Size=UDim2.new(0.4,-8,0,52),AutomaticSize=Enum.AutomaticSize.None,TextXAlignment=Enum.TextXAlignment.Center,Parent=r})
 turn("›",1)
 turn("+5",5)
 local list={}
 for i=page*3-2,math.min(page*3,#Catalog.eggOrder) do table.insert(list,Catalog.eggOrder[i]) end
 return list
end
function menus.shop(c)
 head(c,"Begleiterfarben")
 Ui.text("Nur Optik • Eine Farbe für alle Begleiter. Alle Eier und Fähigkeiten sind erspielbar.",16,{Parent=c,LayoutOrder=1})
 local p=Hud.view.profile
 local f=Catalog.forms[p.equippedFormId] or Catalog.forms.glut_a
 local body,style=FormRules.effectiveBody(f.id,p.equippedBodyByForm[f.id])
 for i,key in ipairs(Shop.order) do
  local item=Shop.items[key]
  local r=row(c,1+i,100)
  Ui.portrait({egg=f.egg,body=body,style=style,heart=f.heart,paint=key},{Size=UDim2.fromOffset(98,98),BackgroundColor3=C.plum,BackgroundTransparency=0,Parent=r})
  local active=Hud.view.paint==key
  local owned=Shop.allowed(p,key,Hud.view.owned)
  local caption=if item.passId then "Einmaliger Pass" elseif item.need==0 then "Kostenlos" else "Ab "..item.need.." Formen"
  Ui.text(item.name.."\n"..caption,16,{Parent=r,Size=UDim2.new(1,-298,0,90),AutomaticSize=Enum.AutomaticSize.None})
  local props={Size=UDim2.fromOffset(168,56),TextSize=15,Parent=r}
  if owned then
   Ui.button(if active then "Angelegt" else "Anlegen",function() send({k="Paint",key=key}) end,props,not active)
  elseif (item.passId or 0)>0 then
   local id=item.passId
   local button=Ui.button("Preis laden …",nil,props)
   local ready=false
   task.spawn(function()
    local ok,info=pcall(function() return Market:GetProductInfoAsync(id,Enum.InfoType.GamePass) end)
    if not button.Parent then return end
    ready=ok and info and info.IsForSale and type(info.PriceInRobux)=="number"
    button.Text=if ready then "Kaufen • "..info.PriceInRobux.." Robux" else "Nicht erhältlich"
    button.Active=ready==true
   end)
   button.Activated:Connect(function()
    if not ready or Hud.menu~="shop" or Hud.view.owned[key] then return end
    ready=false
    local ok=pcall(function() Market:PromptGamePassPurchase(Players.LocalPlayer,id) end)
    if not ok then Hud.toast("Kauf nicht verfügbar") end
    task.delay(2,function() ready=true end)
   end)
  else
   Ui.button(if item.passId then "Nur Vorschau" else "Gesperrt",nil,props,false)
  end
 end
end


function menus.eggs(c)
	head(c, "Wähle ein Ei")
 local eggs=pager(c,"eggs")
	local grid = Ui.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1, Parent = c }, {
		Ui.new("UIGridLayout", { CellSize = UDim2.new(1 / (if Workspace.CurrentCamera.ViewportSize.X < 730 then 2 else 3), -8, 0, 324 * Ui.textScale), CellPadding = UDim2.fromOffset(12, 12), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	for i, egg in ipairs(eggs) do
		local e, v = Catalog.eggs[egg], Hud.view.eggs[egg]
		local depth = math.clamp(Hud.selected[egg] or v.maxDepth, 1, v.maxDepth)
		local f = Ui.frame({ BackgroundColor3 = Color3.fromHex(e.dark), LayoutOrder = i, Parent = grid }, { Ui.corner(14), Ui.pad(10), Ui.list(5) })
		local white = { TextColor3 = Color3.new(1, 1, 1) }
		Ui.portrait({ egg = egg, boss = true }, { Size = UDim2.new(1, 0, 0, 74), LayoutOrder = 1, Parent = f })
		Ui.title(e.name, 22, { TextColor3 = white.TextColor3, LayoutOrder = 2, Parent = f })
		Ui.text(e.place .. "\nBoss: " .. e.boss, 14, { TextColor3 = white.TextColor3, LayoutOrder = 3, Parent = f })
		if v.open then
			local r = Ui.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 52), LayoutOrder = 4, Parent = f })
			local function step(by)
				return function()
					Hud.selected[egg] = depth + by
					Hud.open("eggs")
				end
			end
			Ui.button("−", step(-1), { Size = UDim2.fromOffset(52, 52), BackgroundColor3 = C.paper2, Parent = r }, depth > 1)
			Ui.text("Tiefe " .. depth .. "\noffen bis " .. v.maxDepth, 14, { TextColor3 = white.TextColor3, Position = UDim2.fromOffset(56, 0), Size = UDim2.new(1, -112, 1, 0), AutomaticSize = Enum.AutomaticSize.None, TextXAlignment = Enum.TextXAlignment.Center, Parent = r })
			Ui.button("+", step(1), { Size = UDim2.fromOffset(52, 52), Position = UDim2.new(1, -52, 0, 0), BackgroundColor3 = C.paper2, Parent = r }, depth < v.maxDepth)
			local cores = FormRules.coreReward(depth)
			Ui.button("Betreten • " .. FormRules.goldReward(egg, depth) .. " Gold, " .. cores .. (if cores > 1 then " Kerne" else " Kern"), function()
				Hud.start(egg, depth)
			end, { Size = UDim2.new(1, 0, 0, 52), TextSize = 15, LayoutOrder = 5, Parent = f })
		else
			Ui.text("Gesperrt: " .. v.why, 14, { TextColor3 = C.gold, LayoutOrder = 4, Parent = f })
		end
	end
end

function menus.forms(c)
	local p = Hud.view.profile
	local count = 0
	for _ in pairs(p.forms) do
		count += 1
	end
	head(c, "Sammlung " .. count .. " von 500")
 local eggs=pager(c,"forms")
 local forms={}
 for _,egg in ipairs(eggs) do
  for _,letter in ipairs({"a","b","c","d","e"}) do table.insert(forms,egg.."_"..letter) end
 end
	local grid = Ui.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1, Parent = c }, {
		Ui.new("UIGridLayout", { CellSize = UDim2.fromOffset(150, 242 * Ui.textScale), CellPadding = UDim2.fromOffset(10, 10), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	for i, id in ipairs(forms) do
		local form, own = Catalog.forms[id], p.forms[id]
		local f = Ui.new("TextButton", { Text = "", AutoButtonColor = own ~= nil, BackgroundColor3 = if p.equippedFormId == id then C.gold else C.paper2, BorderSizePixel = 0, LayoutOrder = i, Parent = grid }, { Ui.corner(14), Ui.pad(6), Ui.list(2, false, Enum.HorizontalAlignment.Center) })
		local body, style = FormRules.effectiveBody(id, p.equippedBodyByForm[id])
		-- Bilder nacheinander aufbauen, damit das Öffnen auf dem Handy nicht hakt
		task.delay(i * 0.03, function()
			if f.Parent ~= nil then
				Ui.portrait({ egg = form.egg, body = body, style = style, heart = form.heart }, { LayoutOrder = 1, Parent = f }, own == nil)
			end
		end)
		local center = Enum.TextXAlignment.Center
		Ui.title(if own then form.name else "Unentdeckt", 17, { TextXAlignment = center, LayoutOrder = 2, Parent = f })
		Ui.text(if own then "Stufe " .. own.level .. " • " .. own.shards .. " Splitter" .. (if p.equippedFormId == id then "\nAusgerüstet" else "") else form.hint, 13, { TextXAlignment = center, TextColor3 = C.soft, LayoutOrder = 3, Parent = f })
		if own then
			f.Activated:Connect(function()
				Hud.open("form", id)
			end)
		end
	end
end

function menus.form(c, id)
	local p = Hud.view.profile
	local form, own, recipe = Catalog.forms[id], p.forms[id], p.equippedBodyByForm[id]
	local body, style = FormRules.effectiveBody(id, recipe)
	local shards, gold = FormRules.upgradeCost(own.level)
	local max = own.level >= Config.economy.maxLevel
	head(c, form.name, "forms")
	local f = Ui.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1, Parent = c })
	Ui.portrait({ egg = form.egg, body = body, style = style, heart = form.heart }, { Size = UDim2.fromOffset(180, 180), BackgroundTransparency = 0, BackgroundColor3 = C.paper2, Parent = f })
	local r = Ui.new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(194, 0), Size = UDim2.new(1, -194, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = f }, { Ui.list(7) })
	Ui.text(Catalog.bodies[body].name .. ": " .. Catalog.bodies[body].effect .. "\n" .. Catalog.hearts[form.heart].name .. ": " .. Catalog.hearts[form.heart].effect, 15, { LayoutOrder = 1, Parent = r })
	local damage = Config.companion.baseDamage + Config.companion.damagePerLevel * (own.level - 1)
	Ui.text("Stufe " .. own.level .. " • Schaden " .. damage .. (if max then "" else " → " .. damage + Config.companion.damagePerLevel), 15, { LayoutOrder = 2, Parent = r })
	Ui.text(if max then "Höchststufe. Überschüssige Splitter: " .. own.shards else own.shards .. " von " .. shards .. " Splittern • " .. p.gold .. " von " .. gold .. " Gold", 14, { TextColor3 = C.soft, LayoutOrder = 3, Parent = r })
	Ui.meter(if max then 1 else own.shards / shards, { LayoutOrder = 4, Parent = r })
	local b = row(r, 5)
	local worn = p.equippedFormId == id
	Ui.button(if worn then "Ausgerüstet" else "Ausrüsten", function()
		buy({ k = "Equip", form = id })
	end, { Size = UDim2.new(0.5, -5, 0, 52), Parent = b }, not worn)
	if max then
		Ui.button("5 Splitter → 50 Gold", function()
			buy({ k = "Convert", form = id })
		end, { Size = UDim2.new(0.5, -5, 0, 52), BackgroundColor3 = C.paper2, Parent = b }, own.shards >= Config.economy.surplusShards)
	else
		Ui.button("Verbessern (" .. gold .. " Gold)", function()
			buy({ k = "Upgrade", form = id })
		end, { Size = UDim2.new(0.5, -5, 0, 52), BackgroundColor3 = C.paper2, Parent = b }, own.shards >= shards and p.gold >= gold)
	end
	if next(p.knownRecipes) ~= nil then
		Ui.text("Körper wechseln (kostenlos)", 15, { LayoutOrder = 6, Parent = r })
		local g = Ui.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 7, Parent = r }, {
			Ui.new("UIGridLayout", { CellSize = UDim2.fromOffset(136, 52), CellPadding = UDim2.fromOffset(8, 8) }),
		})
		local function option(text, key)
			Ui.button(text, function()
				buy({ k = "SetBody", form = id, recipe = key })
			end, { BackgroundColor3 = if (recipe or "") == key then C.ember else C.paper2, TextSize = 15, Parent = g })
		end
		option("Original", "")
		for _, egg in ipairs(Catalog.eggOrder) do
			for _, kind in ipairs({ "wings", "armor" }) do
				local key = Catalog.recipeId(egg, kind)
				if p.knownRecipes[key] then
					option(Catalog.recipeName(key), key)
				end
			end
		end
	end
end

function menus.forge(c)
	local p, E = Hud.view.profile, Config.economy
	head(c, "Schmiede")
	if not Hud.view.forgeOpen then
		Ui.text("Hier schmiedest du Körperteile um, zum Beispiel einen Glutwächter mit Frostflügeln.\n\nÖffnet nach deinem ersten Sieg im Frost-Ei.", 16, { LayoutOrder = 1, Parent = c })
		return
	end
	Ui.text("Ein Rezept kostet 3 Kerne und 200 Gold und bleibt für immer. Du hast " .. p.gold .. " Gold.", 15, { LayoutOrder = 1, Parent = c })
	local grid = Ui.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2, Parent = c }, {
		Ui.new("UIGridLayout", { CellSize = UDim2.new(1 / (if Workspace.CurrentCamera.ViewportSize.X < 730 then 2 else 3), -8, 0, 262 * Ui.textScale), CellPadding = UDim2.fromOffset(12, 10), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	local center = Enum.TextXAlignment.Center
 local eggs=pager(c,"forge")
	local n = 0
	for _, body in ipairs({ "wings", "armor" }) do
		for _, egg in ipairs(eggs) do
			n += 1
			local key, e = Catalog.recipeId(egg, body), Catalog.eggs[egg]
			local known, found = p.knownRecipes[key], ProfileRules.bodyDiscovered(p, egg, body)
			local f = Ui.frame({ BackgroundColor3 = C.paper2, LayoutOrder = n, Parent = grid }, { Ui.corner(14), Ui.pad(8), Ui.list(3, false, Enum.HorizontalAlignment.Center) })
			Ui.portrait({ egg = egg, body = body }, { Size = UDim2.fromOffset(110, 80), LayoutOrder = 1, Parent = f }, not found)
			Ui.title(Catalog.recipeName(key), 18, { TextXAlignment = center, LayoutOrder = 2, Parent = f })
			Ui.text(if known then "Geschmiedet. In der Sammlung anlegen." elseif found then math.min(p.coresByEgg[egg], E.forgeCores) .. " von " .. E.forgeCores .. " " .. e.core .. "en" else "Entdecke zuerst eine " .. e.short .. "-Form mit " .. Catalog.bodies[body].name, 13, { TextXAlignment = center, TextColor3 = C.soft, LayoutOrder = 3, Parent = f })
			if found and not known then
				Ui.button("Schmieden", function()
					buy({ k = "Forge", recipe = key })
				end, { LayoutOrder = 4, Parent = f }, p.coresByEgg[egg] >= E.forgeCores and p.gold >= E.forgeGold)
			end
		end
	end
end

function menus.settings(c)
	head(c, "Optionen")
	for i, s in ipairs({ { "shake", "Kamerawackeln" }, { "reduced", "Reduzierte Effekte" }, { "bigText", "Große Schrift" } }) do
		local on = Hud.view.profile.settings[s[1]]
		local f = Ui.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 52), LayoutOrder = i, Parent = c })
		Ui.text(s[2], 17, { Size = UDim2.new(1, -110, 1, 0), AutomaticSize = Enum.AutomaticSize.None, Parent = f })
		Ui.button(if on then "An" else "Aus", function()
			send({ k = "Setting", key = s[1], value = not on })
		end, { Size = UDim2.fromOffset(100, 52), Position = UDim2.new(1, -100, 0, 0), BackgroundColor3 = if on then C.ember else C.paper2, Parent = f })
	end
end

local widths = { shop=620, eggs = 860, forms = 860, form = 760, forge = 860, settings = 460 }
function Hud.open(id, arg)
	if Hud.view == nil or Hud.run then
		return
	end
	local scroll = nil
	if Hud.menu == id then
		local old = panel:FindFirstChildWhichIsA("ScrollingFrame")
		scroll = old and old.CanvasPosition
	end
	jumpToFurthest()
	Hud.menu, Hud.arg = id, arg
	local c = card(widths[id])
	menus[id](c, arg)
	if scroll then
		task.defer(function()
			if c.Parent ~= nil then
				c.CanvasPosition = scroll
			end
		end)
	end
end

function Hud.start(egg, depth)
	Hud.selected.egg, Hud.selected[egg] = egg, depth
	send({ k = "StartRun", egg = egg, depth = depth })
end

function Hud.startSelected(egg)
	if Hud.view == nil then
		return
	end
	egg = egg or Hud.selected.egg
	Hud.start(egg, math.clamp(Hud.selected[egg] or 1, 1, Hud.view.eggs[egg].maxDepth))
end

function Hud.showResult(m)
	lastResult = m
	Hud.menu = ""
	local c = card(500)
	local e, p = Catalog.eggs[m.egg], Hud.view.profile
	if not m.win then
		Ui.title("Fast geschafft", 26, { LayoutOrder = 1, Parent = c })
		Ui.text("Du hast nichts verloren. Das " .. e.name .. " steht dir weiter offen.\n\nTipp: Sobald eine rote Fläche erscheint, lauf heraus oder nutze „Ausweichen“.", 15, { LayoutOrder = 2, Parent = c })
		local r = row(c, 3)
		Ui.button("Noch einmal", function()
			Hud.start(m.egg, m.depth)
		end, { Size = UDim2.new(0.5, -5, 0, 52), Parent = r })
		Ui.button("Zur Insel", Hud.close, { Size = UDim2.new(0.5, -5, 0, 52), BackgroundColor3 = C.paper2, Parent = r })
		return
	end
	local form, own = Catalog.forms[m.formId], p.forms[m.formId]
	local shards, gold = FormRules.upgradeCost(own.level)
	local max, worn = own.level >= Config.economy.maxLevel, p.equippedFormId == m.formId
	local f = Ui.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 122), LayoutOrder = 1, Parent = c })
	Ui.portrait({ egg = form.egg, body = form.body, heart = form.heart }, { Size = UDim2.fromOffset(122, 122), BackgroundTransparency = 0, BackgroundColor3 = C.paper2, Parent = f })
	local r = Ui.new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(134, 0), Size = UDim2.new(1, -134, 1, 0), Parent = f }, { Ui.list(3) })
	Ui.title(form.name, 25, { LayoutOrder = 1, Parent = r })
	Ui.text(if m.isNew then "Neue Form entdeckt!" else "Doppelter Fund: +" .. m.shards .. " Splitter", 15, { LayoutOrder = 2, Parent = r })
	Ui.text(Catalog.bodies[form.body].effect .. "\n" .. Catalog.hearts[form.heart].effect, 13, { TextColor3 = C.soft, LayoutOrder = 3, Parent = r })
	Ui.text("+" .. m.gold .. " Gold • +" .. m.cores .. " " .. e.core .. (if m.cores > 1 then "e" else ""), 16, { LayoutOrder = 2, Parent = c })
	Ui.text(if max then "Höchststufe erreicht" else "Nächste Stufe: " .. math.min(own.shards, shards) .. " von " .. shards .. " Splittern, " .. math.min(p.gold, gold) .. " von " .. gold .. " Gold", 13, { TextColor3 = C.soft, LayoutOrder = 3, Parent = c })
	Ui.meter(if max then 1 else own.shards / shards, { LayoutOrder = 4, Parent = c })
	if #m.unlocks > 0 then
		Ui.text(table.concat(m.unlocks, " • "), 15, { TextColor3 = C.good, LayoutOrder = 5, Parent = c })
	end
	local save = Hud.view.save
	local memory = Hud.view.storage == "Memory"
	Ui.text(if save == "pending" then "Speichern ausstehend …" elseif save == "lost" then "Nicht gespeichert. Bitte neu beitreten." elseif memory then "Fund verbucht (nur diese Sitzung)" else "Fund gespeichert", 13, { TextColor3 = if save == "saved" then C.good else C.bad, LayoutOrder = 6, Parent = c })
	local b = row(c, 7)
	if worn then
		Ui.button("Zur Insel", function()
			Hud.close()
			Hud.onClose()
		end, { Size = UDim2.new(0.5, -5, 0, 52), BackgroundColor3 = C.paper2, Parent = b })
	else
		Ui.button("Ausrüsten", function()
			buy({ k = "Equip", form = m.formId })
		end, { Size = UDim2.new(0.5, -5, 0, 52), Parent = b })
	end
	Ui.button("Noch ein Ei", function()
		Hud.start(m.egg, m.depth)
	end, { Size = UDim2.new(0.5, -5, 0, 52), BackgroundColor3 = if worn then C.ember else C.paper2, Parent = b })
	Hud.menu = "result"
end

function Hud.setProfile(view)
	Hud.view = view
	Ui.textScale = if view.profile.settings.bigText then 1.2 else 1
	if Hud.menu == "result" and lastResult then
		Hud.showResult(lastResult)
	elseif Hud.menu ~= "" and Hud.menu ~= "blocked" then
		Hud.open(Hud.menu, Hud.arg)
	elseif Hud.menu == "blocked" then
		Hud.close()
	end
end

function Hud.blocked(text)
	local c = card(460)
	Hud.menu = "blocked"
	Ui.title("Profil geschützt", 25, { LayoutOrder = 1, Parent = c })
	Ui.text(text, 16, { LayoutOrder = 2, Parent = c })
	Ui.button("Erneut versuchen", function()
		send({ k = "RetryLoad" })
	end, { Size = UDim2.new(1, 0, 0, 52), LayoutOrder = 3, Parent = c })
end

local function runPanel(snap, run, z)
	local want = ""
	if snap.phase == "altar" and z > ArenaLayout.byEgg[run.egg].altars[1][2] - 13 then
		want = "body"
	elseif snap.sub == "decision" then
		want = "crystal"
	end
	if want == panelKind then
		return
	end
	if want == "" then
		Hud.close()
		return
	end
	local c = card(520, true)
	panelKind = want
	if want == "body" then
		Ui.title("Welches Körperteil soll dein Begleiter bekommen?", 19, { LayoutOrder = 1, Parent = c })
		local r = row(c, 2, 142 * Ui.textScale)
		for i, body in ipairs({ "wings", "armor" }) do
			local b = Ui.button("", function()
				send({ k = "ChooseBody", body = body })
			end, { Size = UDim2.new(0.5, -5, 1, 0), BackgroundColor3 = if i == 1 then C.ember else C.paper2, Parent = r })
			Ui.pad(6).Parent = b
			Ui.list(1, false, Enum.HorizontalAlignment.Center).Parent = b
			Ui.portrait({ egg = run.egg, body = body }, { Size = UDim2.fromOffset(110, 72), LayoutOrder = 1, Parent = b })
			Ui.title(Catalog.bodies[body].name, 20, { TextXAlignment = Enum.TextXAlignment.Center, LayoutOrder = 2, Parent = b })
			Ui.text(Catalog.bodies[body].effect, 13, { TextXAlignment = Enum.TextXAlignment.Center, LayoutOrder = 3, Parent = b })
		end
	else
		local echo = snap.crystals==1 and snap.body=="wings" and run.depth>=2
  Ui.title(if echo then "Echoherz behalten oder Sturmherz erkämpfen?" else "Beide Kristalle zerstören für ein Sturmherz", 20, { LayoutOrder = 1, Parent = c })
		Ui.text("Zerstört: " .. snap.crystals .. " von 2. Echoherz ab Tiefe 2 mit Flügeln und genau 1 Kristall.", 15, { LayoutOrder = 2, Parent = c })
		local r = row(c, 3, 56)
		for i, o in ipairs({ { "hunt", if echo then "Sturmherz jagen" else "Kristalle jagen" }, { "continue", if echo then "Echoherz behalten" else "Kampf fortsetzen" } }) do
			Ui.button(o[2], function()
				send({ k = "ChooseCrystalPath", path = o[1] })
			end, { Size = UDim2.new(0.5, -5, 1, 0), BackgroundColor3 = if i == 1 then C.ember else C.paper2, Parent = r })
		end
	end
end

local function goalText(snap, run)
	local e, alive = Catalog.eggs[run.egg], 0
	for _, s in ipairs(snap.entities) do
		if s.kind == "minion" then
			alive += 1
		end
	end
	local name = alive .. " " .. (if alive == 1 then e.minion else e.minions)
	if snap.phase == "wave1" then
		return "Welle 1: Besiege " .. name .. (if Hud.view.profile.winsByEgg.glut == 0 then ". Roten Flächen ausweichen!" else "")
	elseif snap.phase == "altar" then
		return "Geh durch das Tor und wähle Flügel oder Panzer"
	elseif snap.phase == "wave2" then
		return "Welle 2: Besiege " .. name
	elseif snap.sub == "approach" then
		return "Betritt den Kern. " .. e.boss .. " wartet"
	elseif snap.sub == "decision" then
		return "Triff deine Wahl"
	elseif snap.sub == "hunt" then
		return "Zerstöre die Kristalle: " .. snap.crystals .. " von 2"
	elseif snap.sub == "final" then
		return if snap.crystals == 2 then "Letztes Drittel! Sturmherz gesichert" elseif snap.crystals==1 and snap.body=="wings" and run.depth>=2 then "Letztes Drittel! Echoherz" else "Letztes Drittel! Vitalherz"
	end
	return "Besiege " .. e.bossGoal .. ". Kristalle: " .. snap.crystals .. " von 2"
end

-- Jeden Frame: nur Texte und Größen ändern, nichts neu anlegen
function Hud.update(run, snap, z, dodgeLeft, hatching, nearEgg)
	Hud.run = run
	local fighting = run ~= nil and snap ~= nil
	if fighting then
		runPanel(snap, run, z)
	end
	local open = panel.Visible
	top.Visible, act.Visible, abort.Visible = fighting, fighting and not open, fighting
	lobby.Visible = not fighting and not open and not hatching and Hud.view ~= nil
	mode.Visible = lobby.Visible
	goal.Visible = fighting
	if os.clock() > toastUntil then
		toast.Visible = false
	end
	if Hud.view then
		goldText.Text = Hud.view.profile.gold .. " Gold" .. (if Hud.view.save == "pending" then "\nSpeichern ausstehend" else "")
		mode.Text = if Hud.view.storage == "Memory" then "Testversion • Fortschritt nur in dieser Sitzung" elseif Config.storage.environment == "Test" then "Testversion" else ""
	end
	if fighting then
		goal.Text = goalText(snap, run)
		hpFill.Size = UDim2.fromScale(snap.hp / snap.maxHp, 1)
		hpText.Text = "♥ " .. snap.hp .. " / " .. snap.maxHp
		dodgeCover.Size = UDim2.fromScale(1, math.clamp(dodgeLeft / snap.dodgeMax, 0, 1))
		local boss
		for _, s in ipairs(snap.entities) do
			if s.kind == "boss" then
				boss = s
			end
		end
		bossBox.Visible = boss ~= nil and snap.sub ~= "approach"
		if boss then
			bossName.Text = Catalog.eggs[run.egg].boss .. "  " .. boss.hp .. " / " .. boss.maxHp
			bossFill.Size = UDim2.fromScale(boss.hp / boss.maxHp, 1)
			bossNote.Text = if snap.sub == "hunt" then "Geschützt, bis die Kristalle fallen" elseif snap.sub == "fight" then "Weiße Marke: Kristallwahl bei 35 %" else ""
		end
	else
		bossBox.Visible = false
		if Hud.view and lobby.Visible then
			local p = Hud.view.profile
			local egg = nearEgg or Hud.selected.egg
			local v = Hud.view.eggs[egg]
			hint.Text = if next(p.forms) == nil then "Betritt das Glut-Ei und hol deinen ersten Drachen." elseif not v.open then v.why elseif p.equippedFormId == "" then "Rüste in der Sammlung deinen Begleiter aus." else ""
			local depth = math.clamp(Hud.selected[egg] or 1, 1, v.maxDepth)
			enter.Text = Catalog.eggs[egg].name .. (if v.open then " betreten" .. (if v.maxDepth > 1 then " • Tiefe " .. depth else "") else " gesperrt")
			enter.BackgroundColor3 = if v.open then C.ember else C.off
			Hud.near = egg
		end
	end
end

function Hud.setSkip(on)
	skip.Visible = on
end
function Hud.blocksInput()
	return panel.Visible
end

function Hud.build(sender)
	send = sender
	task.spawn(function()
		-- Diese Aufruffolge kann direkt nach dem Start noch fehlschlagen
		for _ = 1, 10 do
			if pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType.Health, false) then
				break
			end
			task.wait(0.5)
		end
	end)
	gui = Ui.new("ScreenGui", { Name = "RoYHud", ResetOnSpawn = false, ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = Players.LocalPlayer:WaitForChild("PlayerGui") })
	Hud.gui = gui
	local white, center = Color3.new(1, 1, 1), Enum.TextXAlignment.Center
	local function bar(parent, color, props)
		props.BackgroundColor3 = C.dark
		props.Parent = parent
		local f = Ui.frame(props, { Ui.corner(11), Ui.new("UIStroke", { Color = C.dark, Thickness = 2 }) })
		local fill = Ui.frame({ BackgroundColor3 = color, Size = UDim2.fromScale(1, 1), Parent = f }, { Ui.corner(11) })
		return f, fill
	end
	top = Ui.new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(230, 90), Position = UDim2.fromOffset(8, 6), Parent = gui })
	local hp
	hp, hpFill = bar(top, C.red, { Size = UDim2.new(1, 0, 0, 24) })
	hpText = Ui.text("", 14, { Size = UDim2.fromScale(1, 1), AutomaticSize = Enum.AutomaticSize.None, TextColor3 = white, TextXAlignment = center, ZIndex = 3, Parent = hp })
	abort = Ui.button("Aufgeben", function()
		send({ k = "Abort" })
	end, { Position = UDim2.fromOffset(8, 40), Size = UDim2.fromOffset(104, 52), TextSize = 15, BackgroundColor3 = C.paper2, Parent = gui })
	goal = Ui.text("", 15, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 6), Size = UDim2.new(0, 380, 0, 0), BackgroundTransparency = 0, BackgroundColor3 = C.paper, TextXAlignment = center, Parent = gui })
	Ui.corner(10).Parent = goal
	Ui.pad(6).Parent = goal
	goldText = Ui.title("", 17, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 6), Size = UDim2.fromOffset(150, 0), TextColor3 = C.gold, BackgroundTransparency = 0, BackgroundColor3 = C.plum, TextXAlignment = center, Parent = gui })
	Ui.corner(10).Parent = goldText
	Ui.pad(6).Parent = goldText
	bossBox = Ui.new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 44), Size = UDim2.new(0.5, 0, 0, 66), Visible = false, Parent = gui })
	local b
	b, bossFill = bar(bossBox, C.ember, { Size = UDim2.new(1, 0, 0, 24) })
	Ui.frame({ BackgroundColor3 = white, Position = UDim2.fromScale(Config.boss.pauseAt, 0), Size = UDim2.new(0, 3, 1, 0), ZIndex = 2, Parent = b })
	bossName = Ui.title("", 16, { Size = UDim2.fromScale(1, 1), AutomaticSize = Enum.AutomaticSize.None, TextColor3 = white, TextXAlignment = center, ZIndex = 3, Parent = b })
	bossNote = Ui.text("", 13, { Position = UDim2.fromOffset(0, 28), TextColor3 = white, TextStrokeTransparency = 0.4, TextXAlignment = center, Parent = bossBox })

	-- Rechts unten bleibt Platz für die Sprungtaste von Roblox (70 Pixel auf Handys, 120 auf Tablets).
	act = Ui.new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 1), Size = UDim2.fromOffset(120, 220), Parent = gui })
	local function layout()
		local s = Workspace.CurrentCamera.ViewportSize
		act.Position = UDim2.new(1, if math.min(s.X, s.Y) > 500 then -186 else -104, 1, -10)
	end
	layout()
	Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(layout)
	local atk = Ui.button("Angriff", nil, { AnchorPoint = Vector2.new(1, 1), Position = UDim2.fromScale(1, 1), Size = UDim2.fromOffset(104, 104), Parent = act })
	atk:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0.5, 0)
	atk.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			Hud.onAttack(true)
		end
	end)
	atk.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			Hud.onAttack(false)
		end
	end)
	local dodge = Ui.button("Aus-\nweichen", nil, { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -10, 1, -114), Size = UDim2.fromOffset(84, 84), TextSize = 15, BackgroundColor3 = C.sky, ClipsDescendants = true, Parent = act })
	dodge:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0.5, 0)
	dodge.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			Hud.onDodge()
		end
	end)
	dodgeCover = Ui.frame({ BackgroundColor3 = C.dark, BackgroundTransparency = 0.35, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0), Active = false, Parent = dodge }, { Ui.corner(40) })

	lobby = Ui.new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -22), Size = UDim2.fromOffset(500, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = gui }, { Ui.list(8, false, Enum.HorizontalAlignment.Center) })
	hint = Ui.text("", 18, { TextColor3 = white, TextStrokeTransparency = 0.3, TextXAlignment = center, LayoutOrder = 1, Parent = lobby })
	enter = Ui.button("", function()
		Hud.startSelected(Hud.near)
	end, { Size = UDim2.fromOffset(320, 62), TextSize = 23, LayoutOrder = 2, Parent = lobby })
	local r = Ui.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 52), LayoutOrder = 3, Parent = lobby }, { Ui.list(8, true, Enum.HorizontalAlignment.Center) })
	for i, m in ipairs({ { "eggs", "Eier" }, { "forms", "Sammlung" }, { "forge", "Schmiede" }, { "shop", "Shop" }, { "settings", "Optionen" } }) do
		Ui.button(m[2], function()
			Hud.open(m[1])
		end, { Size = UDim2.fromOffset(if i == 1 or i == 4 then 69 else 106, 52), TextSize = 16, BackgroundColor3 = C.paper2, LayoutOrder = i, Parent = r })
	end
	mode = Ui.text("", 13, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), TextColor3 = white, TextStrokeTransparency = 0.4, TextXAlignment = center, Parent = gui })
	panel = Ui.frame({ BackgroundColor3 = C.dark, Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 5, Parent = gui })
	skip = Ui.button("Überspringen", function()
		Hud.onSkip()
	end, { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -16, 1, -16), Visible = false, ZIndex = 6, Parent = gui })
	toast = Ui.text("", 16, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.27), Size = UDim2.new(0, 360, 0, 0), TextColor3 = C.paper, BackgroundTransparency = 0, BackgroundColor3 = C.plum, TextXAlignment = center, Visible = false, ZIndex = 8, Parent = gui })
	Ui.corner(12).Parent = toast
	Ui.pad(10).Parent = toast
end

return Hud
