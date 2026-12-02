# Validation Report — feat-161-ablauf-modell (#161, G1)

Datum: 2026-12-02 · Ergebnis: **PASS**

## Test Results
- Unit-Suite (qa_gate --run): `Executed 727 tests, with 1 test skipped and 0 failures (0 unexpected)`; übersprungen ist der vorbestehende Fixture-Generator `TrackerSchemaMigrationTests.testGeneratorSchreibtFixture` (nur mit `TRACKER_FIXTURE_GENERATE`).
- FlowSpecBridgeTests: 18/18 grün.
- UI `BackgroundMeditationUITests/test_backgroundForeground_sessionStillRunning` (Programm Tabata Classic): passed (127 s) — `uitest-programm.txt`.
- UI `BackgroundMeditationUITests/test_breathingExercise_backgroundForeground_sessionStillRunning` (Atemübung Box Breathing): passed (30 s) — `uitest-atem.txt`.

## Altfehler im Atem-UI-Test (behoben, nur Testcode)
Der Test suchte Knöpfe „4-7-8“, „Box“, „Wim Hof“, die es nicht gibt, und scheiterte schon auf main
(Beleg: `DOCS/artifacts/feat-49-tagebuch/main-baseline-test_breathingExercise_…txt`). Zweiter verdeckter
Fehler: Nach dem Start überdeckt die Sitzungskarte die Tab-Leiste, die Schlussprüfung auf den Tab war falsch.
Repariert: Zeile „Box Breathing“ suchen, Start-Knopf der Zeile tippen, Health-Blätter über
`handleProgramStartHealthPrompts()`, Sitzung gilt als laufend über „Beenden“; nach Rückkehr und nach 5 s
erneut „Beenden“ und Titel geprüft. Keine Abschwächung, kein Skip.

## Spec Compliance
AC-1 bis AC-8 erfüllt (Tests mit Literalen, Kennungen byte-gleich mit Quelle und Spec), AC-9 erfüllt (Unit-Suite grün).
Hinweise ohne Spec-Verstoß: Tabata-Golden als Schleife statt ausgeschriebener Liste (Werte identisch); AC-3 prüft
Determinismus nur schwach (Kennung als Literal belegt).

## Regression
Keine vorher grünen Tests rot.

## Scope
App-Code: 1 neue Datei, 76 Zeilen, keine Bestandsdatei geändert; Funktionen ≤ 9 Zeilen. Testcode: 1 neue Datei, 1 reparierte UI-Testdatei.

## Für G2/G4 (aus Adversary, LOW)
- F001: `rounds` wird nicht auf ≥ 1 geklemmt (AtemView spielt bei 0 eine Runde) → Abspieler klemmt.
- F002: Pause der letzten Phase steht immer im Modell; Abspieler lässt die Schlusspause der letzten Runde aus.
