# Forever Nexus

**v0.2.0-alpha · World of Warcraft: Forever 1.60.1 · Interface 16001**

Gegenstände, NPCs, Händler, Quests, Dungeons, Rezepte und die Weltkarte in einem Fenster, auf Deutsch und Englisch. Alles ist miteinander verknüpft und funktioniert ohne Internetzugriff und ohne zusätzliche Bibliotheken. Das ist eine Vorabversion: Sie ist mit einem simulierten Client automatisiert getestet, die [Abnahme im Spiel](docs/testbericht.md) steht aus.

[GitHub](https://github.com/Pandakrieger12/ForeverNexus) · [GitLab-Mirror](https://git.thac.dev/Pandakrieger12/ForeverNexus) · [Fehler melden](https://github.com/Pandakrieger12/ForeverNexus/issues)

## Installation

1. Den Client schließen und **ForeverNexus-v0.2.0-alpha.zip** entpacken. Aus dem Quellcode entsteht die ZIP erst durch den unten beschriebenen Build.
2. Alle vier Ordner nach `World of Warcraft/_forever_/Interface/AddOns/` kopieren: `ForeverNexus`, `ForeverNexus_Data`, `ForeverNexus_World` und `ForeverNexus_Quests`. Eine zusätzliche Ordnerebene verhindert das Laden.
3. Alle vier Einträge in der Add-on-Liste aktivieren. Beim ersten Login öffnet sich der Einrichtungsassistent. Die Schnelleinrichtung braucht zwei Klicks.

Beim Update von v0.1.0-alpha bleiben Einstellungen, Filter und Favoriten erhalten. Statt des Assistenten erscheint einmalig die Übersicht der Neuerungen.

## Benutzung

| Eingabe | Aktion |
| --- | --- |
| `/fn` oder `/forevernexus` | Fenster öffnen oder schließen |
| `/fn Donnerzorn`, `/fn Thunderfury`, `/fn 19019` | Alle Kategorien nach Name oder ID durchsuchen |
| `/fn favorites` · `/fn settings` | Favoriten · Einstellungen |
| `/fn setup` · `/fn changelog` | Einrichtungsassistent · Neuerungen |

- **Suche** durchsucht alles, jede andere Seite nur ihre Kategorie. Ohne Treffer führt eine Schaltfläche zur Suche in allen Kategorien.
- **Verknüpfungen** in den Details sind anklickbar. Die Pfeile oben führen zurück und vor. Das Nadelsymbol setzt einen Wegpunkt.
- **Karte** Pro Zone lassen sich Händler, Lehrer, Flugmeister, Dungeoneingänge, verfügbare Quests, seltene Gegner, Kräuter und Erze auf der Weltkarte des Spiels einblenden. Klick auf eine Markierung öffnet die Details, Umschalt-Klick setzt einen Wegpunkt.
- **Beutechancen** stehen immer mit Funden und Proben. Ab 100 Proben gelten sie als gemessen, darunter als geschätzt. Fehlt eine Stichprobe, steht dort „unbekannt“.
- **Referenz, unbestätigt** kennzeichnet Händler und Belohnungen, die in Forever noch niemand erfasst hat.
- **Tragbar · Möglich** ist eine Vorauswahl nach Platz, Stufe, Klasse, Volk und Fertigkeit. **Vom Client bestätigt** nutzt nur bereits geladene Itemdaten.
- **Rezepte** Einmal das Berufsfenster öffnen, danach kennt das Add-on die gelernten Rezepte dieses Charakters.

Design, Schriftgröße, Skalierung, Deckkraft und einzelne Funktionen lassen sich in den Einstellungen ohne Neuladen ändern, für das Konto oder nur für einen Charakter. TomTom, Polestar und Auctionator werden genutzt, falls vorhanden. Questie läuft parallel, bietet aber keine öffentliche Schnittstelle.

## Datenstand

| | Einträge | Mit deutschem Namen | In Forever beobachtet |
| --- | ---: | ---: | ---: |
| Gegenstände | 17.891 | 17.780 | Quelle bei 7.914 bestätigt |
| NPCs | 10.729 | 9.890 | 7.413 |
| Quests | 5.463 | 5.344 | 2.278 |
| Rezepte | 2.169 | 2.169 | 2.124 |
| Objekte | 1.306 | 1.225 | 882 |
| Dungeons und Raids | 31 | 31 | gelistet, noch nicht beobachtet |

Die Daten haben Lücken, und ein Eintrag garantiert keine Erhältlichkeit. [Umfang, Regeln und Vergleich mit v0.1.0](docs/import.md)

## Build und Tests

Python ab 3.11 sowie `lua5.1` und `luac5.1` bereitstellen, dann im Quellverzeichnis:

```sh
python3 tools/build.py   # Installation nach build/AddOns/, ZIP nach dist/
tools/check.sh           # Build, Datenprüfung und Client-Simulation
```

Der Build braucht kein Netzwerk. Nur für neue Daten ist der [externe Import](docs/import.md) nötig.

## Dokumentation im Repository

- [Funktionsumfang und langfristige Ziele](docs/anforderungen.md) · [Architektur](docs/architektur.md)
- [Quellen und Rechte](docs/datenquellen.md) · [Datenumfang und Import](docs/import.md)
- [Client- und API-Prüfplan](docs/client-pruefung.md) · [Testbericht und bekannte Grenzen](docs/testbericht.md)
- [Plattformen und Veröffentlichung](docs/plattformen.md) · [Fortschritt und Phase 3](docs/fortschritt.md) · [Changelog](CHANGELOG.md)

## English quick start

Extract **all four folders** into the Forever client's `Interface/AddOns/` directory, enable them and log in. The setup assistant opens once. Type `/fn` to search items, NPCs, quests, dungeons, recipes and zones by English or German name or ID. `/fn settings` changes language, theme and functions. This pre-release has been tested with a simulated client. In-game verification is pending.

Original code under [GPL-3.0-only](LICENSE). See [NOTICE.md](NOTICE.md) for ForeverDB by Fatedfr, WowAddons, third-party notices and game content. Independent community project.
