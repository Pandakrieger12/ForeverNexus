# Fehlerliste zu v0.6.0-alpha

[Übersicht](../README.md) · 29.12.2026

Ergebnis der Projektprüfung in Phase 6. Gefunden durch Codeprüfung, nachgestellte Störungen und Vorschauen, **nicht im Spiel**. Fast alle Korrekturen sichert ein Test ab, Leistung und Bezeichnungen sind gemessen oder durchgesehen.

## Behoben

### Empfehlungen und Daten

| Nr. | Fehler | Jetzt |
| --- | --- | --- |
| 1 | Belohnungen aus Raid- und Dungeonquests galten als leicht erreichbare Quests | Vorquests und benötigte Gegenstände werden mitgeprüft, der Ort steht dabei |
| 2 | Ein angelegter Gegenstand ohne bekannte Werte zählte als wertlos, fast alles galt als Verbesserung | „unbekannt“ statt 0 %, kein Gewinn, kein Vorschlag im Assistenten |
| 3 | Ein getragener Ring oder Schmuck wurde für den anderen Platz als Gewinn angeboten | Kein Gewinn bei bereits getragenen Gegenständen |
| 4 | Jäger bekamen auch andere Distanzwaffen als Bögen und Schusswaffen vorgeschlagen | Nur Bögen, Armbrüste und Schusswaffen |
| 5 | Starke Rufgegenstände und Listenfunde erschienen auch ohne Raids | Ab Gegenstandsstufe 66 nur mit Raids |
| 6 | Gegenstände mit fehlerhafter Mindeststufe wurden zu früh angeboten | Passen Stufe und Stärke nicht zusammen, gilt „Später“ |
| 7 | Die genannte Quelle war manchmal nur der Gegenfraktion zugänglich | Eigene Fraktion und bestätigte Angaben zuerst, sonst gekennzeichnet |
| 8 | Eine nur angenommene Vorquest zählte als erledigt | Erst die abgegebene Quest zählt |
| 9 | Rezepte eines verlernten Berufs galten als bekannt | Der aktuelle Beruf entscheidet |
| 10 | Ohne Berufsdaten vom Spiel kam der Hinweis, ein Beruf fehle | Kein Hinweis ohne Daten |
| 11 | Der Assistent nannte Charaktere, die nichts schicken können | Nur erreichbare Charaktere |

### Zuverlässigkeit

| Nr. | Fehler | Jetzt |
| --- | --- | --- |
| 12 | Nach einem Fehler blieb „Wird berechnet“ für immer stehen | Hinweis auf den Fehler, neuer Versuch nach einer Änderung |
| 13 | Wartete eine zweite Seite auf dieselbe Berechnung, wurde sie nicht aktualisiert | Beide Seiten werden aktualisiert |
| 14 | Ein eigener Preis konnte beim falschen Gegenstand landen, Tippen wurde unterbrochen | Eingabe gehört fest zum Gegenstand, Text und Cursor bleiben |
| 15 | Taschen wurden nicht gelesen, wenn die Reagenzientasche keine Antwort gab | Übrige Taschen zählen trotzdem |
| 16 | Gleich große Ergebnisseiten im Auktionshaus überschrieben sich | Jede Seite wird übernommen |
| 17 | Vom Spiel geschützte oder unerwartete Rückgabewerte konnten Lua-Fehler auslösen | Alle Rückgaben werden geprüft und sonst als unbekannt behandelt |
| 18 | Unsinnig große Antworten konnten das Spiel blockieren | Obergrenzen für Taschenplätze und Post |
| 19 | Beschädigte gespeicherte Einträge erreichten die Anzeige | Favoriten, Rezepte, Wunschliste und Fehlernotizen werden beim Laden bereinigt |
| 20 | Kartenpunkte blieben leer, wenn die Karte zuerst im Kampf geöffnet wurde | Leere Ergebnisse werden nicht gemerkt |
| 21 | Fehlte ein Datenpaket, brach die Suche ab | Sie läuft weiter und nennt sich unvollständig |

### Bedienung und Anzeige

| Nr. | Fehler | Jetzt |
| --- | --- | --- |
| 22 | Menüs ließen sich nicht mit einem zweiten Klick oder daneben schließen | Beides geht |
| 23 | Lange Namen waren abgeschnitten, vor allem im Talentplan | Zweite Zeile |
| 24 | Feste Schaltflächen schnitten ihren Text bei Schriftgröße 16 ab | Kleinere Schrift, wenn der Platz fehlt |
| 25 | Ein Sprung zu einem Charakter behielt den alten Suchtext | Suche wird geleert |
| 26 | „Zurücksetzen“ erfasste Wirtschaft, Ausrüstung und Karte nicht. Rückfragen blieben beim Tabwechsel stehen | Beides vollständig |
| 27 | Einige Bezeichnungen waren unklar | Umformuliert, zum Beispiel „Chance bei Treffer“ und „Erreichbare Charaktere“ |

### Leistung

| Nr. | Fehler | Jetzt |
| --- | --- | --- |
| 28 | Der Suchbeginn hielt das Spiel rund 20 ms an | Rund 9 ms, Listen und Datenabschnitte öffnen in kleineren Schritten |
| 29 | Die Leistungsmessung nutzte ein falsches Speicherformat und maß dadurch weniger als gedacht | Messung berichtigt und erweitert. |

## Verbleibend

| Thema | Auswirkung | Nächster Schritt |
| --- | --- | --- |
| **Keine Prüfung im Spiel** | Darstellung, Sperren und echte Antworten des Clients sind unbelegt | [Prüfliste](testplan-phase6.md), nur mit deinem Client möglich |
| Kaum bewertbare Gegenstände unter etwa Stufe 15 | Der Plan zeigt dort wenig | Werte einfacher Gegenstände brauchen eine freie Quelle |
| Rund ein Drittel der Gegenstände ohne Quelle | „Quelle unbekannt“ | Künftige Datenupdates |
| Einige Belohnungen hängen an Gegenständen ohne bekannte Herkunft, etwa in Zul'Gurub | Vorsichtshalber als Raid eingeordnet, kann im Einzelfall falsch sein | Rückmeldung mit Questname |
| Viele Questbelohnungen und Händler stammen aus Referenzdaten | Als „Referenz, unbestätigt“ gekennzeichnet | Beobachtungen aus Forever |
| Nach einer Suche in allen Daten belegt das Add-on rund 48 MB | Unverändert zu v0.5.0 | Im Spiel messen, dann über weitere Aufteilung entscheiden |
| Einmalig rund 9 ms beim Suchen | Unter einem Bild bei 60 Bildern pro Sekunde | Im Spiel messen |
| Sehr lange Unterzeilen in Listen werden bei Schriftgröße 16 gekürzt | Voller Text beim Zeigen und in den Details | Gestaltungsfrage, wartet auf Rückmeldung |
| GitHub Actions gesperrt | Prüfung läuft über GitLab | Support-Ticket #5226497 |
| Zeitplan für Datenupdates fehlt auf GitLab | Update nur von Hand, der CI-Auftrag lief dort noch nie. Lokal lief er vollständig durch | Unter Build · Pipeline schedules anlegen |

Fachliche Grenzen der Schätzungen beschreibt der [Testbericht](testbericht.md#bekannte-einschränkungen).
