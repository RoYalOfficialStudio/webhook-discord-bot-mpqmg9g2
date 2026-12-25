--!strict
-- Reine Regeln: welche Form entsteht, welche Werte gelten.
local Config = require(script.Parent.Config)
local Catalog = require(script.Parent.Catalog)

local FormRules = {}

local function round(n: number): number
	return math.floor(n + 0.5)
end
FormRules.round = round

function FormRules.resolve(egg: string, body: string, crystals: number, depth: number?): string?
	if Catalog.eggs[egg] == nil or Catalog.bodies[body] == nil then
		return nil
	end
	if crystals ~= 0 and crystals ~= 1 and crystals ~= 2 then
		return nil
	end
	if body == "wings" and crystals == 1 and (depth or 1) >= 2 then return egg .. "_e" end
 local storm = crystals == 2
	local letter = if body == "wings" then (if storm then "b" else "a") else (if storm then "d" else "c")
	return egg .. "_" .. letter
end

-- Das Rezept ersetzt den Körper, die Boni werden nie addiert.
function FormRules.effectiveBody(formId: string, recipe: string?): (string, string)
	local form = Catalog.forms[formId]
	local egg, body = Catalog.parseRecipe(recipe)
	if egg ~= nil and body ~= nil then
		return body, egg
	end
	return form.body, form.egg
end

function FormRules.effects(formId: string?, level: number, recipe: string?): any
	local e = {
		formId = formId, level = level, body = nil :: string?, bodyStyle = nil :: string?, heart = nil :: string?,
		maxHealth = Config.player.maxHealth, dodgeCooldown = Config.player.dodgeCooldown,
		waveHeal = 0, stormEvery = 0, companionDamage = 0,
	}
	if formId == nil or Catalog.forms[formId] == nil then
		return e
	end
	local body, style = FormRules.effectiveBody(formId, recipe)
	e.body, e.bodyStyle, e.heart = body, style, Catalog.forms[formId].heart
	e.companionDamage = Config.companion.baseDamage + Config.companion.damagePerLevel * (level - 1)
	if body == "wings" then
		e.dodgeCooldown = Config.player.dodgeCooldownWings
	else
		e.maxHealth += Config.player.armorHealth
	end
	if e.heart == "echo" then
  e.waveHeal, e.stormEvery = 8, 8
 elseif e.heart == "vital" then
		e.waveHeal = Config.player.vitalHeal
	else
		e.stormEvery = Config.companion.stormEvery
	end
	return e
end

function FormRules.healthScale(egg: string, depth: number): number
	return Catalog.eggs[egg].healthFactor * (1 + Config.depth.healthPerStep * (depth - 1))
end
function FormRules.damageScale(egg: string, depth: number): number
	return Catalog.eggs[egg].damageFactor * (1 + Config.depth.damagePerStep * (depth - 1))
end
function FormRules.goldReward(egg: string, depth: number): number
	return round(Catalog.eggs[egg].gold * (1 + Config.depth.goldPerStep * (depth - 1)))
end
function FormRules.coreReward(depth: number): number
	if depth >= Config.depth.coresThreeFrom then
		return 3
	elseif depth >= Config.depth.coresTwoFrom then
		return 2
	end
	return 1
end
function FormRules.upgradeCost(level: number): (number, number)
	return Config.economy.shardsPerUpgrade, Config.economy.goldPerLevel * level
end

return FormRules
