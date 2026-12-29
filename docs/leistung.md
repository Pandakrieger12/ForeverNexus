# Leistungsbericht

[Übersicht](../README.md) · 29.12.2026 · v0.5.0-alpha

**Gemessen außerhalb des Spiels**, mit Lua 5.1 auf einem lokalen Rechner. Die Werte zeigen Verhältnisse und Rückschritte. Der Spielclient hat einen eigenen Interpreter und andere Hardware, Messungen dort folgen in Phase 6. Wiederholen mit `lua5.1 tests/perf.lua`.

## Vorher und nachher

| Datenpaket | v0.4.0 laden | v0.5.0 laden | v0.4.0 Speicher | v0.5.0 Speicher nach dem Laden |
| --- | ---: | ---: | ---: | ---: |
| Gegenstände und Rezepte | 249 ms | 43 ms | 22,0 MB | 5,5 MB |
| Welt | 77 ms | 23 ms | 10,4 MB | 3,8 MB |
| Quests | 54 ms | 17 ms | 6,4 MB | 2,5 MB |

Der frühere Einzelblock von 249 ms war die auffälligste Verzögerung. Die Ursache war, dass jedes Paket vollständig als Lua-Tabellen entstand. Jetzt enthält es Textabschnitte zu je 200 Einträgen. Einen Abschnitt übersetzt das Add-on erst, wenn ein Eintrag daraus gebraucht wird. Eine einzelne Detailseite öffnet daher nur wenige Abschnitte.

**Grenze:** Eine Suche über alles und der Assistent brauchen am Ende doch alle Einträge. Danach liegt der Verbrauch mit rund 48 MB etwa so hoch wie bisher, obwohl die Datenbank mehr Angaben enthält.

## Einzelne Vorgänge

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
