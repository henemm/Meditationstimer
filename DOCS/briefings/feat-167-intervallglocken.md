---
spec_file: DOCS/specs/features/feature-167-intervallglocken.md
spec_sha256: eb6bc407713414414b5e0fb6b7042aa2dcffc364c28d9c5392a31aeeb36f2d80
spec_frozen_sha256: d054a322ebfe31656c5a1a15e42813f840d9cfcf33a6f3aae0637294e5d3a415
---

# PO-Briefing: feat-167-intervallglocken

- **Spec:** DOCS/specs/features/feature-167-intervallglocken.md
- **Issue:** #167
- **Erstellt:** 2026-12-04

## Was gebaut wird

Bei der offenen Meditation klingt in wählbaren Abständen eine Glocke, orange Punkte auf dem Ring zeigen die Zeitpunkte.

## Definition of Done

Glocke wählbar (ab Werk aus), Punkte und Textzeile erscheinen, Glocke klingt genau einmal je Zeitpunkt, alle Tests grün, im Simulator durchgespielt.

## Wie geprüft wird

Automatische Tests prüfen Zeitpunkte, Punkte, Texte und Auswahl; der Klang selbst und gesperrter Bildschirm sind nur im Simulator-Durchlauf belegbar.

## Kritische Anmerkungen

- Die Apple Watch bekommt keine Glocke; das war nicht verlangt, bleibt aber ausdrücklich außen vor.
- Meditation läuft nur teilweise über das neue Ablauf-Modell; der volle gemeinsame Abspieler ist bewusst späteren Schritten überlassen.
- Zusätzlich wird ein derzeit defekter Test-Helfer repariert, ohne den Meditations-Tests nicht starten.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
