---
spec_file: DOCS/specs/fast/feat-234-wirkungsnachweis-workout.md
spec_sha256: b2402a57a0f6df76e846aec00dd1c83feac57c74f1f7d5ee0f41561f16cdf228
spec_frozen_sha256: a8aed467337c6ced9623f651a13ea4d3b10bce221e9a44a4f5d2a00d879713a4
---

# PO-Briefing: feat-234-wirkungsnachweis-workout

- **Spec:** DOCS/specs/fast/feat-234-wirkungsnachweis-workout.md
- **Issue:** #234
- **Erstellt:** 2026-12-07

## Was gebaut wird

Es wird belegt, dass jede Workout-Angabe von Claude in der App wirkt oder mit Grund abgelehnt wird, einschließlich eigener Übungen.

## Definition of Done

Jede lieferbare Workout-Angabe hat einen Test mit zwei Lieferungen und sichtbar verschiedenem Ergebnis, kein Workout-Test hängt an einer Sprache, D1 bis D14 sind belegt.

## Wie geprüft wird

Automatische Dienst-, Unit- und UI-Tests mit Lieferungen aus den Beispieldateien; nicht geprüft werden Hennings Geräte, nur Simulator.

## Kritische Anmerkungen

- Sprach-Bereinigung: Tests, deren Gegenstand die Übersetzung ist, dürfen ausgenommen bleiben, statt wie verlangt bereinigt zu werden.
- Für die eigene Übung sind Kategorie, Notizen und Paket ohne benannten Testnamen; Notizen und Paket könnten unsichtbar sein.
- Der Nachtrag erweitert den Umfang; die Grenze von 250 App-Zeilen ist offen, Überschreitung hieße eigenes Issue.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
