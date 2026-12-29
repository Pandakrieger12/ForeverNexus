# Entwicklungsfortschritt

[Übersicht](../README.md) · v0.6.0-alpha

| Phase | Stand |
| --- | --- |
| 1 · Grundsystem und Itemkatalog | Fertig als v0.1.0-alpha |
| 2 · Verknüpfte Wissensdatenbank, Themes, Einrichtung | Fertig als v0.2.0-alpha |
| 3 · Spielassistent, Talente, Ausrüstung, Guides | Fertig als v0.3.0-alpha |
| 4 · Wirtschaft, Berufe, Charakterverwaltung | Fertig als v0.4.0-alpha |
| 5 · Datenaktualisierung, Optimierung, Veröffentlichung | Fertig als v0.5.0-alpha |
| 6 · Qualitätsprüfung, Fehlerbehebung, Überarbeitung | Technische Prüfung fertig als v0.6.0-alpha. **Abnahme im Spiel offen**, [Prüfliste](testplan-phase6.md) liegt bereit |

## Umfang der Phase 6

| Bereich | Umgesetzt | Offen |
| --- | --- | --- |
| Projektprüfung | Alle Quelldateien, API-Abgleich mit Build 71619, Migration. [29 Fehler behoben](fehlerliste.md) | Verhalten im laufenden Client |
| Empfehlungen | Erreichbare Quellen, unbekannte Werte, Rollen, PvP, Fraktionen | Dein Eindruck auf echten Charakteren |
| Oberfläche | Überlappungen, gekürzte Texte, Menüs, Auflösungen | Gestaltungswünsche nach deinen Rückmeldungen |
| Leistung | Längste Pause etwa halbiert. [Vergleich](leistung.md) | Messung im Spiel |
| Tests | 47 simulierte Sitzungen, 34 Python-Tests | [Prüfliste](testplan-phase6.md) |
| Veröffentlichung | Beta über CurseForge. [Plattformen](plattformen.md) | Keine stabile Version vor der Abnahme |

## Umfang der Phase 5

| Bereich | Umgesetzt | Bewusst offen |
| --- | --- | --- |
| Datenaktualisierung | Download mit Lizenzprüfung, Vergleich, Konflikte, Schutzregeln, Versionen, Rückweg, CI-Auftrag. [Ablauf](import.md) | Übernahme bleibt eine bewusste Entscheidung. Der Zeitplan ist auf GitLab noch anzulegen |
| Datenqualität | Bossfähigkeiten, Zugangsregeln, Laufzeiten, Gold je Leiche, Kürschnern, Entzaubern, Effekte, Lehrgebühren, Rabatte. [Statistik](datenbestand.md) | Bosstaktiken und Angaben ohne geprüfte Quelle |
| Empfehlungen | Bewertung nach Stufe und Zweck, geschätzte Effekte, Begründungen, Alternativen zum Build, belegte Goldtipps | Simulationen unter Stufe 60 gibt es nicht |
| Performance | Abschnittsweises Laden, Kartenspeicher, Messung je Funktion. [Bericht](leistung.md) | Messung im Spiel |
| Kompatibilität | Questie neu, TradeSkillMaster auf Wunsch. [Übersicht](kompatibilitaet.md) | Zusammenspiel im laufenden Client |
| Diagnose | Fehlernotizen, Bericht, Ressourcen, einzelnes Zurücksetzen | Automatisches Senden ist nicht vorgesehen |
| Veröffentlichung | Paketprüfung, Suche nach Zugangsdaten, Changelog, Tags. [Plattformen](plattformen.md) | Keine stabile Version vor der Abnahme |

## Als Nächstes

Die Prüfliste im Spiel durchgehen, beginnend mit Priorität 1. Danach folgen Korrekturen und größere Gestaltungsentscheidungen. Version 1.0 erscheint erst nach bestandener Abnahme.
