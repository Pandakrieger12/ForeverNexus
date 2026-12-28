# Architektur der Alpha

[Zur Übersicht](../README.md) · v0.1.0-alpha · 28.12.2026

## Implementierte Bausteine

- [ForeverNexus](../addon/ForeverNexus/) lädt zuerst den Kern. Die Lua-Dateien teilen den privaten Namensraum des Add-ons. Der Ereignisverteiler behandelt registrierte Funktionen getrennt. Das Debugprotokoll hält höchstens 40 Einträge im Arbeitsspeicher.
- [Core.lua](../addon/ForeverNexus/Core.lua) verwaltet Fachmodule, Konfiguration und Migration. Das Modul Items kann deaktiviert werden. Einstellungen und Status bleiben zugänglich. Zusätzliche interne Quellenanbieter können über `N.provider` einen Hinweis pro ID ergänzen. Die Alpha hat keine Abhängigkeit von Drittanbieter-Add-ons.
- Die accountweite Variable `ForeverNexusDB` enthält Fensterposition relativ zum UI-Elternrahmen, Skalierung, Minimap-Position, Sprache, Optionen und Standardfilter. `ForeverNexusCharacter` enthält die Favoriten des aktuellen Charakters. Schema 1 übernimmt ältere Sprachangaben aus `locale`. Neuere Schemata werden nur über temporäre Kopien gelesen.
- [Character.lua](../addon/ForeverNexus/Character.lua) aktualisiert das Profil bei Anmeldung, Weltwechsel, Ausrüstungs-, Fertigkeits- und Stufenänderungen sowie nach dem Kampf. Keine gespeicherten Inventar- oder Charakterhistorien.
- [ForeverNexus_Data](../addon/ForeverNexus_Data/) wird über `C_AddOns.LoadAddOn` beim ersten Öffnen des Katalogs geladen. Der Generator erzeugt XML, Katalogblöcke und Indizes. `ForeverNexusData` wird erst nach abgeschlossener Initialisierung und Schemaprüfung verwendet. Einmal geladene Daten bleiben bis zum Neuladen der UI im Speicher.
- [Catalogue.lua](../addon/ForeverNexus/Catalogue.lua) nutzt direkten ID-Zugriff und vorberechnete Reihenfolgen für ID, zwei Namenssprachen, Qualität, Stufen und Verkaufswert. Die Teilwortsuche durchsucht lokal normalisierte Texte. Der Cache enthält maximal einen Suchstring pro Eintrag. Neue Eingaben ersetzen laufende Aufträge. Pro Frame verarbeitet ein Auftrag höchstens 900 Kandidaten und prüft nach je 64 Kandidaten das Zeitbudget von 1,8 ms, sofern die Messfunktion vorhanden ist.
- [UI.xml](../addon/ForeverNexus/UI.xml) lädt Widgets, Browser und Fenster. Neun wiederverwendbare Zeilen begrenzen die Anzahl der UI-Objekte. Die Detailansicht verbindet die Quelldaten mit Clientinformationen. Native Item-Abfragen betreffen die aktuelle Auswahl, sichtbare Tooltips und Ausrüstung. Suchläufe lösen keine serverseitigen Massenscans aus.

## Langfristiges Zielbild

Die folgenden Abgrenzungen gelten als Entwurf für die späteren Fachmodule. Assistent, Kartensystem und weitere Charaktere gehören noch nicht zur Alpha.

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
