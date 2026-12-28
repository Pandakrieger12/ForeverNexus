# Datenbestand und reproduzierbarer Import

[Übersicht](../README.md) · 28.12.2026 · Schema 2

## Vergleich der Gegenstände

| Merkmal | v0.1.0-alpha | v0.2.0-alpha |
| --- | ---: | ---: |
| Einträge | 19.483 | 17.891 |
| Davon mit deutschem Namen | 19.294 (99,0 %) | 17.780 (99,4 %) |
| Mindestens eine Quelle oder Herstellung | 6.292 (32,3 %) | 10.350 (57,9 %) |
| Davon ohne reine Referenzangaben | nicht unterschieden | 7.914 (44,2 %) |
| Mit beobachteter Beute | 2.226 | 3.133 |
| Beziehungen zur Beute | 8.639 | 22.385 |
| Mit Händler | 1.462 | 2.243 |
| Beziehungen zu Händlern | 6.725 | 15.906 |
| Mit Questbelohnung | 801 | 2.516 |
| Beziehungen zu Questbelohnungen | 855 | 3.191 |
| Herstellbar | 1.969 | 2.156 |
| Auf Bosslisten | – | 596 |
| Als Material verknüpft | – | 536 |
| Lehrt ein Rezept | – | 1.645 |
| Für Quests benötigt | – | 2.682 |
| Feldkonflikte | 147 | 5 |

Die Gesamtzahl sinkt, weil 1.592 Test-, Platzhalter- und Monsterausrüstungs-Einträge entfernt wurden. Alle übrigen Gegenstände haben ihre bisherigen Feldwerte behalten. Wie viele Gegenstände in Forever tatsächlich erhältlich sind, ist unbekannt.

## Neue Kategorien

| Kategorie | Einträge | Deutsch | Beobachtet | Verknüpfungen |
| --- | ---: | ---: | ---: | --- |
| NPCs | 10.729 | 9.890 | 7.413 | 9.536 mit Position, 3.590 mit Beute, 1.157 mit Warenangebot, 1.955 Questgeber, 221 Lehrer mit Rezepten, 324 mit Fähigkeiten |
| Objekte | 1.306 | 1.225 | 882 | 1.179 mit Position, 506 mit Inhalt, 322 Questgeber |
| Quests | 5.463 | 5.344 | 2.278 | 5.429 mit Start, 5.439 mit Abgabe, 2.749 mit Vorquest, 1.788 mit Item-Belohnung, 3.241 mit Ruf, 5.066 mit Zielbeschreibung |
| Rezepte | 2.169 | 2.169 | 2.124 | Alle mit Materialien, 1.637 mit Rezept-Item, 468 mit Lehrer |
| Dungeons und Raids | 31 | 31 | 0 | Alle mit Eingang, Bossen und Quests |
| Zonen | 56 | 56 | – | Zuordnung aus den Positionen |

Für NPCs liegen 84.019 Positionen vor, davon 12.927 in Forever beobachtet.

### Was noch fehlt

- Dropchancen sind nur für beobachtete Beute bekannt. 1.630 Einträge aus Bosslisten haben keine Chance.
- 4.984 Händlerangebote und 2.228 Questbelohnungen stammen nur aus Referenzquellen.
- Für viele Quests fehlen Zielpositionen. Einzelne Quests haben keine bekannte Zone.
- Kampfbeschreibungen, Zugangsvoraussetzungen der Dungeons, Empfehlungsstufen für Quests und vollständige Wiederkehrzeiten liegen in keiner geprüften Quelle vor. Die Felder bleiben leer.
- 839 NPCs und 119 Quests haben keinen deutschen Namen und erscheinen mit `[EN]`.

## Eingänge und Regeln

1. [ForeverDB von Fatedfr](https://github.com/foreverfraddons/forever-db/releases/tag/latest) liefert `forever.json.gz`, Revision `24018f707fae36b0`. Das [Community Data Pack](https://docs.wowaddons.gg/guides/data-pack) liefert eine SQLite-Datei mit Beobachtungen und Clienttabellen.
2. **Kein Datensatz ohne Bezug zu Forever.** Übernommen wird nur, was beobachtet wurde, in Forever-spezifischen Quellen steht oder dem Forever-Client bekannt ist. 673 Quests, die der Client nicht kennt, sowie Einträge aus reinen Classic-Quellen entfallen.
3. **Beleg an jeder Beziehung.** `o` steht für beobachtet, `d` für in Forever-Quellen gelistet, `r` für eine unbestätigte Referenz. Das Add-on zeigt diesen Unterschied.
4. **Beute.** Beide Bestände enthalten Stichproben, die sich überschneiden können. Pro Quelle und Gegenstand zählt deshalb nur die größere Stichprobe. Drei widersprüchliche Stichproben wurden ausgelassen. Eine Probe ist eine Leiche oder ein Behälter mit Beute. Leere Leichen sind nicht enthalten, die Chance pro Kill kann daher etwas niedriger liegen.
5. **Konflikte.** Weichen Preise oder Attribute ab, gilt der Wert des Forever-Clients. Verbleibende Widersprüche werden angezeigt.
6. **Rezepte.** Zauber, Beruf, Produkt und Materialien müssen in beiden Beständen übereinstimmen, wenn beide sie kennen. 45 Rezepte weichen bei den Materialien ab und verwenden die Angaben des Forever-Clients.
7. **Berechnete Werte.** Stufenbereiche von Dungeons folgen aus den Bossstufen, die der Zonen aus den Kreaturenstufen. Das Add-on kennzeichnet beides als berechnet.
8. **Prüfung.** Ein Verweis auf einen fehlenden Datensatz, eine ungültige Position oder eine abweichende Anzahl bricht den Build ab. Auslassungen stehen mit Grund und Anzahl im Abschnitt `report` des [Manifests](../data/manifest.json).

## Ablauf für eine Aktualisierung

Vor jedem neuen Import die mitgelieferten Lizenzen und das Quellschema prüfen. Unter [Datenquellen](datenquellen.md) und in [NOTICE.md](../NOTICE.md) stehen die bisherigen Befunde. Die URLs liefern veränderliche Veröffentlichungen. Originaldateien in einem privaten Arbeitsverzeichnis aufbewahren. Die Hashwerte des verwendeten Stands stehen im [Manifest](../data/manifest.json).

```sh
mkdir -p raw
curl --fail --location https://github.com/foreverfraddons/forever-db/releases/download/latest/forever.json.gz --output raw/forever.json.gz
curl --fail --location https://wowaddons.gg/petit-oeil/wowforever-donnees.zip --output raw/pack.zip
sha256sum raw/forever.json.gz raw/pack.zip
python3 tools/import_data.py raw/forever.json.gz raw/pack.zip --out build/candidate
diff -u data/manifest.json build/candidate/manifest.json
```

Unterschiede bei neuen Versionen sind zu erwarten. Änderungen an Quellen, Verteilungen, Konfliktzahlen und Stichproben kontrollieren. Für einen identischen Nachbau mit denselben Rohdateien müssen auch die normalisierten Dateien bytegleich sein. Erst nach fachlicher und lizenzrechtlicher Prüfung die Dateien aus dem Kandidatenverzeichnis nach `data/` übernehmen, Hinweise aktualisieren und `tools/check.sh` ausführen. Das Repository enthält die bevorzugte bearbeitbare Zwischenform. Damit ist der Installations-Build unabhängig von der künftigen Verfügbarkeit der Roharchive.

## Dateiformat

Für jede Kategorie gibt es eine JSONL-Datei in [data/](../data/). Eine Zeile besteht aus ID, Feldliste gemäß Manifest und Beziehungen. Fehlendes bleibt `null`. Beziehungen sind Zeichenketten aus Verweisen: Buchstabe der Kategorie, ID, danach Werte mit Doppelpunkt.

| Buchstabe | Kategorie | | Beispiel | Bedeutung |
| --- | --- | --- | --- | --- |
| `i` | Gegenstand | | `n103:3:4` | Bei NPC 103 in 3 von 4 Proben gefunden |
| `n` | NPC | | `n54:100:5:2:300::o` | Preis, Stapel, Vorrat, Nachschub in Sekunden, Zusatzkosten, Beleg |
| `o` | Objekt | | `q12:1:1:o` | Quest 12, Menge, Auswahlbelohnung, Beleg |
| `q` | Quest | | `1429*1=473,360,481,402` | Karte 1429, die erste Position ist beobachtet, Angaben in Tausendsteln |
| `r`, `d`, `z` | Rezept, Dungeon, Zone | | `n1+n2:394:i5,i6` | Bosse einer Begegnung, Nummer, Beuteliste |

`python3 tools/build.py --data-only build/generated` erzeugt nur die Datenpakete. Bei Schemawechseln müssen Import, Manifest, Laufzeitprüfung und Tests gemeinsam angepasst werden.
