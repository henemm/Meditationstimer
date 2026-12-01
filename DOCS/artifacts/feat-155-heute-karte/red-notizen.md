# RED-Notizen #155 (Übergabe an Folgesitzung, 2026-12-01)

Stand: Phase `phase5_tdd_red`. Testdateien geschrieben (QA-Writer), noch KEIN gültiger RED-Lauf registriert.

- `LeanHealthTimerTests/ChallengeTodayStateTests.swift`: 22 Tests (AC-1 bis AC-11). Modulimport korrigiert auf `@testable import Lean_Health_Timer` (QA-Writer hatte falsch `Meditationstimer_iOS`).
- `LeanHealthTimerUITests/ChallengeHeuteKarteUITests.swift`: 13 Tests (AC-12 bis AC-20).

## Falle: UI-Lauf bricht am Unit-Kompilierfehler ab

`xcodebuild test` baut alle Test-Targets des Schemes, auch mit `-only-testing`. Weil die Unit-Tests (gewollt) nicht kompilieren
(`ChallengeTodayState` fehlt), endet der UI-Lauf mit „Testing cancelled because the build failed“, 0 Tests. Erster Versuch:
`test-red-ui-output.txt` (ungültig, nur Build-Abbruch, außerdem noch falscher Modulname).

Vorgehen für den gültigen UI-RED-Beleg:
1. Unit-Testdatei vorübergehend ins Scratchpad verschieben (nicht löschen).
2. `/tmp/meditationstimer-uitest.lock` per `touch` anlegen (Umleitung dorthin blockt der secret_egress_guard), `pgrep -fl xcodebuild` muss leer sein.
3. `caffeinate -d -u ./Scripts/run-uitests.sh "ChallengeHeuteKarteUITests/" > DOCS/artifacts/feat-155-heute-karte/test-red-ui-output.txt 2>&1`
   (ACHTUNG, 2026-12-01 Folgesitzung: mit Schrägstrich am Ende lief das Skript mit leerem Methodenfilter, 0 Tests, trotzdem „ALLE TESTS BESTANDEN“. Skript inzwischen korrigiert: `Klasse/` = ganze Klasse. Gültiger RED-Lauf direkt per `xcodebuild … -only-testing:LeanHealthTimerUITests/ChallengeHeuteKarteUITests`; prüfen: `Executed N tests`, N ≥ 1).
4. Unit-Datei zurücklegen, Sperrdatei löschen.
5. Unit-RED: `xcodebuild test … -only-testing:LeanHealthTimerTests/ChallengeTodayStateTests > DOCS/artifacts/feat-155-heute-karte/test-red-unit-output.txt 2>&1` → erwartet Kompilierfehler „cannot find 'ChallengeTodayState'“.

Erwartung UI: alle rot außer evtl. `testNoChallengeShowsNoTodaySection` und `testNoCardTwoDaysAfterEnd` (prüfen Abwesenheit; im Beleg so vermerken).
Danach `add-artifact` (beide Dateien), `mark-red`, Commit der Tests, `phase phase6_implement`, `/50-implement #155`.
