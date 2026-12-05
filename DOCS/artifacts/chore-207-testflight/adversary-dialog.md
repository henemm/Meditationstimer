# Adversary Dialog — chore-207-testflight
Spec: DOCS/specs/release/testflight-3-2-0-build-5.md
Datum: 2026-12-05 15:52

## Checkliste
- [x] Input: Stand von main nach Übernahme der Änderungen.
- [x] Output: main trägt Build-Nummer 5, die Exportkonformitäts-Angabe und das Upload-Skript samt Exportoptionen. Es wird kein Build hochgeladen und kein Tag gesetzt.
- [x] Side effects: keine. Das Skript wird in diesem Ticket nicht erfolgreich ausgeführt; der gescheiterte Versuch ist als Beleg abgelegt.
- [x] **AC-1:** (Versionsnummern) Given das Projekt in `project.pbxproj` / When alle Build-Konfigurationen mit `CURRENT_PROJECT_VERSION` gelesen werden / Then ist der Wert in allen 12 Konfigurationen `5`, und `MARKETING_VERSION` der App ist `3.2.0`.
- [x] **AC-2:** (Exportkonformität) Given `Meditationstimer-iOS-Info.plist` / When der Schlüssel `ITSAppUsesNonExemptEncryption` gelesen wird / Then ist er vorhanden und `false` (die App nutzt nur System-Verschlüsselung/HTTPS), sodass TestFlight ohne Exportkonformitäts-Rückfrage freigibt.
- [x] **AC-3:** (Upload-Werkzeug) Given `Scripts/ExportOptions-testflight.plist` und `Scripts/testflight-upload.sh` / When beide geprüft werden / Then enthält die plist `method = app-store-connect`, `destination = upload`, `teamID = XK87E2B3VR`, `signingStyle = automatic`; das Skript archiviert Schema "Lean Health Timer" in Release für `generic/platform=iOS` mit `-allowProvisioningUpdates`, exportiert/lädt hoch, bricht bei jedem Fehler mit Exit-Code ungleich 0 ab und besteht `bash -n`.
- [~] **AC-4 (teilweise bewiesen, siehe F001):** (Nachweis) Given die Änderungen aus AC1-AC3 / When die volle Unit-Suite und die volle UI-Suite laufen und die Schemas "Meditationstimer Watch App" und "MeditationstimerWidgetExtension" gebaut werden / Then ist die Unit-Suite grün (Protokoll zeigt `Executed N tests` mit N >= 1), die UI-Suite hat außer dem vorbestehenden, dokumentierten Fehler #124 (`BackgroundMeditationUITests/test_explicitStop_endsSession`) keinen Fehler, und beide Builds sind erfolgreich.
- [x] **AC-5:** (Abbruch ohne Konto) Given ein Rechner ohne in Xcode angemeldetes Apple-Konto / When `Scripts/testflight-upload.sh` läuft / Then endet es mit Exit-Code ungleich 0 und lädt nichts hoch (Beleg: `upload-output.txt` mit `ARCHIVE FAILED` und `rc=65`).

## Dialog

### Runde 1
**Adversary:**
Eigene Läufe im Arbeitsordner:
- `bash Tests/release/test-testflight-config.sh`: "Executed 18 checks, 18 passed, 0 failed", Exit 0.
- `bash -n Scripts/testflight-upload.sh`: Exit 0. `plutil -lint` auf `Scripts/ExportOptions-testflight.plist` und `Meditationstimer-iOS-Info.plist`: beide OK.
- pbxproj: 12 von 12 `CURRENT_PROJECT_VERSION = 5;`, 0 verbliebene Vieren. `MARKETING_VERSION`: 4x 3.2.0 (iOS-App, Widget), 8x 1.0 (Watch, Tests). `git diff origin/main` pbxproj: genau 12 Zeilen `4;` -> `5;`, sonst nichts. Info.plist: nur `ITSAppUsesNonExemptEncryption` = `<false/>` hinzugefügt. Die Info.plist ist über `INFOPLIST_FILE` an das iOS-Ziel gebunden.
- Skript: `set -euo pipefail`, archive mit `-scheme "Lean Health Timer" -configuration Release -destination "generic/platform=iOS" -allowProvisioningUpdates`, danach `-exportArchive` mit `Scripts/ExportOptions-testflight.plist`; kein `|| true`, keine Pipe, die einen Exit-Code verschluckt. `rm -rf` trifft nur den eigenen Build-Ordner.
- Belege: `test-run-output.txt` (15:51): "Executed 866 tests, with 1 test skipped and 0 failures", TEST SUCCEEDED. `uitest-full-output.txt`: 220 gestartete Testläufe, 202 verschiedene Tests, genau ein verschiedener Test schlägt fehl, `BackgroundMeditationUITests test_explicitStop_endsSession`, in 3 von 3 Wiederholungen (Zeilen 97-108); Suite endet "failed at 14:30:34". `build-watch.txt` und `build-widget.txt` enden mit BUILD SUCCEEDED. `upload-output.txt` enthält "No Accounts: Add a new account", "** ARCHIVE FAILED **" und "rc=65"; der Upload-Schritt (`-exportArchive`) wurde nie erreicht.
Angriffe: (a) AC-1 zählt das Prüfskript mit "total=12 und good=12", ein Wert 6 anstelle 5 würde auffallen; ok. (b) Das Prüfskript akzeptiert Marketing-Version 3.2.1, AC-1 fordert 3.2.0; real steht 3.2.0, daher kein Fehler, nur lockere Prüfung (F002). (c) Zeitliche Passung der Belege: siehe F001.
**Implementierer:** (nicht beteiligt; der Prüfer arbeitet ohne Developer-Bericht)

### Runde 2
**Adversary:**
Gegenprüfung der Zeitleiste ohne Git-History-Diff der Änderungen, nur über Dateistempel und Belegtexte:
- Die UI-Suite endete um 14:30:34. Der Merge von origin/main in den Arbeitszweig liegt bei 14:39 (Commit caeaaf3). Der Merge brachte App-Code (`ChallengeTodayCard.swift`, `DayDetailSheet.swift`, `TrackerDayEntries.swift`, `ClaudeDelivery.swift`, `Localizable.xcstrings`) und geänderte `ChallengeHeuteKarteUITests`. Nach dem Merge wurde nur `ChallengeHeuteKarteUITests` neu gefahren (19 Tests, alle passed, `uitest-merged-challenge.txt`, 14:52). Die volle UI-Suite lief nicht auf dem endgültigen Stand.
- Unit-Suite (15:51) und Spec-Stand (15:50) sind aktuell. Watch-/Widget-Build (Ende 14:39) liegen nahe am Merge; ob sie nach dem Merge starteten (Start 14:38:57), ist knapp; als nicht eindeutig gewertet (F001).
- Die Änderung dieses Tickets (Build-Nummer, plist-Schlüssel, Skripte) berührt keinen App-Code. Das Risiko, dass die UI-Suite durch dieses Ticket kippt, ist praktisch null; die Spec verlangt die Suite aber "nach den Änderungen", und die Merge-Änderungen an DayDetailSheet sind nur durch die Challenge-Klasse abgedeckt.
- Das Skript `Scripts/testflight-upload.sh`, `Scripts/ExportOptions-testflight.plist` und die Spec sind noch nicht committet (untracked bzw. modifiziert); das Prüfskript ist als RED-Commit b08e068 bereits versioniert. Das ist Sache des Orchestrators, kein Spec-Verstoß.
- Upload-Teil: nicht ausgeführt, unbewiesen; die Spec nennt das selbst als Risiko und verlangt es nicht (AC-5 fordert nur den Abbruch).
Ergebnis: AC-1, AC-2, AC-3, AC-5 bewiesen. AC-4: Unit grün, Builds grün, UI-Suite bis auf #124 grün, aber auf Vor-Merge-Stand.
**Implementierer:** (nicht beteiligt)

## Findings

```json
[
  {
    "id": "F001",
    "severity": "MEDIUM",
    "category": "spec_violation",
    "description": "AC-4 verlangt die volle UI-Suite nach den Änderungen. Der Lauf (201/1, 14:30) liegt vor dem Merge von origin/main (14:39), der App-Code und UI-Tests änderte. Danach lief nur ChallengeHeuteKarteUITests (19/0). Die übrigen UI-Tests (z. B. weitere Tests, die DayDetailSheet öffnen) sind auf dem Endstand nicht belegt.",
    "evidence": "DOCS/artifacts/chore-207-testflight/uitest-full-output.txt:802 (All tests failed at 14:30:34); DOCS/artifacts/chore-207-testflight/uitest-merged-challenge.txt (nur ChallengeHeuteKarteUITests, 14:52)",
    "remediation": "Volle UI-Suite auf dem Endstand wiederholen, oder die Teilabdeckung im Abschluss offen benennen und die Abweichung vom Wortlaut von AC-4 vom PO bestätigen lassen."
  },
  {
    "id": "F002",
    "severity": "LOW",
    "category": "edge_case",
    "description": "Das Prüfskript akzeptiert für AC-1 die Marketing-Version 3.2.0 oder 3.2.1, AC-1 verlangt 3.2.0. Die Prüfung ist lockerer als die Spec; der reale Wert ist 3.2.0 (4 Stellen).",
    "evidence": "Tests/release/test-testflight-config.sh:30 (Regex 3.2.0|3.2.1) gegen Meditationstimer.xcodeproj/project.pbxproj (MARKETING_VERSION = 3.2.0 an 4 Stellen)",
    "remediation": "Optional Regex auf 3.2.0 verengen; kein Fehler im Ergebnis."
  },
  {
    "id": "F003",
    "severity": "LOW",
    "category": "anti_pattern",
    "description": "Die UI-Suite gilt als 'grün bis auf #124' erst nach 3 Wiederholungen je Test (Iteration 1 of 3); der Altfehler ist auch nach 3 Wiederholungen rot. Dass #124 vorbestehend ist, kann ohne Git-Historie hier nicht unabhängig bewiesen werden, nur über die Spec-Aussage.",
    "evidence": "DOCS/artifacts/chore-207-testflight/uitest-full-output.txt:97-108",
    "remediation": "Keine; Issue #124 im Abschluss nennen."
  }
]
```

## Herkunft der Vorbedingungen

Vorbedingung "kein Apple-Konto in Xcode" (AC-5): belegt durch `DOCS/artifacts/chore-207-testflight/upload-output.txt` ("No Accounts: Add a new account in Accounts settings"), echter Lauf des Skripts, nicht von Hand gesetzt. Die Vorbedingung "Stand von main" (Input) ist der Merge-Stand caeaaf3 mit origin/main 9d3f845 als Basis.

Code reference: Meditationstimer.xcodeproj/project.pbxproj:1 (12x CURRENT_PROJECT_VERSION = 5; 4x MARKETING_VERSION = 3.2.0, Zählung per grep)
Code reference: Meditationstimer-iOS-Info.plist:28 (ITSAppUsesNonExemptEncryption = false)
Code reference: Scripts/ExportOptions-testflight.plist:5 (method app-store-connect, destination upload, teamID XK87E2B3VR, signingStyle automatic)
Code reference: Scripts/testflight-upload.sh:6 (set -euo pipefail; archive Release generic/platform=iOS -allowProvisioningUpdates; -exportArchive)
Code reference: Tests/release/test-testflight-config.sh:30 (statische Prüfung AC-1 bis AC-3, 18/18 grün)

## Verdict

**AMBIGUOUS** — AC-1, AC-2, AC-3, AC-5 bewiesen; AC-4 nur teilweise (volle UI-Suite liegt vor dem Merge von main, F001, MEDIUM).

## Geprüfte Dateien

- sha256:15e7335541367ee82c8350c90edabba0a0b616bfb42391dcbc7cdac662db0cc3  Meditationstimer-iOS-Info.plist
- sha256:dd330b1ac634c139ea988b83816cc5d57b01239ed6a355a5791b3fcc94e9ee33  Meditationstimer.xcodeproj/project.pbxproj
- sha256:8e8edea1cf89da43171ed870e050dfb9dfc358fc298aa87ac3056d258aa95079  Scripts/ExportOptions-testflight.plist
- sha256:07b0bf587aab4f97eb4a31255a8f7ef94d69a6e4732ef6d60012b84eedc098a1  Scripts/testflight-upload.sh
- sha256:0850445feab88cd87e0c06106013d1e39d90161bd41ec992c1fc9ce61c2c9c29  Tests/release/test-testflight-config.sh

## Prüfbasis

- base: 9d3f845fe7b2569857a43e5fc750f8b46eb40f72
- blob:a4cc17fdf3b264e1ad2cd1ab39e79d7586a68100  Meditationstimer-iOS-Info.plist
- blob:18201648273f8453f443fcaea14ba3d8a9a46c1c  Meditationstimer.xcodeproj/project.pbxproj
- blob:a9d5100a1c7f592cf43f7e10d9ba69d7b29ea324  Scripts/ExportOptions-testflight.plist
- blob:e971ba1d752dec71cbc319385e90cb6f4cc77a50  Scripts/testflight-upload.sh
- blob:18c0011bb3b57f21056409b7cbeb6a3ca837f23f  Tests/release/test-testflight-config.sh
- fp:4f6c380ec19e4ac0732c82a7f4ec163549cd3f14bdd0d37517d1bd1dbdce3caa  Meditationstimer-iOS-Info.plist
- fp:b20bfc90e2b06fbfb4265d204dc20c8abb9ede269f03dc05eafc155d8d2c19d7  Meditationstimer.xcodeproj/project.pbxproj
- fp:a66f81b3be326160c6c8a5024f4c12701bf25737727d71985fa2b000b611f12d  Scripts/ExportOptions-testflight.plist
- fp:8c3bd14165c3c9d6c30bac4c891d99f9ed4e975cdea51bd3ce99f23194d98cf6  Scripts/testflight-upload.sh
- fp:e96451fcc49095981b7effe1ed5cdfab0bc16ec79e478338b7b7208dbf9ebaac  Tests/release/test-testflight-config.sh

## Freigabe trotz AMBIGUOUS

PO 2026-12-05 (go): Prüfergebnis ohne erneuten UI-Komplettlauf angenommen; Ticket ändert kein App-Verhalten, 19 betroffene UI-Tests nach dem Abgleich mit main grün

(workflow.py override-ambiguous, 2026-12-05T16:38:02)

## Geprüfte Dateien

- sha256:15e7335541367ee82c8350c90edabba0a0b616bfb42391dcbc7cdac662db0cc3  Meditationstimer-iOS-Info.plist
- sha256:dd330b1ac634c139ea988b83816cc5d57b01239ed6a355a5791b3fcc94e9ee33  Meditationstimer.xcodeproj/project.pbxproj
- sha256:8e8edea1cf89da43171ed870e050dfb9dfc358fc298aa87ac3056d258aa95079  Scripts/ExportOptions-testflight.plist
- sha256:07b0bf587aab4f97eb4a31255a8f7ef94d69a6e4732ef6d60012b84eedc098a1  Scripts/testflight-upload.sh
- sha256:0850445feab88cd87e0c06106013d1e39d90161bd41ec992c1fc9ce61c2c9c29  Tests/release/test-testflight-config.sh

## Prüfbasis

- base: 9d3f845fe7b2569857a43e5fc750f8b46eb40f72
- blob:a4cc17fdf3b264e1ad2cd1ab39e79d7586a68100  Meditationstimer-iOS-Info.plist
- blob:18201648273f8453f443fcaea14ba3d8a9a46c1c  Meditationstimer.xcodeproj/project.pbxproj
- blob:a9d5100a1c7f592cf43f7e10d9ba69d7b29ea324  Scripts/ExportOptions-testflight.plist
- blob:e971ba1d752dec71cbc319385e90cb6f4cc77a50  Scripts/testflight-upload.sh
- blob:18c0011bb3b57f21056409b7cbeb6a3ca837f23f  Tests/release/test-testflight-config.sh
- fp:4f6c380ec19e4ac0732c82a7f4ec163549cd3f14bdd0d37517d1bd1dbdce3caa  Meditationstimer-iOS-Info.plist
- fp:b20bfc90e2b06fbfb4265d204dc20c8abb9ede269f03dc05eafc155d8d2c19d7  Meditationstimer.xcodeproj/project.pbxproj
- fp:a66f81b3be326160c6c8a5024f4c12701bf25737727d71985fa2b000b611f12d  Scripts/ExportOptions-testflight.plist
- fp:8c3bd14165c3c9d6c30bac4c891d99f9ed4e975cdea51bd3ce99f23194d98cf6  Scripts/testflight-upload.sh
- fp:e96451fcc49095981b7effe1ed5cdfab0bc16ec79e478338b7b7208dbf9ebaac  Tests/release/test-testflight-config.sh
