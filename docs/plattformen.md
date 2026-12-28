# Plattformen und Veröffentlichung

[Übersicht](../README.md) · Stand 28.12.2026

| Plattform | Stand |
| --- | --- |
| [GitHub](https://github.com/Pandakrieger12/ForeverNexus) | Öffentliches Hauptrepository. Der [Workflow](../.github/workflows/build.yml) enthält Tests, ZIP und eine gesonderte Release-Stufe. Der [erste Lauf](https://github.com/Pandakrieger12/ForeverNexus/actions/runs/52381856532) wurde vor Jobbeginn kontoseitig blockiert. |
| [GitLab](https://git.thac.dev/Pandakrieger12/ForeverNexus) | Öffentliches Projekt auf der verbundenen Instanz. Automatischer Pull-Mirror mit anschließender [Pipeline](../.gitlab-ci.yml) eingerichtet und erfolgreich geprüft. Kein Überschreiben abweichender Zweige. Die Spiegelung erfolgt zeitversetzt. |
| CurseForge | Kein bestätigtes Projekt und keine reservierte URL. Die Suche ergab keinen eindeutigen gleichnamigen Treffer. Der direkte Abruf des möglichen Slugs antwortete mit HTTP 403. Für die Anlage fehlt der authentifizierte Autorenbereich. |

## GitHub- und GitLab-Releases

Änderungen an GitHub senden. GitLab übernimmt die Änderungen per Pull-Mirror. Die CI baut bei gewöhnlichen Änderungen Testartefakte. Unter GitLab gibt es die Installationsdatei im erfolgreichen Job `verify` unter `dist/`. Der äußere Artefaktcontainer ist keine Add-on-Installation.

Die Freigabe für den CurseForge-Betakanal ist unabhängig von den Forge-Releases. Erst nach erfolgreicher [Clientabnahme](testbericht.md) die Versionsangaben und das Changelog prüfen, im jeweiligen CI-System die geschützte Freigabevariable `FOREVER_VALIDATED_TAG` exakt auf den vorgesehenen Tag setzen und den entsprechenden SemVer-Tag auf GitHub erstellen. Für diese Alpha wäre das `v0.1.0-alpha`. Bei der Einrichtung wurde kein Release-Tag erstellt. GitHub erzeugt ein Prerelease, GitLab ein Release mit Alpha-Kennzeichnung. Die Release-Jobs sind vorbereitet und noch nicht produktiv ausgeführt. Die Freigabevariable anschließend entfernen.

## CurseForge-Beta

Die Veröffentlichung von **v0.1.0-alpha als Beta** ist ausdrücklich vor der Ingame-Abnahme freigegeben. Der Versionsname im Add-on bleibt gleich. Die [Datei- und Projekttypen](https://support.curseforge.com/support/solutions/articles/9000197242) setzen für die App ein reguläres Projekt und eine freigegebene Beta voraus. Im Client den Empfang von Beta-Dateien erlauben.

### Ersteinrichtung

1. Im [Autorenportal](https://authors.curseforge.com/#/projects/create/choose-game) als reguläres WoW-Add-on anlegen. Name **Forever Nexus**, gewünschter Slug **forever-nexus**, Kategorie **Tooltip** oder **Miscellaneous** wählen. Als Lizenz GPLv3 mit den [zugehörigen Hinweisen](../NOTICE.md) angeben. [Kurztext und englische Beschreibung](curseforge.md), [Logo](../media/ForeverNexus.png), [Quellcode](https://github.com/Pandakrieger12/ForeverNexus) und [Issues](https://github.com/Pandakrieger12/ForeverNexus/issues) verwenden. [Anleitung zur Anlage](https://support.curseforge.com/support/solutions/articles/9000197241-creating-and-submitting-a-project).
2. Den Erstupload einmalig im Portal oder per API durchführen. Bei manueller Einreichung die unveränderte ZIP aus `dist/`, den Typ **Beta**, das Spiel **WoW Forever 1.60.1** und den [Dateichangelog](curseforge-changelog.md) verwenden. Anzeige **Forever Nexus v0.1.0-alpha - Early alpha**. Keine experimentelle Veröffentlichung, keine manuelle Zurückhaltung nach Genehmigung. Projekt und Datei im Dashboard separat auf ihren Status prüfen.
3. Für GitLab das geschützte und auf die Umgebung `curseforge` beschränkte Secret `CF_API_TOKEN` maskiert hinterlegen. Die numerische Projekt-ID als `CF_PROJECT_ID` setzen. Das Upload-Token wird im [Autorenbereich](https://authors.curseforge.com/) erzeugt. Die [Upload-API](https://support.curseforge.com/support/solutions/articles/9000197321-curseforge-upload-api) setzt ein vorhandenes Projekt voraus. Das Skript fragt die Versions-ID zu 1.60.1 online ab und bricht bei unklarem Ergebnis ab. Die Interface-Nummer 16001 ist keine Upload-ID.

### Veröffentlichung aus der CI

- Die [GitLab-Pipeline](../.gitlab-ci.yml) baut und testet die ZIP. Auf dem geschützten Hauptzweig startet der manuelle Job `curseforge_beta` den Upload. Ein neuer, gezielt gesetzter Tag nach dem Muster `cf-beta-v0.1.1-alpha` startet ihn automatisch, wenn der GitLab-Mirror den Tag übernimmt. Die Tagregel `cf-beta-v*` ist auf GitLab für Maintainer geschützt. Vor einem neuen Tag Versionsnummern und Changelog aktualisieren. Stabile Versionsnummern werden abgewiesen.
- Der [GitHub-Workflow](../.github/workflows/curseforge.yml) ist eine manuelle Alternative auf main, sobald Actions lauffähig ist. In der Umgebung `curseforge` werden das Secret `CF_API_TOKEN` und die Variable `CF_PROJECT_ID` benötigt. Pro Version nur einen Weg wählen.
- `python3 tools/curseforge.py` prüft die vorhandene ZIP und zeigt die Metadaten ohne Netzwerkzugriff an. Nur `--upload` übermittelt die Datei. Die konkrete Alpha ist durch ihren SHA-256-Wert festgelegt. Eine zurückgegebene Datei-ID bestätigt den Upload. Die Moderationsentscheidung folgt separat. Bei unklarer Antwort vor jedem erneuten Versuch das Dashboard kontrollieren.
- Für Updates dasselbe Projekt und dieselben beiden Add-on-Ordner beibehalten. Nach Freigabe im Forever-Profil der App die Beta auswählen und bei der nächsten Beta das Update mit vorhandenen SavedVariables testen.
