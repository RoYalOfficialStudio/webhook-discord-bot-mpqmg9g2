--!strict
-- Reine Profiloperationen. Jede Operation prüft zuerst alles und ändert erst danach.
local Config = require(script.Parent.Config)
local Catalog = require(script.Parent.Catalog)
local FormRules = require(script.Parent.FormRules)

local ProfileRules = {}
local E = Config.economy

local function copy(v: any): any
	if type(v) ~= "table" then
		return v
	end
	local out = {}
	for k, x in pairs(v) do
		out[k] = copy(x)
	end
	return out
end
ProfileRules.copy = copy

function ProfileRules.new(): any
	local zeros = {} :: {[string]:number}
 for _,egg in ipairs(Catalog.eggOrder) do zeros[egg]=0 end
 return {
		schemaVersion = Config.schemaVersion,
		gold = 0, paint="original",
		coresByEgg = copy(zeros),
		winsByEgg = copy(zeros),
		bestDepthByEgg = copy(zeros),
		forms = {},
		equippedFormId = "",
		knownRecipes = {},
		equippedBodyByForm = {},
		settings = { shake = true, reduced = false, bigText = false },
		lastProcessedRun = "",
		revision = 0,
	}
end

-- Schema 1 war der Stand von M1/M2: nur das Glut-Ei, keine Tiefen und keine Rezepte.
local migrations = {
	[1] = function(old: any): any
		local p = ProfileRules.new()
		p.gold = old.gold
		p.coresByEgg.glut = if type(old.cores) == "number" then old.cores else 0
		p.winsByEgg.glut = if type(old.wins) == "number" then old.wins else 0
		p.bestDepthByEgg.glut = if p.winsByEgg.glut > 0 then 1 else 0
		p.forms = copy(old.forms)
		p.equippedFormId = old.equippedFormId or ""
		p.lastProcessedRun = old.lastProcessedRun or ""
		p.revision = old.revision or 0
		p.schemaVersion = 2
		return p
	end,
} :: { [number]: (any) -> any }

local function whole(v: any, min: number, max: number): number
	if type(v) ~= "number" or v ~= v then
		return min
	end
	return math.clamp(math.floor(v), min, max)
end

-- Liefert ein geprüftes Profil oder nil und einen Grund. Es wird nie stillschweigend ein leeres Profil erzeugt.
function ProfileRules.load(raw: any): (any?, string?)
	if raw == nil then
		return ProfileRules.new(), nil
	end
	if type(raw) ~= "table" or type(raw.schemaVersion) ~= "number" then
		return nil, "damaged"
	end
	local data = copy(raw)
	if data.schemaVersion > Config.schemaVersion then
		return nil, "newer"
	end
	while data.schemaVersion < Config.schemaVersion do
		local step = migrations[data.schemaVersion]
		if step == nil or type(data.forms) ~= "table" then
			return nil, "damaged"
		end
		data = step(data)
	end
	if type(data.forms) ~= "table" or type(data.winsByEgg) ~= "table" or type(data.gold) ~= "number" then
		return nil, "damaged"
	end
	local p = ProfileRules.new()
	p.gold = whole(data.gold, 0, 1e12)
	for _, egg in ipairs(Catalog.eggOrder) do
		p.coresByEgg[egg] = whole((data.coresByEgg or {})[egg], 0, 1e9)
		p.winsByEgg[egg] = whole(data.winsByEgg[egg], 0, 1e9)
		p.bestDepthByEgg[egg] = whole((data.bestDepthByEgg or {})[egg], 0, Config.depth.max)
	end
	for _, id in ipairs(Catalog.formOrder) do
		local f = data.forms[id]
		if type(f) == "table" then
			p.forms[id] = { level = whole(f.level, 1, E.maxLevel), shards = whole(f.shards, 0, 1e9) }
		end
	end
	for id, known in pairs(data.knownRecipes or {}) do
		if known == true and Catalog.parseRecipe(id) ~= nil then
			p.knownRecipes[id] = true
		end
	end
	for formId, recipe in pairs(data.equippedBodyByForm or {}) do
		if p.forms[formId] ~= nil and p.knownRecipes[recipe] then
			p.equippedBodyByForm[formId] = recipe
		end
	end
	if p.forms[data.equippedFormId] ~= nil then
		p.equippedFormId = data.equippedFormId
	end
	for key in pairs(p.settings) do
		local v = (data.settings or {})[key]
		if type(v) == "boolean" then
			p.settings[key] = v
		end
	end
	p.lastProcessedRun = if type(data.lastProcessedRun) == "string" then data.lastProcessedRun else ""
	if type(data.paint)=="string" and #data.paint<24 then p.paint=data.paint end
 p.revision = whole(data.revision, 0, 1e12)
	return p, nil
end

function ProfileRules.isEggUnlocked(p: any, egg: string): (boolean, string?)
	local e = Catalog.eggs[egg]
 if e == nil then return false,"Unbekanntes Ei" end
 if e.index == 1 then return true,nil end
 local previous=Catalog.eggOrder[e.index-1]
 local wins=p.winsByEgg[previous] or 0
 if wins >= E.winsToUnlockNext then return true,nil end
 return false,string.format("%d von %d Siegen im %s",wins,E.winsToUnlockNext,Catalog.eggs[previous].name)
end

function ProfileRules.maxDepth(p: any, egg: string): number
	return math.min((p.bestDepthByEgg[egg] or 0) + 1, Config.depth.max)
end

function ProfileRules.forgeOpen(p: any): boolean
	return p.winsByEgg.frost >= 1
end

-- Welche Körpertypen einer Spenderart sind entdeckt?
function ProfileRules.bodyDiscovered(p: any, egg: string, body: string): boolean
	for id in pairs(p.forms) do
		local form = Catalog.forms[id]
		if form.egg == egg and form.body == body then
			return true
		end
	end
	return false
end

function ProfileRules.applyVictory(p: any, run: any): (any?, string?)
	if type(run.runId) ~= "string" or run.runId == "" then
		return nil, "invalid"
	end
	if p.lastProcessedRun == run.runId then
		return nil, "duplicate"
	end
	local formId = FormRules.resolve(run.egg, run.body, run.crystals, run.depth)
	if formId == nil or not ProfileRules.isEggUnlocked(p, run.egg) or run.depth < 1 or run.depth > ProfileRules.maxDepth(p, run.egg) then
		return nil, "invalid"
	end
	local gold, cores = FormRules.goldReward(run.egg, run.depth), FormRules.coreReward(run.depth)
	local forgeBefore = ProfileRules.forgeOpen(p)
	local depthBefore = ProfileRules.maxDepth(p, run.egg)
	local before = {}
	for _, egg in ipairs(Catalog.eggOrder) do
		before[egg] = ProfileRules.isEggUnlocked(p, egg)
	end

	p.gold += gold
	p.coresByEgg[run.egg] += cores
	p.winsByEgg[run.egg] += 1
	p.bestDepthByEgg[run.egg] = math.max(p.bestDepthByEgg[run.egg], run.depth)
	local isNew = p.forms[formId] == nil
	local shards = 0
	if isNew then
		p.forms[formId] = { level = 1, shards = 0 }
	else
		shards = E.shardsPerDuplicate
		p.forms[formId].shards += shards
	end
	p.lastProcessedRun = run.runId
	p.revision += 1

	local unlocks = {}
	for _, egg in ipairs(Catalog.eggOrder) do
		if not before[egg] and ProfileRules.isEggUnlocked(p, egg) then
			table.insert(unlocks, Catalog.eggs[egg].name .. " ist jetzt offen")
		end
	end
	if not forgeBefore and ProfileRules.forgeOpen(p) then
		table.insert(unlocks, "Die Schmiede ist jetzt offen")
	end
	if ProfileRules.maxDepth(p, run.egg) > depthBefore then
		table.insert(unlocks, "Tiefe " .. ProfileRules.maxDepth(p, run.egg) .. " ist jetzt offen")
	end
	return {
		runId = run.runId, egg = run.egg, depth = run.depth, formId = formId, isNew = isNew, crystals = run.crystals,
		gold = gold, cores = cores, shards = shards, unlocks = unlocks,
	}, nil
end

function ProfileRules.equip(p: any, formId: any): (boolean, string?)
	if type(formId) ~= "string" or p.forms[formId] == nil then
		return false, "Diese Form hast du noch nicht entdeckt."
	end
	if p.equippedFormId == formId then
		return false, nil
	end
	p.equippedFormId = formId
	p.revision += 1
	return true, nil
end

function ProfileRules.upgrade(p: any, formId: any): (boolean, string?)
	local f = if type(formId) == "string" then p.forms[formId] else nil
	if f == nil then
		return false, "Diese Form hast du noch nicht entdeckt."
	end
	if f.level >= E.maxLevel then
		return false, "Höchststufe erreicht."
	end
	local shards, gold = FormRules.upgradeCost(f.level)
	if f.shards < shards then
		return false, "Dir fehlen Splitter dieser Form."
	end
	if p.gold < gold then
		return false, "Dir fehlt Gold."
	end
	f.shards -= shards
	p.gold -= gold
	f.level += 1
	p.revision += 1
	return true, nil
end

function ProfileRules.convert(p: any, formId: any): (boolean, string?)
	local f = if type(formId) == "string" then p.forms[formId] else nil
	if f == nil then
		return false, "Diese Form hast du noch nicht entdeckt."
	end
	if f.level < E.maxLevel or f.shards < E.surplusShards then
		return false, "Tausch erst auf Höchststufe mit 5 Splittern."
	end
	f.shards -= E.surplusShards
	p.gold += E.surplusGold
	p.revision += 1
	return true, nil
end

function ProfileRules.forge(p: any, recipe: any): (boolean, string?)
	local egg, body = Catalog.parseRecipe(recipe)
	if egg == nil or body == nil then
		return false, "Unbekanntes Rezept."
	end
	if not ProfileRules.forgeOpen(p) then
		return false, "Die Schmiede öffnet nach dem ersten Sieg im Frost-Ei."
	end
	if p.knownRecipes[recipe] then
		return false, "Dieses Rezept kennst du schon."
	end
	if not ProfileRules.bodyDiscovered(p, egg, body) then
		return false, "Entdecke zuerst eine passende Form."
	end
	if p.coresByEgg[egg] < E.forgeCores then
		return false, "Dir fehlen Kerne."
	end
	if p.gold < E.forgeGold then
		return false, "Dir fehlt Gold."
	end
	p.coresByEgg[egg] -= E.forgeCores
	p.gold -= E.forgeGold
	p.knownRecipes[recipe] = true
	p.revision += 1
	return true, nil
end

-- recipe = "" stellt das Original wieder her.
function ProfileRules.setBody(p: any, formId: any, recipe: any): (boolean, string?)
	if type(formId) ~= "string" or p.forms[formId] == nil then
		return false, "Diese Form hast du noch nicht entdeckt."
	end
	if recipe == "" then
		p.equippedBodyByForm[formId] = nil
	elseif type(recipe) == "string" and p.knownRecipes[recipe] then
		p.equippedBodyByForm[formId] = recipe
	else
		return false, "Dieses Rezept ist noch nicht geschmiedet."
	end
	p.revision += 1
	return true, nil
end

function ProfileRules.setSetting(p: any, key: any, value: any): (boolean, string?)
	if type(key) ~= "string" or p.settings[key] == nil or type(value) ~= "boolean" then
		return false, "Ungültige Einstellung."
	end
	if p.settings[key] ~= value then
		p.settings[key] = value
		p.revision += 1
	end
	return true, nil
end

function ProfileRules.activeEffects(p: any): any
	local id = p.equippedFormId
	if id == "" then
		return FormRules.effects(nil, 0, nil)
	end
	return FormRules.effects(id, p.forms[id].level, p.equippedBodyByForm[id])
end

return ProfileRules
