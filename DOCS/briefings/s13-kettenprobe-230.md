---
spec_file: docs/specs/features/feature-259-kettenprobe-meditation.md
spec_sha256: 4ba2e6e2c7d3b87b44f07fb6497a52f5ef37cf3ff6e6cc06abd350b0dfa3ed95
spec_frozen_sha256: a29221b5c039d4212b8a65fcd7dc6f842672dd01830b2a31ee532a13e308ac6b
---

# PO-Briefing: s13-kettenprobe-230

- **Spec:** DOCS/specs/features/feature-259-kettenprobe-meditation.md
- **Issue:** #259
- **Erstellt:** 2026-12-10

## Was gebaut wird

Ein Befehl startet einen lokalen Dienst und die App im Simulator und beweist für Meditation die ganze Lieferkette.

## Definition of Done

Der Befehl meldet mindestens einen gelaufenen und keinen übersprungenen Test ohne stille Wiederholung; das Video liegt im Ablageordner und ist im Issue eingebettet.

## Wie geprüft wird

Jede Anforderung hat einen Test am Dienst oder in der App; die App-Tests laufen nur lokal im Simulator, nicht in der automatischen Prüfung.

## Kritische Anmerkungen

- Kleine Änderung am echten Dienst: wartende Lieferungen nennen einen Grund. Das verlangt das Ticket (AC-7/16), ist additiv und bekommt einen eigenen Test.
- Der Wim-Hof-Test läuft nur bis zum Tippen und nächsten Abschnitt, nicht durch alle Runden.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
