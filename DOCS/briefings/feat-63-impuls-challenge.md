---
spec_file: DOCS/specs/features/feature-63-1-tracker-datenbank-versionieren.md
spec_sha256: 7cdab88a12b3b2d4e5efceb35a2c28f9b12e9a5e83667efcc87e9ff58e5dbbc5
spec_frozen_sha256: a5b0a0f36f8fd4f862a76948e5613584d8b61ca5eba27a63f248da2f7d80371b
---

# PO-Briefing: feat-63-impuls-challenge

- **Spec:** DOCS/specs/features/feature-63-1-tracker-datenbank-versionieren.md
- **Issue:** #63
- **Erstellt:** 2026-12-01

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
