---
spec_file: DOCS/specs/features/feature-155-heute-karte.md
spec_sha256: 8569b6be5e4cc129b6489d530ad2c3a4ae8250ab7fb4a2d00a2e3830fc5c0393
spec_frozen_sha256: 515cf3f2580c74ded2bf87cda2a55251ce549e4de51b4aaefbbdf21da2910eab
---

# PO-Briefing: feat-155-heute-karte

- **Spec:** DOCS/specs/features/feature-155-heute-karte.md
- **Issue:** #155
- **Erstellt:** 2026-12-01

## Was gebaut wird

Im Tracker-Reiter zeigt eine Karte „Heute“ die laufende Challenge mit Tagesimpuls und lässt den Tag mit Notiz abschließen.

## Definition of Done

Karte erscheint oben im Tracker-Reiter, Abschließen mit Notiz funktioniert, Start- und Abschlusszustand stimmen mit dem Entwurf überein, alle Tests grün, Durchlauf im Simulator belegt.

## Wie geprüft wird

Automatische Tests prüfen Anzeigelogik und Bedienung der Karte; zusätzlich spielt Claude den Ablauf im Simulator durch, nicht aber auf Hennings Geräten.

## Kritische Anmerkungen

- Der freigegebene Schlusssatz verweist auf Notizen im Kalender, die erst eine spätere Runde zeigt; bis dahin stimmt der Satz nicht.
- Umsetzung wartet auf die noch ungemergte Fortschrittsberechnung; die Spec wird danach gegen den endgültigen Stand nachgezogen.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
