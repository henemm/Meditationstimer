# Context: chore-207-testflight (#207)

## Request Summary
PO-Entscheidung 2026-12-05: Nach #169 (G9 Sperrbildschirm, PR #206, 7a4e2db) geht eine neue
TestFlight-Version raus. Claude baut, lädt hoch, taggt main; Henning erfährt nur, wann die Version
in TestFlight bereitliegt (Uhrzeit MEZ).

## Ist-Stand
- `MARKETING_VERSION = 3.2.0` (iOS-App + Widget), `CURRENT_PROJECT_VERSION = 4` (alle 12 Stellen),
  gesetzt mit bd7db3b am 2026-04-23. Ob Build 4 damals hochgeladen wurde, ist aus dem Repo nicht
  ablesbar; letzter Tag `v3.1.0` (Build 3, 2026-03-11).
- Team `XK87E2B3VR`, `CODE_SIGN_STYLE = Automatic` überall.
- Bundle-IDs: `henemm.Meditationstimer-iOS` (+ `.MeditationstimerWidget`), Watch-App
  `henemm.Meditationstimer.watchapp.dev1`, Schema `Lean Health Timer`.
- Kein Release-Werkzeug im Repo (kein fastlane, kein ExportOptions, kein CI-Upload).
- Lokal: Xcode mit angemeldetem Entwicklerkonto, nur „Apple Development“-Zertifikat im
  Schlüsselbund → Verteilung über Cloud-Signierung (`-allowProvisioningUpdates`).

## Related Files
- `Meditationstimer.xcodeproj/project.pbxproj` — Build-Nummer (12×)
- neu: `Scripts/ExportOptions-testflight.plist` (Muster: Restock `scripts/ExportOptions-testflight.plist`,
  Restock `.github/workflows/testflight.yml`)

## Existing Patterns
- Restock/Loose Ends: `xcodebuild archive … -allowProvisioningUpdates` und
  `xcodebuild -exportArchive -exportOptionsPlist ExportOptions-testflight.plist` (method
  `app-store-connect`, destination `upload`) — Upload direkt durch Xcode.
- Commits „chore: Bump version …“ für Nummernwechsel.

## Dependencies
- App Store Connect: Build-Nummer muss je Version eindeutig und höher sein; ist 3.2.0 bereits im
  App Store freigegeben, ist der Zug geschlossen und es braucht eine neue Versionsnummer.
- Exportkonformität: Upload ohne `ITSAppUsesNonExemptEncryption` erzeugt eine Rückfrage in ASC,
  bevor der Build für Tester freigegeben ist.

## Risks
- Upload-Ablehnung (Build-Nummer bereits vergeben / Versionszug geschlossen) → Nummer anheben.
- Cloud-Signierung scheitert (Rechte des Kontos) → Fehlermeldung recherchieren.
- Volle UI-Suite > 10 min, Simulator mit anderen Sitzungen geteilt (Sperrdatei).

## Analysis

**Type:** Release-Aufgabe (kein neues Verhalten der App)

**Recherche:** Exportmethode heißt seit Xcode 15 `app-store-connect` (`app-store` veraltet); `destination=upload`
lädt direkt hoch; `-allowProvisioningUpdates` erzeugt bei automatischer Signierung Profile/Zertifikate (Cloud-Signierung
über das in Xcode angemeldete Konto). Quellen: developer.apple.com/forums/thread/742458, /thread/736959, /thread/773749.

**Befund Ziele:** Ausgeliefert wird `Lean Health Timer.app` (`henemm.Meditationstimer-iOS`) mit eingebettetem Widget.
Die Watch-App steckt nur im Alt-Container `Meditationstimer.app` (`henemm.Meditationstimer.dev2`) und ist nicht Teil
des Uploads → für die Watch nur Build-Prüfung.

### Affected Files
| Datei | Change | Grund |
|---|---|---|
| `Meditationstimer.xcodeproj/project.pbxproj` | MODIFY | `CURRENT_PROJECT_VERSION` 4 → 5 (alle 12 Stellen einheitlich) |
| `Meditationstimer-iOS-Info.plist` | MODIFY | `ITSAppUsesNonExemptEncryption = NO`, sonst hängt der Build in TestFlight an der Exportkonformitäts-Frage, die nur im Web beantwortbar wäre |
| `Scripts/ExportOptions-testflight.plist` | CREATE | method `app-store-connect`, destination `upload`, Team `XK87E2B3VR`, signingStyle automatic |
| `Scripts/testflight-upload.sh` | CREATE | Archiv + Export/Upload, wiederholbar für künftige Versionen |

**Scope/Risk:** ~40 Zeilen, keine App-Logik. Risiko niedrig für die App, mittel für den Ablauf (Upload kann abgelehnt
werden: Build-Nummer vergeben oder Versionszug 3.2.0 geschlossen → dann Nummer bzw. Version anheben und erneut).

### Technical Approach
1. Build-Nummer 5, Verschlüsselungsangabe, ExportOptions + Skript.
2. Nachweis vor Upload: volle Unit- und UI-Suite (Sperrdatei), Build der Watch- und Widget-Schemas.
3. Nach Übernahme in main: Archiv aus main, Upload, Tag `v3.2.0-b5` auf main.
4. Verarbeitung abwarten (Upload-Ausgabe / App Store Connect); Meldung an PO mit MEZ-Zeit.

**Alternative:** CI-Upload wie Restock/Loose Ends (GitHub-Workflow mit ASC-API-Schlüssel als Secret). Nicht gewählt:
für eine einzelne Version unverhältnismäßig, braucht Secrets-Einrichtung; der lokale Weg ist der einfache.

### Open Questions
- keine an den PO. Technisch offen: Abfrage des Verarbeitungsstatus ohne API-Schlüssel; wird beim Upload geklärt.

## Stand bei Übergabe (2026-12-05, Phase 5 TDD RED begonnen)
- Spec automatisch freigegeben (Ampel grün). RED-Test noch nicht geschrieben.
- Edit-Gate erlaubt in Phase 5 nur Testpfade (`Tests/`, `tests/`, …), `Scripts/` zählt als App-Code →
  Prüfskript als `Tests/release/test-testflight-config.sh` anlegen (statt `Scripts/…`), Spec-Pfad gilt sinngemäß.
- Kein ASC-API-Schlüssel lokal eingerichtet; Upload über in Xcode angemeldetes Konto (`-allowProvisioningUpdates`).
- Nur `Lean Health Timer.app` + Widget gehen hoch; Watch nur Build-Prüfung.
- Andere Sitzungen arbeiten parallel an #170/#171 (eigene PRs) — vor Archiv main frisch holen.
