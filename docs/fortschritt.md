# Entwicklungsfortschritt

[Übersicht](../README.md) · v0.2.0-alpha

| Phase | Stand |
| --- | --- |
| 1 · Grundsystem und Itemkatalog | Fertig als v0.1.0-alpha |
| 2 · Verknüpfte Wissensdatenbank, Themes, Einrichtung | Umgesetzt als v0.2.0-alpha, automatisiert geprüft. [Ingame-Abnahme offen](testbericht.md) |
| 3 · Klassenassistent und Guides | Nicht begonnen |
| 4 · Wirtschaft, Berufe, Charakterverwaltung | Nicht begonnen |
| 5 · Datenaktualisierung, Optimierung, stabile Veröffentlichung | Nicht begonnen |

## Vorbereitung auf Phase 3

**Schon vorhanden**

- Spielstil, Rolle, Spezialisierung und Ziele werden je Charakter gespeichert (`N.char.play`). Sie haben noch keine Wirkung, der Assistent weist darauf hin.
- Queststatus, Voraussetzungen, Questreihen, Farm-Empfehlungen und Dungeonbeute lassen sich über `Store.lua` und `Progress.lua` abfragen.
- Neue Funktionen und Assistentenschritte erscheinen durch ihre Anmeldung automatisch. Die [verbindlichen Regeln](architektur.md#verbindliche-regeln-für-spätere-phasen) gelten für alle weiteren Phasen.

**Vor dem Start klären**

1. Die [offenen Ingame-Prüfungen](testbericht.md#noch-im-spiel-prüfen) durchführen, vor allem Karte, Tooltips und die Rückgabe der Spezialisierung.
2. Talentbaum und Ränge in Forever auslesen und mit der Anzeige vergleichen. Ohne verlässliche Daten bleibt die Planung manuell.
3. Lizenzierte Quellen für Talente, Fähigkeiten und Attributwerte suchen. Classic-Werte eignen sich nur nach Abgleich mit dem Forever-Client.
4. Automatische Talentvergabe bleibt ausgeschlossen, bis technische Machbarkeit und Richtlinienkonformität belegt sind.
