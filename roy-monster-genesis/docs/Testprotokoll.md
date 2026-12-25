# Testprotokoll M6

Drei getrennte Teile. Nur Teil 1 und 2 wurden durchgeführt. Studio und Galaxy A55 sind offen.

## 1. Automatische Prüfung der Roblox-Skripte – durchgeführt

Umgebung: Lune unter Linux mit den Skripten aus der fertigen Place-Datei. Roblox-Dienste sind nachgebaut. Das ist **kein** Studio-Test.

Ergebnis: 32 bestanden, 0 fehlgeschlagen (Einzelzeilen in `testprotokoll-automatisch.txt`). Die statische Prüfung mit den Roblox-Typdefinitionen meldet nichts.

| Test | Ergebnis |
|---|---|
| T01–T10, T12 | bestanden |
| 60 Runs hintereinander | keine Rückstände, 60 von 60 Siege des Testbots |
| 20 Runden mit echtem Clientskript | keine Rückstände bei Wesen und Oberfläche |
| Tiefen 1–20, alle Eier | kein Fehler. Höchster Botsieg: Glut 18, Frost 20, Schatten 19 |

## 2. Vorschau im Browser – durchgeführt

Umgebung: Chromium mit nachgestelltem Handy und Software-Grafik. Das ist **kein** Test auf einem echten Handy.

| Prüfung | Ergebnis |
|---|---|
| Regeln in Vorschau und Roblox-Code | identisch über 12.271 Protokollzeilen in 7 Runs |
| Alle drei Eier, Schlüpfen, Sammlung, Schmiede, Frostflügel | durchgespielt bei 915×412. Menüs angetippt, Figur im Kampf vom Bot gelenkt |
| Laufen, Angriff während des Laufens, Ausweichen, Kamera per Touch | funktioniert bei 640×360, 780×360, 915×412, 412×915, 1280×800 |
| Bedienelemente im Kampf außerhalb des Bildschirms | keine in diesen fünf Formaten |
| Ohne Internet starten, neu laden | läuft, Spielstand bleibt |

T11 (nur mit Touch vom Start bis zum zweiten Run) ist damit in Teilen geprüft. Vollständig bestätigt ihn erst ein Mensch am Gerät.

## 3a. Studio – OFFEN

- [ ] Place öffnet ohne Fehlermeldung, Ausgabefenster bleibt ohne rote Zeilen
- [ ] Insel, drei Arenen und alle Figuren sehen richtig aus
- [ ] Glut-Run bis zum Schlüpfen, danach „Noch ein Ei“
- [ ] Aufgeben und Tod geben keinen Fund
- [ ] Zwei Testspieler gleichzeitig (Test → Server und Clients)
- [ ] Geräteemulator quer und hoch: nichts überlappt
- [ ] DataStore-Test laut Kurzanleitung: verlassen, beitreten, Bestand gleich

## 3b. Galaxy A55 – OFFEN

- [ ] Vom Start bis zum zweiten Run nur mit Touch
- [ ] FPS im Bosskampf aller drei Eier (Ziel: stabil 30): Glut ___ Frost ___ Schatten ___
- [ ] Mit „Reduzierte Effekte“: ___
- [ ] Nach zehn Runs noch flüssig, Handy nicht auffällig heiß
- [ ] Texte lesbar, Knöpfe gut erreichbar
- [ ] Dauer eines Runs (Ziel des Konzepts: 2 bis 5 Minuten): ___

## Offene Punkte

- **Runs sind wahrscheinlich zu kurz.** Der Testbot braucht 33 bis 58 Sekunden reine Kampfzeit. Menschen brauchen länger, das Ziel von 2 bis 5 Minuten ist aber fraglich. Es gelten die Startwerte des Konzepts. Stellschraube: `boss.health`, `minion.health` und `waves` in `Config.luau`.
- Echte DataStore-Zugriffe, echte Netzwerkverzögerung und Roblox-Darstellung sind ungeprüft.
