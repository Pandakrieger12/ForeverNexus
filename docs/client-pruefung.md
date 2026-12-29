# Client- und API-Prüfplan

[Zur Übersicht](../README.md) · Stand 29.12.2026 · Die Lua-Simulation ist abgeschlossen. Lokale Ingame-Prüfungen stehen aus.

## Gewählte Zielversion

Die Alpha verwendet Interface 16001 für Forever 1.60.1. Alle genutzten Funktionen, Ereignisse und Vorlagen wurden zuletzt für v0.6.0-alpha in der API-Referenz für Build 71619 und im [Forever-UI-Export](https://github.com/Gethe/wow-ui-source/tree/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns) nachgeschlagen. Das belegt ihre Existenz, nicht ihr Verhalten im laufenden Spiel.

| Bereich | Genutzte Schnittstelle | Ersatz bei Ausfall |
| --- | --- | --- |
| Weltkarte | `WorldMapFrame:AddDataProvider`, `MapCanvasPinMixin` | Position als Text |
| Wegpunkte | `C_Map.SetUserWaypoint`, `C_SuperTrack`, TomTom `AddWaypoint`, Polestar `Nav.API.Navigate` | Position im Chat |
| Quests | `C_QuestLog.IsOnQuest`, `IsComplete`, `IsQuestFlaggedCompleted` | Status bleibt weg |
| Rezepte | `C_TradeSkillUI.GetAllRecipeIDs`, `GetRecipeInfo` | Hinweis, das Berufsfenster zu öffnen |
| Tooltips | `TooltipDataProcessor.AddTooltipPostCall` | Zusatzzeile entfällt |
| Talente | `C_ClassTalents.GetActiveConfigID`, `HasUnspentTalentPoints`, `C_Traits.GetConfigInfo`, `GetTreeNodes`, `GetNodeInfo`, `GetEntryInfo`, `GetDefinitionInfo` | Planung ohne eigene Punkte, Hinweis auf der Seite |
| Fähigkeiten | `C_SpellBook.IsSpellKnown`, `C_Spell.GetSpellDescription` | Kein Status „bekannt“, keine Beschreibung |
| Werte getragener Gegenstände | `C_Item.GetItemStats`, `GetItemCount` | Werte aus dem Datenpaket |
| Bestände | `C_Container.GetContainerNumSlots`, `GetContainerItemInfo`, `HasContainerItem`, `C_Bank.CanViewBank`, `FetchPurchasedBankTabIDs`, `FetchDepositedMoney`, `GetInboxNumItems`, `GetInboxHeaderInfo`, `GetInboxItem`, `GetMoney` | Letzter gespeicherter Stand mit Zeitpunkt |
| Auktionshaus, nur lesend | `C_AuctionHouse.GetBrowseResults`, `GetCommoditySearchResultInfo` nach Suchen des Spielers | Auctionator oder eigene Preise |
| Auctionator | `API.v1.GetAuctionPriceByItemID`, `GetAuctionAgeByItemID`, `RegisterForDBUpdate`, `ConvertToSearchString`, `CreateShoppingList` | Eigene Notizen, Liste als Text |
| Questie | `Questie.API.isReady`, `SetFocusQuest` | Schaltfläche entfällt |
| TradeSkillMaster, normalerweise aus | `TSM_API.GetCustomPriceValue` | Andere Preisquelle |
| Regelwerk statt Realm | `C_GameRules.IsGameRuleActive`, `UnitName` mit Nachname | Technischer Realmname, sonst ohne Zusatz |
| Ressourcen | `UpdateAddOnMemoryUsage`, `GetAddOnMemoryUsage`, `C_AddOnProfiler.GetAddOnMetric` | Anzeige entfällt |
| Datenabschnitte | `loadstring` | Ohne diese Funktion keine Daten, Hinweis auf der Seite |
| Design | `CreateFont`, `BackdropTemplate`, `NineSliceUtil`, Atlas `QuestBG-Parchment` | Einfacher Rahmen, Papierfarbe |

Den erreichten Prüfstand beschreibt der [Testbericht](testbericht.md), die Abnahme im Spiel die [Prüfliste](testplan-phase6.md).

## Was bereits bekannt ist

Die [Forever-Referenz von WowAddons](https://docs.wowaddons.gg/guides/lua-api) nennt **1.60.1, Interface 16001 und Lua 5.1** sowie moderne `C_*`-Namensräume. Ein [veröffentlichter Clienttest](https://github.com/daniam-dev/wow-forever-addons/blob/main/docs/compatibility.md) berichtet dieselben Werte für Build 71139. [ForeverDB.net](https://foreverdb.net/developers) zeigt bereits Datenbeispiele für Build 71619. Daraus lässt sich die lokal installierte Version nicht sicher ableiten.

Im Projektverzeichnis liegen weder ein Clientexport noch Messprotokolle vor. Die folgenden Funktionsnamen sind Prüfkandidaten. Auch eine im UI-Export vorhandene Funktion kann für Forever unpassende Werte liefern, erst später Daten bereitstellen oder in bestimmten Situationen eingeschränkt sein.

## Prüfreihenfolge für künftige Entwicklungsaufträge

Die ersten vier Prüfungen beeinflussen bereits das Grundsystem. Weitere Bereiche lassen sich vor dem jeweiligen Modul prüfen. Für jeden Test sind sowohl der Normalfall als auch der Ausfall des betreffenden Dienstes relevant.

| Bereich | Was im tatsächlichen Forever-Client zu prüfen ist | Konsequenz für den Entwurf |
| --- | --- | --- |
| 1. Laufzeit | Version, Build, Datum und Interface über `GetBuildInfo()` erfassen. Lua-Version über `_VERSION`, Sprache über `GetLocale()` prüfen. Spielvariante mit der gestarteten Installation und dem zugehörigen Blizzard-UI-Export abgleichen. | Erst damit Interface-Angabe, verfügbare Sprachmittel und geeignete API-Varianten festlegen. |
| 2. Start und Speicher | Reihenfolge und Argumente von `ADDON_LOADED`, `PLAYER_LOGIN` und `PLAYER_ENTERING_WORLD` beobachten. Accountweite und charakterbezogene SavedVariables bei UI-Neuladen, Neustart und Charakterwechsel prüfen. Alte, neuere und unvollständige Speicherstände berücksichtigen. | Initialisierung und Migration erst bei verfügbarem Zustand. Keine Vermischung von Charakteren oder stilles Zurücksetzen. |
| 3. Itemdaten | `C_Item.GetItemInfo`, `C_Item.RequestLoadItemDataByID` und `ITEM_DATA_LOAD_RESULT` auf Signatur, Rückgaben und tatsächliche Auslösung prüfen. Bekannte, noch nie geladene und ungültige IDs sowie Varianten desselben Items in beiden Sprachen vergleichen. | Eine Suche über den lokalen Bestand muss bei leerem Clientcache funktionieren. Fehlende Antwort, ungültige ID und fehlende Übersetzung unterscheiden. |
| 4. Laden und Oberfläche | `C_AddOns`, verzögertes Laden, optionale Abhängigkeiten, Frames, Tooltips und Einstellungen prüfen. Mit und ohne Detailpakete sowie bei geschlossenem Fenster testen. | Tatsächlich eingesparten RAM und Ladezeit messen. Bei fehlender Nachladefunktion kleinere Pakete oder verzögerten Indexaufbau bewerten. |
| Charakter und Ausrüstung | `UnitClass`, `UnitRace`, `UnitLevel`, Fraktion, stabile Charakterkennung, `GetInventoryItemLink` und Ausrüstungswechsel prüfen. Leere Plätze und noch unbekannte Werte einbeziehen. | Identität unabhängig vom Anzeigenamen halten. Vergleiche mit unvollständigen Daten entsprechend kennzeichnen. |
| Talente und Builds | `C_Traits`, `C_ClassTalents` und Forever-spezifische Talentfunktionen mit dem sichtbaren Talentbaum abgleichen. Ränge, freie Punkte, Voraussetzungen, Änderungen und Rücksetzungen prüfen. | Bei fehlender oder mehrdeutiger Zuordnung manuelle Planung erlauben. Importierte Builds vor Nutzung gegen Klasse, Stufe und Baumversion prüfen. |
| Quests und Instanzen | `C_QuestLog`, Abschlussstatus, wiederholbare Quests, Gruppenfortschritt und `GetInstanceInfo()` gegen sichtbare Spielzustände prüfen. | Eine fehlende Quest im Log belegt weder Abschluss noch erfüllte Vorbedingungen. Unbekannte Zustände nicht als Blockade werten. |
| Karte und NPCs | `C_Map`, Karten-IDs, Koordinaten, Stockwerke, Instanzen und zulässige Wegpunkte an bekannten Orten vergleichen. TomTom, Questie und Polestar einzeln auf Forever-Version und öffentliche Schnittstelle prüfen. | Ohne eindeutige Karte keine irreführende Markierung setzen. Ort und bekannte Koordinaten als Text anbieten. |
| Berufe und Bestände | `C_TradeSkillUI`, `C_Container`, Geldbestand, Bankereignisse und gelernte Rezepte bei geöffneten und geschlossenen Fenstern prüfen. | Nur bestätigte Bestände aktualisieren. Eine geschlossene Bank darf einen gespeicherten Bestand nicht auf null setzen. |
| Wirtschaft | [Auctionator für Forever](https://www.curseforge.com/wow/addons/auctionator) mit und ohne aktuelle Scans testen. Die öffentliche Preisabfrage, etwa `Auctionator.API.v1.GetAuctionPriceByItemID`, in der installierten Version verifizieren. Stückpreis, Währungseinheit, Markt, Varianten und Verfügbarkeit eines Zeitstempels prüfen. | Fehlende Preise verhindern eine belastbare Gewinnangabe. Unbekanntes Preisalter ausweisen. Keine Annahmen über interne Tabellen des Drittanbieters. |
| Kampf und Guides | Zulässigkeit von Anzeige und Verarbeitung getrennt prüfen. Kampfstatus, geschützte Frames, eingeschränkte Werte und blockierte Aktionen bei Kampfwechsel beachten. | Bei Einschränkungen auf statische Guides und manuell gewählte Profile zurückgreifen. Keine Verarbeitung gesperrter Informationen. |

## Richtlinien und Grenzen

Die [Blizzard-Richtlinie für UI-Add-ons](https://eu.forums.blizzard.com/en/wow/t/wow-user-interface-add-on-development-policy/1642) verlangt unter anderem kostenlose Bereitstellung, einsehbaren Code und Rücksicht auf die Spielleistung. Sie schließt Werbung und Spendenaufrufe im Add-on aus. Geprüft für v0.6.0-alpha: kostenlos, offener und lesbarer Code, keine Werbung oder Spendenaufrufe, keine automatischen Spielhandlungen, keine Umgehung von Sperren.

**Entscheidung seit v0.3.0 · keine automatische Talentvergabe.** Der UI-Export enthält Funktionen zum Kaufen und Übernehmen von Talenten. Ob Add-ons sie in Forever ohne Sperre aufrufen dürfen und ob das den Richtlinien entspricht, ist nicht nachgewiesen. Das Add-on ruft deshalb keine davon auf.

Für automatische Talentvergabe wären eine ausdrücklich unterstützte Schnittstelle, der Nachweis der zulässigen Bedienung einschließlich etwaiger Nutzereingaben und die Prüfung der geltenden Regeln erforderlich. Die bloße Existenz einer Funktion reicht dafür nicht aus. Bis zur Klärung bleiben Talentänderungen beim Spieler. Geschützte Aktionen, verborgene Optionen und Zugriffsbeschränkungen werden nicht umgangen.

**Entscheidung für v0.4.0 · keine Handlung ohne Klick.** Das Add-on startet keine Suche im Auktionshaus, kauft, verkauft und stellt nichts her, verschickt keine Post und bewegt nichts zwischen Taschen und Bank. Es liest nur Ergebnisse, die der Spieler selbst aufruft. Sammelrouten setzen je Klick einen Wegpunkt.

**Auctionator.** Die Forever-Version ist auf CurseForge gelistet. Ihr Quelltext ist nicht öffentlich zugänglich. Die Signaturen stammen aus drei unabhängigen Forever-Add-ons, die dieselben Funktionen aufrufen. Jeder Aufruf ist abgesichert, das Verhalten im Spiel ist offen.

**Bank.** Die Taschennummern 6 bis 14 (Charakterbank) und ab 15 (Accountbank) stammen aus dem UI-Export. Gelesen wird nur, was der Client als gekauft und sichtbar meldet.

## Nachweis und Messung

Pro Prüfung Datum, Spielvariante, Build, Interface, Sprache, Versionen beteiligter Add-ons, Ausgangszustand, Handlung, beobachtete Rückgaben oder Ereignisse und Einschränkungen festhalten. Ergebnis als **bestätigt**, **eingeschränkt**, **nicht verfügbar** oder **offen** markieren. Bei Buildwechsel betroffene Befunde erneut prüfen.

Für Leistungsentscheidungen dieselben Szenarien mit dokumentierter Datenmenge wiederholen. Kaltstart, erster und wiederholter Suchlauf, Öffnen eines Detailpakets sowie Leerlauf bei geschlossenem Fenster vergleichen. Ladezeit, Suchdauer, Speicher vor und nach dem Laden sowie CPU-Verbrauch soweit messbar erfassen. Grenzwerte erst nach einer Vergleichsmessung im Zielclient bestimmen.
