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
