# RoY Monster Genesis – Kurzanleitung

Stand M6. Ein Ei betreten, kämpfen, Körperteil und Kristalle wählen, Boss besiegen, Begleiter ausbrüten.

## Sofort auf dem Handy spielen

`RoY_MG_Handyvorschau.html` öffnen. Sie läuft ohne Internet im Browser.

- Links ziehen: laufen. Rechts ziehen: Kamera drehen.
- „Angriff“ halten: angreifen. „Ausweichen“: Sprung in Laufrichtung.
- Rote Flächen verlassen, bevor sie auslösen.
- Am Computer: WASD oder Pfeiltasten und Maus.

Die Vorschau nutzt dieselben Spielregeln wie das Roblox-Projekt. Die Grafik zeichnet dort der Browser statt Roblox. Der Spielstand liegt nur im Browser dieses Geräts und hat nichts mit Roblox zu tun.

## In Roblox öffnen (Windows oder Mac nötig)

1. Roblox Studio installieren und `RoY_MG_M6.rbxlx` öffnen.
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
| `src/shared/Catalog.luau` | Eier, zwölf Formen, Texte |
| `src/shared/Creatures.luau`, `Anim.luau`, `Scenes.luau` | Figuren, Bewegungen, Insel und Arenen |
| `src/server/` | Kampf, Belohnungen, Speicherung (nur der Server entscheidet) |
| `src/client/` | Oberfläche, Kamera, Effekte |
| `tests/` | automatische Prüfungen |
| `preview/` | Handyvorschau |

## Selbst bauen (Computer)

Benötigt Rojo, Lune, luau-lsp und luau-ast in einem Ordner (`TOOLS`), dazu Node mit den Paketen aus `preview/package.json`.

```
rojo build -o RoY_MG_M6.rbxlx
TOOLS=... ./tools/check.sh
TOOLS=... NODE_MODULES=.../node_modules node preview/build.mjs
```

## Fremdbestandteile

Das Roblox-Projekt enthält keine fremden Modelle, Skripte, Bilder oder Töne. Nur die Vorschau nutzt three.js (MIT-Lizenz) sowie die Schriften Lilita One und Nunito (SIL Open Font License 1.1). Die Lizenztexte liegen in `docs/lizenzen/`.
