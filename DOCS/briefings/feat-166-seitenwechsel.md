---
spec_file: DOCS/specs/features/feature-166-seitenwechsel.md
spec_sha256: efed37f992769bfe38d4f5f27c90539243ca2265de6dd6e3f084ef63a82709d8
spec_frozen_sha256: 01e954a9069d7da5e6633ef1781d2d72c12274ee1b4dcf9d979aa31f9537364a
---

# PO-Briefing: feat-166-seitenwechsel

- **Spec:** DOCS/specs/features/feature-166-seitenwechsel.md
- **Issue:** #166
- **Erstellt:** 2026-12-04

## Was gebaut wird

Eine Workout-Übung lässt sich als „Beide Seiten“ markieren und läuft dann rechts, 5 Sekunden Wechsel mit Ansage, links.

## Definition of Done

Im Simulator läuft eine beidseitige Übung rechts, Wechselanzeige, links, danach Pause; einseitige Übungen bleiben unverändert und alle Tests sind grün.

## Wie geprüft wird

Unit- und UI-Tests belegen Ablauf, Anzeige, Dauer und Altdaten; ob die Ansage hörbar gesprochen wird, ist nur als Text prüfbar.

## Kritische Anmerkungen

- Ansage „Seite wechseln“ ist nur bei eingeschalteter Einstellung „Übungsnamen ansagen“ zu hören; vom PO im Entwurf so freigegeben.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
