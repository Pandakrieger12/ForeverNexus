# Testbericht und bekannte Grenzen

[Übersicht](../README.md) · 28.12.2026 · v0.3.0-alpha

**Automatisierte Prüfung bestanden. Die Ingame-Abnahme ist offen.** Es stand kein startbarer WoW-Forever-Client zur Verfügung. Die [Simulation](../tests/wow.lua) prüft Logik, Schnittstellenaufrufe und Anordnung. Darstellung und Schutzmechanismen des echten Spiels kann sie nicht nachweisen.

## Durchgeführte Prüfungen

| Bereich | Ergebnis |
| --- | --- |
| Import | Zweimal aus denselben Rohdateien, alle Ausgabedateien bytegleich |
| Datenintegrität | Alle Verweise, Positionen und Anzahlen geprüft. Kein Gegenstand der v0.2 verloren. 17 Python-Tests |
| Build | Zwei Durchläufe ergeben dieselbe ZIP. Alle Lua-Dateien mit luac 5.1 übersetzt |
| Texte | Jeder Text in Deutsch und Englisch, keine fehlenden Schlüssel |
| Client-Simulation | [23 getrennte Sitzungen](../tests/client.lua), alle bestanden |
| GitLab | v0.3.0 bestand in [Pipeline 676](https://git.thac.dev/Pandakrieger12/ForeverNexus/-/pipelines/676) (Hauptzweig) und [Pipeline 677](https://git.thac.dev/Pandakrieger12/ForeverNexus/-/pipelines/677) (Beta-Upload). Die ZIP ist bytegleich mit dem lokalen Build |
| Kontrast | Alle Textrollen in fünf Themes mindestens 4,5:1 |

Die Sitzungen decken ab:

- **Start** · Ersteinrichtung in beiden Sprachen und allen Themes, Schnelleinrichtung, Abbruch, Login im Kampf, Unterbrechung durch Kampf
- **Update** · Übernahme eines v0.1-Speicherstands, Neuerungen genau einmal, nur neue Assistentenschritte, stille Hinweise bei kleinen Updates, neuer Charakter mit allen vier Möglichkeiten, neueres Schema nur lesend, beschädigter Speicherstand
- **Daten** · fehlende und einzelne Datenpakete, alle Detailseiten der über 42.000 Datensätze, Rückverweise in beide Richtungen, jeder angebotene Filterwert, jede Sortierung, Questreihen ohne Schleifen
- **Bedienung** · globale Suche, Verlauf, Favoriten, Filter der v0.1, abgeschaltete Module, Seitenlayout bei Schriftgröße 16
- **Talente** · alle 58 Builds Punkt für Punkt gegen die Talentregeln, halb fertige Verteilungen, Erkennung mit allen Sicherheitsstufen, fehlende Clientantwort, Export und Import samt fehlerhafter Eingaben, Anlegen, Ändern und Löschen eigener Builds
- **Ausrüstung** · bekannte Rechenbeispiele, Obergrenzen, Pläne für alle neun Klassen auf Stufe 12 und 60, Fraktion, erledigte Quests, Ehre und Raids als Bezugswege, Verzauberungen, Vergleichsset, Wunschliste, Vorschau für höhere Stufen
- **Assistent und Guides** · Rangfolge, Begründungen, Ausblenden bis zum Stufenaufstieg, Ziele, jeder Eintrag anklickbar, abgeschaltete Module, Kampf, 30 Guides für drei Klassen auf drei Stufen
- **Update von v0.2.0-alpha** · Einstellungen, Favoriten, Rezepte und Ziele bleiben, nur der neue Schritt erscheint
- **Karte** · Markierungen aller 56 Karten, Klicks, Wegpunkte mit Spielkarte, TomTom und Polestar, defekte Fremd-Add-ons, Kampfsperre

Die Oberfläche wurde zusätzlich in 15 [gezeichneten Vorschauen](../tests/preview.lua) angesehen. Dabei fielen eine leere Schaltfläche, doppelte Kartenknöpfe und irreführende Bezeichnungen auf. Sie sind behoben.

Bei den Vorschauen der Phase 3 schlug der Ausrüstungsplaner einem Krieger der Stufe 34 Gegenstände für Stufe 60 vor. Ursache waren fehlende Mindeststufen in den Daten. Seitdem prüft er, ob die Quelle erreichbar ist.

### Messwerte der Simulation

Lokaler Rechner, Lua 5.1, keine Ingame-Messung.

| Vorgang | Dauer | Speicher danach |
| --- | ---: | ---: |
| Nach dem Login | – | 0,6 MB |
| Gegenstände und Rezepte laden | 0,19 s | 18 MB |
| NPCs, Objekte, Dungeons, Zonen laden | 0,12 s | 28 MB |
| Quests laden | 0,10 s | 35 MB |
| Assistent zum ersten Mal öffnen, alle vier Pakete | 0,5 s in 26 Frames, längster 0,25 s | 43 MB |
| Ausrüstungsplan neu berechnen | 8 Frames, zusammen 19 ms | 43 MB |
| Assistent, Talente oder Ausrüstung neu zeichnen | 1 bis 2 ms | 43 MB |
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
- [ ] **Talentseite mit dem Talentfenster des Spiels vergleichen:** Bäume, Ränge, freie Punkte und Erkennung, nach Punktvergabe und nach Zurücksetzen.
- [ ] Ausgabe des Klassenlehrers mit den erlernbaren Fähigkeiten vergleichen.
- [ ] Wertung mehrerer getragener Gegenstände nachrechnen, auch mit Zufallswerten. Quellen einiger Vorschläge aufsuchen.
- [ ] Exportfeld anklicken und mit Strg+C kopieren, Text wieder importieren.
- [ ] Update von v0.2.0-alpha mit vorhandenem Spielstand.
- [ ] Charakterwechsel, eigene und kopierte Einstellungen.
- [ ] Ausrüstungsvergleich mit Ringen, Schmuck und Zweihandwaffen, Chatlink ohne Absenden.
- [ ] Ruckler beim ersten Laden der vier Datenpakete, Speicher und Leerlauf messen.

## Bekannte Einschränkungen

- Datenlücken beschreibt der [Datenumfang](import.md#was-noch-fehlt). Referenzangaben können in Forever falsch sein.
- Bosse zeigen beobachtete Fähigkeiten statt vollständiger Mechaniken. Zugangsvoraussetzungen sind nicht erfasst.
- NPCs in Dungeons haben meist keine eigene Position. Der Wegpunkt führt dann zum Eingang.
- Bei mehreren möglichen Vor- oder Folgequests endet die angezeigte Questreihe. Die Alternativen stehen darunter.
- Jedes Datenpaket lädt beim ersten Zugriff in einem Stück. Die globale Suche und der Assistent laden alle vier nacheinander. Wer das vermeiden will, wählt die Suche als Startseite.
- Questie bietet keine öffentliche Schnittstelle. Bei doppelten Questsymbolen die eigene Kartenebene abschalten.
- Die Wertung nutzt Gewichte für Raids auf Stufe 60 und ist darunter eine grobe Orientierung. Sondereffekte zählen nicht.
- Builds zum Leveln und für PvP sowie Gewichte für vier heilende und schützende Spielweisen sind eigene Vorschläge und nicht im Spiel erprobt.
- Die Talentzuordnung ist aus Referenz und UI-Export abgeleitet. Ob der laufende Client dieselben IDs liefert, ist offen.
