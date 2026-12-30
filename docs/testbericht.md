# Testbericht und bekannte Grenzen

[Übersicht](../README.md) · 29.12.2026 · v0.6.0-alpha

**Automatisierte Prüfung bestanden. Die Ingame-Abnahme ist offen.** Es stand kein startbarer WoW-Forever-Client zur Verfügung. Die [Simulation](../tests/wow.lua) prüft Logik, Schnittstellenaufrufe und Anordnung. Darstellung und Schutzmechanismen des echten Spiels kann sie nicht nachweisen.

## Durchgeführte Prüfungen

| Bereich | Ergebnis |
| --- | --- |
| Datenupdate | 15 Tests: Schutz beobachteter Werte, Konflikte, Entscheidungen, größere Stichprobe, Verschwundenes, Rabatte, Sperrschwellen, Wiederherstellung, geänderte Lizenz, schädliche Archive, Statistik. Zusätzlich ein vollständiges Update mit echten Quellen |
| Datenintegrität | Alle Verweise, Positionen, Anzahlen, Builds, Sets und Zugangsregeln geprüft. [Datenstatistik](datenbestand.md) |
| Build und Paket | 15 Tests. Zwei Durchläufe ergeben dieselbe ZIP, nur erlaubte Dateiarten, höchste Dateigröße, keine Zugangsdaten, Heimatverzeichnisse oder privaten E-Mail-Adressen im ganzen Projekt. Alle Lua-Dateien mit luac 5.1 übersetzt |
| CurseForge-Werkzeug | 4 Tests: nur Alpha und Beta, richtige Spielversion, Paketaufbau |
| Texte | Jeder Text in Deutsch und Englisch, keine fehlenden Schlüssel |
| Client-Simulation | [47 getrennte Sitzungen](../tests/client.lua), alle bestanden |
| Kontrast | Alle Textrollen in fünf Themes mindestens 4,5:1 |
| Leistung | [Leistungsbericht](leistung.md), wiederholbar mit `lua5.1 tests/perf.lua` |
| GitLab | v0.6.0 bestand in [Pipeline 685](https://git.thac.dev/Pandakrieger12/ForeverNexus/-/pipelines/685) (Hauptzweig) und [Pipeline 686](https://git.thac.dev/Pandakrieger12/ForeverNexus/-/pipelines/686) (Beta-Upload). Die ZIP ist bytegleich mit dem lokalen Build, SHA-256 `ae1d8be9…4914cf23` |
| GitHub | v0.6.0 bestand am 30.12.2026 nachträglich in den Läufen zum [Hauptzweig](https://github.com/Pandakrieger12/ForeverNexus/actions/runs/52473362333) und zum [Beta-Tag](https://github.com/Pandakrieger12/ForeverNexus/actions/runs/52473446036), zuvor war das Konto gesperrt. Die ZIP hat denselben SHA-256 |

Die Sitzungen decken ab:

- **Störungen des Clients** (neu) · jede genutzte Funktion fehlt, schweigt, schlägt fehl, liefert falsche Typen oder geschützte Werte, danach Erholung im laufenden Betrieb
- **Datenqualität** (neu) · Vorschläge aller Klassen auf vielen Stufen ohne unerreichbare Quellen, 216 zufällige Talentverteilungen, gewählte Rolle und PvP haben Vorrang, unbekannte getragene Gegenstände
- **Oberfläche** (neu) · alle Seiten in beiden Sprachen und zwei Schriftgrößen: keine überlappenden Texte, keine gekürzten festen Schaltflächen, acht Auflösungen mit drei Skalierungen
- **Update von v0.5.0-alpha** (neu) · Ein mit der alten Version erzeugter Speicherstand behält jeden Wert
- **Leerlauf, Kampf, fehlende Datenpakete, Texteingabe** (neu) · keine Zeitgeber bei geschlossenem Fenster, Pausen und Fortsetzung
- **Start** · Ersteinrichtung in beiden Sprachen und allen Themes, Schnelleinrichtung, Abbruch, Login im Kampf, Unterbrechung durch Kampf
- **Update** · Übernahme eines v0.1-Speicherstands, Neuerungen genau einmal, nur neue Assistentenschritte, stille Hinweise bei kleinen Updates, neuer Charakter mit allen vier Möglichkeiten, neueres Schema nur lesend, beschädigter Speicherstand
- **Daten** · fehlende und einzelne Datenpakete, alle Detailseiten der über 42.000 Datensätze, Rückverweise in beide Richtungen, jeder angebotene Filterwert, jede Sortierung, Questreihen ohne Schleifen
- **Bedienung** · globale Suche, Verlauf, Favoriten, Filter der v0.1, abgeschaltete Module, Seitenlayout bei Schriftgröße 16
- **Talente** · alle 58 Builds Punkt für Punkt gegen die Talentregeln, halb fertige Verteilungen, Erkennung mit allen Sicherheitsstufen, fehlende Clientantwort, Export und Import samt fehlerhafter Eingaben, Anlegen, Ändern und Löschen eigener Builds
- **Ausrüstung** · bekannte Rechenbeispiele, Obergrenzen, Pläne für alle neun Klassen auf Stufe 12 und 60, Fraktion, erledigte Quests, Ehre und Raids als Bezugswege, Verzauberungen, Vergleichsset, Wunschliste, Vorschau für höhere Stufen
- **Assistent und Guides** · Rangfolge, Begründungen, Ausblenden bis zum Stufenaufstieg, Ziele, jeder Eintrag anklickbar, abgeschaltete Module, Kampf, 30 Guides für drei Klassen auf drei Stufen
- **Update von v0.2.0-alpha** · Einstellungen, Favoriten, Rezepte und Ziele bleiben, nur der neue Schritt erscheint
- **Update von v0.3.0-alpha** · Einstellungen, Favoriten und Spielrichtung bleiben, nur der Schritt „Wirtschaft und Berufe“ erscheint
- **Bestände** · Taschen, Bank, Accountbank und Post, geschlossene Bank und noch ladende Taschen löschen nichts, Nachnahme zählt nicht, Realm- und Fraktionsgrenzen, Kampf, Suche ohne Unterbrechung der Eingabe, Löschen mit Rückfrage
- **Wirtschaft** · Preisquellen und Vorrang, neutrale Auktionshäuser, fehlende Preise ohne Gewinn, Rechenbeispiele, Rezeptkreise, Trennung der Märkte, Bereinigung alter Notizen, beschädigte Speicherstände
- **Berufe** · Bedarf mit Zwischenprodukten, Bestand anderer Charaktere, Einkaufsliste und Übergabe an ein nachgebildetes Auctionator, Routen aller neun herstellenden Berufe ab drei Startwerten, Sammelrouten, Berufskombinationen
- **Diagnose** · Bericht ohne Charakter-, Realm-, Account- und Pfadangaben, Fehlernotizen, blockierte Aktionen, Messung, einzelnes Zurücksetzen
- **Kompatibilität** · Questie und TradeSkillMaster nachgebildet, vorhanden, fehlend, defekt und abgeschaltet
- **Datenpakete** · abschnittsweises Laden liefert dieselben Einträge wie das vollständige
- **Charakterschlüssel** · Umzug bisheriger Bestände auf Namen mit Nachnamen
- **Karte** · Markierungen aller 56 Karten, Klicks, Wegpunkte mit Spielkarte, TomTom und Polestar, defekte Fremd-Add-ons, Kampfsperre

Die Oberfläche wurde zusätzlich in 15 [gezeichneten Vorschauen](../tests/preview.lua) angesehen. Dabei fielen eine leere Schaltfläche, doppelte Kartenknöpfe und irreführende Bezeichnungen auf. Sie sind behoben.

Bei den Vorschauen der Phase 3 schlug der Ausrüstungsplaner einem Krieger der Stufe 34 Gegenstände für Stufe 60 vor. Ursache waren fehlende Mindeststufen in den Daten. Seitdem prüft er, ob die Quelle erreichbar ist.

In Phase 4 wurden 15 weitere Ansichten geprüft. Eine Route empfahl einem Bergmann mit Fertigkeit 140 schweres Thorium, weil einige Rezepte in den Daten fälschlich ab 1 erlernbar sind. Bei solchen Einträgen zählt nun der gelbe Schwellenwert, auch in der Rezeptliste und im Assistenten. Außerdem reichte der Einkaufsliste ein Händler mit zwei Stück Vorrat für jede Menge. Auch das ist behoben.

In Phase 5 fielen durch Tests und Vorschauen auf: Rabattpreise einzelner Händler galten als Grundpreis, Kürschnerwerte wurden falsch gelesen, die Karte stolperte ohne geöffnete Zone. Alles ist behoben.

In Phase 6 wurden alle Quelldateien durchgesehen, jede genutzte Funktion, jedes Ereignis und jede Vorlage gegen den Forever-UI-Export für Build 71619 abgeglichen und die Datenquellen erneut geladen. Sie sind unverändert, das Datenupdate meldete keine Abweichung. [29 behobene Fehler und offene Punkte](fehlerliste.md)

## Drei Stufen der Prüfung

| Stufe | Bedeutung | Stand |
| --- | --- | --- |
| Automatisch | Daten, Rechenregeln, Übersetzungen, Paket | Bestanden |
| Simuliert | Verhalten mit einem nachgebildeten Client | Bestanden |
| Im Spiel | Darstellung, Schutzmechanismen, echte Antworten des Clients | **Offen** |

Alle offenen Prüfungen stehen nach Wichtigkeit geordnet in der [Prüfliste](testplan-phase6.md). Jeder Punkt nennt dort, was bereits simuliert ist.

## Bekannte Einschränkungen

- Gewinne sind Schätzungen nach 5 % Auktionsgebühr. Anzahlung, Verkaufsdauer und nicht verkaufte Auktionen fehlen.
- Chancen auf Fertigkeitspunkte (100, 75 und 25 %) sind die übliche Schätzung und in Forever nicht belegt.
- Für einige Fertigkeitsbereiche ist kein Lehrer- oder Händlerrezept erfasst, etwa Schneiderei 275 bis 285 und Bergbau 185 bis 300. Einfache Rezepte ohne erfassten Lehrer gelten als vermutlicher Berufsbeginn.
- Verwandlungen, Mondstoff und Salzstreuer fehlen in den Routen, weil sie in Classic eine lange Abklingzeit haben. Für Forever ist das ungeprüft.
- 46 von 536 Materialien haben keine bekannte Quelle.
- Je Zone sind höchstens 40 Positionen eines Vorkommens gespeichert. Der Zonenvergleich ist deshalb eine Näherung.
- Auctionator trennt Preise neutraler Auktionshäuser nicht. Die Gildenbank wird nicht gelesen.

- Datenlücken beschreibt der [Datenumfang](import.md#was-noch-fehlt). Referenzangaben können in Forever falsch sein.
- Bosse zeigen beobachtete Fähigkeiten und gekennzeichnete Classic-Referenzen statt vollständiger Taktiken. Zugangsregeln sind für 10 von 31 Instanzen erfasst. Für die übrigen ist offen, ob es eine Regel gibt.
- NPCs in Dungeons haben meist keine eigene Position. Der Wegpunkt führt dann zum Eingang.
- Bei mehreren möglichen Vor- oder Folgequests endet die angezeigte Questreihe. Die Alternativen stehen darunter.
- Datenpakete laden abschnittsweise. Die erste globale Suche und der Assistent brauchen trotzdem alle Einträge, danach belegt das Add-on in der Simulation rund 48 MB.
- Gold je Leiche und Laufzeiten stammen aus kleinen Stichproben anderer Spieler. Einen Goldbetrag pro Stunde nennt das Add-on deshalb nicht.
- Über die öffentliche Schnittstelle von Questie lässt sich eine Quest hervorheben, mehr nicht. Bei doppelten Questsymbolen die eigene Kartenebene abschalten.
- Die Wertung unter Stufe 60 sowie für Dungeons und PvP ist eine eigene Anpassung von Raidgewichten. Zeitweise Effekte zählen als geschätzter Durchschnitt, alle übrigen Sondereffekte nicht. Beides ist gekennzeichnet.
- Builds zum Leveln und für PvP sowie Gewichte für vier heilende und schützende Spielweisen sind eigene Vorschläge und nicht im Spiel erprobt.
- Die Talentzuordnung ist aus Referenz und UI-Export abgeleitet. Ob der laufende Client dieselben IDs liefert, ist offen.
- Blockierte Aktionen erscheinen im Diagnosebericht nur, wenn der Client sie meldet.
