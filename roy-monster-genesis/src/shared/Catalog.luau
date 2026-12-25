--!strict
-- Inhalte: Eiarten und die zwölf Grundformen.
local Catalog = {}

Catalog.eggOrder = { "glut", "frost", "shadow" }

Catalog.eggs = {
	glut = {
		id = "glut", name = "Glut-Ei", short = "Glut", place = "Basalthöhlen", boss = "Vulkandrache", minion = "Glutling", minions = "Glutlinge", bossGoal = "den Vulkandrachen", core = "Glutkern",
		gold = 100, healthFactor = 1, damageFactor = 1, color = "FF8A2B", dark = "3A1A16",
		mark = "Zwei gebogene Hörner und ein glühender Riss am Brustbein",
	},
	frost = {
		id = "frost", name = "Frost-Ei", short = "Frost", place = "Gefrorene Glockentürme", boss = "Kristallwolf", minion = "Frostglöckchen", minions = "Frostglöckchen", bossGoal = "den Kristallwolf", core = "Frostkern",
		gold = 160, healthFactor = 1.4, damageFactor = 1.15, color = "7FE0FF", dark = "16304A",
		mark = "Eine Krone aus drei Eiskristallen",
	},
	shadow = {
		id = "shadow", name = "Schatten-Ei", short = "Schatten", place = "Umgekehrter Wald", boss = "Nachtmantikor", minion = "Schattenkauz", minions = "Schattenkäuze", bossGoal = "den Nachtmantikor", core = "Schattenkern",
		gold = 240, healthFactor = 1.9, damageFactor = 1.3, color = "C58BFF", dark = "251640",
		mark = "Ein Mondsichel-Mal und eine leuchtende Schwanzspitze",
	},
} :: { [string]: any }

Catalog.formOrder = {
	"glut_a", "glut_b", "glut_c", "glut_d",
	"frost_a", "frost_b", "frost_c", "frost_d",
	"shadow_a", "shadow_b", "shadow_c", "shadow_d",
}

local names = {
	glut = { a = "Funkenflug", b = "Sturmsegler", c = "Glutwächter", d = "Donnerhorn" },
	frost = { a = "Schneefeder", b = "Nordblitz", c = "Eisrücken", d = "Splitterzahn" },
	shadow = { a = "Dämmerwind", b = "Rissjäger", c = "Mondpanzer", d = "Sternenbrecher" },
} :: { [string]: { [string]: string } }

local paths = {
	a = { body = "wings", heart = "vital", hint = "Wähle Flügel und lass mindestens einen Kristall stehen." },
	b = { body = "wings", heart = "storm", hint = "Wähle Flügel und zerstöre beide Kristalle." },
	c = { body = "armor", heart = "vital", hint = "Wähle Panzer und lass mindestens einen Kristall stehen." },
	d = { body = "armor", heart = "storm", hint = "Wähle Panzer und zerstöre beide Kristalle." },
} :: { [string]: any }

Catalog.forms = {} :: { [string]: any }
for _, id in ipairs(Catalog.formOrder) do
	local parts = string.split(id, "_")
	local egg, letter = parts[1], parts[2]
	local path = paths[letter]
	Catalog.forms[id] = {
		id = id, egg = egg, letter = letter, name = names[egg][letter],
		body = path.body, heart = path.heart,
		hint = Catalog.eggs[egg].name .. ": " .. path.hint,
	}
end

Catalog.bodies = {
	wings = { name = "Flügel", effect = "Ausweichen lädt in 2 statt 3 Sekunden" },
	armor = { name = "Panzer", effect = "+25 maximale Lebenspunkte" },
} :: { [string]: any }
Catalog.hearts = {
	vital = { name = "Vitalherz", effect = "Heilt 15 Leben nach jeder Welle" },
	storm = { name = "Sturmherz", effect = "Jeder 4. Treffer des Begleiters macht doppelten Schaden" },
} :: { [string]: any }

function Catalog.recipeId(egg: string, body: string): string
	return egg .. ":" .. body
end

function Catalog.parseRecipe(id: any): (string?, string?)
	if type(id) ~= "string" then
		return nil, nil
	end
	local parts = string.split(id, ":")
	if #parts ~= 2 or Catalog.eggs[parts[1]] == nil or Catalog.bodies[parts[2]] == nil then
		return nil, nil
	end
	return parts[1], parts[2]
end

local styleNames = { glut = "Glut", frost = "Frost", shadow = "Schatten" } :: { [string]: string }
function Catalog.recipeName(id: string): string
	local egg, body = Catalog.parseRecipe(id)
	if egg == nil or body == nil then
		return "Original"
	end
	return styleNames[egg] .. (if body == "wings" then "flügel" else "panzer")
end

return Catalog
