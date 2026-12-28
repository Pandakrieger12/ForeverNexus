# Architektur

[Zur Übersicht](../README.md) · v0.2.0-alpha · 28.12.2026

## Aufbau

| Datei | Aufgabe |
| --- | --- |
| [Core.lua](../addon/ForeverNexus/Core.lua) | Einstellungen, Migration, Profile, Module, Ereignisse, Fehlerprotokoll |
| [Locale.lua](../addon/ForeverNexus/Locale.lua) | Texte in Deutsch und Englisch, Anmeldung weiterer Sprachen |
| [Store.lua](../addon/ForeverNexus/Store.lua) | Datenpakete laden, Verweise lesen, Suche, Filter, Favoriten, Beute- und Farmauswertung, Questreihen |
| [Character.lua](../addon/ForeverNexus/Character.lua), [Progress.lua](../addon/ForeverNexus/Progress.lua) | Charakterprofil, Queststatus, gelernte Rezepte |
| [Compat.lua](../addon/ForeverNexus/Compat.lua) | Optionale Add-ons erkennen und kapseln |
| [Map.lua](../addon/ForeverNexus/Map.lua) | Wegpunkte und Markierungen auf der Weltkarte |
| [Theme.lua](../addon/ForeverNexus/Theme.lua) | Farben, Schriften, Rahmen |
| [Describe.lua](../addon/ForeverNexus/Describe.lua) | Datensätze in Anzeigeeinträge übersetzen, ohne Frames |
| [Flow.lua](../addon/ForeverNexus/Flow.lua), [Widgets.lua](../addon/ForeverNexus/Widgets.lua) | Wiederverwendbare Bedienelemente und Darstellung der Einträge |
| [Browser.lua](../addon/ForeverNexus/Browser.lua), [Window.lua](../addon/ForeverNexus/Window.lua) | Listen, Filter, Fenster, Navigation, Verlauf |
| [Settings.lua](../addon/ForeverNexus/Settings.lua), [Setup.lua](../addon/ForeverNexus/Setup.lua) | Einstellungen, Einrichtungsassistent, neue Charaktere, Neuerungen |
| [Tooltip.lua](../addon/ForeverNexus/Tooltip.lua), [Main.lua](../addon/ForeverNexus/Main.lua) | Tooltip-Zusatz, Modulliste, Start, Befehle |

**Daten.** Drei Pakete laden erst bei Bedarf über `C_AddOns.LoadAddOn`: `ForeverNexus_Data` mit Gegenständen und Rezepten, `ForeverNexus_World` mit NPCs, Objekten, Dungeons und Zonen, `ForeverNexus_Quests` mit Quests. Beziehungen sind kompakte Zeichenketten wie `n103:3:4`, die erst beim Anzeigen zerlegt werden. Der [Build](../tools/build.py) prüft jeden Verweis und jede Position und berechnet Rückverweise, Folgequests und Zonenlisten.

**Suche.** Vorberechnete Reihenfolgen ersetzen das Sortieren im Spiel. Eine Suche verarbeitet pro Frame höchstens 900 Kandidaten und bricht nach etwa 1,8 ms ab. Eine neue Eingabe ersetzt die laufende Suche. Normalisierte Namen bleiben im Speicher und werden beim Sprachwechsel verworfen.

**Darstellung.** Details, Einstellungen, Assistent und Neuerungen liefern nur Listen von Einträgen. Flow.lua zeichnet sie mit wiederverwendeten Elementen. Neue Ansichten brauchen deshalb keine eigenen Frames.

**Karte.** Das Add-on meldet bei `WorldMapFrame` einen eigenen Datenanbieter an, sobald die Karte erstmals geöffnet wird. Pro Karte gibt es höchstens 350 Markierungen. Wegpunkte gehen an Polestar, TomTom oder die Spielkarte. Der Charakter wird nicht bewegt.

**Hintergrundarbeit.** Bei geschlossenem Fenster laufen keine Zeitgeber. Ereignisfolgen werden zusammengefasst. Tooltips laden keine Datenpakete.

## Verbindliche Regeln für spätere Phasen

- **Theme.** Farben, Schriften und Rahmen nur über `N.theme` und dessen Rollen beziehen. Keine festen Farben in Modulen. Jede Textrolle muss in allen fünf Themes mindestens 4,5:1 Kontrast haben. Ein Test prüft das.
- **Module.** Neue Funktionen mit `N.module(key, {since="0.3.0"})` anmelden und die Texte `mod_<key>` und `mod_<key>_tip` ergänzen. Sie erscheinen dann automatisch in Einstellungen, Assistent und Neuerungen.
- **Assistent.** Neue Schritte mit `D.step(key, since, build)` anmelden. Wer schon eingerichtet hat, sieht nur Schritte, die neuer als seine letzte Einrichtung sind.
- **Einstellungen.** Neue Optionen in `N.defaults()` eintragen. Bestehende Profile erhalten den Standardwert, vorhandene Werte bleiben.
- **Neuerungen.** [data/changelog.json](../data/changelog.json) ist die einzige Quelle. Der Build erzeugt daraus das Fenster im Spiel und `CHANGELOG.md`. `kind` entscheidet: `major` öffnet ein Fenster, `minor` und `bugfix` schreiben nur eine Chatzeile.
- **Sprachen.** Jeder Text braucht Deutsch und Englisch. Weitere Sprachen kommen mit einem Aufruf von `N.locale` hinzu.

## Speicherstände

`ForeverNexusDB` enthält die Kontoeinstellungen, die letzte eingerichtete und gesehene Version und je Charakter optional eigene Einstellungen. `ForeverNexusCharacter` enthält Favoriten, gelernte Rezepte, Spielstil und Ziele. Schema 2 übernimmt Stände aus Schema 1. Neuere Schemata werden nur gelesen und nie überschrieben.

## Oberfläche und Designrecherche

Grundlage war der [UI-Export des Forever-Clients](https://github.com/Gethe/wow-ui-source/tree/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns). Klassische Fenster nutzen dunkle Holz- und Ledertöne, goldene Überschriften, Pergament für lange Texte und die Titelschrift der Questanzeige. Forever ergänzt schmale Metallrahmen mit Eckornamenten auf fast schwarzem Grund.

- **WoW Classic** nutzt den Dialograhmen und das Pergament des Clients.
- **WoW Forever** nutzt das Rahmenlayout „Dialog“ des Clients.
- **Nexus Modern**, **Minimal Dark** und **High Contrast** kommen ohne Spielgrafiken aus.

Spielgrafiken werden nur über ihre Namen im Client angesprochen und nicht mitgeliefert. Fehlen sie, zeichnet das Add-on einfache Rahmen. Aufbau und Symbole sind eigene Entwürfe.

## Langfristiges Zielbild

Die folgenden Abgrenzungen gelten als Entwurf für die späteren Fachmodule. Klassenassistent, Wirtschaft und charakterübergreifende Verwaltung gehören noch nicht zur Alpha.

## Verantwortlichkeiten im Spiel

| Baustein | Aufgabe | Verhalten bei Lücken |
| --- | --- | --- |
| Kern und Einstellungen | Startreihenfolge, Modulstatus, Ereignisse, Sprachwahl, Fehlerbehandlung und begrenzte Debug-Ausgaben koordinieren. | Fehler dem betroffenen Modul zuordnen. Einstellungen und unabhängige Funktionen erreichbar halten. |
| Clientzugriff | Verfügbare Forever-Funktionen erkennen und erlaubte Spielzustände lesen. Änderungen an interessierte Module melden. | Unbekannte, noch ladende und gesperrte Werte unterscheiden, soweit der Client dies zulässt. |
| Wissensdaten und Suche | Versionierte Inhalte über Entitätstyp und ID verknüpfen, Suchergebnisse und Quellenhinweise liefern. | Bei fehlendem Detailpaket vorhandene Treffer mit Hinweis anzeigen. |
| Persönliche Daten | Einstellungen, Zielprofile, Listen, Fortschritt und letzte bekannte Bestände speichern und migrieren. | Bei unbekannter neuerer Speicherversion Schreibzugriffe aussetzen und den Grund anzeigen. |
| Fachmodule | Etwa Ausrüstung vergleichen, Materialbedarf berechnen oder Questvoraussetzungen auflösen. | Teilresultate kennzeichnen. Ohne Preise kann eine Materialliste weiterhin Mengen enthalten. |
| Spielassistent | Vorschläge aktiver Module anhand von Zielen, Spielrichtung und bestätigtem Fortschritt ordnen und begründen. | Bei unklarem Profil manuelle Auswahl anbieten und unsichere Vorschläge kennzeichnen. |
| Integrationen | Je Drittanbieter die unterstützte Schnittstelle, Version und Fehlerfälle kapseln. | Ohne Wegpunktanbieter bleibt die Ortsbeschreibung, ohne Preisanbieter entfällt die Margenschätzung. |
| Oberfläche | Navigation, Suche, Detailansichten und Dashboard anzeigen. Texte übersetzen und Nutzereingaben an Fachmodule weitergeben. | Selbst bei fehlender Übersetzung eine verständliche Ersatzanzeige mit Sprachhinweis anbieten. |

## Zusammenspiel am Beispiel einer Suche

1. Die Suche findet einen Gegenstand über den lokalisierten Namen. Der Treffer verweist über Typ und ID auf Details. Gleichnamige Gegenstände bleiben unterscheidbar.
2. Beim Öffnen ergänzt die Wissensdatenbank bekannte Quellen. Der Clientzugriff liefert verfügbare Ausrüstungsdaten. Bei verzögerten Antworten wird nur die noch passende Ansicht aktualisiert.
3. Der Ausrüstungsplaner berücksichtigt das gewählte Zielprofil. Der Assistent kann eine bestätigte fehlende Vorquest empfehlen. Ohne Questmodul bleibt der Gegenstandsvergleich nutzbar.
4. Beim Vormerken speichert die persönliche Liste den Verweis. Bei einem Paketwechsel bleiben auch vorübergehend unauflösbare Einträge erhalten.

## Speicherung und Laufzeit

- **Geltungsbereiche** — Als Ausgangspunkt bieten sich accountweite Einstellungen und datierte Zusammenfassungen eigener Charaktere an. Persönliche Ziele, aktive Builds und Fortschritt gehören zum jeweiligen Charakter. Die Reichweite von Favoriten und Wunschlisten bleibt offen. Gegenstände aus der Bank eines anderen Charakters nur mit Zeitpunkt und bekannter Verfügbarkeit berücksichtigen.
- **Versionen** — Client-Build, Datenpaketversion und Schema der SavedVariables getrennt führen. Migrationen schrittweise prüfen und erst nach erfolgreicher Validierung übernehmen. Wiederholtes Laden darf Listen nicht duplizieren. Generierte Kataloge gehören außerhalb der persönlichen Speicherung.
- **Suche und Speicher** — Zwei Kandidaten vergleichen. Ein kompakter gemeinsamer Namensindex ermöglicht frühe Treffer über mehrere Bereiche. Getrennte Indizes je Modul sparen möglicherweise Speicher bei wenigen aktiven Bereichen. Anhand von Startzeit, Speicherbedarf und Suchdauer mit deutschen und englischen Daten entscheiden.
- **Verzögertes Laden** — Echtes Nachladen separater Datenpakete im Client testen. Bei bereits geladenen Tabellen spart ein späterer Indexaufbau zunächst Rechenzeit, der Speicher für die Tabellen bleibt belegt. Ergebnisse begrenzt zwischenspeichern und bei Änderungen an Sprache, Datenstand oder Profil gezielt verwerfen.
- **Ereignisse** — Nur benötigte Aktualisierungen abonnieren, kurze Ereignisfolgen zusammenfassen und dauernde Vollscans vermeiden. Deaktivierte Module sollen keine Hintergrundarbeit verursachen oder eigene Suchtreffer liefern. Gespeicherte Nutzerdaten bleiben erhalten.

## Spätere externe Datenaufbereitung

Ein möglicher Ablauf außerhalb des Spiels beginnt mit freigegebenen, versionierten Quellständen. Darauf folgen der Abgleich der Forever-IDs, die Prüfung von Dubletten, Verweisen, Übersetzungen und widersprüchlichen Werten sowie die Erzeugung eines lokal lesbaren Pakets. Ein Begleitverzeichnis könnte Build-Bezug, Paketversion, Abdeckung, Quellen und Lizenzhinweise enthalten. Eine fehlerhafte Ausgabe soll sich durch den letzten kompatiblen, weiterhin zulässigen Stand ersetzen lassen.

Die Aufbereitung benötigt keine persönlichen SavedVariables. Im Spiel werden installierte Inhalte lokal gelesen. Eine Web-API oder ein externer Dienst gehört nicht zum erforderlichen Spielbetrieb.

## Weiterhin offen

Die endgültigen Speicherbudgets, die Aufteilung größerer Detailpakete und spätere Bewertungsregeln hängen von Clientmessungen und weiteren Entwicklungsaufträgen ab.
