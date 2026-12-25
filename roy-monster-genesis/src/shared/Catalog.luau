--!strict
-- M7. Stabile alte IDs. Ein Atlas mit 100 Eiarten und fünf Pfaden je Ei.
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

Catalog.portals = { "glut", "frost", "shadow" }
local atlas = {
	{"ei004", "Moos", "Farnschlucht", "Moosdrache", "94FF5B", "2B471C", "61B733", "84FFB9", "51723F"},
	{"ei005", "Sturm", "Himmelspass", "Sturmwolf", "5B92FF", "1C2A47", "335FB7", "BB84FF", "3F5072"},
	{"ei006", "Achat", "Steinlabyrinth", "Achatmantikor", "FF845B", "47271C", "B75433", "FAFF84", "724C3F"},
	{"ei007", "Nebel", "Schleiertal", "Nebeldrache", "5BDEFF", "1C3E47", "339DB7", "8486FF", "3F6872"},
	{"ei008", "Perlen", "Versunkene Stadt", "Perlenwolf", "FFCE5B", "473A1C", "B78F33", "C3FF84", "72633F"},
	{"ei009", "Korallen", "Seegrotte", "Korallenmantikor", "FF5B7C", "471C25", "B7334D", "FFCC84", "723F49"},
	{"ei010", "Dünen", "Wandernde Wüste", "Dünendrache", "FFC05B", "47361C", "B78433", "CEFF84", "725E3F"},
	{"ei011", "Glas", "Glasarkaden", "Glaswolf", "5BFFFF", "1C4747", "33B7B7", "849FFF", "3F7272"},
	{"ei012", "Regen", "Wolkenbruch", "Regenmantikor", "5B9DFF", "1C2D47", "3368B7", "B384FF", "3F5372"},
	{"ei013", "Bernstein", "Harztempel", "Bernsteindrache", "FFBD5B", "47361C", "B78233", "D0FF84", "725E3F"},
	{"ei014", "Schilf", "Froschteich", "Schilfwolf", "C3FF5B", "37471C", "87B733", "84FF96", "5F723F"},
	{"ei015", "Nacht", "Eulenwald", "Eulenmantikor", "845BFF", "271C47", "5433B7", "FF84FA", "4C3F72"},
	{"ei016", "Pilz", "Sporenkammer", "Pilzdrache", "FF5BBD", "471C36", "B73382", "FF9B84", "723F5E"},
	{"ei017", "Granit", "Steinbruch", "Granitwolf", "FF925B", "472A1C", "B75F33", "F0FF84", "72503F"},
	{"ei018", "Lotus", "Tempelsee", "Lotusmantikor", "FF5B8A", "471C28", "B73358", "FFC184", "723F4D"},
	{"ei019", "Rauch", "Ruinenfeld", "Rauchdrache", "5B6CFF", "1C2047", "3340B7", "D884FF", "3F4472"},
	{"ei020", "Quarz", "Geodenhalle", "Quarzwolf", "F45BFF", "441C47", "AE33B7", "FF84A7", "6F3F72"},
	{"ei021", "Lava", "Feuerstrom", "Lavamantikor", "FF775B", "47231C", "B74933", "FFF884", "72473F"},
	{"ei022", "Efeu", "Rankentor", "Efeudrache", "5BFF84", "1C4727", "33B754", "84FAFF", "3F724C"},
	{"ei023", "Flut", "Gezeitenbecken", "Flutwolf", "5BC3FF", "1C3747", "3387B7", "9684FF", "3F5F72"},
	{"ei024", "Zedern", "Wipfeldorf", "Zedernmantikor", "CBFF5B", "39471C", "8DB733", "84FF90", "62723F"},
	{"ei025", "Wind", "Sturmgrat", "Winddrache", "5BFFF6", "1C4745", "33B7B0", "84A5FF", "3F7270"},
	{"ei026", "Kupfer", "Schmelzwerk", "Kupferwolf", "FF9D5B", "472D1C", "B76833", "E8FF84", "72533F"},
	{"ei027", "Salbei", "Heilergarten", "Salbeimantikor", "5BFFA7", "1C4730", "33B771", "84E0FF", "3F7257"},
	{"ei028", "Riff", "Atoll", "Riffdrache", "5BF9FF", "1C4547", "33B3B7", "849BFF", "3F7172"},
	{"ei029", "Zimt", "Gewürzmarkt", "Zimtwolf", "FF8A5B", "47281C", "B75833", "F6FF84", "724D3F"},
	{"ei030", "Kometen", "Einschlagtal", "Kometenmantikor", "925BFF", "2A1C47", "5F33B7", "FF84F0", "503F72"},
	{"ei031", "Rubin", "Roter Dom", "Rubindrache", "FF5B77", "471C23", "B73349", "FFD084", "723F47"},
	{"ei032", "Dorn", "Dornenwall", "Dornwolf", "BBFF5B", "35471C", "80B733", "84FF9D", "5D723F"},
	{"ei033", "Spiegel", "Spiegelmeer", "Spiegelmantikor", "5BC8FF", "1C3947", "338BB7", "9284FF", "3F6172"},
	{"ei034", "Muschel", "Perlentor", "Muscheldrache", "FFC35B", "47371C", "B78733", "CCFF84", "725F3F"},
	{"ei035", "Klee", "Glückshain", "Kleewolf", "66FF5B", "1F471C", "3CB733", "84FFDC", "42723F"},
	{"ei036", "Basalt", "Klippenpfad", "Basaltmantikor", "945BFF", "2B1C47", "6133B7", "FF84EE", "513F72"},
	{"ei037", "Silber", "Mondmine", "Silberdrache", "5B8AFF", "1C2847", "3358B7", "C184FF", "3F4D72"},
	{"ei038", "Flammen", "Schlackenberg", "Flammenwolf", "FF945B", "472B1C", "B76133", "EEFF84", "72513F"},
	{"ei039", "Honig", "Wabennest", "Honigmantikor", "FFDE5B", "473E1C", "B79D33", "B7FF84", "72683F"},
	{"ei040", "Mond", "Sichelbrücke", "Monddrache", "6C5BFF", "201C47", "4033B7", "F084FF", "443F72"},
	{"ei041", "Aschen", "Grauer Hof", "Aschenwolf", "FF8C5B", "47291C", "B75B33", "F4FF84", "724E3F"},
	{"ei042", "Birken", "Weiße Lichtung", "Birkenmantikor", "B5FF5B", "34471C", "7CB733", "84FFA1", "5B723F"},
	{"ei043", "Donner", "Gewitterturm", "Donnerdrache", "5B87FF", "1C2747", "3356B7", "C384FF", "3F4C72"},
	{"ei044", "Rosen", "Rosengarten", "Rosenwolf", "FF5BA2", "471C2F", "B7336C", "FFAF84", "723F55"},
	{"ei045", "Salz", "Salzpfanne", "Salzmantikor", "5BF1FF", "1C4347", "33ACB7", "8494FF", "3F6E72"},
	{"ei046", "Opal", "Farbenriff", "Opaldrache", "5BFFBB", "1C4735", "33B780", "84D2FF", "3F725D"},
	{"ei047", "Wolken", "Wolkentreppe", "Wolkenwolf", "5BCEFF", "1C3A47", "338FB7", "8E84FF", "3F6372"},
	{"ei048", "Pollen", "Blütenpfad", "Pollenmantikor", "FFE15B", "473F1C", "B79F33", "B5FF84", "72693F"},
	{"ei049", "Schiefer", "Schwarzer Grat", "Schieferdrache", "5B92FF", "1C2A47", "335FB7", "BB84FF", "3F5072"},
	{"ei050", "Stern", "Sternwarte", "Sternwolf", "FFE35B", "47401C", "B7A133", "B3FF84", "726A3F"},
	{"ei051", "Krater", "Kesselgrund", "Kratermantikor", "FF7C5B", "47251C", "B74D33", "FFFC84", "72493F"},
	{"ei052", "Orchideen", "Nebelgarten", "Orchideendrache", "EE5BFF", "431C47", "AA33B7", "FF84AB", "6D3F72"},
	{"ei053", "Polarlicht", "Nordhimmel", "Polarlichtwolf", "5BFFF1", "1C4743", "33B7AC", "84A9FF", "3F726E"},
	{"ei054", "Farn", "Urwald", "Farnmantikor", "9DFF5B", "2D471C", "68B733", "84FFB3", "53723F"},
	{"ei055", "Gezeiten", "Strudelhafen", "Gezeitendrache", "5BB8FF", "1C3447", "337EB7", "9F84FF", "3F5C72"},
	{"ei056", "Onyx", "Schwarzer Dom", "Onyxwolf", "AD5BFF", "311C47", "7533B7", "FF84DC", "583F72"},
	{"ei057", "Glanz", "Lichtbogen", "Glanzmantikor", "FFD35B", "473B1C", "B79433", "BFFF84", "72643F"},
	{"ei058", "Tundra", "Eissteppe", "Tundradrache", "5BFFEE", "1C4743", "33B7AA", "84ABFF", "3F726D"},
	{"ei059", "Funken", "Kupferwerk", "Funkenwolf", "FF9A5B", "472C1C", "B76633", "EAFF84", "72523F"},
	{"ei060", "Sonnen", "Sonnenaltar", "Sonnenmantikor", "FFC05B", "47361C", "B78433", "CEFF84", "725E3F"},
	{"ei061", "Kürbis", "Erntemond", "Kürbisdrache", "FFA75B", "47301C", "B77133", "E0FF84", "72573F"},
	{"ei062", "Rußblüten", "Aschegarten", "Rußblütenwolf", "FF5B84", "471C27", "B73354", "FFC584", "723F4C"},
	{"ei063", "Sandstein", "Windbögen", "Sandsteinmantikor", "FFB85B", "47341C", "B77E33", "D4FF84", "725C3F"},
	{"ei064", "Lagunen", "Blaue Bucht", "Lagunendrache", "5BF6FF", "1C4547", "33B0B7", "8499FF", "3F7072"},
	{"ei065", "Zunder", "Zündkammer", "Zunderwolf", "FF7C5B", "47251C", "B74D33", "FFFC84", "72493F"},
	{"ei066", "Wildnis", "Urdickicht", "Wildnismantikor", "5BFF6C", "1C4720", "33B740", "84FFF0", "3F7244"},
	{"ei067", "Kobalt", "Blaue Mine", "Kobaltdrache", "5B9AFF", "1C2C47", "3366B7", "B584FF", "3F5272"},
	{"ei068", "Morgentau", "Perlenwiese", "Morgentauwolf", "5BFFDB", "1C473E", "33B79A", "84B9FF", "3F7267"},
	{"ei069", "Echsen", "Schuppennest", "Echsenmantikor", "84FF5B", "27471C", "54B733", "84FFC5", "4C723F"},
	{"ei070", "Prisma", "Regenbogenbrücke", "Prismadrache", "AA5BFF", "311C47", "7333B7", "FF84DE", "583F72"},
	{"ei071", "Blutmond", "Roter Horizont", "Blutmondwolf", "FF5B66", "471C1F", "B7333C", "FFDC84", "723F42"},
	{"ei072", "Jade", "Jadepalast", "Jademantikor", "5BFFBB", "1C4735", "33B780", "84D2FF", "3F725D"},
	{"ei073", "Blitz", "Stromturm", "Blitzdrache", "FFEB5B", "47421C", "B7A833", "ADFF84", "726C3F"},
	{"ei074", "Malachit", "Grüne Mine", "Malachitwolf", "71FF5B", "22471C", "45B733", "84FFD4", "45723F"},
	{"ei075", "Taufeuer", "Morgenrot", "Taufeuermantikor", "FF795B", "47241C", "B74B33", "FFFA84", "72483F"},
	{"ei076", "Titan", "Kolossentor", "Titandrache", "5B92FF", "1C2A47", "335FB7", "BB84FF", "3F5072"},
	{"ei077", "Schneesturm", "Weißer Abgrund", "Schneesturmwolf", "5BEBFF", "1C4247", "33A8B7", "8490FF", "3F6C72"},
	{"ei078", "Bach", "Quellgrund", "Bachmantikor", "5BB0FF", "1C3247", "3377B7", "A584FF", "3F5972"},
	{"ei079", "Kiesel", "Steinufer", "Kieseldrache", "FFBD5B", "47361C", "B78233", "D0FF84", "725E3F"},
	{"ei080", "Zenit", "Himmelskrone", "Zenitwolf", "FFD65B", "473C1C", "B79633", "BDFF84", "72653F"},
	{"ei081", "Obsidian", "Vulkanherz", "Obsidianmantikor", "C85BFF", "391C47", "8B33B7", "FF84C7", "613F72"},
	{"ei082", "Kristall", "Strahlenhöhle", "Kristalldrache", "5BFFF9", "1C4745", "33B7B3", "84A3FF", "3F7271"},
	{"ei083", "Hain", "Stiller Forst", "Hainwolf", "8FFF5B", "2A471C", "5DB733", "84FFBD", "4F723F"},
	{"ei084", "Seegras", "Tangwald", "Seegrasmantikor", "5BFF97", "1C472C", "33B763", "84ECFF", "3F7252"},
	{"ei085", "Polarstern", "Nordpass", "Polarsterndrache", "5BDBFF", "1C3E47", "339AB7", "8484FF", "3F6772"},
	{"ei086", "Eisen", "Schmiedehof", "Eisenwolf", "FF9F5B", "472E1C", "B76A33", "E6FF84", "72543F"},
	{"ei087", "Lichtungs", "Ewiger Sommer", "Lichtungsmantikor", "BDFF5B", "36471C", "82B733", "84FF9B", "5E723F"},
	{"ei088", "Glutkern", "Erdkern", "Glutkerndrache", "FF8A5B", "47281C", "B75833", "F6FF84", "724D3F"},
	{"ei089", "Wintersonnen", "Eislicht", "Wintersonnenwolf", "FFC85B", "47391C", "B78B33", "C7FF84", "72613F"},
	{"ei090", "Galaxien", "Nebelspirale", "Galaxienmantikor", "B55BFF", "341C47", "7C33B7", "FF84D6", "5B3F72"},
	{"ei091", "Finsternis", "Schattenreich", "Finsternisdrache", "9A5BFF", "2C1C47", "6633B7", "FF84EA", "523F72"},
	{"ei092", "Aurora", "Lichtermeer", "Aurorawolf", "5BFFDE", "1C473E", "33B79D", "84B7FF", "3F7268"},
	{"ei093", "Chronos", "Zeitbruch", "Chronosmantikor", "FFC55B", "47381C", "B78933", "C9FF84", "72603F"},
	{"ei094", "Drachenherz", "Drachenhort", "Hortdrache", "FF5B6C", "471C20", "B73340", "FFD884", "723F44"},
	{"ei095", "Traum", "Schlafende Stadt", "Traumwolf", "FF5BE1", "471C3F", "B7339F", "FF8488", "723F69"},
	{"ei096", "Kaskaden", "Wasserfall", "Kaskadenmantikor", "5BB5FF", "1C3447", "337CB7", "A184FF", "3F5B72"},
	{"ei097", "Äther", "Zwischenwelt", "Ätherdrache", "A75BFF", "301C47", "7133B7", "FF84E0", "573F72"},
	{"ei098", "Leeren", "Leerer Thron", "Leerenwolf", "715BFF", "221C47", "4533B7", "F484FF", "453F72"},
	{"ei099", "Kosmos", "Sternenwiege", "Kosmosmantikor", "5BC8FF", "1C3947", "338BB7", "9284FF", "3F6172"},
	{"ei100", "Genesis", "Erstes Nest", "Genesisdrache", "FFD65B", "473C1C", "B79633", "BDFF84", "72653F"},
}
for i, row in ipairs(atlas) do
 local id, name = row[1], row[2]
 table.insert(Catalog.eggOrder, id)
 Catalog.eggs[id] = {
  id=id, name=name .. "-Ei", short=name, place=row[3], boss=row[4], bossGoal="den " .. row[4] .. (if string.sub(row[4],-6)=="drache" then "n" else ""),
  minion=name .. "geist", minions=name .. "geister", core=if name=="Glutkern" then "Urkern" else name .. "kern",
  gold=240+5*i, healthFactor=1.5+0.009*i, damageFactor=1.12+0.003*i,
  color=row[5], dark=row[6], skin=row[7], accent=row[8], slate=row[9],
 }
 names[id]={a=name .. "segler", b=name .. "blitz", c=name .. "wächter", d=name .. "zahn"}
end
Catalog.formOrder = {}
for i,id in ipairs(Catalog.eggOrder) do
 local e=Catalog.eggs[id]
 e.index=i
 e.family=Catalog.portals[(i-1)%3+1]
 e.crest=math.floor((i-1)/3)%10
 names[id].e=e.short .. "krone"
 for _,letter in ipairs({"a","b","c","d","e"}) do
  table.insert(Catalog.formOrder,id .. "_" .. letter)
 end
end
names.ei005.a = "Orkanfeder"
local paths = {
 e = { body = "wings", heart = "echo", hint = "Ab Tiefe 2: Flügel und genau 1 Kristall. Dann Jagd beenden." },
	a = { body = "wings", heart = "vital", hint = "Flügel und 0 Kristalle. Auf Tiefe 1 zählt auch 1." },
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
 echo = { name="Echoherz", effect="Heilt 8 Leben je Welle und verdoppelt jeden 8. Begleitertreffer" },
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


function Catalog.recipeName(id: string): string
	local egg, body = Catalog.parseRecipe(id)
	if egg == nil or body == nil then
		return "Original"
	end
	return Catalog.eggs[egg].short .. (if body == "wings" then "flügel" else "panzer")
end

return Catalog
