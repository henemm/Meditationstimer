---
spec_file: DOCS/specs/fast/feat-234-wirkungsnachweis-workout.md
spec_sha256: 8f7cbb8b33975cdc22e7f39ce37166ff8f4297e4135975b68e0f60d40008f3f2
spec_frozen_sha256: 809d27a95380da5459a57b2788bb817b547802165704bde7edf76046dec9c47e
---

# PO-Briefing: feat-234-wirkungsnachweis-workout

- **Spec:** DOCS/specs/fast/feat-234-wirkungsnachweis-workout.md
- **Issue:** #234
- **Erstellt:** 2026-12-07

## Was gebaut wird

Von Claude gelieferte Workout-Programme werden Angabe für Angabe nachweislich in der App wirksam, ohne neue Funktion.

## Definition of Done

Jede Workout-Angabe hat einen grünen Wirkungstest, die Tabelle „Angabe → Wirkungstest“ enthält keine Zeile „fehlt“, alle Testsuiten sind grün.

## Wie geprüft wird

Automatische Tests vergleichen je Angabe zwei Lieferungen, prüfen Neustart, ältere App, Ändern und Zurücknehmen; ein Durchlauf im Simulator ergänzt sie.

## Kritische Anmerkungen

- Name und Begründung (why) werden nur durch bestehende Tests belegt, nicht durch neue; deren Tauglichkeit prüft diese Spec nicht.
- Zusätzlich zum Ticket: ein Satz im Lieferformat-Vertrag zu „beide Seiten: aus“; verändert kein Verhalten.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
