# Prüfliste für die Abnahme im Spiel

[Übersicht](../README.md) · 29.12.2026 · Gilt für v0.6.0-alpha

**Noch kein Punkt dieses Plans ist im Spiel geprüft.** Bisher gibt es zwei Nachweisarten, die dritte trägst du ein:

| Kürzel | Bedeutung |
| --- | --- |
| **A** | Automatisch geprüft: Daten, Paketaufbau, Übersetzungen, Rechenregeln. Das Ergebnis gilt unabhängig vom Spiel. |
| **S** | Simuliert: Das Add-on lief in einem nachgebildeten Client. Logik und Aufrufe stimmen, das Verhalten des echten Clients ist offen. |
| **–** | Nur im Spiel prüfbar, bisher nicht geprüft. |
| **Spiel** | Im Spiel bestätigt. Trägst du beim Testen ein. |

## Vorgehen

1. Vor dem ersten Start die Ordner `WTF/Account/<Konto>/SavedVariables` und die Add-on-Ordner sichern.
2. In der Add-on-Liste nur Forever Nexus aktivieren. Fremde Add-ons kommen erst in Abschnitt 12 hinzu.
3. Einstellungen · Hilfe öffnen. Client 1.60.1, Interface 16001 und Datenbankversion notieren.
4. Ergebnis je Zeile eintragen: **ok**, **Fehler** oder **eingeschränkt**. Bei Fehlern den Diagnosebericht kopieren und als [Issue](https://github.com/Pandakrieger12/ForeverNexus/issues) mit der Nummer der Zeile melden.
5. Nach einem Spielpatch die Zeilen mit **S** oder **–** wiederholen.

## Reihenfolge nach Wichtigkeit

| Priorität | Zeilen | Warum | Dauer etwa |
| --- | --- | --- | ---: |
| **1 · Zuerst** | 1.1, 1.3, 1.8, 5.1, 5.4, 11.1, 13.1, 13.2 | Startet das Add-on, bleiben Daten erhalten, sperrt das Spiel etwas? Ein Fehler hier blockiert alles Weitere | 30 min |
| **2 · Kernfunktionen** | 2.1, 2.2, 3.1, 3.8, 4.1, 6.1, 6.4, 7.1, 7.8, 9.1, 10.1, 11.2, 14.1 | Diese Zeilen treffen die größten Annahmen über Antworten des Clients | 90 min |
| **3 · Datenqualität** | 3.2 bis 3.4, 4.2, 4.5, 5.2, 7.3, 7.5, 9.2, 10.4 | Stichproben, ob Angaben in Forever stimmen | nebenbei beim Spielen |
| **4 · Zusammenspiel** | 12.1 bis 12.8, 13.4, 13.6 | Nur mit installierten Add-ons | 45 min |
| **5 · Rest** | alle übrigen | Randfälle und persönliche Eindrücke | nebenbei |

Die Zeiten sind grobe Schätzungen.

Hilfreich sind drei Charaktere: einer unter Stufe 20, einer um Stufe 40 mit Beruf und einer auf Stufe 60, dazu einer der Gegenfraktion.

## 1 · Installation und Updates

| Nr. | Handlung | Erwartet | Bisher | Ergebnis |
| --- | --- | --- | :-: | --- |
| 1.1 | ZIP entpacken, alle fünf Ordner aktivieren, anmelden | Keine Fehlermeldung, der Einrichtungsassistent öffnet sich nach etwa zwei Sekunden | S | |
| 1.2 | Über die CurseForge-App mit Kanal Beta installieren | Fünf Ordner in `Interface/AddOns`, Version 0.6.0-alpha | – | |
| 1.3 | Mit gespeichertem Stand einer früheren Version aktualisieren | Einstellungen, Favoriten, Wunschliste, Builds und Bestände bleiben. Die Neuerungen erscheinen einmal | S | |
| 1.4 | Nach dem Update `/fn charaktere` öffnen | Der Charakter steht mit Vor- und Nachname da, nicht doppelt. Alte Bestände sind noch da | S | |
| 1.5 | Einen Datenordner in der Add-on-Liste ausschalten, zugehörige Seite öffnen | Verständlicher Hinweis, keine Lua-Fehler, übrige Seiten arbeiten | S | |
| 1.6 | Einen Datenordner aus v0.5.0 dazwischenmischen | Hinweis auf eine andere Version. Einstellungen · Hilfe zeigt sie | S | |
| 1.7 | `/reload`, Abmelden, Spiel neu starten | Alle Einstellungen bleiben | S | |
| 1.8 | Während eines Kampfes anmelden oder neu laden | Kein Fenster im Kampf, keine blockierte Aktion | S | |

## 2 · Einrichtung und Themes

| Nr. | Handlung | Erwartet | Bisher | Ergebnis |
| --- | --- | --- | :-: | --- |
| 2.1 | Alle fünf Themes nacheinander wählen | Rahmen, Pergament und Schriften passen zum Stil. Kein Text verschwindet im Hintergrund | S | |
| 2.2 | Schriftgröße 10 und 16, Skalierung 65 % und 150 % | Kein Text ragt aus Schaltflächen, alles bleibt erreichbar | S | |
| 2.3 | UI-Skalierung des Spiels ändern, Fenster an den Rand ziehen | Fenster bleibt im Bild, „Fenster zentrieren“ holt es zurück | – | |
| 2.4 | Schnelleinrichtung und vollständige Einrichtung auf neuen Profilen | Zwei Klicks bzw. alle Schritte, danach kein erneutes Öffnen | S | |
| 2.5 | Client auf Deutsch und auf Englisch starten | Texte in der Clientsprache, Umlaute richtig | S | |
| 2.6 | Eigene Einstellungen für einen Charakter anlegen, von einem anderen kopieren | Änderungen betreffen nur den gewählten Charakter | S | |
| 2.7 | Einzelne Funktionen ausschalten | Seite, Tooltip und Kartenpunkte verschwinden, nach dem Einschalten sind die Daten wieder da | S | |
| 2.9 | Menü öffnen, denselben Knopf erneut oder daneben klicken | Menü schließt sich | S | |
| 2.10 | Talentplan mit langen Talentnamen ansehen | Namen laufen in die zweite Zeile, Symbole passen dazu | S | |
| 2.8 | Neuerungen über Einstellungen · Hilfe öffnen, Anzeige auf „Nicht zeigen“ stellen | Text lesbar, Einstellung wirkt | S | |

## 3 · Item-Datenbank

| Nr. | Handlung | Erwartet | Bisher | Ergebnis |
| --- | --- | --- | :-: | --- |
| 3.1 | `/fn Donnerzorn`, `/fn Thunderfury`, `/fn 19019` | Derselbe Gegenstand, die erste Suche ohne spürbares Stocken | S | |
| 3.2 | Zehn getragene oder mitgeführte Gegenstände mit dem Tooltip des Spiels vergleichen | Name, Stufe, Gegenstandsstufe, Werte und Preis stimmen | A | |
| 3.3 | Fünf Händler aufsuchen und Preise vergleichen, einmal mit freundlichem Ruf | Preis stimmt. Mit Rufrabatt zeigt das Spiel den kleineren Wert | A | |
| 3.4 | Einen Beutegegner mehrfach töten | Gegenstände passen zur Liste, Quote grob plausibel | A | |
| 3.5 | Filter Qualität, Platz, Stufe und Quelle kombinieren, zurücksetzen | Treffer erfüllen alle Filter | S | |
| 3.6 | Gegenstand mit Sondereffekt öffnen | Effekttext vorhanden und zum Spiel passend | A | |
| 3.7 | Gegenstand mit Entzauberungsangabe selbst entzaubern | Material passt. Mengen sind Referenzwerte und können abweichen | A | |
| 3.8 | Tooltips an Taschen, Händler, Auktionshaus und Chatlink ansehen | Eine Zusatzzeile, keine Verdopplung, kein Fehler | S | |
| 3.9 | Vergleich mit Ringen, Schmuck und Zweihandwaffe | Der richtige getragene Gegenstand wird verglichen | S | |

## 4 · NPCs und Quests

| Nr. | Handlung | Erwartet | Bisher | Ergebnis |
| --- | --- | --- | :-: | --- |
| 4.1 | Eine Quest vor Annahme, im Log, abgabebereit und nach Abgabe öffnen | Status stimmt jedes Mal | S | |
| 4.2 | Eine Questreihe mit bekannter Reihenfolge vergleichen | Vor- und Folgequests stimmen | A | |
| 4.3 | Quest mit gesperrter Vorbedingung | Der Grund wird genannt | S | |
| 4.4 | Wiederholbare Quest zweimal abgeben | Kein dauerhaftes „erledigt“, falls das Spiel sie wieder anbietet | – | |
| 4.5 | Zwei Dungeonbosse beobachten | Gelistete Fähigkeiten kommen vor. „Referenz“ kann abweichen, Unterbrechbarkeit notieren | A | |
| 4.6 | Zugangsregel eines Dungeons prüfen, etwa Schlüssel | Regel stimmt | A | |
| 4.7 | Gold je Leiche und Kürschnerbeute an zehn Gegnern vergleichen | Größenordnung passt | A | |

## 5 · Kartenintegration

| Nr. | Handlung | Erwartet | Bisher | Ergebnis |
| --- | --- | --- | :-: | --- |
| 5.1 | Weltkarte öffnen, alle Ebenen einschalten, Zonen wechseln | Punkte erscheinen, keine Meldung über blockierte Aktionen | S | |
| 5.2 | Fünf Händler und zwei Dungeoneingänge auf der Karte ansteuern | Der Punkt liegt höchstens wenige Schritte daneben | A | |
| 5.3 | Punkt anklicken, Umschalt-Klick | Detailseite, Wegpunkt | S | |
| 5.4 | Karte im Kampf öffnen und schließen | Keine Fehlermeldung | S | |
| 5.5 | Wegpunkt in Hauptstadt, Höhle und Dungeon | Sinnvoller Ort oder Hinweis, dass die Karte keinen Wegpunkt annimmt | – | |

## 6 · Talente und Builds

| Nr. | Handlung | Erwartet | Bisher | Ergebnis |
| --- | --- | --- | :-: | --- |
| 6.1 | Talentseite neben das Talentfenster des Spiels legen | Bäume, Ränge, Verbindungen und freie Punkte sind gleich | S | |
| 6.2 | Einen Punkt vergeben | Seite aktualisiert sich, das nächste Talent passt | S | |
| 6.3 | Talente zurücksetzen | Keine alten Punkte, Erkennung sagt „unklar“ | S | |
| 6.4 | Erkannte Spezialisierung und Rolle auf drei Charakteren prüfen | Erkennung stimmt oder zeigt Unsicherheit | S | |
| 6.5 | Gründe unter dem Build und „Weitere passende Builds“ lesen | Aussagen treffen auf den Charakter zu | S | |
| 6.6 | Eigenen Build anlegen, exportieren, Text mit Strg+C kopieren, importieren | Derselbe Build | S | |
| 6.7 | Fähigkeiten beim Klassenlehrer mit der Seite vergleichen | Stufen und Preise stimmen | A | |
| 6.8 | Prüfen, dass nie ein Punkt von selbst vergeben wird | Das Add-on bietet keine solche Funktion | A | |

## 7 · Ausrüstungsempfehlungen

| Nr. | Handlung | Erwartet | Bisher | Ergebnis |
| --- | --- | --- | :-: | --- |
| 7.1 | Ausrüstungsseite auf Stufe unter 20, um 40 und auf 60 öffnen | Vorschläge sind tragbar und erreichbar, der Plan ist nach wenigen Sekunden fertig | S | |
| 7.2 | Zweck zwischen Stufenaufstieg, Dungeons, Raids und PvP wechseln | Reihenfolge ändert sich nachvollziehbar, PvP bevorzugt Ausdauer | S | |
| 7.3 | Begründung unter einer Verbesserung mit dem Tooltip vergleichen | Unterschiede der Werte stimmen | A | |
| 7.4 | Wertung bei einem Gegenstand mit Zufallswerten | Die tatsächlichen Werte des Clients zählen | S | |
| 7.5 | Quelle von drei Vorschlägen aufsuchen | Gegenstand dort erhältlich | A | |
| 7.6 | Einhand mit Schildhand gegen Zweihandwaffe | Beide Hände werden zusammen verglichen | S | |
| 7.8 | Einen grünen oder besseren Gegenstand tragen, bei dem „keine Werte bekannt“ steht | „unbekannt“ statt Prozent, kein versprochener Gewinn | S | |
| 7.9 | Belohnung einer Raid- oder Dungeonquest in den Vorschlägen öffnen | Der Ort steht in der Quelle | S | |
| 7.7 | Persönlicher Eindruck: Ist der beste Vorschlag unter Stufe 60 sinnvoll? | Rückmeldung mit Klasse, Stufe und Gegenstand | – | |

## 8 · Guides und Assistent

| Nr. | Handlung | Erwartet | Bisher | Ergebnis |
| --- | --- | --- | :-: | --- |
| 8.1 | Startseite auf allen Charakteren öffnen | Sinnvolle nächste Schritte mit Grund, jeder Eintrag führt weiter | S | |
| 8.2 | Eintrag ausblenden, Stufe aufsteigen | Eintrag kommt wieder | S | |
| 8.3 | Ziele ändern | Reihenfolge ändert sich | S | |
| 8.4 | Klassen-, Rollen- und Levelguides lesen | Angaben zu Stufe, Zonen und Fähigkeiten passen | A | |
| 8.5 | Goldguide auf zwei Stufen | Gegner sind erreichbar, Werte nennen Münzen und Belegstärke | S | |

## 9 · Berufe

| Nr. | Handlung | Erwartet | Bisher | Ergebnis |
| --- | --- | --- | :-: | --- |
| 9.1 | Berufsfenster öffnen, danach die Berufsseite | Gelernte Rezepte sind erkannt | S | |
| 9.2 | Route eines Berufs mit dem Lehrer vergleichen | Rezepte dort lernbar, Fertigkeit und Gebühr stimmen | A | |
| 9.3 | Zehn Herstellungen beobachten | Farben und Fertigkeitspunkte liegen in der Größenordnung der Schätzung | – | |
| 9.4 | Auftrag anlegen, Materialien in Taschen und Bank verteilen | Bedarf zieht den Bestand richtig ab | S | |
| 9.5 | Sammelroute starten und fünf Punkte ablaufen | Vorkommen dort vorhanden, nächster Punkt per Klick | A | |
| 9.7 | Einen Beruf verlernen | Dessen Rezepte gelten nicht mehr als bekannt | S | |
| 9.6 | Kampf während der Berufsseite | Seite pausiert ohne Fehler | S | |

## 10 · Wirtschaft

| Nr. | Handlung | Erwartet | Bisher | Ergebnis |
| --- | --- | --- | :-: | --- |
| 10.1 | Im Auktionshaus selbst suchen, danach die Preise ansehen | Niedrigster Stückpreis übernommen, Quelle „Eigene Suchen“ | S | |
| 10.2 | In einem neutralen Auktionshaus suchen | Nichts wird übernommen | S | |
| 10.3 | Eigenen Preis eintragen und löschen | Er hat Vorrang, danach gilt wieder die alte Quelle | S | |
| 10.7 | Eigenen Preis tippen, während Taschen sich ändern | Eingabe bleibt erhalten, der Preis gehört zum richtigen Gegenstand | S | |
| 10.4 | Gewinn einer Herstellung nachrechnen | Material, 5 % Gebühr und Menge stimmen. Ohne Preis kein Gewinn | A | |
| 10.5 | Verkaufsliste mit den Taschen vergleichen | Keine gebundenen oder benötigten Gegenstände als Marktware | S | |
| 10.6 | Einen Dungeonlauf mit dem Wert je Stunde vergleichen | Größenordnung plausibel | – | |

## 11 · Charakterverwaltung

| Nr. | Handlung | Erwartet | Bisher | Ergebnis |
| --- | --- | --- | :-: | --- |
| 11.1 | Bank, Accountbank und Post öffnen, schließen, neu anmelden | Mengen stimmen und bleiben gespeichert | S | |
| 11.2 | Zweiten Charakter anmelden | Beide stehen in der Übersicht mit vollem Namen, die Suche findet Gegenstände bei beiden | S | |
| 11.3 | Charakter mit anderem Regelwerk, etwa PvP oder Hardcore | Bestände und Preise werden getrennt | S | |
| 11.4 | Charakter der Gegenfraktion | Bestand sichtbar, aber nicht als erreichbar gezählt | S | |
| 11.5 | Charakter löschen | Rückfrage, danach verschwunden | S | |

## 12 · Add-on-Kompatibilität

Jedes Add-on einzeln zuschalten, neu laden, Einstellungen · Add-ons ansehen. Danach alle gemeinsam.

| Nr. | Add-on | Erwartet | Bisher | Ergebnis |
| --- | --- | --- | :-: | --- |
| 12.1 | TomTom | Pfeil zeigt zum Wegpunkt | S | |
| 12.2 | Polestar | Navigation startet | S | |
| 12.3 | Auctionator | Nach einem Scan stimmen Preis und Alter, die Einkaufsliste kommt an | S | |
| 12.4 | Questie | „In Questie hervorheben“ wirkt bei einer aktiven Quest. Doppelte Punkte nur bei eingeschalteter Questebene | S | |
| 12.5 | TradeSkillMaster | Standardmäßig aus. Nach dem Einschalten stimmt der Preis, sonst melden | S | |
| 12.6 | AtlasLoot, Bagnon | Beide arbeiten unverändert, Tooltips bleiben lesbar | – | |
| 12.7 | DBM oder BigWigs, Details, BugSack | Keine Fehler, keine blockierten Aktionen | – | |
| 12.8 | Ein Add-on mitten in der Sitzung ausschalten und neu laden | Forever Nexus nutzt den Ersatzweg | S | |

## 13 · Performance

| Nr. | Handlung | Erwartet | Bisher | Ergebnis |
| --- | --- | --- | :-: | --- |
| 13.1 | Einstellungen · Hilfe · „Speicher ablesen“ direkt nach dem Anmelden | Nur der Kern ist geladen, wenige MB | S | |
| 13.2 | Fenster zum ersten Mal öffnen | Kein deutliches Stocken | S | |
| 13.3 | Erste Suche, danach zweite Suche | Die zweite ist sofort da | S | |
| 13.4 | „Eigene Funktionen messen“ einschalten, zehn Minuten spielen | Längster Einzelwert notieren, Ziel unter 10 ms | S | |
| 13.5 | Fenster geschlossen, fünf Minuten im Kampf | Keine messbare Arbeit außer Ereignissen | S | |
| 13.6 | Volle Taschen, 40er-Gruppe, Hauptstadt | Bildrate mit und ohne Add-on gleich | – | |

## 14 · Hilfe und Diagnose

| Nr. | Handlung | Erwartet | Bisher | Ergebnis |
| --- | --- | --- | :-: | --- |
| 14.1 | Bericht erstellen, Feld anklicken, Strg+C, in einen Editor einfügen | Vollständiger Text mit Zeilenumbrüchen | S | |
| 14.2 | Bericht lesen | Kein Charaktername, kein Realm, kein Ordner | S | |
| 14.3 | Einzelne Funktion zurücksetzen | Zwei Klicks, nur diese Funktion hat Standardwerte, Daten bleiben | S | |
| 14.4 | Adresse der Fehlerseite kopieren | Seite öffnet sich im Browser | – | |

## Abnahme

Eine Version darf erst als stabil gelten, wenn alle Zeilen der Abschnitte 1, 2, 5, 11 und 13 **ok** sind, kein Fehler mit Datenverlust oder blockierter Aktion offen ist und die übrigen Abweichungen als bekannte Grenze dokumentiert sind. Größere Änderungen an der Gestaltung folgen aus deinen Rückmeldungen.
