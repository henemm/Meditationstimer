---
spec_file: DOCS/specs/features/feature-63-1-tracker-datenbank-versionieren.md
spec_sha256: 4f73bf0927e5f4a1ade2f8c8cf52d62c03f956dd888a7f96bc2d497ac763a246
spec_frozen_sha256: 21502092e9d1a1cd0802bf70c03aaff42669f314cd163d771a3c040857f2aeef
---

# PO-Briefing: feat-63-impuls-challenge

- **Spec:** DOCS/specs/features/feature-63-1-tracker-datenbank-versionieren.md
- **Issue:** #63
- **Erstellt:** 2026-11-30

## Was gebaut wird

Die Tracker-Datenbank bekommt eine Versionsnummer, damit spätere Challenge-Funktionen Hennings vorhandene Tracker und Einträge nicht gefährden.

## Definition of Done

Die App startet im Simulator mit einer alten Datenbank, alle Tracker erscheinen unverändert, und alle Tests sind grün.

## Wie geprüft wird

Tests öffnen eine nachgebaute alte Datenbank und belegen, dass nichts verloren geht; Hennings echte Daten und Geräte werden nicht geprüft.

## Kritische Anmerkungen

- Ursprungsanfrage nur über das Kontextdokument gelesen, nicht über den Issue-Text.
- Der Altbestand ist selbst erzeugt, nicht Hennings echte Daten.
- Rückfall erlaubt Verzicht auf Versionierung, falls Einfrieren scheitert; Tech Lead entscheidet, für Henning unsichtbar.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
