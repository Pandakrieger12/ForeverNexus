# Architektur

[Zur Übersicht](../README.md) · v0.5.0-alpha · 29.12.2026

## Aufbau

| Datei | Aufgabe |
| --- | --- |
| [Core.lua](../addon/ForeverNexus/Core.lua) | Einstellungen, Migration, Profile, Module, Ereignisse, Fehlerprotokoll |
| [Locale.lua](../addon/ForeverNexus/Locale.lua) | Texte in Deutsch und Englisch, Anmeldung weiterer Sprachen |
| [Store.lua](../addon/ForeverNexus/Store.lua) | Datenpakete laden und abschnittsweise auspacken, Verweise lesen, Suche, Filter, Favoriten, Beute- und Farmauswertung, Questreihen |
| [Character.lua](../addon/ForeverNexus/Character.lua), [Progress.lua](../addon/ForeverNexus/Progress.lua) | Charakterprofil, Queststatus, gelernte Rezepte |
| [Compat.lua](../addon/ForeverNexus/Compat.lua) | Optionale Add-ons erkennen und kapseln, siehe [Kompatibilität](kompatibilitaet.md) |
| [Support.lua](../addon/ForeverNexus/Support.lua) | Fehlernotizen, Diagnosebericht, Ressourcen, Zurücksetzen einzelner Funktionen |
| [Map.lua](../addon/ForeverNexus/Map.lua) | Wegpunkte und Markierungen auf der Weltkarte |
| [Theme.lua](../addon/ForeverNexus/Theme.lua) | Farben, Schriften, Rahmen |
| [Describe.lua](../addon/ForeverNexus/Describe.lua) | Datensätze in Anzeigeeinträge übersetzen, ohne Frames |
| [Talents.lua](../addon/ForeverNexus/Talents.lua) | Talentregeln, Erkennung, Builds, Reihenfolge je Stufe, Import und Export, Klassenfähigkeiten |
| [Gear.lua](../addon/ForeverNexus/Gear.lua) | Werte, Bewertung nach Zweck und Stufe, Bezugswege, Verbesserungen mit Begründung, Verzauberungen, Vergleichssets |
| [Advisor.lua](../addon/ForeverNexus/Advisor.lua) | Empfehlungen sammeln, ordnen, ausblenden |
| [Stock.lua](../addon/ForeverNexus/Stock.lua) | Taschen, Bank, Accountbank, Post, Gold und Berufe aller Charaktere |
| [Economy.lua](../addon/ForeverNexus/Economy.lua) | Preise, Kosten, Gewinn, Verkauf, Goldfarmen, Notizen aus eigenen Suchen, Auctionator |
| [Craft.lua](../addon/ForeverNexus/Craft.lua) | Auftrags- und Einkaufsliste, Fertigkeitsrouten, Sammelrouten, Berufskombinationen |
| [Guides.lua](../addon/ForeverNexus/Guides.lua) | Detailseiten für Talente, Fähigkeiten, Builds und Guides samt dynamischer Bausteine |
| [PageAssistant.lua](../addon/ForeverNexus/PageAssistant.lua), [PageTalents.lua](../addon/ForeverNexus/PageTalents.lua), [PageGear.lua](../addon/ForeverNexus/PageGear.lua) | Oberflächen von Assistent, Talentplaner und Ausrüstungsplaner |
| [PageCraft.lua](../addon/ForeverNexus/PageCraft.lua), [PageEconomy.lua](../addon/ForeverNexus/PageEconomy.lua), [PageCharacters.lua](../addon/ForeverNexus/PageCharacters.lua) | Oberflächen von Berufen, Wirtschaft und Charakteren |
| [Flow.lua](../addon/ForeverNexus/Flow.lua), [Widgets.lua](../addon/ForeverNexus/Widgets.lua) | Wiederverwendbare Bedienelemente und Darstellung der Einträge |
| [Browser.lua](../addon/ForeverNexus/Browser.lua), [Window.lua](../addon/ForeverNexus/Window.lua) | Listen, Filter, Fenster, Navigation, Verlauf |
| [Settings.lua](../addon/ForeverNexus/Settings.lua), [Setup.lua](../addon/ForeverNexus/Setup.lua) | Einstellungen, Einrichtungsassistent, neue Charaktere, Neuerungen |
| [Tooltip.lua](../addon/ForeverNexus/Tooltip.lua), [Main.lua](../addon/ForeverNexus/Main.lua) | Tooltip-Zusatz, Modulliste, Start, Befehle |

**Daten.** Vier Pakete laden erst bei Bedarf über `C_AddOns.LoadAddOn`: `ForeverNexus_Data` mit Gegenständen und Rezepten, `ForeverNexus_World` mit NPCs, Objekten, Dungeons und Zonen, `ForeverNexus_Quests` mit Quests, `ForeverNexus_Guides` mit Talenten, Fähigkeiten, Builds, Guides, Verzauberungen und Vergleichssets. Beziehungen sind kompakte Zeichenketten wie `n103:3:4`, die erst beim Anzeigen zerlegt werden. Jedes Paket enthält Textabschnitte zu je 200 Einträgen, die erst bei Bedarf übersetzt werden. `N.row` und `N.rel` erledigen das von selbst. Schleifen über alles müssen `N.whole(kind)` verwenden, sonst sehen sie nur ausgepackte Einträge. `N.dataSchema` muss zum Paket passen. Der [Build](../tools/build.py) prüft jeden Verweis und jede Position und berechnet Rückverweise, Folgequests und Zonenlisten.

**Suche.** Vorberechnete Reihenfolgen ersetzen das Sortieren im Spiel. Eine Suche verarbeitet pro Frame höchstens 900 Kandidaten und bricht nach etwa 1,8 ms ab. Eine neue Eingabe ersetzt die laufende Suche. Normalisierte Namen bleiben im Speicher und werden beim Sprachwechsel verworfen.

**Darstellung.** Details, Einstellungen, Assistent und Neuerungen liefern nur Listen von Einträgen. Flow.lua zeichnet sie mit wiederverwendeten Elementen. Neue Ansichten brauchen deshalb keine eigenen Frames.

**Talente.** `X.read()` liest die Verteilung über `C_ClassTalents` und `C_Traits` und ordnet sie über die Definitions-ID, die Zauber-ID oder den Namen zu. Die Erkennung nennt immer ihre Sicherheit. Die Reihenfolge eines Builds wird aus seinen Punkten berechnet und hält auf jeder Stufe die Talentregeln ein. Weicht ein Charakter ab, beginnt der Plan bei seinen tatsächlichen Punkten.

**Bewertung.** Wertung = Summe aus Wert mal Gewicht des genutzten Builds. Die Gewichte stammen aus Raid-Simulationen auf Stufe 60. Für jeden anderen Zweck passt `G.context` sie an: Prozentwerte (Treffer, Kritisch, Tempo, Waffenkunde, Abwehr) zählen anteilig zur Stärke üblicher Ausrüstung der Stufe. Diese Kurve berechnet der Build aus den Waffenwerten der eigenen Datenbank. Ausdauer erhält einen Mindestwert, je nach Zweck 15 bis 60 % des Hauptwerts. Trefferwertung und Waffenkunde zählen nur bis zur Obergrenze: Raid 80 und 65 (Zauber 170), Dungeon 60, eigene Stufe und PvP 50 (Zauber 40). Diese Anpassungen sind eigene Schätzungen und so gekennzeichnet. Die übrigen Plätze sind eingerechnet. Beide Hände werden als Paar mit Zweihandwaffen verglichen. Zeitweise Effekte mit bekannter Dauer zählen mit einem geschätzten Durchschnitt, alle anderen Sondereffekte werden nur vermerkt. Vorgeschlagen wird nur, was der Charakter auf seinem Weg bekommt: Fraktion, Klasse, Queststufe, erledigte Quests, Ehre und Raids werden berücksichtigt. Fehlt eine Mindeststufe, wird sie aus der Gegenstandsstufe geschätzt.

**Empfehlungen.** Jede Quelle meldet Einträge mit Priorität, Grund und Ziel. Ein gewähltes Ziel hebt sie um 18 Punkte an. Eine neue Quelle braucht nur einen Aufruf von `A.source`.

**Bestände.** Ein Charakter besteht aus Vorname, Nachname und Regelwerk, weil Forever keinen Realm nennt. Taschen werden eine Sekunde nach der letzten Änderung gelesen, Bank und Post nur bei geöffnetem Fenster. Unvollständige Antworten des Clients verändern nichts. Jeder Stand trägt seinen Zeitpunkt. Material zählt nur bei Charakteren desselben Regelwerks und derselben Fraktion als erreichbar, die Accountbank immer.

**Preise.** Ein eigener Preis hat Vorrang, danach zählt die frischere Quelle aus Auctionator und eigenen Suchen. Weitere Quellen lassen sich in `E.sources` und `E.order` ergänzen. Preise, Auftrags- und Einkaufsliste gelten je Regelwerk und Fraktion. Die Kosten eines Gegenstands sind der günstigste Weg aus Händler, Markt und Herstellung mit einem bekannten Rezept. Fehlt ein Materialpreis, bleiben Kosten und Gewinn offen. Eigene Notizen verfallen nach 45 Tagen und sind auf 6.000 je Markt begrenzt.

**Fertigkeitsroute.** Für jeden Punkt zählt das Rezept mit den geringsten Materialkosten je erwartetem Fertigkeitspunkt. Berücksichtigt werden bekannte Rezepte, Lehrer, Händlerrezepte und einfache Startrezepte. Kleine Ersparnisse unter 20 % führen zu keinem Wechsel. Ohne Preis dient der Händlerwert nur zum Ordnen und erscheint nicht als Kosten. Lücken nennt die Route.

**Karte.** Das Add-on meldet bei `WorldMapFrame` einen eigenen Datenanbieter an, sobald die Karte erstmals geöffnet wird. Pro Karte gibt es höchstens 350 Markierungen. Die Punkte der letzten sechs Karten bleiben im Speicher, nur Quests werden jedes Mal geprüft. Wegpunkte gehen an Polestar, TomTom oder die Spielkarte. Der Charakter wird nicht bewegt.

**Hintergrundarbeit.** Bei geschlossenem Fenster laufen keine Zeitgeber. Ereignisfolgen werden zusammengefasst. Bewertung und Empfehlungen laufen als Coroutinen mit höchstens etwa 2 ms je Frame, nur bei sichtbarer Seite, nie im Kampf und nur nach Änderungen (`N.job`, `N.pause`). Tooltips laden keine Datenpakete. [Messwerte](leistung.md)

**Fehler.** `N.safe` fängt Fehler je Aufruf ab und meldet sie an `N.support.record`. Dort werden Namen, Realms, Ordner und Farbcodes entfernt, gleiche Fehler gezählt und höchstens 20 gespeichert. Der Chat zeigt einen einzigen Hinweis je Sitzung.

## Verbindliche Regeln für spätere Phasen

- **Theme.** Farben, Schriften und Rahmen nur über `N.theme` und dessen Rollen beziehen. Keine festen Farben in Modulen. Jede Textrolle muss in allen fünf Themes mindestens 4,5:1 Kontrast haben. Ein Test prüft das.
- **Module.** Neue Funktionen mit `N.module(key, {since="0.3.0"})` anmelden und die Texte `mod_<key>` und `mod_<key>_tip` ergänzen. Sie erscheinen dann automatisch in Einstellungen, Assistent und Neuerungen.
- **Seiten.** Listen als `U.pages`, eigene Ansichten als `U.views` anmelden und in `U.pageOrder` einreihen. Navigation, Verlauf, Theme- und Sprachwechsel folgen automatisch.
- **Assistent.** Neue Schritte mit `D.step(key, since, build)` anmelden. Wer schon eingerichtet hat, sieht nur Schritte, die neuer als seine letzte Einrichtung sind.
- **Einstellungen.** Neue Optionen in `N.defaults()` eintragen. Bestehende Profile erhalten den Standardwert, vorhandene Werte bleiben.
- **Funktionsbereiche.** Jede Datei setzt am Anfang `N.area`, damit die Messung ihre Arbeit zuordnen kann. Einstellungen einer neuen Funktion in `parts` in Support.lua eintragen, dann lässt sie sich zurücksetzen.
- **Neuerungen.** [data/changelog.json](../data/changelog.json) ist die einzige Quelle. Der Build erzeugt daraus das Fenster im Spiel und `CHANGELOG.md`. `kind` entscheidet: `major` öffnet ein Fenster, `minor` und `bugfix` schreiben nur eine Chatzeile.
- **Sprachen.** Jeder Text braucht Deutsch und Englisch. Weitere Sprachen kommen mit einem Aufruf von `N.locale` hinzu.

## Speicherstände

`ForeverNexusDB` enthält die Kontoeinstellungen, die letzte eingerichtete und gesehene Version je Charakter optional eigene Einstellungen sowie eigene Builds. Seit v0.4.0 kommen datierte Bestände je Charakter, die Accountbank sowie Preise und Listen je Markt hinzu, seit v0.5.0 bis zu 20 bereinigte Fehlernotizen. Beim ersten Anmelden mit v0.5.0 zieht der bisherige Eintrag des Charakters auf den neuen Schlüssel um. Beschädigte Einträge werden beim Laden verworfen. `ForeverNexusCharacter` enthält Favoriten, gelernte Rezepte, Spielrichtung, Ziele, genutzten Build, Wunschliste und ausgeblendete Empfehlungen. Die Spezialisierung ist seit v0.3.0 die Nummer eines Talentbaums. Der frühere Platzhaltername wird verworfen. Schema 2 übernimmt Stände aus Schema 1. Neuere Schemata werden nur gelesen und nie überschrieben.

## Oberfläche und Designrecherche

Grundlage war der [UI-Export des Forever-Clients](https://github.com/Gethe/wow-ui-source/tree/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns). Klassische Fenster nutzen dunkle Holz- und Ledertöne, goldene Überschriften, Pergament für lange Texte und die Titelschrift der Questanzeige. Forever ergänzt schmale Metallrahmen mit Eckornamenten auf fast schwarzem Grund.

- **WoW Classic** nutzt den Dialograhmen und das Pergament des Clients.
- **WoW Forever** nutzt das Rahmenlayout „Dialog“ des Clients.
- **Nexus Modern**, **Minimal Dark** und **High Contrast** kommen ohne Spielgrafiken aus.

Spielgrafiken werden nur über ihre Namen im Client angesprochen und nicht mitgeliefert. Fehlen sie, zeichnet das Add-on einfache Rahmen. Aufbau und Symbole sind eigene Entwürfe.

## Langfristiges Zielbild

Die folgenden Abgrenzungen gelten als Entwurf für die späteren Fachmodule.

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
