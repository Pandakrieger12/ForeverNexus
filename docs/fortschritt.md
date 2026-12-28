# Entwicklungsfortschritt

[Übersicht](../README.md) · v0.1.0-alpha

| Bereich | Ergebnis |
| --- | --- |
| Phase 1 | Alpha implementiert, lokal und auf GitLab automatisiert geprüft. Ingame-Abnahme offen. |
| Grundsystem | Module, Ereignisse, Fehlerprotokoll, Speicherstände, Lokalisierung, optionale Quellenanbieter |
| Oberfläche | Suchfenster, Favoriten, Einstellungen, Minimap, gesperrte Navigation für spätere Bereiche |
| Katalog | [19.483 Einträge und geprüfte Teilbestände](import.md), externe Import- und Build-Werkzeuge |
| Verteilung | [GitHub, GitLab und CurseForge](plattformen.md). Beta-Datei eingereicht. Moderationsentscheidung noch nicht verifiziert. |

## Vor Phase 2

1. [Ingame-Prüfungen](testbericht.md) mit deutschem und englischem Client durchführen. Blockierende Fehler der Alpha zuerst beheben.
2. Bei fehlenden Gegenständen, Konflikten oder falschen Voraussetzungen die konkrete Feldherkunft nachverfolgen. Nachweise für abweichende Server-Hotfixes separat sammeln.
3. CPU, RAM und ersten Datenladevorgang im Client messen und daraus belastbare Budgets ableiten.

## Empfehlungen für Phase 2

Quellenverweise zuerst um dokumentierte Quest-, NPC- und Objektinformationen ergänzen. Danach Karten-IDs, Stockwerke und Koordinaten direkt in Forever verifizieren. Wegpunkte und Integrationen mit TomTom, Questie und Polestar jeweils separat auf tatsächliche Forever-Schnittstellen prüfen. Die bestehende Detailansicht soll auch bei fehlenden Kartenpaketen funktionieren.

Die weiteren Phasen bleiben eigenständige Aufträge. Phase 3 umfasst Assistent und Guides, Phase 4 Wirtschaft, Berufe und Charakterverwaltung, Phase 5 Datenaktualisierung, Optimierung und Veröffentlichung.
