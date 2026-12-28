# Testbericht und bekannte Grenzen

[Übersicht](../README.md) · 28.12.2026 · v0.2.0-alpha

**Automatisierte Prüfung bestanden. Die Ingame-Abnahme ist offen.** Es stand kein startbarer WoW-Forever-Client zur Verfügung. Die [Simulation](../tests/wow.lua) prüft Logik, Schnittstellenaufrufe und Anordnung. Darstellung und Schutzmechanismen des echten Spiels kann sie nicht nachweisen.

## Durchgeführte Prüfungen

| Bereich | Ergebnis |
| --- | --- |
| Import | Zweimal aus denselben Rohdateien, alle neun Ausgabedateien bytegleich |
| Datenintegrität | Alle Verweise, Positionen und Anzahlen geprüft. Kein Feldwert eines verbliebenen v0.1-Gegenstands verloren |
| Build | Zwei Durchläufe ergeben dieselbe ZIP. Alle Lua-Dateien mit luac 5.1 übersetzt |
| Texte | Jeder Text in Deutsch und Englisch, keine fehlenden Schlüssel |
| Client-Simulation | [18 getrennte Sitzungen](../tests/client.lua), alle bestanden |
| GitLab | [Pipeline 673](https://git.thac.dev/Pandakrieger12/ForeverNexus/-/pipelines/673) erfolgreich, ZIP mit gleicher Prüfsumme wie lokal |
| Kontrast | Alle Textrollen in fünf Themes mindestens 4,5:1 |

Die Sitzungen decken ab:

- **Start** · Ersteinrichtung in beiden Sprachen und allen Themes, Schnelleinrichtung, Abbruch, Login im Kampf, Unterbrechung durch Kampf
- **Update** · Übernahme eines v0.1-Speicherstands, Neuerungen genau einmal, nur neue Assistentenschritte, stille Hinweise bei kleinen Updates, neuer Charakter mit allen vier Möglichkeiten, neueres Schema nur lesend, beschädigter Speicherstand
- **Daten** · fehlende und einzelne Datenpakete, alle 37.645 Detailseiten, Rückverweise in beide Richtungen, jeder angebotene Filterwert, jede Sortierung, Questreihen ohne Schleifen
- **Bedienung** · globale Suche, Verlauf, Favoriten, Filter der v0.1, abgeschaltete Module, Seitenlayout bei Schriftgröße 16
- **Karte** · Markierungen aller 56 Karten, Klicks, Wegpunkte mit Spielkarte, TomTom und Polestar, defekte Fremd-Add-ons, Kampfsperre

Die Oberfläche wurde zusätzlich in 15 [gezeichneten Vorschauen](../tests/preview.lua) angesehen. Dabei fielen eine leere Schaltfläche, doppelte Kartenknöpfe und irreführende Bezeichnungen auf. Sie sind behoben.

### Messwerte der Simulation

Lokaler Rechner, Lua 5.1, keine Ingame-Messung.

| Vorgang | Dauer | Speicher danach |
| --- | ---: | ---: |
| Nach dem Login | – | 0,6 MB |
| Gegenstände und Rezepte laden | 0,19 s | 18 MB |
| NPCs, Objekte, Dungeons, Zonen laden | 0,12 s | 28 MB |
| Quests laden | 0,10 s | 35 MB |
| Erste globale Suche | 92 Frames | 39 MB |
| Weitere globale Suche | 42 Frames, zusammen 22 ms | 39 MB |

## Noch im Spiel prüfen

- [ ] Frisches Profil auf deDE und enUS. Assistent, alle Themes und Rahmen, Schriftbreiten, kleine Auflösung und UI-Skalierung ansehen.
- [ ] Update von v0.1.0-alpha mit vorhandenen Einstellungen und Favoriten. Vorher die SavedVariables sichern.
- [ ] Weltkarte öffnen, Ebenen umschalten, Markierungen anklicken und Wegpunkte setzen. Im Kampf auf blockierte Aktionen achten.
- [ ] Koordinaten an mehreren bekannten NPCs und Dungeoneingängen vergleichen, auch in Hauptstädten.
- [ ] Queststatus vor Annahme, im Log, abgabebereit und nach Abgabe. Wiederholbare Quests gesondert.
- [ ] Berufsfenster öffnen und gelernte Rezepte vergleichen.
- [ ] Tooltips an Taschen, Händlern, Auktionshaus und Vergleichsfenstern prüfen, auch zusammen mit anderen Tooltip-Add-ons.
- [ ] TomTom, Polestar, Auctionator und Questie einzeln zuschalten.
- [ ] Erkannte Spezialisierung, Charakterwechsel, eigene und kopierte Einstellungen.
- [ ] Ausrüstungsvergleich mit Ringen, Schmuck und Zweihandwaffen, Chatlink ohne Absenden.
- [ ] Ruckler beim ersten Laden der drei Datenpakete, Speicher und Leerlauf messen.

## Bekannte Einschränkungen

- Datenlücken beschreibt der [Datenumfang](import.md#was-noch-fehlt). Referenzangaben können in Forever falsch sein.
- Bosse zeigen beobachtete Fähigkeiten statt vollständiger Mechaniken. Zugangsvoraussetzungen sind nicht erfasst.
- NPCs in Dungeons haben meist keine eigene Position. Der Wegpunkt führt dann zum Eingang.
- Bei mehreren möglichen Vor- oder Folgequests endet die angezeigte Questreihe. Die Alternativen stehen darunter.
- Jedes Datenpaket lädt beim ersten Zugriff in einem Stück. Die globale Suche lädt alle drei nacheinander.
- Questie bietet keine öffentliche Schnittstelle. Bei doppelten Questsymbolen die eigene Kartenebene abschalten.
- Spielstil und Ziele wirken sich noch nicht aus.
