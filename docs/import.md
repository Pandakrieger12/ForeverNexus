# Datenaktualisierung

[Übersicht](../README.md) · 29.12.2026 · Schema 3 · Datenbankversion 2026.12.29.1

Wie vollständig jede Kategorie ist, steht in der automatisch erzeugten [Datenstatistik](datenbestand.md). Quellen und Rechte beschreibt [Datenquellen](datenquellen.md).

## Ablauf

```sh
python3 tools/fetch.py             # Quellen nach raw/ laden
python3 tools/update.py            # vergleichen und prüfen, ändert nichts an data/
python3 tools/update.py --accept   # dasselbe, danach data/ ersetzen und Version vermerken
python3 tools/update.py --restore 2026.12.29.1   # Stand vor dieser Version zurückholen
tools/check.sh                     # Paket bauen und alles testen
```

`tools/refresh.sh` führt alle Schritte nacheinander aus. Auf GitLab macht das der Auftrag `data_update`, von Hand oder nach einem Zeitplan. Er veröffentlicht und committet nichts, sondern liefert einen Vorschlag: Bericht, Patch und Test-ZIP. Nach der Durchsicht mit `git apply build/update/data.patch` übernehmen.

| Schritt | Aufgabe | Bricht ab, wenn |
| --- | --- | --- |
| [fetch.py](../tools/fetch.py) | Lädt die drei Quellen aus [sources.json](../tools/sources.json) ohne Konto und Token | Lizenztext geändert, Größe unplausibel, Archiv enthält keine erwarteten Dateien. Verknüpfungen und Pfade außerhalb des Ziels werden nie geschrieben |
| Import | Bildet aus den Rohdaten einen Kandidaten, läuft vom übrigen Python getrennt | Unbekanntes Schema, ungültige Werte |
| [update.py](../tools/update.py) | Vergleicht Kandidat und Bestand, schützt vorhandene Angaben, schreibt den Bericht | Quelle ist älter, eine Kategorie schrumpft zu stark, Talenttabellen ändern sich |
| Prüfung | Alle Verweise, Positionen, Anzahlen, Builds, Sets und Zugangsregeln | Irgendein Verweis ins Leere führt |
| Übernahme | Sicherung, dann Austausch jeder Datei in einem Schritt | – |

## Schutz vorhandener Angaben

1. **Beobachtetes bleibt.** Ein leerer oder schwächer belegter Wert ersetzt nie einen beobachteten.
2. **Widerspruch ist ein Konflikt.** Weichen zwei geprüfte Werte ab, bleibt der bisherige, bis [review.json](../data/review.json) entscheidet: `"new"`, `"old"` oder `{"value": …}`, jeweils mit Begründung. Offene Fälle stehen in `data/conflicts.json`.
3. **Größere Stichprobe gewinnt.** Das gilt für Beute, Münzen und Laufzeiten, jeweils als Ganzes.
4. **Verschwundenes bleibt markiert.** Nennt keine Quelle einen Eintrag mehr, bleibt er mit dem Datum erhalten. Das Add-on weist darauf hin, dass er veraltet sein kann.
5. **Rabatte sind keine Preise.** Kleinere Händlerpreise, die genau einem Ruf- oder Rangrabatt entsprechen, zählen nicht.
6. **Schwellen für das Ganze.** Weniger als 98 % der Einträge, 99 % der deutschen Namen oder 90 % einer Beziehungsart sperren das Update. Ausnahmen stehen bewusst unter `allow`.
7. **Rückweg.** Vor jeder Übernahme entsteht eine Sicherung in `raw/backup`. Zusätzlich hält Git jeden Stand.

Die [Tests](../tests/test_update.py) prüfen jede Regel, auch dass derselbe Stand keine Änderung ergibt.

**Erstes Update, 2026.12.29.1:** 4 neue NPCs und 4 neue Objekte. 277 Beutebeziehungen, die in der neuen Quelle fehlten, und 76 größere Stichproben blieben erhalten. 7.944 Rabattpreise wurden erkannt, nach der Korrektur blieb kein Konflikt offen.

## Regeln des Imports

1. **Kein Datensatz ohne Bezug zu Forever.** Übernommen wird nur, was beobachtet wurde, in Forever-spezifischen Quellen steht oder dem Forever-Client bekannt ist. 673 Quests, die der Client nicht kennt, sowie Einträge aus reinen Classic-Quellen entfallen.
2. **Beleg an jeder Beziehung.** `o` steht für beobachtet, `d` für in Forever-Quellen gelistet, `r` für eine unbestätigte Referenz. Das Add-on zeigt diesen Unterschied.
3. **Beute.** Beide Bestände enthalten Stichproben, die sich überschneiden können. Pro Quelle und Gegenstand zählt deshalb nur die größere. Eine Probe ist eine Leiche oder ein Behälter mit Beute. Leere Leichen fehlen, die Chance pro Kill kann daher etwas niedriger liegen.
4. **Widersprüche zwischen Quellen.** Weichen Preise oder Attribute ab, gilt der Wert des Forever-Clients. Die [Statistik](datenbestand.md#übereinstimmung-unabhängiger-quellen) zeigt, wie oft die Quellen übereinstimmen.
5. **Rezepte.** Bei abweichenden Materialien gelten die Angaben des Forever-Clients.
6. **Fähigkeiten von Bossen.** Beobachtete stehen mit Anzahl vorn. Weitere aus der Classic-Serverreferenz sind als Referenz gekennzeichnet. Taktiktexte gibt es nicht, weil keine geprüfte Quelle ihre Weitergabe erlaubt.
7. **Zeitweise Effekte.** Durchschnitt = Wert × Anteil der Wirkdauer. Nennt die Quelle nur eine Chance, gelten 20 Auslöser je Minute. Das ist eine eigene Annahme.
8. **Berechnete Werte.** Stufenbereiche von Dungeons folgen aus den Bossstufen, die der Zonen aus den Kreaturenstufen. Beides ist gekennzeichnet.

## Redaktionelle Dateien

[builds.json](../data/builds.json), [guides.json](../data/guides.json), [access.json](../data/access.json), [review.json](../data/review.json) und [changelog.json](../data/changelog.json) werden von Hand gepflegt. Ein Update fasst sie nicht an. Der Build prüft jede Talentverteilung, jeden Zauber, jedes Set, jede Zugangsregel und jeden Text.

**Gewichte.** `evidence` nennt die Herkunft: `sim` aus einer Vorgabe von WoWSims, `measured` selbst berechnet mit `wowsimcli` v1.0.163 (6.000 Durchläufe, 180 Sekunden, Vorgabe der jeweiligen Klasse), `own` geschätzt. Jägerwaffen wurden auf Waffen-DPS umgerechnet: Distanz 3,2 für den Geschützstil, 1,76 Distanz und 2,1 Nahkampf für den Wechselstil, 0,34 Distanz, 4,1 Waffenhand und 1,11 Schildhand für Nahkampf.

## Was noch fehlt

- 34 % der Gegenstände haben keine bekannte Quelle. Viele davon sind vermutlich nicht erhältlich, belegen lässt sich das nicht.
- Dropchancen gibt es nur für beobachtete Beute. Einträge aus Bosslisten haben keine Chance.
- 46 von 536 Materialien haben keine bekannte Quelle, 72 % der Bosse keine in Forever beobachteten Fähigkeiten.
- Zielpositionen fehlen bei 79 % der Quests, Zugangsregeln bei 21 Instanzen. Bei diesen ist offen, ob es eine Regel gibt.
- 3.226 anlegbare Gegenstände haben keine bekannten Werte und lassen sich nicht bewerten.
- Eine Lehrgebühr fehlt bei 125 von 468 Lehrerrezepten. Nur bei 10 % aller Rezepte ist die Lernstufe aus Forever belegt.
- 841 NPCs und 119 Quests haben keinen deutschen Namen in den Quellen. Kennt der Client ihn, ergänzt das Add-on ihn beim Öffnen, sonst steht dort `[EN]`.

## Verlauf der Gegenstände bis v0.3.0

| Merkmal | v0.1.0-alpha | v0.2.0-alpha | v0.3.0-alpha |
| --- | ---: | ---: | ---: |
| Einträge | 19.483 | 17.891 | 21.836 |
| Davon mit deutschem Namen | 19.294 (99,0 %) | 17.780 (99,4 %) | 21.205 (97,1 %) |
| Mindestens eine Quelle oder Herstellung | 6.292 (32,3 %) | 9.837 (55,0 %)* | 14.352 (65,7 %) |
| Davon ohne reine Referenzangaben | nicht unterschieden | 7.914 (44,2 %) | 10.311 (47,2 %) |
| Mit beobachteter Beute | 2.226 | 3.133 | 4.939 |
| Beziehungen zur Beute | 8.639 | 22.385 | 25.021 |
| Mit Händler | 1.462 | 2.243 | 2.413 |
| Beziehungen zu Händlern | 6.725 | 15.906 | 16.296 |
| Mit Questbelohnung | 801 | 2.516 | 2.786 |
| Beziehungen zu Questbelohnungen | 855 | 3.191 | 3.544 |
| Herstellbar | 1.969 | 2.156 | 2.226 |
| Auf Bosslisten | – | 596 | 1.810 |
| Als Material verknüpft | – | 536 | 536 |
| Lehrt ein Rezept | – | 1.645 | 1.715 |
| Für Quests benötigt | – | 2.682 | 2.754 |
| Feldkonflikte | 147 | 5 | 5 |

\* v0.2.0-alpha nannte 10.350. Darin waren 513 Rezept-Items ohne eigene Quelle enthalten. Die Zählung ist korrigiert.

**Neu in v0.3.0.** Der bisherige Abgleich verwarf 3.945 Gegenstände, für die ForeverDB keine vollständige Attributzeile hat, darunter viele Dungeon- und Raidstücke. Sie werden jetzt übernommen, wenn der Forever-Client die ID kennt und WoWSims denselben Gegenstand für Forever führt. Mindeststufe, Klassen und weitere Felder bleiben bei ihnen leer. Kein bisheriger Gegenstand ging verloren. Für 1.376 Gegenstände nennt WoWSims einen Fundort oder Bezugsweg, bei 1.245 davon ist es der einzige.

Beim Schritt von v0.1.0 zu v0.2.0 sank die Gesamtzahl, weil 1.592 Test-, Platzhalter- und Monsterausrüstungs-Einträge entfernt wurden. Alle übrigen Gegenstände haben ihre bisherigen Feldwerte behalten. Wie viele Gegenstände in Forever tatsächlich erhältlich sind, ist unbekannt.

## Dateiformat

Für jede Kategorie gibt es eine JSONL-Datei in [data/](../data/). Eine Zeile besteht aus ID, Feldliste gemäß Manifest und Beziehungen. Fehlendes bleibt `null`. Beziehungen sind Zeichenketten aus Verweisen: Buchstabe der Kategorie, ID, danach Werte mit Doppelpunkt.

| Buchstabe | Kategorie | | Beispiel | Bedeutung |
| --- | --- | --- | --- | --- |
| `i` | Gegenstand | | `n103:3:4` | Bei NPC 103 in 3 von 4 Proben gefunden |
| `n` | NPC | | `n54:100:5:2:300::o` | Preis, Stapel, Vorrat, Nachschub in Sekunden, Zusatzkosten, Beleg |
| `o` | Objekt | | `q12:1:1:o` | Quest 12, Menge, Auswahlbelohnung, Beleg |
| `q` | Quest | | `1429*1=473,360,481,402` | Karte 1429, die erste Position ist beobachtet, Angaben in Tausendsteln |
| `t`, `a`, `b`, `g` | Talent, Fähigkeit, Build, Guide | | `S10W539!*S36` | Werte je Buchstabe, `!` Sondereffekt, `~` Zufallswerte, nach `*` der geschätzte Durchschnitt eines zeitweisen Effekts |
| `r`, `d`, `z` | Rezept, Dungeon, Zone | | `n1+n2:394:i5,i6` | Bosse einer Begegnung, Nummer, Beuteliste |

`python3 tools/build.py --data-only build/generated` erzeugt nur die Datenpakete. Bei Schemawechseln müssen Import, Manifest, Laufzeitprüfung und Tests gemeinsam angepasst werden.
