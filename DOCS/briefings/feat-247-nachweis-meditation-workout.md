---
spec_file: DOCS/specs/features/feature-247-nachweis-meditation-workout.md
spec_sha256: ac6d85cfe7eb484db53f4b3e08902045610f1f58be58266c372a01406b0a7cc2
spec_frozen_sha256: aeab6968fa5dff6b6054e67b93636dc78fc9d82e96470818f556f2c1d3830e86
---

# PO-Briefing: feat-247-nachweis-meditation-workout

- **Spec:** DOCS/specs/features/feature-247-nachweis-meditation-workout.md
- **Issue:** #247
- **Erstellt:** 2026-12-08

## Was gebaut wird

Von Claude lieferbar: ja. Die Prüfungen für Meditation und Workout werden lückenlos, ohne neue Oberfläche oder sichtbare Änderung.

## Definition of Done

Alle neuen und umgestellten Tests laufen grün, der Abschlusskommentar im Issue belegt jeden Prüfpunkt, und jeder offene Altbefund hat Lösung oder Issue.

## Wie geprüft wird

Automatische Tests belegen Reihenfolge, Programmname, Begründung und Live-Activity-Zustand; die Kommentar-Nachweise (AC-1, 2, 4) sind reine Schreibarbeit ohne Test.

## Kritische Anmerkungen

- Sechs ältere Workout-Tests werden nicht umgestellt, sondern als „speisen keine Lieferung ein“ begründet; das Ticket nahm Umstellung an.
- Live-Activity-Test nutzt eine Test-Anzeige in der App; scheitert sie im Simulator, bleibt nur ein schwächerer Beleg.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
