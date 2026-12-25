# M7.1 · Nachprüfung und Korrekturen

M7 wurde aus der Weiterarbeitsdatei neu aufgebaut und unabhängig geprüft: 38 von 38 Tests, 2.000 Läufe über alle Eier und Tiefen und der Vergleich mit der Vorschau bestätigen den Stand. Roblox-Dienste sind dabei nachgebaut. Studio und Galaxy A55 bleiben offen.

| Korrektur | Prüfung |
|---|---|
| Kaufbestätigung fragt bis zu achtmal nach und meldet sich, falls Roblox den Besitz noch nicht kennt | simuliert mit verzögerter Bestätigung |
| 16 Einamen sprachlich berichtigt (Perlenwolf statt Perlewolf), „den Moosdrachen“ im Ziel, doppelter Bossname Nachtmantikor, „Glutkernkern“ | automatischer Test, Bestiarium neu erzeugt. IDs unverändert |
| Mantikor-Mähne nimmt die Farbe des Eis an | Bildkontrolle |
| Eier, Sammlung und Schmiede öffnen beim weitesten freien Ei | automatischer Test und Vorschau |
| Statische Prüfung wieder in `tools/check.sh`, alles läuft nebeneinander | fehlerfrei |

## Neuer Spieler von Ei 1 bis 100 (Testbot, nur erspielte Werte, `tests/progress.luau`)

| Spielweise | Runs | Niederlagen | reine Kampfzeit |
|---|---|---|---|
| Panzer, Sturmherz | 303 | 3 | 4,5 Stunden |
| Flügel, Sturmherz | 334 | 34, davon 11 am Wolken-Ei (47) | 4,9 Stunden |

- **Begleiter bleiben auf Stufe 3.** Drei Siege je Ei reichen für zwei Verbesserungen, danach lohnt sich nur Wiederholen.
- **Gold hat kaum Verwendung.** Der Bot endet mit 142.560 Gold. Eine Verbesserung kostet 25 je Stufe, ein Rezept 200.
- **Runs dauern beim Bot 37 bis 64 Sekunden** statt der gewünschten 2 bis 5 Minuten.

Diese drei Punkte sind bewusst nicht geändert, weil sie das Spielgefühl bestimmen.

---

# M7 · Prüfstand und offene Tests

- Rojo 7.8.1 hat die Place-Datei gebaut. Lune 0.11.2 hat die Skripte aus dieser Datei geladen. 38 Prüfungen bestanden, Details in testprotokoll-automatisch.txt. Roblox-Dienste, Spieler und Zahlungsereignisse wurden simuliert.
- 100 Eier, 500 Form-IDs mit eindeutigen Namen, 200 Rezepte, 100 generierte Arenen sowie Boss-, Ei- und Begleitermodelle geprüft. Alle 100 Kämpfe auf Tiefe 1 mit Stufe-10-Begleiter gewonnen.
- Separater Lauf über alle 2.000 Kombinationen aus Ei und Tiefe, davon 1.370 Siege und 630 Niederlagen. Die Testfigur startete mit Donnerhorn auf Stufe 10 und freigeschalteten Tiefen. Das prüft den Ablauf. Eine Messung menschlicher Schwierigkeit oder Spielzeit steht aus.
- Sieben Vergleichspartien in Luau und der übersetzten Browserlogik lieferten 12.271 identische Protokollzeilen. Die ursprünglichen drei Eier sind in diesen Vergleichspartien vertreten.
- Chromium mit simulierter Touch-Eingabe bei 915 × 412 und 390 × 844. Shop öffnen und Waldlicht anlegen, zur letzten Eierseite wechseln, Sammlung und Glut-Kampf öffnen. Bewegung, gleichzeitiger Angriff und Ausweichen im gesonderten Touchtest. Keine erfassten Seitenfehler. Die Offline-Vorschau ist eine eigene Browserdarstellung mit lokaler Speicherung.
- Simulierter Marktplatz mit Testpreis und Test-ID im Testcode. Geprüft wurden Preisabruf, aktiver Klick, Abbruch, falsche ID, fehlender Besitz und bestätigter Besitz. Die Pass-IDs im gelieferten Spiel sind 0.

## Noch in Roblox und auf dem Galaxy A55 prüfen

- [ ] In Studio die drei Grundtypen und spätere Eier öffnen. Altäre, Kristallentscheidung und Wiederholung per Touch prüfen.
- [ ] Zwei bis sechs Testspieler in getrennten Arenen. Nach Verlassen des Servers wieder beitreten und Bestand kontrollieren.
- [ ] In einem privaten Testerlebnis mit getrenntem Testdatenspeicher Speichern und Laden prüfen.
- [ ] Auf dem A55 Lesbarkeit, Kamera, FPS und Wärme nach zehn Runden messen. Die Browserwerte sagen nichts über die Roblox-FPS aus.
- [ ] Die Ursprungsrunden waren beim Bot mit 33 bis 58 Sekunden kürzer als das Ziel von zwei bis fünf Minuten. Erst Spielerzeiten messen, dann Werte ändern.
- [ ] Vor dem Freischalten echter Käufe den Ablauf aus Entscheidungen.md mit den eigenen Roblox-Pässen prüfen.
