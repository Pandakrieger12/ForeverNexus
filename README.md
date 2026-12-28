# Forever Nexus

**v0.1.0-alpha · World of Warcraft: Forever 1.60.1 · Interface 16001**

Ein zweisprachiger Gegenstandskatalog mit Quellen, Favoriten und Ausrüstungsvergleich. Er funktioniert im Spiel ohne Internetzugriff durch das Add-on und ohne zusätzliche Bibliotheken. Die Alpha ist in Lua 5.1 automatisiert getestet. Ein Test im echten Forever-Client steht aus.

[GitHub](https://github.com/Pandakrieger12/ForeverNexus) · [GitLab-Mirror](https://git.thac.dev/Pandakrieger12/ForeverNexus) · [Fehler melden](https://github.com/Pandakrieger12/ForeverNexus/issues)

## Installation

1. Den Client schließen. Die erstellte **ForeverNexus-v0.1.0-alpha.zip** entpacken. Wer den Quellcode heruntergeladen hat, erzeugt die Installationsdatei zuerst mit dem unten beschriebenen Build.
2. Beide Ordner direkt nach `World of Warcraft/_forever_/Interface/AddOns/` kopieren. Die Dateien `ForeverNexus/ForeverNexus.toc` und `ForeverNexus_Data/ForeverNexus_Data.toc` müssen von dort aus erreichbar sein. Eine zusätzliche Ordnerebene verhindert das Laden.
3. Beide Einträge in der Add-on-Liste aktivieren. Das Datenpaket lädt erst beim ersten Aufruf des Katalogs. Zum ersten Öffnen außerhalb des Kampfes die Minimap-Schaltfläche oder `/fn` verwenden.

## Benutzung

| Eingabe | Aktion |
| --- | --- |
| `/fn` oder `/forevernexus` | Fenster öffnen oder schließen |
| `/fn Donnerzorn` oder `/fn Thunderfury` | Deutsche und englische Namen durchsuchen |
| `/fn 19019` | Exakte ID im aktiven Filter suchen |
| `/fn favorites` | Charakterbezogene Favoriten anzeigen |
| `/fn settings` | Einstellungen öffnen, auch bei deaktiviertem Item-Modul |

Die beiden Zahlenfelder je Stufenbereich geben Minimum und Maximum einschließlich der Grenzen an. Treffer per Mausrad oder Seitentasten durchblättern. Bei unerwartet leeren Ergebnissen Suchtext leeren **und** Filter zurücksetzen. Über Einstellungen lassen sich die aktuellen Filter als Standard speichern. Favoriten überstehen ein Zurücksetzen der Einstellungen.

- **Tragbar · Möglich** prüft Ausrüstungsplatz, Stufe und bekannte Klassen-, Volks- und Fertigkeitsvorgaben. Unbekannte Voraussetzungen bleiben möglich. **Client bestätigt** zeigt nur passende Einträge mit positivem Clientbefund aus dem lokalen Cache. Ein leerer Cache kann diese Auswahl stark verkleinern.
- **Klasse** prüft die Klassenbeschränkung des Gegenstands. Waffenfertigkeiten und Rüstungskenntnisse sind dadurch nicht vollständig bestimmt.
- **Herstellbar · Kein Eintrag** bedeutet, dass im geprüften Bestand kein Rezept vorliegt. Dropchancen sind Beobachtungen pro geöffneter Beutequelle. Der Grundpreis kann sich auf mehrere Exemplare beziehen.
- Das Item-Icon zeigt bei verfügbarem Clientlink den nativen Tooltip. Für einen Chatlink zuerst ein Chat-Eingabefeld öffnen. Das Add-on sendet keine Nachricht.
- Am freien Fensterkopf ziehen, um die Position zu speichern. Die Minimap-Schaltfläche lässt sich am Kartenrand verschieben. Die Fenstergröße passt sich an den verfügbaren Platz an.

## Datenstand

19.483 Einträge mit englischem Namen, davon 19.294 mit deutscher Übersetzung. Für 6.292 gibt es mindestens einen Quellen- oder Herstellungshinweis. 147 weisen Feldkonflikte auf. **Ein Eintrag in den Spieldaten garantiert keine aktuelle Erhältlichkeit.** Die angezeigten Clientinformationen können von den importierten Suchfeldern abweichen.

## Build und Tests

Im Quellverzeichnis mit Python ab 3.11 ausführen. Für die Tests zusätzlich Lua und luac 5.1 unter den Namen `lua5.1` und `luac5.1` bereitstellen.

```sh
python3 tools/build.py
tools/check.sh
```

Der lokale Build braucht kein Netzwerk. Er schreibt die Installation nach `build/AddOns/` und die ZIP nach `dist/`. Nur für Aktualisierungen ist der [externe Datenimport](docs/import.md) nötig.

## Dokumentation im Repository

- [Funktionsumfang und langfristige Ziele](docs/anforderungen.md) · [Architektur](docs/architektur.md)
- [Quellen und Rechte](docs/datenquellen.md) · [Datenumfang und Import](docs/import.md)
- [Client- und API-Prüfplan](docs/client-pruefung.md) · [Testbericht und bekannte Grenzen](docs/testbericht.md)
- [Plattformen und Veröffentlichung](docs/plattformen.md) · [Phase 2](docs/fortschritt.md) · [Changelog](CHANGELOG.md)

## English quick start

Extract **both folders** into the Forever client's `Interface/AddOns/` directory. Enable both add-ons and type `/fn` outside combat. Search by English or German name, or exact item ID. Use `/fn settings` to change the language. This alpha has been tested with a simulated Lua client. In-game verification is pending.

Original code under [GPL-3.0-only](LICENSE). See [NOTICE.md](NOTICE.md) for ForeverDB by Fatedfr, WowAddons, third-party notices and game content. Independent community project.
