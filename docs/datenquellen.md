# Datenquellen und Datenqualität

[Zur Übersicht](../README.md) · Recherche vom 29.12.2026

Geprüft wurden öffentlich zugängliche Beschreibungen, Lizenzangaben und Nutzungsbedingungen. Für Phase 1 wurden zwei Datenbestände extern abgeglichen. Es gab keinen kostenpflichtigen Zugang und keinen Abgleich im Spiel. Vor einer Auslieferung zählen die Bedingungen der konkret verwendeten Version und ihrer Vorquellen.

## Entscheidungen der Alpha

Der [Import](import.md) verwendet weiterhin zwei Bestände: die GPLv3-Kompilation von Fatedfr und die CC-BY-4.0-Beobachtungen des Community Data Packs. Seit v0.2.0 kommen daraus auch NPCs, Objekte, Quests, Dungeons, Rezepte und Positionen. Hinweise und Änderungen stehen in [NOTICE.md](../NOTICE.md) und im [Lizenzordner](../licenses/). Der eigene Code steht unter GPL-3.0-only. Eine verbindliche Klärung sämtlicher Rechte an jedem ursprünglichen Einzelfeld liegt nicht vor.

| Teilbestand | Umgang |
| --- | --- |
| Beobachtungen aus Forever | Übernommen und als beobachtet gekennzeichnet |
| Forever-Angaben aus QuestieDB, AllTheThings und Clientdaten | Übernommen und als gelistet gekennzeichnet |
| Händler und Belohnungen aus Classic-Quellen, die der Forever-Client kennt | Als „Referenz, unbestätigt“ gekennzeichnet |
| Stichproben zur Beute aus Drop Tables (CC BY-SA 4.0) | Übernommen mit Funden und Proben. Gezählt sind Leichen und Behälter mit Beute |
| Bosslisten aus AllTheThings (MIT) | Nur die Zuordnung, Chance immer unbekannt |
| Dropraten von Classic-Servern | Ausgelassen |
| Händlerdaten von Kovarel | Ausgelassen, weil die Genehmigung nur für ForeverDB gilt |
| Talente, Fähigkeiten, Builds, Prioritäten, Gewichte und Ausrüstungssets aus WoWSims (MIT) | Seit v0.3.0 übernommen, Herkunft an jedem Build sichtbar |
| Gegenstände und Fundorte aus der WoWSims-Datenbank | Nur wenn der Forever-Client den Gegenstand ebenfalls kennt. Fundorte als „gelistet“, ohne Chance |
| Builds aus TalentPath und Wowhead | Ausgelassen, keine ausreichende Erlaubnis zur Weitergabe |
| Alte Classic-Talente in ForeverDB | Ausgelassen, Forever hat eigene Talentbäume |
| Marktpreise | Nicht enthalten. Sie entstehen nur lokal aus Auctionator, eigenen Suchen oder Eingaben |
| Rezepte mit unplausiblem Lernwert (mindestens 80 unter der gelben Schwelle) | Die gelbe Schwelle ersetzt den Wert, die Rezeptseite zeigt das |
| Zugangsregeln für Dungeons aus AllTheThings (MIT) | Seit v0.5.0 mit eigenen Worten beschrieben, 16 Regeln für 10 Instanzen, einzeln geprüft |
| Fähigkeiten von Bossen aus der Classic-Serverreferenz | Seit v0.5.0 als „Referenz“ gekennzeichnet, ohne Häufigkeit. In Forever beobachtete stehen davor |
| Entzauberung aus Clientregeln und Classic-Referenz | Material und Bereich, ohne Chance für Forever |
| Münzen, Kürschnern und Laufzeiten aus ForeverDB, soweit dort auf Forever aufgezeichnet | Seit v0.5.0 mit Anzahl der Proben |
| Daten aus DBM, BigWigs, Bagnon und AtlasLoot | Ausgelassen, keine Erlaubnis oder keine zusätzlichen Forever-Angaben |
| Vollständige Questtexte | Ausgelassen, nur die kurze Zielbeschreibung |

Es ist kein Bibliothekscode eingebettet. Native Frames und Ereignisse reichen aus.

## Quellenbewertung

| Quelle | Nutzen und Grenzen für Forever Nexus |
| --- | --- |
| [WoW Forever Community Data Pack](https://docs.wowaddons.gg/guides/data-pack) | Guter erster Prüfkandidat für beobachtete Positionen, NPCs, Händler, Quests und Beute. Laut Anbieter gelten für ausgewiesene Community-Beobachtungen [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) und für Vorlagencode MIT. Aus dem Client stammende Item-Zeilen, Zauber, Rezepte und weitere Felder sind davon ausgenommen. Selbst bei Eingängen können Koordinaten und lokalisierte Namen unterschiedlichen Bedingungen unterliegen. [Paketlizenz](https://wowaddons.gg/data/LICENSE.txt), Namensnennung und Änderungen je Version prüfen. |
| [ForeverDB.net](https://foreverdb.net/about) | Breiter Katalog mit Clientständen, Community-Beobachtungen und teils ergänzenden Classic-Daten. Die [Nutzungsbedingungen](https://foreverdb.net/terms) verweisen für Massenabrufe auf die [Entwickler-API](https://foreverdb.net/developers). Diese verlangt für neue Zugänge ein Abo, Schlüssel und die Einhaltung von Abruflimits. Der Anbieter nennt GPLv3 mit Namensnennungsregel sowie zusätzliche Hinweise je Datensatz. Vor einer Bündelung die konkrete Lizenzdatei, die Angaben in `sources`, Blizzard-Anteile und Pflichten nach Aboende prüfen. Keine API-Schlüssel im Add-on. Auktionshaus- und Arsenal-Daten sind laut Anbieter ausgenommen. |
| [ForeverDB von Fatedfr](https://www.curseforge.com/wow/addons/forever-db) | Eigenständiges Projekt, unabhängig von ForeverDB.net. Verbindet Forever-Beobachtungen und Clientdaten mit Drittquellen wie QuestieDB und Classic-Datenbanken. Die [Datenlizenz](https://github.com/foreverfraddons/forever-db/blob/main/LICENSE-DATA.txt) nennt GPLv3 für den Verbund und gesonderte Bedingungen für Teilbestände. Vor Verwendung Herkunft einzelner Angaben, Lizenzhinweise, Quellbereitstellung und Reichweite fremder Genehmigungen klären. Classic-Lückenfüller gesondert prüfen. |
| [WoWSims für Forever](https://github.com/wowsims/forever) | Quelloffener Simulator unter MIT-Lizenz mit eigener Datenbank für Forever. Liefert Talentbäume, Zauberränge, Builds, Prioritäten, Werte und Beispielausrüstung. Die Vorgaben gelten für Raids auf Stufe 60. Für heilende Rollen und Schutzpaladine gibt es keine Gewichte. Das Projekt bittet um einen für Nutzer sichtbaren Link, er steht im Add-on unter Einstellungen · Hilfe. |
| [WoW Forever Progress](https://wowforeverprogress.com/en) | Vergleich für Raidfortschritt, Ausrüstung und Guide-Themen. Getragene Ausrüstung ist ein Hinweis auf verbreitete Spielweisen und kein Beweis für optimale Werte. Die [Seitenregeln](https://wowforeverprogress.com/en/terms) weisen auf mögliche Fehler hin. Keine allgemeine Erlaubnis zur Weiterverteilung festgestellt. Vorerst nur redaktioneller Abgleich. |
| [Wowhead Forever](https://www.wowhead.com/forever/) | Einzelne Forever-Angaben redaktionell gegenprüfen. Die [Auskunft von Wowhead zum Datenabruf](https://www.wowhead.com/forever/mx/forums/topic/scraping-specific-items-data-from-wowhead-337684) spricht gegen Scraping. Keine automatisierte Übernahme oder Kopie von Guides und Kommentaren ohne ausdrückliche Erlaubnis. |
| Forever-Client und Blizzard-UI | Erste Anlaufstelle für den eigenen Charakter, sichtbare Gegenstandsdaten und zugängliche Spielzustände. Reichweite, Cache und Sperren im [Zielclient prüfen](client-pruefung.md). Aus der Anzeige im Spiel folgt keine pauschale Berechtigung zur Verteilung extrahierter Clienttabellen. |
| [Blizzard Developer APIs](https://www.blizzard.com/en-us/legal/a2989b50-5f16-43b1-abec-2ae17cc09dd6/blizzard-developer-api-terms-of-use) | Nur für eine mögliche externe Aufbereitung. Forever-Abdeckung pro Endpunkt separat feststellen. Die Bedingungen sehen unter anderem registrierte Anwendungen und höchstens 30 Tage Aufbewahrung für API-Daten vor. Dauerhaft installierte Offline-Pakete sind damit problematisch. Vor Nutzung Aktualisierung, Löschung und zulässige Weitergabe klären. Diese Prüfung betrifft die Web-APIs. |
| [Auctionator](https://www.curseforge.com/wow/addons/auctionator) | Der Anbieter listet Forever-Versionen. Als optionale lokale Preisquelle prüfen. Verfügbarkeit einzelner Methoden, Preisdefinition, Marktbezug und Zeitangaben bleiben versionsabhängig. Keine fremde Preisdatenbank mitliefern. |
| [Forever Drop Tables](https://github.com/valcheffnet/DropTables) | Weitere Quelle für beobachtete Beute mit Zählern. Der Anbieter nennt [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/) für Gemeinschaftsdaten. Namensnennung, Weitergabe unter gleichen Bedingungen und vorgelagerte Quellen prüfen. Überschneidungen mit beiden ForeverDB-Projekten sind möglich. |
| Eigene Beobachtungen und Redaktion | Fehlende Inhalte gezielt in Forever überprüfen und Guides eigenständig verfassen. Build, Prüfdatum und Kontext festhalten. Persönliche Charakterdaten von veröffentlichbaren Spieldaten trennen. |

**Ausgangspunkt der Recherche** · Zuerst klären, wie ein verbreitbarer Forever-Itemkatalog mit stabilen IDs und deutschen sowie englischen Namen gewonnen werden kann. Die Community-Beobachtungen eignen sich anschließend zur Ergänzung von Bezugsquellen. Die Freigabe für diese Beobachtungen allein deckt den Itemkatalog nicht ab.

## Bewertungsregeln

1. **Herkunft je Aussage erhalten.** Name, Werte, Preis und Dropchance desselben Gegenstands können verschiedene Quellen haben. Quelle und Vorquelle, Spielvariante, Build, Sprache, Beobachtungszeit, Paketstand und Nutzungsbedingungen nachvollziehbar halten. Gleiche IDs über Spielvarianten hinweg belegen keine gleichen Eigenschaften.
2. **Forever-Bezug prüfen.** Ein Eintrag in Clientdateien belegt für sich noch keine Verfügbarkeit im Spiel. Andere Spielversionen nur als Recherchehinweis führen, bis die konkrete Angabe für Forever bestätigt wurde. Bei Widersprüchen zuerst Build, Hotfix, Schwierigkeit und Spielkontext vergleichen. Offene Konflikte sichtbar lassen.
3. **Aussagekraft ausweisen.** Zwischen „in Forever bestätigt“, „beobachtet“, „geschätzt“, „unbestätigt“ und „unbekannt“ unterscheiden. Aktualität separat anzeigen. Auch ein bestätigter Wert kann veraltet sein. Fehlende Preise und unklare Voraussetzungen bleiben offen.
4. **Schätzungen nachvollziehbar machen.** Beispiel mit fiktiven Zahlen — 3 von 50 geöffneten Beutequellen enthielten ein Item. Die Anzeige „6 % geschätzt · 3/50 geöffnete Beutequellen“ beschreibt genau diese Stichprobe. Eine Chance pro besiegtem Gegner erfordert einen passenden Nenner. Überlappende Sammlungen nicht addieren.
5. **Vor Veröffentlichung prüfen.** Für jeden Teilbestand Version, Herkunft, erlaubte Verwendung, Änderungen, erforderliche Hinweise und gegebenenfalls Quellbereitstellung dokumentieren. Ungeklärte Felder auslassen. Abdeckung und Lücken je Bereich, Build und Sprache ausweisen. Ohne belastbare Grundgesamtheit keine Vollständigkeitsquote angeben.
