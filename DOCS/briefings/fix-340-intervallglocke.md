---
spec_file: DOCS/specs/fast/fix-340-intervallglocke.md
spec_sha256: 5dd642ccc16612a7c4f0f8b97c8211da8818f9fb393c12880f540902861255e5
spec_frozen_sha256: 437b05cce09a5fd92dbf0e486a1e30f04380a10f626bbcb5c2bcc084a206d2f3
---

# PO-Briefing: fix-340-intervallglocke

- **Spec:** DOCS/specs/fast/fix-340-intervallglocke.md
- **Issue:** #340
- **Erstellt:** 2026-12-20

## Was gebaut wird

Die Glocke zwischendurch in der Meditation klingt wie die Glocke vom Wechsel zum Ausklang, aber als Einzelschlag.

## Sichtbare Änderung

- **Heute:** Die Zwischenglocke klingt hart wie ein Workout-Signal und ist nach einer halben Sekunde fast weg.
- **Danach:** Alle N Minuten erklingt ein einzelner, voll ausklingender Glockenschlag, auch in gelieferten Meditationen. Beispiel: Glocke alle 5 Minuten, jeder Schlag klingt wie der letzte der drei Schläge vor dem Ausklang.
- **Was wegfällt oder schlechter wird:** Der alte Klang „takt“ entfällt in der Meditation. Nichts anderes.

## Definition of Done

Die Zwischenglocke spielt den neuen Glockenklang, Start, Ausklang und Ende klingen wie bisher, und Henning hat den Klang als Datei gehört.

## Wie geprüft wird

Tests belegen Klangwahl, gleiche Lautstärke wie der Dreifach-Schlag und unveränderte Zeitpunkte; ob der Klang gefällt, prüft nur Henning.

## Kritische Anmerkungen

- Zusatz: Die leise Glocke wird etwas lauter (Faktor 0,5 statt 0,35), weil die neue Aufnahme leiser ist.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
