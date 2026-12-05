---
entity_id: testflight-3-2-0-build-5
type: feature
created: 2026-12-05
updated: 2026-12-05
status: draft
issue: 207
workflow: chore-207-testflight
---

# Vorbereitung TestFlight-Version 3.2.0 (Build 5), ohne Upload

## Approval

- [ ] Approved

## Purpose

Nach Abschluss des Ablauf-Blocks G1-G9 (zuletzt #169) wird die nächste TestFlight-Version von "Lean Health Timer" vorbereitet: Build-Nummer 5, Exportkonformität und ein wiederholbares Upload-Skript. Der Upload selbst entfällt in diesem Ticket (PO-Entscheidung 2026-12-05: „Mach ohne TestFlight fertig“), weil in Xcode auf keinem Entwicklungsrechner ein Apple-Konto angemeldet ist. Es entsteht kein neues App-Verhalten.

## Scope

### Affected Files

- `Meditationstimer.xcodeproj/project.pbxproj` (MODIFY: `CURRENT_PROJECT_VERSION` 4 -> 5, 12 Stellen)
- `Meditationstimer-iOS-Info.plist` (MODIFY: `ITSAppUsesNonExemptEncryption` = false)
- `Scripts/ExportOptions-testflight.plist` (CREATE)
- `Scripts/testflight-upload.sh` (CREATE)
- `Tests/release/test-testflight-config.sh` (CREATE, statische Prüfung von AC1-AC3)

Keine Änderung an App-Code, keine UI-Änderung, keine neuen Texte, keine Lokalisierung.

**Estimated Changes:** 5 Dateien, ca. 60 Zeilen (davon ca. 15 Projekt-/plist-Zeilen, Rest Skripte).

## Source

- **File:** `Meditationstimer.xcodeproj/project.pbxproj`
- **Identifier:** Build-Einstellung `CURRENT_PROJECT_VERSION` (Ziel „Lean Health Timer“, Widget, Watch, Tests); Upload über `Scripts/testflight-upload.sh`

## Dependencies

| Entity | Type | Purpose |
|--------|------|---------|
| App Store Connect / TestFlight | extern | nimmt den Build an, verarbeitet ihn, verteilt an interne Tester |
| Xcode-Konto (Team `XK87E2B3VR`) | extern | Cloud-Signierung per `-allowProvisioningUpdates` |
| `Scripts/run-uitests.sh` | Skript | volle UI-Suite als Nachweis vor dem Upload |

## Architektur-Entscheidung (ADR)

- **ADR-Nr.:** keine nötig — Release-Konfiguration ohne Architekturwirkung; der lokale Upload ist der in Restock dokumentierte Standardweg („Lokaler Upload über Xcode (Organizer) oder `xcodebuild -exportArchive`“).

## Ist-Stand

- `MARKETING_VERSION = 3.2.0` (iOS-App und Widget), `CURRENT_PROJECT_VERSION = 4` an allen 12 Stellen (gesetzt mit bd7db3b, 2026-04-23). Ob Build 4 hochgeladen wurde, ist aus dem Repo nicht ablesbar; letzter Tag `v3.1.0` (Build 3).
- Team `XK87E2B3VR`, `CODE_SIGN_STYLE = Automatic`. Ausgeliefert wird `Lean Health Timer.app` (`henemm.Meditationstimer-iOS`) mit eingebettetem Widget (`.MeditationstimerWidget`). Die Watch-App (`Meditationstimer Watch App`, Version 1.0) ist über „Embed Watch Content“ in die iOS-App eingebettet und geht mit hoch (gleiche Build-Nummer).
- Verteilung läuft über Cloud-Signierung (`-allowProvisioningUpdates`) und braucht ein in Xcode angemeldetes Apple-Konto. Stand 2026-12-05: auf MacBook Pro und iMac ist keines angemeldet; `xcodebuild archive` bricht mit „No Accounts: Add a new account in Accounts settings“ ab (Beleg `DOCS/artifacts/chore-207-testflight/upload-output.txt`; developer.apple.com/forums/thread/765893, /764554).
- Recherche: Exportmethode heißt seit Xcode 15 `app-store-connect` (`app-store` veraltet); `destination=upload` lädt direkt hoch (developer.apple.com/forums/thread/742458, /736959, /773749).

## Expected Behavior

- Input: Stand von main nach Übernahme der Änderungen.
- Output: main trägt Build-Nummer 5, die Exportkonformitäts-Angabe und das Upload-Skript samt Exportoptionen. Es wird kein Build hochgeladen und kein Tag gesetzt.
- Side effects: keine. Das Skript wird in diesem Ticket nicht erfolgreich ausgeführt; der gescheiterte Versuch ist als Beleg abgelegt.

## Acceptance Criteria

- **AC-1:** (Versionsnummern) Given das Projekt in `project.pbxproj` / When alle Build-Konfigurationen mit `CURRENT_PROJECT_VERSION` gelesen werden / Then ist der Wert in allen 12 Konfigurationen `5`, und `MARKETING_VERSION` der App ist `3.2.0`.
- **AC-2:** (Exportkonformität) Given `Meditationstimer-iOS-Info.plist` / When der Schlüssel `ITSAppUsesNonExemptEncryption` gelesen wird / Then ist er vorhanden und `false` (die App nutzt nur System-Verschlüsselung/HTTPS), sodass TestFlight ohne Exportkonformitäts-Rückfrage freigibt.
- **AC-3:** (Upload-Werkzeug) Given `Scripts/ExportOptions-testflight.plist` und `Scripts/testflight-upload.sh` / When beide geprüft werden / Then enthält die plist `method = app-store-connect`, `destination = upload`, `teamID = XK87E2B3VR`, `signingStyle = automatic`; das Skript archiviert Schema "Lean Health Timer" in Release für `generic/platform=iOS` mit `-allowProvisioningUpdates`, exportiert/lädt hoch, bricht bei jedem Fehler mit Exit-Code ungleich 0 ab und besteht `bash -n`.
- **AC-4:** (Nachweis) Given die Änderungen aus AC1-AC3 / When die volle Unit-Suite und die volle UI-Suite laufen und die Schemas "Meditationstimer Watch App" und "MeditationstimerWidgetExtension" gebaut werden / Then ist die Unit-Suite grün (Protokoll zeigt `Executed N tests` mit N >= 1), die UI-Suite hat außer dem vorbestehenden, dokumentierten Fehler #124 (`BackgroundMeditationUITests/test_explicitStop_endsSession`) keinen Fehler, und beide Builds sind erfolgreich.
- **AC-5:** (Abbruch ohne Konto) Given ein Rechner ohne in Xcode angemeldetes Apple-Konto / When `Scripts/testflight-upload.sh` läuft / Then endet es mit Exit-Code ungleich 0 und lädt nichts hoch (Beleg: `upload-output.txt` mit `ARCHIVE FAILED` und `rc=65`).

## Nicht Teil dieses Tickets

Archiv mit Signierung, Upload zu App Store Connect, Tag `v3.2.0-b5`, Verarbeitung in TestFlight, Meldung an den PO. Voraussetzung dafür ist ein in Xcode angemeldetes Apple-Konto oder ein App-Store-Connect-API-Schlüssel; beides richtet nur der PO ein.

## Alternative

CI-Upload wie bei Restock/Loose Ends (GitHub-Workflow mit ASC-API-Schlüssel als Secret). Nicht gewählt: für eine einzelne Version unverhältnismäßig, braucht Secrets-Einrichtung. Der lokale Weg ist der einfache.

## Risiken

- Die Build-Nummer 5 steht auf main, ohne dass ein Build 5 bei Apple liegt. Unkritisch: Die Nummer wird erst beim Upload vergeben.
- Das Upload-Skript ist statisch geprüft und bis zum Abbruch ohne Konto gelaufen, der Upload-Teil ist unbewiesen.
- Volle UI-Suite dauert über 10 Minuten; Simulator wird mit anderen Sitzungen geteilt (Sperrdatei `/tmp/meditationstimer-uitest.lock` prüfen).

## Test Plan

- [ ] Skript-Test `Tests/release/test-testflight-config.sh`: prüft statisch AC1 (12x Build-Nummer 5, Marketing-Version), AC2 (plist-Schlüssel false), AC3 (ExportOptions-Werte, Skript-Schalter, `bash -n`); schlägt vor der Umsetzung fehl (RED), danach grün
- [ ] Unit Test: bestehende Unit-Suite komplett grün (`Executed N tests`, N >= 1)
- [ ] UI Test: bestehende UI-Suite über `./Scripts/run-uitests.sh`, einziger zulässiger Fehler ist #124 (kein neuer UI-Test, da keine UI-Änderung)
- [ ] Build: Schemas "Meditationstimer Watch App" und "MeditationstimerWidgetExtension" erfolgreich
- [ ] Abbruch ohne Konto: `upload-output.txt` zeigt `ARCHIVE FAILED` und `rc=65`

## Definition of Done

- [ ] AC1–AC3 durch `Tests/release/test-testflight-config.sh` grün belegt
- [ ] Unit-Suite grün, UI-Suite ohne Fehler außer #124, Watch- und Widget-Build erfolgreich
- [ ] Änderungen auf main, Issue #207 geschlossen mit Vermerk, dass der Upload aussteht

## Changelog

- 2026-12-05: Initial spec created
- 2026-12-05: Watch-App als eingebettet korrigiert (Adversary F002); Upload vor Übernahme in main als AC-5, Tag/Verarbeitung/PO-Meldung als nachgelagerte Schritte in die Definition of Done (ehem. AC-6)
- 2026-12-05: Upload, Tag und TestFlight-Verarbeitung herausgenommen (PO: „Mach ohne TestFlight fertig“, kein Apple-Konto in Xcode); AC-4 nennt Altfehler #124 ausdrücklich; AC-5 neu: Abbruch ohne Konto
