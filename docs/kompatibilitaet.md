# Kompatibilität

[Übersicht](../README.md) · Recherche vom 29.12.2026 · v0.6.0-alpha

Forever Nexus braucht kein anderes Add-on. Fehlt eine Schnittstelle oder ändert sie sich, nutzt es den Ersatzweg. Jeder Aufruf ist abgesichert, die [Simulation](../tests/client.lua) prüft fehlende, unvollständige und fehlerhafte Schnittstellen. **Das Zusammenspiel im laufenden Spiel ist noch nicht geprüft.**

## Angebundene Add-ons

| Add-on | Geprüfte Version | Nutzung | Schnittstelle | Ersatz |
| --- | --- | --- | --- | --- |
| [TomTom](https://www.curseforge.com/wow/addons/tomtom) | 4.5.0 | Wegpunkt mit Pfeil | `TomTom:AddWaypoint`, öffentlich | Wegpunkt des Spiels |
| Polestar | 0.5.1 | Navigation | `Polestar.Nav.API.Navigate`, öffentlich | Wegpunkt des Spiels |
| [Auctionator](https://www.curseforge.com/wow/addons/auctionator) | 361 | Marktpreis, Alter, Einkaufsliste per Klick | `Auctionator.API.v1`, öffentlich | Eigene Suchen und Preise |
| [Questie](https://github.com/Questie/Questie/tree/master/Public) | 12.23.0 | Aktive Quest hervorheben, per Klick | `Questie.API.SetFocusQuest`, öffentlich und laut Projekt stabil | Schaltfläche entfällt |
| TradeSkillMaster | 4.15.9 laut Drittangabe | Marktpreis | `TSM_API.GetCustomPriceValue`. Für Forever nicht bestätigt, **deshalb normalerweise aus** | Auctionator, eigene Suchen |

„Geprüft“ heißt: Version und Schnittstelle in öffentlichen Quellen nachgeschlagen. Bei Auctionator ist der Quelltext der Forever-Fassung nicht öffentlich, die Signaturen stammen aus drei unabhängigen Add-ons.

## Nebeneinander ohne Datenaustausch

| Add-on | Befund |
| --- | --- |
| AtlasLoot Classic Forever 1.8.4 | Keine dokumentierte Schnittstelle. Eigener Befehl `/al`, keine Überschneidung |
| Forever Atlas 1.0.53 | Keine dokumentierte Schnittstelle. Eigener Befehl `/fa` |
| Bagnon 12.1.20 | Alle Rechte vorbehalten, keine Schnittstelle. Forever Nexus liest Taschen und Bank selbst und greift nicht auf dessen Daten zu |
| BugGrabber, BugSack | Sammeln auch Fehler von Forever Nexus. Der Fehlerbehandler des Spiels bleibt unberührt |
| DBM, BigWigs, Details | Keine Berührungspunkte. Die Lizenzen von DBM und BigWigs erlauben keine Übernahme ihrer Daten |

Einstellungen · Add-ons zeigt den Zustand jedes erkannten Add-ons: nicht installiert, installiert und nicht geladen, erkannt oder Schnittstelle verfügbar.

## Funktionen des Spiels

Jede genutzte Funktion, jedes Ereignis und jede Vorlage ist im Forever-UI-Export für Build 1.60.1.71619 vorhanden. `C_Map.OpenWorldMap` ist dort als eingeschränkt markiert und wird nur außerhalb des Kampfs nach einem Klick aufgerufen. Antworten, die das Spiel schützt, behandelt das Add-on als unbekannt.

## Regeln

- Nur öffentlich dokumentierte Funktionen, nie interne Tabellen anderer Add-ons.
- Eine nicht für Forever bestätigte Schnittstelle bleibt aus, bis du sie einschaltest.
- Keine globalen Funktionen, Fehlerbehandler oder Rahmen des Spiels überschreiben.
- Eigene globale Namen: `ForeverNexusDB`, `ForeverNexusCharacter`, `ForeverNexusPinMixin`, die vier Datentabellen `ForeverNexusData`, `ForeverNexusWorld`, `ForeverNexusQuests`, `ForeverNexusGuides` und die Befehle `/fn` und `/forevernexus`.
- Doppelte Questpunkte neben Questie: Die Questebene von Forever Nexus ist normalerweise aus.

**Bekannter möglicher Konflikt:** Nutzt ein anderes Add-on ebenfalls `/fn`, bleibt `/forevernexus` und das Minimap-Symbol.
