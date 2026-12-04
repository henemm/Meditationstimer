---
spec_file: DOCS/specs/features/feature-165-wiederholungen.md
spec_sha256: 3c18fe55ecc7ba26dd70b3f489beaa12a26a9fd81b46ab83acbd10b4cedb8a29
spec_frozen_sha256: e3748649250c91328c8e5dcdb0bef1c1ec778f76f49c6d46450c727561bd086d
---

# PO-Briefing: feat-165-wiederholungen

- **Spec:** DOCS/specs/features/feature-165-wiederholungen.md
- **Issue:** #165
- **Erstellt:** 2026-12-03

## Was gebaut wird

Eine Workout-Übung kann „12×“ statt Sekunden haben; man tippt „Fertig“, dann geht es weiter.

## Definition of Done

Im Simulator lässt sich eine Wiederholungsübung anlegen und abspielen, „Fertig“ geht weiter, Zeitübungen bleiben unverändert, alle Tests grün.

## Wie geprüft wird

Automatische Tests prüfen Altdaten, Fertig-Sperre, Anlegen und Abspielen; die Sperrbildschirm-Anzeige wird nur per Konsolen-Diagnose belegt.

## Kritische Anmerkungen

- Wiederholungsübungen zählen 0 Sekunden in der Programm-Gesamtdauer; Anzeige „… min + Wdh.“, Restzeit im Sperrbildschirm daher ungenau.
- Claude-Lieferungen können noch keine Wiederholungen enthalten (eigenes Issue #193, ohne PO-Auftrag angelegt).

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
