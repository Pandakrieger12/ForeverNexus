# Datenbestand und reproduzierbarer Import

[Übersicht](../README.md) · 28.12.2026 · Schema 1

## Umfang

| Merkmal | Gegenstände | Beziehungen |
| --- | ---: | ---: |
| Englisch | 19.483 | |
| Deutsch | 19.294 | |
| Mindestens eine Bezugsquelle oder Herstellung | 6.292 | |
| Beobachtete Beute | 2.226 | 8.639 |
| Händler | 1.462 | 6.725 |
| Questbelohnungen | 801 | 855 |
| Herstellung | 1.969 | 1.976 |
| Mit abgeglichenen Herstellungsmaterialien | 1.939 | |
| Verkaufswert im Paket | 9.563 | |
| Waffentempo über null | 1.886 | |
| Set-ID | 815 | |
| Konflikte | 147 | |

Die Kategorien überschneiden sich. Die Zahl aller tatsächlich verfügbaren Forever-Gegenstände ist unbekannt. Die 32.349 Einträge der gemischten Quelldatei sind kein geeigneter Nenner für eine Abdeckungsquote.

## Eingänge und Regeln

1. [ForeverDB von Fatedfr](https://github.com/foreverfraddons/forever-db/releases/tag/latest) liefert die Ausgangstabellen in `forever.json.gz`. Der verwendete Stand hat die Revision `24018f707fae36b0`. Das [Datenformat](https://github.com/foreverfraddons/forever-db/blob/main/README.md) unterscheidet gemischte Datensätze von Zusatzinformationen aus dem Forever-Client.
2. Das [Community Data Pack](https://docs.wowaddons.gg/guides/data-pack) enthält die SQLite-Datei für den Abgleich. Nur als Community-Beobachtungen ausgewiesene Quellenbeziehungen und vorhandene englische Namen der Quellen werden daraus exportiert. Die Clienttabellen des Packs dienen zum Gegenprüfen.
3. Als nicht implementiert markierte Items scheiden aus. 19.093 Datensätze sind mit Forever-ItemSparse über die Tabelle `iinfo` verknüpft. Weitere 390 stimmen bei ID, englischem Namen und Typ mit dem Forever-Paket überein. Diese erhalten keine ungeprüften Klassen-, Volks-, Ruf- oder Fertigkeitsmasken. Bei Konflikten werden abweichende numerische Felder dieser Zusatzgruppe ausgelassen. Bei ItemSparse-Treffern bleibt der Fatedfr-Wert mit einem Konflikthinweis erhalten. Die Belege gelten für die ID und decken nicht zwangsläufig jedes Feld oder jede Übersetzung ab.
4. Preisangaben werden nur bei Übereinstimmung in beiden Paketen und positiven Werten übernommen. Ohne verlässliche Preise bleiben die Felder leer. Herstellungsbeziehungen erfordern übereinstimmende Zauber-, Berufs- und Produkt-IDs. Materialien erfordern einen identischen Satz aus IDs und Mengen. Keine Classic-Dropraten oder fremden Auktionshausdaten.
5. Die Beuteansicht berechnet den Schätzwert aus beobachteten Treffern und Öffnungen, getrennt nach NPC oder Objekt und Beruf. Sie addiert keine potenziell überlappenden Sammlungen. Auch bei einer einzelnen Beobachtung bleibt die Stichprobe sichtbar.
6. Im Spiel ergänzt der Client geladene Details. Die Suche nutzt den unveränderlichen Paketstand. Eine fehlende Übersetzung erhält die Markierung `[EN]`.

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

Unterschiede bei neuen Versionen sind zu erwarten. Änderungen an Quellen, Verteilungen, Konfliktzahlen und Stichproben kontrollieren. Für einen identischen Nachbau mit denselben Rohdateien müssen auch die normalisierten Dateien bytegleich sein. Erst nach fachlicher und lizenzrechtlicher Prüfung die beiden Dateien aus dem Kandidatenverzeichnis nach `data/` übernehmen, Hinweise aktualisieren und `tools/check.sh` ausführen. Das Repository enthält die bevorzugte bearbeitbare Zwischenform. Damit ist der Installations-Build unabhängig von der künftigen Verfügbarkeit der Roharchive.

## Dateiformat

Jede Zeile in [items.jsonl](../data/items.jsonl) besteht aus ID, Feldliste gemäß Manifest und Quellenliste. Fehlendes bleibt `null`. Die Flags `f` und `x` stehen für den ItemSparse-Bezug und einen Feldkonflikt. Die übrigen Flags entsprechen den folgenden typisierten Verweisen.

| Kürzel | Reihenfolge nach dem Kürzel |
| --- | --- |
| d | Quellen-ID, NPC oder Objekt, Treffer, Öffnungen, Beruf, englischer Name |
| v | NPC-ID, beschränkter Vorrat, englischer Name |
| q | Quest-ID, Menge, Auswahlbelohnung, englischer Name |
| c | Zauber-ID, Fertigkeits-ID, Liste aus Material-ID und Menge |

Der Generator erzeugt Lua-Dateien mit höchstens 800 Gegenständen pro Block und separate Sortierindizes. `python3 tools/build.py --data-only build/generated` erzeugt nur die Daten und das XML-Ladeverzeichnis. Bei Schemawechseln müssen Import, Manifest, Laufzeitprüfung und Tests gemeinsam angepasst werden.
