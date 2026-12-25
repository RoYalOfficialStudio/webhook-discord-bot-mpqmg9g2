// Erzeugt eine einzelne HTML-Datei, die auch ohne Internet läuft.
import fs from "node:fs";
import path from "node:path";
import { createRequire } from "node:module";
const mods = process.env.NODE_MODULES, { buildSync } = createRequire(mods + "/")("esbuild");
const here = import.meta.dirname;
await import("./translate-all.mjs");
const js = buildSync({ entryPoints: [here + "/game.js"], bundle: true, format: "iife", minify: true, write: false, nodePaths: [mods], charset: "utf8", legalComments: "inline" }).outputFiles[0].text.replaceAll("</script", "<\\/script");
const font = (f, w, file) => `@font-face{font-family:"${f}";font-weight:${w};src:url(data:font/woff2;base64,${fs.readFileSync(path.join(mods, "@fontsource", file)).toString("base64")}) format("woff2")}`;
const css = font("Lilita One", 400, "lilita-one/files/lilita-one-latin-400-normal.woff2") + font("Nunito", 700, "nunito/files/nunito-latin-700-normal.woff2");
const html = fs.readFileSync(here + "/index.src.html", "utf8").replace("/*FONTS*/", () => css).replace("<!--SCRIPT-->", () => `<script>${js}</script>`);
fs.writeFileSync(here + "/../dist/RoY_MG_Handyvorschau.html", html);
console.log("Vorschau:", (html.length / 1024).toFixed(0), "KB");
