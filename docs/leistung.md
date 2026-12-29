# Leistungsbericht

[Übersicht](../README.md) · 29.12.2026 · v0.6.0-alpha

**Gemessen außerhalb des Spiels**, mit Lua 5.1 auf einem lokalen Rechner. Die Werte zeigen Verhältnisse und Rückschritte. Der Spielclient hat einen eigenen Interpreter und andere Hardware, Messungen dort stehen aus. Wiederholen mit `lua5.1 tests/perf.lua`.

## v0.6.0 gegenüber v0.5.0

Dasselbe Messprogramm, sieben abwechselnde Läufe, Median. Spanne in Klammern, wo sie zählt.

| Vorgang | v0.5.0 | v0.6.0 |
| --- | ---: | ---: |
| **Längste Pause beim Suchen** | **20,2 ms** (bis 24,4) | **9,3 ms** (bis 13,5) |
| Ein Gegenstand, erster Zugriff | 1,0 ms | 0,5 ms |
| Seite Gegenstände | 47 ms | 34 ms |
| Karte mit allen Ebenen, erster Aufruf | 17 ms | 14 ms |
| Kern-Add-on laden und anmelden | 24 ms | 22 ms |
| Gegenstände und Rezepte laden | 30 ms | 33 ms |
| Welt · Quests laden | 23 · 15 ms | 23 · 16 ms |
| Erste Suche in allen Daten, zusammen | 516 ms | 535 ms |
| Zweite Suche, zusammen | 30 ms | 27 ms |
| Ausrüstungsplan, im Hintergrund | 49 ms | 58 ms |
| 1000 Gegenstands-Tooltips | 35 ms | 38 ms |
| 100 × Taschen geändert, Fenster zu | 60 ms | 62 ms |
| 100 × Quest angenommen, Fenster zu | 54 ms | 66 ms |
| 100 × Fenster auf und zu | 1171 ms | 1306 ms |
| Speicher nach dem Start · nach voller Suche | 1,5 · 48 MB | 1,6 · 48 MB |

**Ergebnis:** Der spürbare Ruckler beim Suchen ist etwa halbiert. Einzelne andere Vorgänge kosten bis zu einem Fünftel mehr, weil jede Antwort des Spiels jetzt geprüft wird und der Plan mehr Quellen vergleicht. Je Ereignis sind das rund 0,1 ms, je Fensteröffnen rund 1 ms. Der Plan verteilt sich auf viele Bilder. Viele Unterschiede liegen in der Schwankung der Messung.

Bei wiederholten Durchgängen durch alle Seiten mit je 20 Ereignisschüben entstanden in der Simulation keine neuen Bedienelemente, der Speicher blieb bis auf höchstens 250 KB gleich. Bei geschlossenem Fenster läuft kein Zeitgeber.

## v0.5.0 gegenüber v0.4.0

| Datenpaket | v0.4.0 laden | v0.5.0 laden | v0.4.0 Speicher | v0.5.0 Speicher nach dem Laden |
| --- | ---: | ---: | ---: | ---: |
| Gegenstände und Rezepte | 249 ms | 43 ms | 22,0 MB | 5,5 MB |
| Welt | 77 ms | 23 ms | 10,4 MB | 3,8 MB |
| Quests | 54 ms | 17 ms | 6,4 MB | 2,5 MB |

Der frühere Einzelblock von 249 ms war die auffälligste Verzögerung. Die Ursache war, dass jedes Paket vollständig als Lua-Tabellen entstand. Jetzt enthält es Textabschnitte, seit v0.6.0 zu je 80 Einträgen. Einen Abschnitt übersetzt das Add-on erst, wenn ein Eintrag daraus gebraucht wird. Eine einzelne Detailseite öffnet daher nur wenige Abschnitte.

**Grenze:** Eine Suche über alles und der Assistent brauchen am Ende doch alle Einträge. Danach liegt der Verbrauch mit rund 48 MB etwa so hoch wie bisher, obwohl die Datenbank mehr Angaben enthält.

## Einzelne Vorgänge in v0.5.0

| Vorgang | Zeit | Zusätzlicher Speicher |
| --- | ---: | ---: |
| Kern-Add-on laden und anmelden | 20 ms | 1,5 MB |
| Klassen und Guides laden | 4 ms | 0,5 MB |
| Ein Gegenstand, erster Zugriff | 1,5 ms | 0,1 MB |
| Erste Suche in allen Daten, auf viele Bilder verteilt | 0,6 s zusammen, höchstens 9 ms am Stück | 30,7 MB |
| Zweite Suche | 25 ms zusammen | – |
| Ausrüstungsplan, im Hintergrund | rund 50 bis 100 ms zusammen, höchstens 2,4 ms am Stück | 0,8 MB |
| Persönlicher Assistent, im Hintergrund | 22 bis 38 ms zusammen, höchstens 5 ms am Stück | – |
| Karte mit allen Ebenen, erster Aufruf | 18 bis 25 ms | 0,3 MB |
| Dieselbe Karte erneut | 1,5 ms | – |
| Seiten zeichnen | 3 bis 31 ms | bis 1,1 MB |

Zur Einordnung: Bei 60 Bildern pro Sekunde dauert ein Bild 16,7 ms.

## Was sich geändert hat

- **Datenpakete** laden abschnittsweise. Namenstabellen und Sortierreihenfolgen entstehen beim ersten Gebrauch.
- **Hintergrundarbeit** pausiert nach 2 ms je Bild, auch beim Öffnen der Abschnitte. Im Kampf beginnt keine neue Berechnung.
- **Karte** merkt sich die Punkte der letzten sechs Karten. Nur Quests werden jedes Mal geprüft, weil sich ihr Status ändert.
- **Bedienelemente** werden wiederverwendet. Listen, Detailseiten, Einstellungen und Kartenpunkte legen keine neuen Elemente an, wenn genug vorhanden sind.
- **Leerlauf:** Bei geschlossenem Fenster laufen keine Zeitgeber. Taschen werden erst eine Sekunde nach der letzten Änderung gelesen.

## Im Spiel nachsehen

Einstellungen · Hilfe · Ressourcen zeigt den Speicher je Ordner und, falls der Client ihn anbietet, die Zeit je Bild. „Eigene Funktionen messen“ nennt Aufrufe, Summe und längsten Einzelwert je Funktion. Die Messung ist normalerweise aus und kostet dann nichts. Der Client weist Speicher nur je Add-on-Ordner aus, deshalb gibt es ihn nicht je Funktion.

## Offen

- Verhalten im echten Client, besonders das Übersetzen der Abschnitte mit `loadstring` und die Speicherbereinigung.
- Gegenstände und Quests teilen sich die großen Pakete. Eine weitere Aufteilung lohnt sich erst nach einer Messung im Spiel.
