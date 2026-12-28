# Plattformen und Veröffentlichung

[Übersicht](../README.md) · Stand 28.12.2026

| Plattform | Stand |
| --- | --- |
| [GitHub](https://github.com/Pandakrieger12/ForeverNexus) | Öffentliches Hauptrepository. Der [Workflow](../.github/workflows/build.yml) enthält Tests, ZIP und eine gesonderte Release-Stufe. Der [erste Lauf](https://github.com/Pandakrieger12/ForeverNexus/actions/runs/52381856532) wurde vor Jobbeginn kontoseitig blockiert. |
| [GitLab](https://git.thac.dev/Pandakrieger12/ForeverNexus) | Öffentliches Projekt auf der verbundenen Instanz. Automatischer Pull-Mirror mit anschließender [Pipeline](../.gitlab-ci.yml) eingerichtet und erfolgreich geprüft. Kein Überschreiben abweichender Zweige. Die Spiegelung erfolgt zeitversetzt. |
| CurseForge | Projekt `1913800` · Die Upload-API hat am 28.12.2026 die Beta `v0.1.0-alpha` mit Datei-ID `10690016` angenommen. [Erfolgreicher Upload](https://git.thac.dev/Pandakrieger12/ForeverNexus/-/jobs/2054). Die Moderationsentscheidung und die Sichtbarkeit in der App sind noch nicht bestätigt. |

## GitHub- und GitLab-Releases

Änderungen an GitHub senden. GitLab übernimmt die Änderungen per Pull-Mirror. Die CI baut bei gewöhnlichen Änderungen Testartefakte. Unter GitLab gibt es die Installationsdatei im erfolgreichen Job `verify` unter `dist/`. Der äußere Artefaktcontainer ist keine Add-on-Installation.

Die Freigabe für den CurseForge-Betakanal ist unabhängig von den Forge-Releases. Erst nach erfolgreicher [Clientabnahme](testbericht.md) die Versionsangaben und das Changelog prüfen, im jeweiligen CI-System die geschützte Freigabevariable `FOREVER_VALIDATED_TAG` exakt auf den vorgesehenen Tag setzen und den entsprechenden SemVer-Tag auf GitHub erstellen. Für diese Alpha wäre das `v0.1.0-alpha`. Bei der Einrichtung wurde kein Release-Tag erstellt. GitHub erzeugt ein Prerelease, GitLab ein Release mit Alpha-Kennzeichnung. Die Release-Jobs sind vorbereitet und noch nicht produktiv ausgeführt. Die Freigabevariable anschließend entfernen.

## CurseForge-Beta

Die Veröffentlichung von **v0.1.0-alpha als Beta** ist ausdrücklich vor der Ingame-Abnahme freigegeben. Der Versionsname im Add-on bleibt gleich. Die [Datei- und Projekttypen](https://support.curseforge.com/support/solutions/articles/9000197242) setzen für die App ein reguläres Projekt und eine freigegebene Beta voraus. Im Client den Empfang von Beta-Dateien erlauben.

### Erster Upload

Die unveränderte ZIP aus [Pipeline 671](https://git.thac.dev/Pandakrieger12/ForeverNexus/-/pipelines/671) wurde als frühe Alpha-Testversion mit ausstehender Ingame-Abnahme eingereicht. CurseForge hat für WoW Forever 1.60.1 die Versions-ID `17053` geliefert. Die Datei ist für eine automatische Veröffentlichung nach Genehmigung vorgesehen. Diese Version nicht erneut hochladen. Im [Autorenportal](https://authors.curseforge.com/) das Projekt und unter Files den Status der Datei prüfen.

GitLab verwendet die geschützten Variablen `CF_PROJECT_ID` und `CF_API_TOKEN` für die Umgebung `curseforge`. Der Token wird in den Jobprotokollen maskiert. Die [Upload-API](https://support.curseforge.com/support/solutions/articles/9000197321-curseforge-upload-api) verwaltet die Datei und ihren [Changelog](curseforge-changelog.md). [Beschreibung](curseforge.md), [Logo](../media/ForeverNexus.png) und [Lizenzangaben](../NOTICE.md) gehören zu den Projekteinstellungen im Autorenportal.

### Veröffentlichung aus der CI

- Die [GitLab-Pipeline](../.gitlab-ci.yml) baut und testet die ZIP. Auf dem geschützten Hauptzweig startet der manuelle Job `curseforge_beta` den Upload. Ein neuer, gezielt gesetzter Tag nach dem Muster `cf-beta-v0.1.1-alpha` startet ihn automatisch, wenn der GitLab-Mirror den Tag übernimmt. Die Tagregel `cf-beta-v*` ist auf GitLab für Maintainer geschützt. Vor einem neuen Tag Versionsnummern und Changelog aktualisieren. Stabile Versionsnummern werden abgewiesen.
- Der [GitHub-Workflow](../.github/workflows/curseforge.yml) ist eine manuelle Alternative auf main, sobald Actions lauffähig ist. In der Umgebung `curseforge` werden das Secret `CF_API_TOKEN` und die Variable `CF_PROJECT_ID` benötigt. Pro Version nur einen Weg wählen.
- `python3 tools/curseforge.py` prüft die vorhandene ZIP und zeigt die Metadaten ohne Netzwerkzugriff an. Nur `--upload` übermittelt die Datei. Die konkrete Alpha ist durch ihren SHA-256-Wert festgelegt. Eine zurückgegebene Datei-ID bestätigt den Upload. Die Moderationsentscheidung folgt separat. Bei unklarer Antwort vor jedem erneuten Versuch das Dashboard kontrollieren.
- Für Updates dasselbe Projekt und dieselben beiden Add-on-Ordner beibehalten. Nach Freigabe im Forever-Profil der App die Beta auswählen und bei der nächsten Beta das Update mit vorhandenen SavedVariables testen.
