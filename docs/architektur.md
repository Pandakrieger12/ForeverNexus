# Vorläufiger Architekturvorschlag

[Zur Übersicht](../README.md) · Diskussionsgrundlage für spätere Aufträge

Die folgende Aufteilung beschreibt Verantwortlichkeiten. Sie lässt offen, wie viele Lua-Dateien, Add-ons oder Datenpakete daraus entstehen. Das wichtigste Entwurfsziel ist die unabhängige Austauschbarkeit von Wissen, persönlichem Zustand und Darstellung.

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

## Bewusst offen

- Paketgrenzen, Format und Indexstrategie hängen von [Clienttests](client-pruefung.md), Datenmenge und Nutzungsrechten ab.
- Die Wahl einer UI-Bibliothek, eines Modulrahmens und externer Werkzeuge folgt erst aus konkreten Anforderungen und Messungen.
- Bewertungsformeln, Rollenheuristiken und Prioritäten erfordern geprüfte Forever-Spielregeln und Beispiele für unterschiedliche Spielweisen.
- Projektlizenz und Auswahl der Datenlieferanten bleiben bis zur [Prüfung der betroffenen Teilbestände](datenquellen.md) offen.
