# Projektvision und Anforderungen

[Zur Übersicht](../README.md) · Langfristiges Zielbild für alle fünf Phasen

Forever Nexus soll den Wechsel zwischen Spiel, Datenbanken, Guides und persönlichen Listen überflüssig machen, soweit die verfügbaren Forever-Daten das erlauben. Die Wissensdatenbank bleibt auch ohne vollständiges Charakterprofil nutzbar. Mit zunehmendem Wissen über den Charakter werden die Empfehlungen persönlicher.

## Nutzung im Spiel

Eine Heilerin sucht einen Gegenstand für ihren nächsten Dungeon. Die Suche zeigt den Gegenstand, mögliche Bezugsquellen und die zugehörige Quest. Der Ausrüstungsplaner vergleicht ihn mit dem getragenen Gegenstand. Fehlt eine bestätigte Vorquest, schlägt das Dashboard diese als nächsten Schritt vor und bietet den Weg zum Questgeber an. Ist der Queststatus unbekannt, bleibt die Voraussetzung sichtbar und die Spielerin kann sie selbst prüfen. Ohne Kartenintegration genügen Ortsangaben, soweit bekannt.

## Funktionsumfang

| Bereich | Anforderungen |
| --- | --- |
| Items | Möglichst vollständiger Forever-Katalog mit Suche und kombinierbaren Filtern, etwa nach Name, Stufe, Qualität, Typ, Platz und Herkunft. Drops mit Chancen, Händler mit Preisen und Orten, Questbelohnungen, Voraussetzungen, Rezepte, Muster, Baupläne und Materialien verknüpfen. Vergleiche, persönliche Bewertungen, Favoriten und Wunschlisten anbieten. |
| NPCs und Karte | NPCs, Händler, Monster, Bosse, Farmgebiete und Dungeon-Eingänge auffindbar machen. Koordinaten, Kartenmarkierungen und Wegpunkte anbieten. TomTom, Questie, Polestar und weitere kompatible Add-ons optional anbinden. |
| Klassen und Talente | Für alle in Forever verfügbaren Klassen und Völker Klasse, Stufe und Talentverteilung erkennen. Wahrscheinliche Spezialisierung und Rolle ableiten. Empfehlungen für jede Stufe, PvE und PvP sowie Tank, Heilung und Schaden anbieten. Spielrichtung manuell wählen und wechseln. Eigene Builds speichern, importieren und exportieren. |
| Dynamische Guides | Klassen, Spezialisierungen, Fähigkeiten, Rotationen, Attributprioritäten, Gebiete, Levelrouten, Berufe, Goldfarmen, Dungeons und Raids abdecken. Inhalte an Stufe und Fortschritt anpassen. |
| Quests | Questketten und Vorquests, weitere Voraussetzungen, Start und Abgabe, Questgegenstände, Fundorte, Dropchancen und Belohnungen verbinden. |
| Dungeons und Raids | Instanzen mit Eingängen, Bossen, Mechaniken, Beutetabellen und passenden Empfehlungen verknüpfen. |
| Berufe und Herstellung | Berufe, Fertigkeitsstufen, Rezepte und deren Herkunft anzeigen. Materialbedarf, Einkaufslisten und Kosten berechnen. Berufskombinationen, Level-Guides und Farmrouten empfehlen. |
| Ausrüstung | Best-in-Slot-Listen nach Stufenbereich und Spezialisierung, Vergleich mit angelegten Gegenständen, persönliche Bewertung, Alternativen und Verzauberungen anbieten. Ziele und Fortschritt über Checklisten verfolgen. |
| Wirtschaft | Optional lokale Marktdaten etwa von Auctionator verwenden. Preisquelle und Aktualität anzeigen. Kaufen, Farmen und Herstellen vergleichen, Gewinnmargen schätzen und Einkaufslisten sowie Goldfarm-Empfehlungen einbeziehen. |
| Charaktere | Eigene Charaktere mit Inventar, Bank, Gold, Berufen, erlernten Rezepten und individuellem Fortschritt überblicken. Materialien charakterübergreifend planen und den letzten bekannten Stand anzeigen. |
| Persönlicher Assistent | Ziele und Fortschritt zusammenführen. Fehlende Voraussetzungen erkennen und geeignete Aktivitäten priorisieren, etwa Talente, Ausrüstung, Berufe, Quests, Dungeons und Levelgebiete. Die Gründe für die Reihenfolge sichtbar machen. |

## Bedienung und Personalisierung

- Eine eigenständige, moderne, übersichtliche und WoW-kompatible Oberfläche mit Dashboard, Items, Quests, NPCs, Karte, Dungeons und Raids, Klassen und Talenten, Guides, Ausrüstung, Berufen, Wirtschaft, Charakteren und Einstellungen vorsehen.
- Über eine zentrale Suche alle aktivierten Wissensbereiche verbinden. Treffer nach Typ unterscheiden und über Querverweise zugehörige Informationen erreichbar machen.
- Jedes Fachmodul einzeln konfigurieren und deaktivieren können. Die Einstellungen müssen eine spätere Reaktivierung erlauben.
- Deutsch und Englisch von Anfang an für Bedienung und Inhalte berücksichtigen. Weitere Sprachen sollen ergänzbar sein. Fehlende Übersetzungen erkennbar machen.
- Die manuelle Spielrichtung hat Vorrang vor abgeleiteten Rollen. Bei uneindeutiger Talentverteilung die Unsicherheit anzeigen. Empfehlungen sollen mit den verfügbaren Angaben zu Charakter, Fortschritt und Spielweise nachvollziehbar sein.
- Automatische Talentvergabe bleibt eine offene Option und ist in v0.3.0 nicht enthalten. Sie kommt ausschließlich nach Nachweis der technischen Machbarkeit und Richtlinienkonformität infrage. Bis dahin beschränkt sich der Assistent auf Planung und Empfehlungen.

## Übergreifende Anforderungen

- **Forever hat Vorrang.** Abweichende Versionen, fehlende Angaben, Schätzungen und unbestätigte Informationen sichtbar unterscheiden. Keine ungeprüfte Übernahme aus Classic oder anderen Spielvarianten.
- **Offline nutzbar.** Das Add-on benötigt keinen direkten Internetzugriff. Aktualisierte Datenpakete sollen sich langfristig extern erzeugen lassen. Optionale Abhängigkeiten dürfen bei Ausfall die Grundfunktionen nicht blockieren.
- **Ressourcenschonend.** CPU- und RAM-Verbrauch gering halten. Große Bestände möglichst verzögert laden, Suchindizes gezielt einsetzen und Zwischenspeicher begrenzen.
- **Wartbar.** Datenhaltung, Spiellogik, Benutzeroberfläche und Integrationen trennen. Fehler eingrenzen und einen zuschaltbaren Debug-Modus vorsehen.
- **Dauerhaft speicherbar.** Accountweite und charakterbezogene SavedVariables versionieren und bei Änderungen migrieren. Ein Datenpaketwechsel soll persönliche Listen und Fortschritt erhalten.
- **Regelkonform.** Tatsächliche Lua-APIs und Interface-Version im Forever-Client prüfen. Geschützte Aktionen und eingeschränkte Werte respektieren. Blizzard-Richtlinien und Nutzungsrechte jeder Datenquelle beachten.
