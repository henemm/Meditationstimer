# Stand nach Developer-Runde 2 (#163, 2026-12-02)
App-Code AC-16/AC-17 umgesetzt (nur AtemView.swift; App-Diff gegen origin/main 223 Zeilen), uncommittet (Commit-Gate braucht gestempelten Adversary-Dialog).
Neu: Preset.durationLabel, summaryRhythm, cardSummary; Karte + Info-Blatt nutzen ersten normalen Abschnitt; Editor-Gesamtdauer nutzt durationLabel; „Abschnitt entfernen“ nur bei sections.count > 1.
Unit: qa_gate --run VERIFIED, 772 Tests, 0 Fehler. UI AtemSectionsUITests 14/15 grün.

## Rot: test_AC16_163_letzterAbschnittOhneEntfernen — Fehler im Testcode
Zeile ~402: Bearbeiten-Knopf wird mit `abs(edit.midY - title.midY) < 80` gesucht; auf der Karte liegen Titel (midY≈748) und
Bearbeiten-Knopf (midY≈839) ~91 pt auseinander (Start-Knopf liegt oben, daher reichen dort 60). App-Asserts bis Z. 395 bestanden.
Gleiche 80-pt-Suche in cleanUpCreatedPreset (Z. ~160) → räumt nie auf, viele „Abschn …“-Vorgaben im Simulator.
Korrektur: Toleranz an beiden Stellen auf 120 pt. Braucht Rücksprung phase5_tdd_red (Test-Edit), dann phase6_implement, Klasse erneut laufen lassen.

## Danach
Adversary-Dialog Runde 2 (Gerüst neu erzeugen), VERIFIED → Simulator-Durchlauf mit Screenshots → /60-validate.
