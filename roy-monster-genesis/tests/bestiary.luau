-- Schreibt docs/Bestiarium.csv aus dem Katalog.
local Loader = require("./Loader")
local fs = require("@lune/fs")
local C = Loader.shared("Catalog")
local out = { "\u{FEFF}Nr;ID;Ei;Arena;Boss;Flügel 0;Flügel 2;Panzer 0 oder 1;Panzer 2;Flügel 1 ab Tiefe 2" }
for i, id in ipairs(C.eggOrder) do
	local e = C.eggs[id]
	local row = { tostring(i), id, e.name, e.place, e.boss }
	for _, l in { "a", "b", "c", "d", "e" } do table.insert(row, C.forms[id .. "_" .. l].name) end
	table.insert(out, table.concat(row, ";"))
end
fs.writeFile("docs/Bestiarium.csv", table.concat(out, "\n") .. "\n")
