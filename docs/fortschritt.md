# Entwicklungsfortschritt

[Übersicht](../README.md) · v0.3.0-alpha

| Phase | Stand |
| --- | --- |
| 1 · Grundsystem und Itemkatalog | Fertig als v0.1.0-alpha |
| 2 · Verknüpfte Wissensdatenbank, Themes, Einrichtung | Fertig als v0.2.0-alpha |
| 3 · Spielassistent, Talente, Ausrüstung, Guides | Umgesetzt als v0.3.0-alpha, automatisiert geprüft. [Ingame-Abnahme offen](testbericht.md) |
| 4 · Wirtschaft, Berufe, Charakterverwaltung | Nicht begonnen |
| 5 · Datenaktualisierung, Optimierung, stabile Veröffentlichung | Nicht begonnen |

## Umfang der Phase 3

| Bereich | Umgesetzt | Bewusst offen |
| --- | --- | --- |
| Talente und Builds | Erkennung von Klasse, Stufe, Punkten, Richtung und Rolle mit Sicherheitsangabe, manuelle Wahl, nächstes Talent für jede Stufe, 58 Builds, eigene Builds, Import und Export | Automatische Vergabe, [Begründung](client-pruefung.md#richtlinien-und-grenzen) |
| Guides | 30 Guides zu Klassen, Rollen, Stufenweg, Dungeons, Raids, Berufen und Gold, dazu Prioritäten und Gewichte je Build | Bosstaktiken, dafür fehlt eine geprüfte Quelle |
| Ausrüstung | Bewertung, Vergleich, beste Gegenstände je Platz und Stufe, Alternativen, Verzauberungen, Vergleichsset, Wunschliste | Sondereffekte, eigene Gewichte unter Stufe 60 |
| Assistent | Geordnete Empfehlungen mit Grund, fehlende Vorquests, passende Zonen, Dungeons und Quests, Ziele, Fortschritt | Preise und Aufträge anderer Charaktere |

## Vorbereitung auf Phase 4

**Schon vorhanden**

- `A.source` nimmt weitere Empfehlungen auf, `N.job` verteilt Rechenarbeit, `U.views` und `U.pages` ergänzen Seiten. Die Module `economy` und `characters` sind als geplant angemeldet.
- Rezepte mit Materialien, gelernte Rezepte, Fertigkeitswerte, Händlerpreise und die optionale Auctionator-Anbindung.
- Die [verbindlichen Regeln](architektur.md#verbindliche-regeln-für-spätere-phasen) gelten weiter.

**Vor dem Start klären**

1. Die [offenen Ingame-Prüfungen](testbericht.md#noch-im-spiel-prüfen) durchführen, zuerst Talentseite, Werte getragener Gegenstände und Ladezeit.
2. Taschen-, Bank- und Geldbestände im Client prüfen. Eine geschlossene Bank darf keinen gespeicherten Bestand löschen.
3. Preisalter und Markt der Auctionator-Schnittstelle prüfen. Ohne Preis keine Gewinnangabe.
