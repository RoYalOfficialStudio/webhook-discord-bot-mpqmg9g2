import { translate } from "../tools/luau2js.mjs";
import fs from "node:fs";
import path from "node:path";
const root = path.resolve(import.meta.dirname, "..");
const tools = process.env.TOOLS;
const list = [];
for (const dir of ["shared", "server"]) for (const f of fs.readdirSync(`${root}/src/${dir}`)) {
  if (!f.endsWith(".luau") || f.includes(".server.") || /^(ModelBuilder|DataStoreBackend|World)\.luau$/.test(f)) continue;
  list.push([`${dir}/${f.replace(".luau", "")}`, `${root}/src/${dir}/${f}`]);
}
list.push(["tests/Bot", `${root}/tests/Bot.luau`]);
fs.mkdirSync(`${root}/preview/build`, { recursive: true });
fs.writeFileSync(`${root}/preview/build/modules.js`, "export default {\n" + list.map(([id, f]) => JSON.stringify(id) + ":" + translate(f, tools + "/luau-ast")).join(",\n") + "\n};\n");
