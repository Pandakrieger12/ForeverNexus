# Testbericht und bekannte Grenzen

[Übersicht](../README.md) · 28.12.2026 · v0.1.0-alpha

**Automatisierte Prüfung bestanden. Die Ingame-Abnahme ist offen.** Im Arbeitsbereich stand kein startbarer WoW-Forever-Client zur Verfügung. Die Simulation prüft Logik und Schnittstellenaufrufe mit kontrollierten Rückgaben. Sie kann weder das Rendering des Spiels noch die tatsächlichen Schutzmechanismen nachweisen.

## Durchgeführte Prüfungen

- Zweiter Import aus demselben Paar Originalarchive. Manifest und 19.483 normalisierte Zeilen waren bytegleich.
- [Vier Python-Tests](../tests/test_build.py) prüfen doppelte Schlüssel, Textkodierung, Manifestzahlen, ZIP-Struktur, XML-Verweise und identische Ausgabe zweier Builds.
- Syntaxprüfung aller ausgelieferten Lua-Dateien mit luac 5.1. [Client-Simulation](../tests/client.lua) in der tatsächlichen TOC- und XML-Reihenfolge mit vollständigem Datenpaket.
- Simuliert wurden fehlende Daten, verzögertes Laden, Aufrufe über Slash-Befehle, Sprachwechsel, Menüauswahl, Minimap, Filter, Sortierung, abgebrochene Suche, Favoriten, gespeicherte Einstellungen, neuere Schemata, Vergleich, Tooltip, Chatlink, Kampfwechsel und ein fehlerhafter optionaler Anbieter.
- Alle 19.483 Detailtexte erzeugt, alle sieben Sortierreihenfolgen auf eindeutige und vollständige IDs geprüft. Fehler bei der Übergabe des Elternframes und bei der Modulbeschriftung wurden während der Tests korrigiert.
- Ein lokaler Durchlauf auf Lua 5.1 benötigte rund 21 MiB Lua-Speicher mit vollständigem Katalog und gefülltem Namenscache einschließlich Testumgebung. Die erste Suche verteilte sich auf 22 simulierte Frames. 20 wiederholte Teilwortsuchen benötigten im Mittel rund 14 ms CPU-Zeit pro Suche. Nach Speicherbereinigung zeigte sich in dieser Stichprobe kein anhaltender Zuwachs. Das sind keine Ingame-Messungen.
- [GitLab-Prüflauf](https://git.thac.dev/Pandakrieger12/ForeverNexus/-/pipelines/669) mit Tests und ZIP erfolgreich. GitHub Actions konnte den Runner beim ersten Lauf nicht starten. Kein Test eines öffentlichen Release-Uploads.

## Noch im Spiel prüfen

- [ ] Frisches Profil ohne andere Add-ons auf deDE und enUS. Build, Interface und Lua-Version protokollieren. Beide Ordner aktivieren. Vor dem Öffnen darf das Datenpaket noch nicht geladen sein.
- [ ] Beide Kurzbefehle, Minimap, Escape, Ziehen des Fensters, kleine Auflösung, UI-Skalierung und Wiederherstellung nach UI-Neuladen und Neustart überprüfen.
- [ ] Nach Ruhestein, Hearthstone und 6948 suchen. Filter kombinieren, Sortierrichtung umkehren, mit leerem Itemcache und fehlendem Datenpaket wiederholen.
- [ ] ID 19019 mit angelegter Waffe vergleichen. Clientwerte, Tooltip, Chatlink ohne Absenden und Verhalten beim Wechsel in den Kampf prüfen. Doppelte Slots, Ringe und Zweihandwaffen vergleichen.
- [ ] Herstellung bei 2302 und Beobachtung bei 182 prüfen. Konfliktmarkierung etwa bei 1490 ansehen. Tooltip bei deaktivierter Erweiterung erneut testen.
- [ ] Charakter, Fraktion, Attribute, Rüstung, Völker, gelernte Berufe, Skilländerungen und Stufenaufstieg mit dem Spiel abgleichen. Bestätigte Tragbarkeit und mögliche Kandidaten getrennt prüfen.
- [ ] Favoriten bei Charakterwechsel, accountweite Filter, Reset und deaktiviertes Modul nach Login testen. Bestehende SavedVariables vor Migration sichern.
- [ ] Leerlauf, erstes Laden, lange Suchfolgen und Speicher im Spiel messen. Danach übliche Drittanbieter-Add-ons zuschalten und auf Lua-Fehler, Konflikte und blockierte Aktionen achten.

## Einschränkungen

Keine garantierte Vollständigkeit. Einzelne Namen fehlen auf Deutsch. Feldkonflikte werden angezeigt. Der Klassenfilter wertet Masken aus, die mögliche Tragbarkeit ist eine Vorauswahl. Ein bestätigter Treffer benötigt Cache und passende Client-APIs. Bei fehlenden nativen Werten bleiben etwa Schaden, Rüstung oder Attribute unbekannt. Das Laden des Gesamtpakets beim ersten Öffnen ist synchron. Die Detailansicht mit sehr vielen Quellen, Schriftbreiten, Auflösungen und mögliche Überschneidungen mit Minimap-Erweiterungen brauchen einen Sichttest. Außerhalb des Katalogs stehen noch keine Wissensmodule zur Verfügung.
