# RoY Monster Genesis – Kurzanleitung

Stand M7.1. 100 Eier, 500 Begleiterformen, 20 Tiefen pro Ei und ein rein kosmetischer Shop. Drei Grundmodelle mit Varianten. Die Robux-Angebote sind deaktiviert, bis eigene Pass-IDs eingetragen sind.

**Start am Handy** Öffne die HTML-Datei in einem Browser mit WebGL. „Eier“ öffnet den Katalog. „Shop“ zeigt Begleiterfarben. Spiele das Glut-Ei zweimal und wähle beim zweiten Run Tiefe 2, Flügel und genau einen zerstörten Kristall für die Glutkrone.

Die vollständigen Spielregeln und Pass-Einrichtung findest du in docs/Entscheidungen.md. Alle Eier und Monster stehen in docs/Bestiarium.csv.

 Ein Ei betreten, kämpfen, Körperteil und Kristalle wählen, Boss besiegen, Begleiter ausbrüten.

## Sofort auf dem Handy spielen

`RoY_MG_Handyvorschau.html` öffnen. Sie läuft ohne Internet im Browser.

- Links ziehen: laufen. Rechts ziehen: Kamera drehen.
- „Angriff“ halten: angreifen. „Ausweichen“: Sprung in Laufrichtung.
- Rote Flächen verlassen, bevor sie auslösen.
- Am Computer: WASD oder Pfeiltasten und Maus.

Die Vorschau nutzt dieselben Spielregeln wie das Roblox-Projekt. Die Grafik zeichnet dort der Browser statt Roblox. Der Spielstand liegt nur im Browser dieses Geräts und hat nichts mit Roblox zu tun.

## In Roblox öffnen (Windows oder Mac nötig)

1. Roblox Studio installieren und `RoY_MG_M7_1.rbxlx` öffnen.
2. Auf Play drücken. In Studio wird bewusst nur für die Sitzung gespeichert.
3. Die Liste „Studio“ in `docs/Testprotokoll.md` abarbeiten.

Auf dem Handy allein lässt sich eine Place-Datei nicht öffnen oder hochladen.

## Privat auf dem Galaxy A55 testen

1. In Studio: Datei → In Roblox veröffentlichen, als neues Erlebnis.
2. Im Creator Dashboard die Sichtbarkeit auf **Privat** lassen.
3. In der Roblox-App mit demselben Konto anmelden und das eigene Erlebnis starten.
4. Einen Fund machen, das Spiel verlassen, neu beitreten: Form, Stufe und Gold müssen noch da sein.
5. Die Liste „Galaxy A55“ in `docs/Testprotokoll.md` abarbeiten.

Speichern in Studio testen: Erlebnis-Einstellungen → Sicherheit → Studio-Zugriff auf API-Dienste einschalten und in `Config.storage` den Wert `studio` auf `"DataStore"` stellen. Danach beides zurücknehmen.

Vor einer öffentlichen Version `Config.storage.environment` von `"Test"` auf `"Live"` stellen. Ob und wann veröffentlicht wird, entscheidest nur du.

## Wo ist was?

| Pfad | Inhalt |
|---|---|
| `src/shared/Config.luau` | alle Zahlen: Leben, Schaden, Belohnungen, Tiefen, Speicherung |
| `src/shared/Catalog.luau` | Eier, 500 Formen, Texte |
| `src/shared/Creatures.luau`, `Anim.luau`, `Scenes.luau` | Figuren, Bewegungen, Insel und Arenen |
| `src/server/` | Kampf, Belohnungen, Speicherung (nur der Server entscheidet) |
| `src/client/` | Oberfläche, Kamera, Effekte |
| `tests/` | automatische Prüfungen |
| `preview/` | Handyvorschau |

## Selbst bauen (Computer)

Benötigt Rojo, Lune und luau-ast in einem Ordner (`TOOLS`), dazu Node mit den Paketen aus `preview/package.json`.

```
npm install --prefix preview
TOOLS=/pfad/zu/werkzeugen NODE_MODULES="$PWD/preview/node_modules" bash tools/check.sh
python3 tools/pack.py
```

## Fremdbestandteile

Das Roblox-Projekt enthält keine fremden Modelle, Skripte, Bilder oder Töne. Nur die Vorschau nutzt three.js (MIT-Lizenz) sowie die Schriften Lilita One und Nunito (SIL Open Font License 1.1). Die Lizenztexte liegen in `docs/lizenzen/`.
