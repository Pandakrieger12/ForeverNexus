# Forever Nexus

**v0.6.0-alpha · World of Warcraft: Forever 1.60.1 · Interface 16001**

Persönlicher Spielassistent, Talentplaner, Ausrüstungsplaner, Berufs- und Wirtschaftshilfe, Charakterübersicht, Guides und eine verknüpfte Datenbank mit Weltkarte in einem Fenster, auf Deutsch und Englisch. Alles ist miteinander verknüpft und funktioniert ohne Internetzugriff und ohne zusätzliche Bibliotheken. Das ist eine Vorabversion: Sie ist mit einem simulierten Client automatisiert getestet, die [Abnahme im Spiel](docs/testbericht.md) steht aus.

[GitHub](https://github.com/Pandakrieger12/ForeverNexus) · [GitLab-Mirror](https://git.thac.dev/Pandakrieger12/ForeverNexus) · [Fehler melden](https://github.com/Pandakrieger12/ForeverNexus/issues)

## Installation

1. Den Client schließen und **ForeverNexus-v0.6.0-alpha.zip** entpacken. Aus dem Quellcode entsteht die ZIP erst durch den unten beschriebenen Build.
2. Alle fünf Ordner nach `World of Warcraft/_forever_/Interface/AddOns/` kopieren: `ForeverNexus`, `ForeverNexus_Data`, `ForeverNexus_World`, `ForeverNexus_Quests` und `ForeverNexus_Guides`. Eine zusätzliche Ordnerebene verhindert das Laden.
3. Alle fünf Einträge in der Add-on-Liste aktivieren. Die Ordner müssen dieselbe Version haben, ein fremdes Paket lehnt das Add-on mit einem Hinweis ab. Beim ersten Login öffnet sich der Einrichtungsassistent. Die Schnelleinrichtung braucht zwei Klicks.

Beim Update bleiben Einstellungen, Filter, Favoriten und gelernte Rezepte erhalten. Statt der Ersteinrichtung erscheint einmalig die Übersicht der Neuerungen. Von dort lassen sich nur die neuen Funktionen einrichten.

## Benutzung

| Eingabe | Aktion |
| --- | --- |
| `/fn` oder `/forevernexus` | Fenster öffnen oder schließen |
| `/fn Donnerzorn`, `/fn Thunderfury`, `/fn 19019` | Alle Kategorien nach Name oder ID durchsuchen |
| `/fn assistent` · `/fn talente` · `/fn ausrüstung` · `/fn guides` | Persönliche Seiten, auch `assistant`, `talents`, `gear` |
| `/fn berufe` · `/fn wirtschaft` · `/fn charaktere` | Berufe, Preise und Charaktere, auch `professions`, `economy`, `characters` |
| `/fn favorites` · `/fn settings` | Favoriten · Einstellungen |
| `/fn setup` · `/fn changelog` | Einrichtungsassistent · Neuerungen |

- **Assistent** ist die Startseite. Er ordnet nächste Schritte nach Nutzen und nennt zu jedem den Grund. Ziele heben passende Einträge an, das Kreuz blendet einen Eintrag bis zur nächsten Stufe aus. Unter Einstellungen lässt sich stattdessen die Suche als Startseite wählen.
- **Talente** zeigt deine Punkte neben dem Build und markiert das nächste Talent. Spielrichtung und Rolle erkennt das Add-on, deine eigene Wahl hat Vorrang. Zum vorgeschlagenen Build nennt es Gründe und Alternativen. Eigene Builds lassen sich anlegen, speichern, exportieren und importieren, auch als Ziffern aus WoWSims. **Punkte vergibt das Add-on nie selbst.**
- **Ausrüstung** bewertet jeden Platz nach Build, Stufe und Zweck: Stufenaufstieg, Dungeons, Raids oder PvP. Unter jeder Verbesserung steht, was besser und was schlechter wird. Dazu kommen Quelle, Verzauberungen, Vergleichsset und Wunschliste. Gewichtungen unter Stufe 60 sind eine eigene Schätzung.
- **Berufe** zeigt den günstigsten bekannten Weg zur nächsten Fertigkeit, die Auftragsliste mit Materialbedarf, die Einkaufsliste nach Bezugsweg, Sammelrouten mit Wegpunkten und passende Berufskombinationen.
- **Wirtschaft** vergleicht Herstellungskosten und Erlös, den Verkauf aus den Taschen und Ziele zum Goldfarmen. Preise kommen aus Auctionator, aus eigenen Suchen im Auktionshaus oder von dir. Quelle und Alter stehen immer dabei, **ohne Preis erscheint kein Gewinn**.
- **Charaktere** sammelt Gold, Berufe, Taschen, Bank, Accountbank und Post aller Charaktere. Jeder Charakter erscheint nach seiner ersten Anmeldung, Bank und Post nach dem ersten Öffnen.
- **Guides** und **Klassen** passen Zonen, Dungeons, Rezepte und Fähigkeiten an Stufe, Quests und Fertigkeiten an.
- **Suche** durchsucht alles, jede andere Seite nur ihre Kategorie. Ohne Treffer führt eine Schaltfläche zur Suche in allen Kategorien.
- **Verknüpfungen** in den Details sind anklickbar. Die Pfeile oben führen zurück und vor. Das Nadelsymbol setzt einen Wegpunkt.
- **Karte** Pro Zone lassen sich Händler, Lehrer, Flugmeister, Dungeoneingänge, verfügbare Quests, seltene Gegner, Kräuter und Erze auf der Weltkarte des Spiels einblenden. Klick auf eine Markierung öffnet die Details, Umschalt-Klick setzt einen Wegpunkt.
- **Beutechancen** stehen immer mit Funden und Proben. Ab 100 Proben gelten sie als gemessen, darunter als geschätzt. Fehlt eine Stichprobe, steht dort „unbekannt“.
- **Referenz, unbestätigt** kennzeichnet Händler und Belohnungen, die in Forever noch niemand erfasst hat.
- **Tragbar · Möglich** ist eine Vorauswahl nach Platz, Stufe, Klasse, Volk und Fertigkeit. **Vom Client bestätigt** nutzt nur bereits geladene Itemdaten.
- **Rezepte** Einmal das Berufsfenster öffnen, danach kennt das Add-on die gelernten Rezepte dieses Charakters.

- **Hilfe** unter Einstellungen zeigt Versionen, aufgezeichnete Fehler und Ressourcen. Ein kopierbarer Diagnosebericht enthält keine Namen, Realms oder Ordner. Jede Funktion lässt sich einzeln zurücksetzen.

Design, Schriftgröße, Skalierung, Deckkraft und einzelne Funktionen lassen sich in den Einstellungen ohne Neuladen ändern, für das Konto oder nur für einen Charakter. TomTom, Polestar, Auctionator und Questie werden genutzt, falls vorhanden, TradeSkillMaster auf Wunsch. [Kompatibilität](docs/kompatibilitaet.md)

## Datenstand

| | Einträge | Mit deutschem Namen | In Forever beobachtet |
| --- | ---: | ---: | ---: |
| Gegenstände | 21.836 | 21.205 | Quelle bei 10.361 bestätigt |
| NPCs | 10.733 | 9.892 | 7.425 |
| Quests | 5.463 | 5.344 | 2.281 |
| Rezepte | 2.239 | 2.239 | 2.124 |
| Objekte | 1.310 | 1.228 | 886 |
| Dungeons und Raids | 31 | 31 | Läufe bei 30 aufgezeichnet |
| Talente · Fähigkeiten | 467 · 400 | 467 · 400 | aus WoWSims für Forever |
| Builds · Guides | 58 · 30 | 58 · 30 | 35 Builds aus WoWSims, 23 eigene Vorschläge |

Die Daten haben Lücken, und ein Eintrag garantiert keine Erhältlichkeit. Datenbankversion 2026.12.29.1. [Vollständigkeit je Kategorie](docs/datenbestand.md) · [Regeln und Aktualisierung](docs/import.md)

## Build und Tests

Python ab 3.11 sowie `lua5.1` und `luac5.1` bereitstellen, dann im Quellverzeichnis:

```sh
python3 tools/build.py   # Installation nach build/AddOns/, ZIP nach dist/
tools/check.sh           # Build, Datenprüfung und Client-Simulation
tools/refresh.sh         # Neue Quellstände holen, vergleichen, schützen, testen
lua5.1 tests/perf.lua    # Zeiten und Speicher messen
```

Der Build braucht kein Netzwerk. Nur `tools/refresh.sh` lädt [neue Quellstände](docs/import.md).

## Dokumentation im Repository

- [Funktionsumfang und langfristige Ziele](docs/anforderungen.md) · [Architektur](docs/architektur.md)
- [Quellen und Rechte](docs/datenquellen.md) · [Datenumfang und Import](docs/import.md)
- [Prüfliste für die Abnahme im Spiel](docs/testplan-phase6.md) · [Behobene und offene Fehler](docs/fehlerliste.md) · [Testbericht und bekannte Grenzen](docs/testbericht.md) · [Client- und API-Prüfung](docs/client-pruefung.md)
- [Datenstatistik](docs/datenbestand.md) · [Leistungsbericht](docs/leistung.md) · [Kompatibilität](docs/kompatibilitaet.md)
- [Plattformen und Veröffentlichung](docs/plattformen.md) · [Fortschritt](docs/fortschritt.md) · [Changelog](CHANGELOG.md)

## English quick start

Extract **all five folders** into the Forever client's `Interface/AddOns/` directory, enable them and log in. The setup assistant opens once. Type `/fn` for the assistant, talent planner, gear planner, professions, economy, characters and guides, or `/fn <name or ID>` to search the database in English or German. The add-on only recommends talents and never spends points, buys, sells or crafts. `/fn settings` changes language, theme and functions. This pre-release has been tested with a simulated client. In-game verification is pending.

Original code under [GPL-3.0-only](LICENSE). See [NOTICE.md](NOTICE.md) for ForeverDB by Fatedfr, WoWSims, WowAddons, third-party notices and game content. Independent community project.
