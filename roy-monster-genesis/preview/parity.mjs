// Vergleicht sieben vollständige Partien Zeile für Zeile zwischen Luau und Vorschau.
import fs from "node:fs";
import modules from "./build/modules.js";
import { loadModules, toLua, Table } from "./runtime.js";
const req = loadModules(modules);
const mods = new Table([], new Map([["Config", req("shared/Config")], ["ArenaLayout", req("shared/ArenaLayout")], ["RunSim", req("server/RunSim")], ["GameService", req("server/GameService")]]));
const js = req("tests/Bot").h.get("digest")(mods)[0].a;
const lua = fs.readFileSync(new URL("../dist/digest-lune.txt", import.meta.url), "utf8").split("\n");
let i = 0;
while (i < lua.length && js[i] === lua[i]) i++;
if (i < lua.length || js.length !== lua.length) {
  console.error(`Abweichung in Zeile ${i + 1} von ${lua.length}/${js.length}:\n  Luau: ${lua.slice(i - 2, i + 2).join(" | ")}\n  Vorschau: ${js.slice(i - 2, i + 2).join(" | ")}`);
  process.exit(1);
}
console.log(`Vorschau und Luau identisch: ${lua.length} Protokollzeilen, ${lua.filter((l) => l.startsWith("RESULT")).join(", ")}`);
