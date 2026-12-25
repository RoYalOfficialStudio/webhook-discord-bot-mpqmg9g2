"""Erstellt RoY_MG_M7_1.zip und RoY_MG_M7_1_Weiterarbeit.txt aus dem aktuellen Stand."""
import pathlib, zipfile
root = pathlib.Path(__file__).resolve().parent.parent
dist = root / "dist"
skip = {"node_modules", "build", "dist"}
files = sorted(p for p in root.rglob("*") if p.is_file() and not skip & set(p.relative_to(root).parts))
rel = lambda p: p.relative_to(root).as_posix()
extra = ["RoY_MG_M7_1.rbxlx", "RoY_MG_Handyvorschau.html", "testprotokoll-automatisch.txt"]
with zipfile.ZipFile(dist / "RoY_MG_M7_1.zip", "w", zipfile.ZIP_DEFLATED) as z:
    for p in files:
        z.write(p, "RoY_MG_M7_1/" + rel(p))
    for n in extra:
        z.write(dist / n, "RoY_MG_M7_1/" + n)
sources = [p for p in files if "lizenzen" not in p.parts]
bar = "=" * 72
out = ["RoY MONSTER GENESIS – WEITERARBEIT, STAND M7.1", bar, "",
"FÜR EINEN NEUEN CHAT: Diese Datei anhängen und „Weiter“ schreiben.", "",
"STAND M7.1. Bestehende Quellen weiterentwickeln. 100 Eier, 500 Varianten, 200 Rezepte. Drei Grundmodelle. Kosmetische Pässe sind bis zur Konfiguration deaktiviert. Kein Pay-to-win.",
"GETESTET (Roblox-Dienste simuliert): automatisch in Lune und Chromium. NICHT getestet: Roblox Studio, echter DataStore, Galaxy A55.",
"OFFEN: Studio-Test, Gerätetest mit FPS-Messung, Balancing (Runs kürzer als 2–5 Minuten), Gold ohne Verwendung ab etwa Ei 10, Begleiter bleiben ohne Wiederholen auf Stufe 3.",
"NÄCHSTER SCHRITT: Vorschau am Handy spielen und Dauer, Schwierigkeit und Lesbarkeit melden.",
"DANACH (Windows/Mac nötig): RoY_MG_M7_1.rbxlx in Roblox Studio öffnen, Checkliste im Testprotokoll abarbeiten.", "",
"DATEIBAUM", *["  " + rel(p) for p in files], "", "AUTOMATISCHES TESTERGEBNIS",
(dist / "testprotokoll-automatisch.txt").read_text("utf8")]
for p in sources:
    out += [bar, "DATEI: " + rel(p), bar, p.read_text("utf8").rstrip(), ""]
(dist / "RoY_MG_M7_1_Weiterarbeit.txt").write_text("\n".join(out), "utf8")
print(len(files), "Dateien,", len(sources), "im Text")
