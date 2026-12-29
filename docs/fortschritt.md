# Entwicklungsfortschritt

[Übersicht](../README.md) · v0.4.0-alpha

| Phase | Stand |
| --- | --- |
| 1 · Grundsystem und Itemkatalog | Fertig als v0.1.0-alpha |
| 2 · Verknüpfte Wissensdatenbank, Themes, Einrichtung | Fertig als v0.2.0-alpha |
| 3 · Spielassistent, Talente, Ausrüstung, Guides | Fertig als v0.3.0-alpha |
| 4 · Wirtschaft, Berufe, Charakterverwaltung | Umgesetzt als v0.4.0-alpha, automatisiert geprüft. [Ingame-Abnahme offen](testbericht.md) |
| 5 · Datenaktualisierung, Optimierung, stabile Veröffentlichung | Nicht begonnen |

## Umfang der Phase 4

| Bereich | Umgesetzt | Bewusst offen |
| --- | --- | --- |
| Berufe | Fertigkeitsroute bis zum gewählten Ziel, Auftragsliste mit Zwischenprodukten, Bedarf abzüglich Bestand, lernbare Rezepte, Berufskombinationen je Klasse | Chancen auf Fertigkeitspunkte sind geschätzt. Lücken in den Daten nennt die Route |
| Sammeln | Zonen für Kräuter und Erze, Rundweg über bekannte Positionen, Wegpunkte einzeln per Klick | Kürschnern und Angeln, dafür fehlen Positionen |
| Einkauf | Einkaufsliste nach Händler, Auktionshaus, Sammeln und Beute, Übergabe an Auctionator per Klick, Text zum Kopieren | Automatisches Suchen oder Kaufen |
| Wirtschaft | Preise mit Quelle und Alter, eigene Preise, Kosten, Gewinn, Verkaufshilfe, Goldfarmen | Anzahlung, Verkaufswahrscheinlichkeit, Preisverlauf |
| Charaktere | Gold mit Wochenvergleich, Stufe, Berufe, Rezepte, Ausrüstung, Taschen, Bank, Accountbank, Post, gemeinsame Suche, Löschen | Gildenbank |
| Assistent | Aufträge, Einkauf, Material bei anderen Charakteren, ablaufende Post, volle Taschen, Rezepte für andere Charaktere, lohnende Herstellung | – |

## Vorbereitung auf Phase 5

Phase 5 beginnt erst nach einem ausdrücklichen Auftrag. Bis dahin gelten die [verbindlichen Regeln](architektur.md#verbindliche-regeln-für-spätere-phasen).

1. Die [offenen Ingame-Prüfungen](testbericht.md#noch-im-spiel-prüfen) durchführen, zuerst Bank, Post, Auktionshaus und Auctionator.
2. Import mit neueren Datenständen wiederholen und Lehrerrezepte ergänzen.
3. Speicher, Ladezeit und Leerlauf im echten Client messen, danach Grenzwerte festlegen.
4. Eine stabile Version erst nach bestandener Abnahme kennzeichnen.
