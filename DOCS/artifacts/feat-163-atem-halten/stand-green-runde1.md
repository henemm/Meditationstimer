# Stand nach Developer-Runde 1 (#163, 2026-12-02)
App-Code umgesetzt (4 Dateien, +145/-40), noch NICHT committet (Gate sperrt Commit ohne VERIFIED) — liegt im Worktree.
Unit: 767 Tests, 1 rot. UI: 4 neue + Regression grün, 1 rot.

## Zwei rote Tests — Fehler im Testcode (vom Orchestrator geprüft)
1. `TranscriptBuilderTests.testAC11_163_HoldSecondsNichtInDerAbschrift` (Z. ~1274):
   `XCTAssertFalse(text(b).lowercased().contains("hold"))` kann nie bestehen — die bestehende Abschrift
   enthält `holdInSeconds`/`holdOutSeconds` (TranscriptBuilder.swift:130-131). Korrektur: auf `holdSeconds` prüfen.
   Der Kern (a == b, byte-gleich) ist grün.
2. `AtemSectionsUITests.test_AC8_163_sitzungHaltenZeigtZeitUndGehaltenNachTipp` (Z. ~315, `waitUntilHoldTimerPastLock`):
   wartet auf Label, das „0:02“ enthält; bei der ersten Abfrage steht der Timer schon bei ~0:03 → Fenster verpasst
   (3/3 Versuche). Korrektur: Zeit numerisch parsen und „≥ 0:02“ prüfen. Tipp/heldLabel/Weiterlauf in Abschnitt 3
   dadurch noch nicht per UI-Test belegt.

## Offen
- Testkorrektur braucht Rücksprung in die Test-Phase (QA-Writer), dann GREEN erneut; Developer-Nebenänderung:
  Neuzeichnen nur bei Sekundenwechsel während des Haltens (`startTimer`, `if`-Block) — wirkungslos für den Test,
  vom Adversary bewerten lassen (ggf. entfernen).
- Durchlauf als Nutzer im Simulator mit Screenshots (DoD) steht aus.
