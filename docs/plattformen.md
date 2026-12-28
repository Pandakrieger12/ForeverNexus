# Plattformen und Veröffentlichung

[Übersicht](../README.md) · Stand 28.12.2026

| Plattform | Stand |
| --- | --- |
| [GitHub](https://github.com/Pandakrieger12/ForeverNexus) | Öffentliches Hauptrepository. Der [Workflow](../.github/workflows/build.yml) enthält Tests, ZIP und eine gesonderte Release-Stufe. Der [erste Lauf](https://github.com/Pandakrieger12/ForeverNexus/actions/runs/52381856532) wurde vor Jobbeginn kontoseitig blockiert. |
| [GitLab](https://git.thac.dev/Pandakrieger12/ForeverNexus) | Öffentliches Projekt auf der verbundenen Instanz. Automatischer Pull-Mirror mit anschließender [Pipeline](../.gitlab-ci.yml) eingerichtet und erfolgreich geprüft. Kein Überschreiben abweichender Zweige. Die Spiegelung erfolgt zeitversetzt. |
| CurseForge | Kein bestätigtes Projekt und keine reservierte URL. Die Suche ergab keinen eindeutigen gleichnamigen Treffer. Der direkte Abruf des möglichen Slugs antwortete mit HTTP 403. Für die Anlage fehlt der authentifizierte Autorenbereich. |

## Ablauf

Änderungen an GitHub senden. GitLab übernimmt die Änderungen per Pull-Mirror. Die CI baut bei gewöhnlichen Änderungen Testartefakte. Unter GitLab gibt es die Installationsdatei im erfolgreichen Job `verify` unter `dist/`. Der äußere Artefaktcontainer ist keine Add-on-Installation.

Erst nach erfolgreicher [Clientabnahme](testbericht.md) die Versionsangaben und das Changelog prüfen, im jeweiligen CI-System die geschützte Freigabevariable `FOREVER_VALIDATED_TAG` exakt auf den vorgesehenen Tag setzen und den entsprechenden SemVer-Tag auf GitHub erstellen. Für diese Alpha wäre das `v0.1.0-alpha`. Bei der Einrichtung wurde kein Release-Tag erstellt. GitHub erzeugt ein Prerelease, GitLab ein Release mit Alpha-Kennzeichnung. Die Release-Jobs sind vorbereitet und noch nicht produktiv ausgeführt. Die Freigabevariable anschließend entfernen.

## CurseForge vorbereiten

1. Im [Autorenbereich](https://authors.curseforge.com/#/projects/create/choose-game) anmelden, Namen und Slug verbindlich prüfen und ein WoW-Add-on erstellen. [Englische Texte](curseforge.md), [Logo](../media/ForeverNexus.png), Repository, Issues und Lizenzhinweise übernehmen. [Anleitung zur Projektanlage](https://support.curseforge.com/support/solutions/articles/9000197241-creating-and-submitting-a-project).
2. Nach Ingame-Bestätigung nur Forever 1.60.1 auswählen. Die Versions-ID über die [Upload-API](https://support.curseforge.com/support/solutions/articles/9000197321-curseforge-upload-api) bestätigen. Die Interface-Nummer ist keine CurseForge-Versions-ID.
3. In der GitHub-Umgebung `curseforge` die Variablen `CF_PROJECT_ID` und `CF_VERSION_ID` sowie das geschützte Secret `CF_API_TOKEN` setzen. Die Umgebung auf geprüfte Tags und berechtigte Freigaben beschränken. Keine Anmeldedaten im Repository speichern.
4. Nach Behebung der Actions-Sperre den [Upload-Workflow](../.github/workflows/curseforge.yml) auf dem validierten Tag manuell starten. Der Job prüft den Build erneut und fordert über die API die manuelle Veröffentlichung nach Moderation an. Die Freigabe im Autorenbereich bleibt erforderlich. Kein Upload wurde ausgelöst.
