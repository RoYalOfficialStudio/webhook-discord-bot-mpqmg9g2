# M7 · Von der Glut bis Genesis

Grundlage ist der M6-Ordner roy-monster-genesis im Commit afc686f78634903b40011d9ca8799bbb6b1a21ce. M7 ist ein eigenständiger Download. Der ursprüngliche Branch bleibt unverändert.

## Fortschritt

Die Insel behält die drei Portale. Über „Eier“ erreichst du alle 100 Arten. Nach drei Siegen im vorherigen Ei wird das nächste frei. Siege auf einer höheren Tiefe erhöhen die Belohnung. Es gibt 20 Tiefen pro Ei. Die Auswahl lädt drei Eier je Seite. Mit +5 springst du fünf Seiten vor. Die Sammlung zeigt die zugehörigen 15 Formen, auf der letzten Seite fünf. Die Schmiede öffnet nach dem ersten Frost-Sieg.

| Körper | Zerstörte Kristalle | Herz |
| --- | --- | --- |
| Flügel | 0 oder auf Tiefe 1 auch 1 | Vital |
| Flügel | 2 | Sturm |
| Panzer | 0 oder 1 | Vital |
| Panzer | 2 | Sturm |
| Flügel | genau 1 ab Tiefe 2 | Echo |

Mit Flügeln ab Tiefe 2 pausiert die Jagd beim ersten zerstörten Kristall. Wähle „Echoherz behalten“ und besiege den Boss. Das Echoherz heilt 8 Leben nach den Wellen und verdoppelt jeden achten Begleitertreffer. Alle Pfade sind deterministisch. Siehe docs/Bestiarium.csv für die Namen aller 500 Varianten.

Die zusätzlichen 97 Eier variieren die drei vorhandenen Skelett- und Arena-Grundtypen mit Farbpaletten, Kopfschmuck, Szenenparametern, Werten und teils einem zusätzlichen Flächenangriff. Die Formen teilen sich fünf Spielweisen. Die Erweiterung enthält keine 500 individuell modellierten Spezies. Alte Form-IDs bleiben bestehen. Die Speicherung ergänzt fehlende Zähler beim Laden.

## Kosmetik

Die ursprüngliche Form und Waldlicht sind sofort kostenlos. Gletscher gibt es für fünf, Abendrot für 20 entdeckte Formen. Optional sind Jadegold, Königsblau und Supernova als einmalige Pässe vorgesehen. Jede Farbe funktioniert auf allen Begleitern. Aktive Begleiter zeigen ihre Farbe für andere Spieler, die Sammlung zeigt weiterhin die normale Artfarbe. Der Shop zeigt ein Beispiel am aktiven Wesen oder an Funkenflug. Keine Änderungen an Schaden, Gold, Tempo, Ausrüstung, Beute, Eintritten oder Abklingzeiten. Keine käuflichen Eier, Zufallskisten oder Spielwährungen.

Für den Besitzer des Roblox-Erlebnisses
1. Erst privat in Studio prüfen. Lege für die drei Farben je einen Pass für genau dieses Erlebnis im Creator Dashboard unter Monetization → Passes an. Nutze eigene Symbole. Preisvorschlag jeweils 29 Robux, frei wählbar.
2. Trage die drei unterschiedlichen Pass-IDs in ReplicatedStorage → Shared → Shop bzw. src/shared/Shop.luau bei jade, royal und nova ein. Die ausgelieferte 0 schaltet den Kauf aus. Nicht an beiden Orten getrennt ändern. Bei Quelländerungen die Place-Datei neu bauen.
3. Der Client fragt Preis und Verkaufsstatus über GetProductInfoAsync ab. Der Kaufdialog erscheint nur auf aktiven Klick. Der Server prüft den Besitz beim Beitritt und nach einer Kaufmeldung über UserOwnsGamePassAsync. Ein Pass gibt nur die Auswahl der zugehörigen Farbe frei. Bei fehlender Bestätigung wird die Originalfarbe verwendet.
4. Preis, Abbruch, Besitz, Wiederbeitritt und Sichtbarkeit für andere Spieler vor Veröffentlichung prüfen. Keine echten Käufe für einen reinen Funktionstest vornehmen. Die HTML-Demo führt keine Transaktionen aus.

Roblox-Dokumentation
https://create.roblox.com/docs/production/monetization/passes
https://create.roblox.com/docs/reference/engine/classes/MarketplaceService
