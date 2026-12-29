# Plattformen und Veröffentlichung

[Übersicht](../README.md) · Stand 29.12.2026

| Plattform | Stand |
| --- | --- |
| [GitHub](https://github.com/Pandakrieger12/ForeverNexus) | Öffentliches Hauptrepository. Der [Workflow](../.github/workflows/build.yml) enthält Tests, ZIP und eine gesonderte Release-Stufe. GitHub startet derzeit keine Jobs, weil das Konto wegen eines [Abrechnungsproblems gesperrt](https://github.com/Pandakrieger12/ForeverNexus/actions/runs/52396998686) ist. Das ist beim Support gemeldet (Ticket #5226497). Die Prüfung läuft deshalb auf GitLab. |
| [GitLab](https://git.thac.dev/Pandakrieger12/ForeverNexus) | Öffentliches Projekt auf der verbundenen Instanz. Automatischer Pull-Mirror mit anschließender [Pipeline](../.gitlab-ci.yml) eingerichtet und erfolgreich geprüft. Kein Überschreiben abweichender Zweige. Die Spiegelung erfolgt zeitversetzt. |
| CurseForge | Projekt `1913800` · Die Upload-API hat zuletzt am 29.12.2026 die Beta `v0.6.0-alpha` mit Datei-ID `10700277` angenommen. Die Moderationsentscheidung und die Sichtbarkeit in der App sind noch nicht bestätigt. |

**Synchronisation:** GitHub und GitLab stehen auf demselben Commit. Es ist nichts nachzuholen.

## Automatische Abläufe

| Ablauf | GitLab | GitHub |
| --- | --- | --- |
| Tests, reproduzierbare ZIP, Paketaufbau, Übersetzungen, Changelog, Suche nach Zugangsdaten | `verify` bei jeder Änderung | `build.yml`, sobald Actions wieder laufen |
| Datenupdate als Vorschlag mit Bericht, Patch und Test-ZIP | `data_update` von Hand oder nach Zeitplan | `data.yml` von Hand |
| CurseForge-Beta | `curseforge_beta` durch Tag `cf-beta-v…` oder von Hand | `curseforge.yml` von Hand |
| Forge-Release | `release`, nur mit `FOREVER_VALIDATED_TAG` | `build.yml`, nur mit `FOREVER_VALIDATED_TAG` |

**Zeitplan einrichten:** Auf GitLab unter Build · Pipeline schedules einen wöchentlichen Plan für `main` anlegen. Einen Plan legt das Projekt nicht selbst an, weil dafür ein API-Zugang nötig wäre.

**Changelog.** [data/changelog.json](../data/changelog.json) ist die einzige Quelle. Der Build erzeugt daraus `CHANGELOG.md`, das Neuerungsfenster im Spiel und den CurseForge-Text.

**Zugangsdaten** liegen nur in geschützten CI-Variablen und im lokalen Git-Zugang. Ein Test durchsucht jede Datei des Projekts nach Tokenmustern, das Paket enthält nur erlaubte Dateiarten.

## GitHub- und GitLab-Releases

Änderungen an GitHub senden. GitLab übernimmt die Änderungen per Pull-Mirror. Die CI baut bei gewöhnlichen Änderungen Testartefakte. Unter GitLab gibt es die Installationsdatei im erfolgreichen Job `verify` unter `dist/`. Der äußere Artefaktcontainer ist keine Add-on-Installation.

Die Freigabe für den CurseForge-Betakanal ist unabhängig von den Forge-Releases. Erst nach erfolgreicher [Clientabnahme](testbericht.md) die Versionsangaben und das Changelog prüfen, im jeweiligen CI-System die geschützte Freigabevariable `FOREVER_VALIDATED_TAG` exakt auf den vorgesehenen Tag setzen und den entsprechenden SemVer-Tag auf GitHub erstellen. Für diese Alpha wäre das `v0.6.0-alpha`. Bei der Einrichtung wurde kein Release-Tag erstellt. GitHub erzeugt ein Prerelease, GitLab ein Release mit Alpha-Kennzeichnung. Die Release-Jobs sind vorbereitet und noch nicht produktiv ausgeführt. Die Freigabevariable anschließend entfernen.

## CurseForge-Beta

Die Veröffentlichung aller Versionen bis einschließlich **v0.6.0-alpha als Beta** ist ausdrücklich vor der Ingame-Abnahme freigegeben. Der Versionsname im Add-on bleibt gleich. Die [Datei- und Projekttypen](https://support.curseforge.com/support/solutions/articles/9000197242) setzen für die App ein reguläres Projekt und eine freigegebene Beta voraus. Im Client den Empfang von Beta-Dateien erlauben.

### Bisherige Uploads

| Version | Datei-ID | Stand |
| --- | --- | --- |
| v0.1.0-alpha | `10690016` | Am 28.12.2026 angenommen. Nicht erneut hochladen. |
| v0.2.0-alpha | `10691379` | Am 28.12.2026 über den Tag `cf-beta-v0.2.0-alpha` angenommen. Nicht erneut hochladen. |
| v0.3.0-alpha | `10693148` | Am 29.12.2026 über den Tag `cf-beta-v0.3.0-alpha` angenommen. Nicht erneut hochladen. |
| v0.4.0-alpha | `10697429` | Am 29.12.2026 über den Tag `cf-beta-v0.4.0-alpha` angenommen. Nicht erneut hochladen. |
| v0.5.0-alpha | `10698667` | Am 29.12.2026 über den Tag `cf-beta-v0.5.0-alpha` angenommen. Nicht erneut hochladen. |
| v0.6.0-alpha | `10700277` | Am 29.12.2026 über den Tag `cf-beta-v0.6.0-alpha` angenommen. Nicht erneut hochladen. |

CurseForge führt WoW Forever 1.60.1 unter der Versions-ID `17053`. Den Moderationsstand zeigt das [Autorenportal](https://authors.curseforge.com/) unter Files.

GitLab verwendet die geschützten Variablen `CF_PROJECT_ID` und `CF_API_TOKEN` für die Umgebung `curseforge`. Der Token wird in den Jobprotokollen maskiert. Die [Upload-API](https://support.curseforge.com/support/solutions/articles/9000197321-curseforge-upload-api) verwaltet die Datei und ihren [Changelog](curseforge-changelog.md). [Beschreibung](curseforge.md), [Logo](../media/ForeverNexus.png) und [Lizenzangaben](../NOTICE.md) gehören zu den Projekteinstellungen im Autorenportal.

### Veröffentlichung aus der CI

- Die [GitLab-Pipeline](../.gitlab-ci.yml) baut und testet die ZIP. Auf dem geschützten Hauptzweig startet der manuelle Job `curseforge_beta` den Upload. Ein neuer, gezielt gesetzter Tag nach dem Muster `cf-beta-v<Version>` startet ihn automatisch, wenn der GitLab-Mirror den Tag übernimmt. Die Tagregel `cf-beta-v*` ist auf GitLab für Maintainer geschützt. Vor einem neuen Tag Versionsnummern und Changelog aktualisieren. Stabile Versionsnummern werden abgewiesen.
- Der [GitHub-Workflow](../.github/workflows/curseforge.yml) ist eine manuelle Alternative auf main, sobald Actions lauffähig ist. In der Umgebung `curseforge` werden das Secret `CF_API_TOKEN` und die Variable `CF_PROJECT_ID` benötigt. Pro Version nur einen Weg wählen.
- `python3 tools/curseforge.py` prüft die vorhandene ZIP und zeigt die Metadaten ohne Netzwerkzugriff an. Nur `--upload` übermittelt die Datei. Die erste Alpha ist durch ihren SHA-256-Wert festgelegt. Eine zurückgegebene Datei-ID bestätigt den Upload. Die Moderationsentscheidung folgt separat. Bei unklarer Antwort vor jedem erneuten Versuch das Dashboard kontrollieren.
- Für Updates dasselbe Projekt und dieselben Add-on-Ordner beibehalten. Seit v0.3.0 sind es fünf. Nach Freigabe im Forever-Profil der App die Beta auswählen und bei der nächsten Beta das Update mit vorhandenen SavedVariables testen.
