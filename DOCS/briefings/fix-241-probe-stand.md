---
spec_file: DOCS/specs/fast/fix-241-probe-stand.md
spec_sha256: 7d371d9bcd26618f95b21f92a278c7c0267d45fbee2bc6fbbbd984c7c5e52629
spec_frozen_sha256: 50a0a519eb731138f5563549b3dd0cc1617079e7e14ba734415cf2cc2ae8523b
---

# PO-Briefing: fix-241-probe-stand

- **Spec:** DOCS/specs/fast/fix-241-probe-stand.md
- **Issue:** #241
- **Erstellt:** 2026-12-14

## Was gebaut wird

Die Probe zeigt einen einheitlichen Stand und wertet beim Erinnerungs-Limit drei richtige Verhaltensweisen als erwartet.

## Definition of Done

Die Stand-Prüfung der Probe ist ganz grün, Protokoll und Vorbedingungen nennen denselben Stand, der Fingerabdruck bleibt gleich, und #241 ist kommentiert.

## Wie geprüft wird

Automatische Tests bewerten alle drei Wege und die Abweichungen; der echte Probelauf am Stand wird nur per Skript, nicht von Menschen geprüft.

## Kritische Anmerkungen

- Der Test Plan nennt Tests nur für AC-1 bis AC-5; für den neuen Weg (AC-10) fehlt ein ausdrücklicher Testschritt.
- Zusatz: Für den Budget-Satz ist eine Wasser-Karte erlaubt; das stand nicht im Auftrag.
- Wird Pull Request #314 nach uns eingespielt, wird die Stand-Prüfung wieder rot.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
