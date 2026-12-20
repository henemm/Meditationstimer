---
spec_file: DOCS/specs/features/feature-341-seitenwechsel.md
spec_sha256: e3177208f86d28644445ba8adae3f94f66c46b51fb556f1c29ef37cbdf4d45f8
spec_frozen_sha256: 547e1c03f5ba335a3ec44e604d85e53c70afc6af993cee4440c5ea6ef7b42c5c
---

# PO-Briefing: feat-341-seitenwechsel

- **Spec:** DOCS/specs/features/feature-341-seitenwechsel.md
- **Issue:** #341
- **Erstellt:** 2026-12-20

## Was gebaut wird

Von Claude lieferbar: ja. Einseitige Übungen in Claudes Workouts laufen mit Seitenwechsel, und der Wechsel klingt richtig.

## Sichtbare Änderung

- **Heute:** Claude liefert einseitige Übungen als zwei Einzelübungen („Seitliche Planke links“, dann „rechts“), ohne Anzeige „Seite wechseln“. Am Wechsel spielt der Endton „dreimal kurz, einmal lang“.
- **Danach:** Eine Übung „Seitliche Planke“: rechts, 5 Sekunden „Seite wechseln“, links. Am Ende der ersten Seite ein kurzer Ton, dann das Startsignal zum Beginn der zweiten Seite.
- **Was wegfällt oder schlechter wird:** Der Endton fällt nach der ersten Seite weg, er bleibt nach der zweiten. Die Übungsauswahl zeigt acht Namen zusätzlich zu den Paaren. Schon gelieferte Workouts bleiben unverändert.

## Definition of Done

Eine von Claude gelieferte einseitige Übung läuft rechts, fünf Sekunden Wechsel, links; am Wechsel ertönen kurzer Ton und Startsignal, nie der Endton.

## Wie geprüft wird

Automatische Tests und Simulator-Läufe belegen Ablauf und Klangfolge; wie es sich anhört, beurteilt nur das Ohr.

## Kritische Anmerkungen

- Keine — Spec deckt die Anfrage ab, jede Anforderung hat einen Test.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
