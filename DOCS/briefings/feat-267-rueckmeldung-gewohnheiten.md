---
spec_file: DOCS/specs/features/feature-267-rueckmeldung-gewohnheiten.md
spec_sha256: 62d5e66c7b0673039ccc7b09581b63e0827de39c595cf7d312bc5e030f7abbd3
spec_frozen_sha256: 835077d1d4902e3999202cd0e05e2a8c0462da8a6534aacb7dc43768fa8d02ed
---

# PO-Briefing: feat-267-rueckmeldung-gewohnheiten

- **Spec:** DOCS/specs/features/feature-267-rueckmeldung-gewohnheiten.md
- **Issue:** #267
- **Erstellt:** 2026-12-10

## Was gebaut wird

Claude sieht im Rückblick, welche Antworten, Zähler und Stufenplan-Tage aus seinen gelieferten Gewohnheiten wurden; in der App ändert sich nichts.

## Definition of Done

Beantwortete Karten, Wochenstand 3 von 3 und abgeschlossene Stufenpläne erscheinen ohne Neustart im Rückblick; Zurückgenommenes verschwindet, Geändertes behält den Verlauf.

## Wie geprüft wird

Automatische Tests und Kettenproben am lokalen Dienst, je mit absichtlich falscher Gegenprobe; echte Geräte und Hennings iPhone werden nicht geprüft.

## Kritische Anmerkungen

- Zusätzlich: Namen und Art auch eigener Gewohnheiten gehen an Claude; die Zustimmungsseite wird neu formuliert, Altverbindungen sehen sie nicht.
- Lieferung in drei Durchgängen; bis zum zweiten kommt der Stand erst beim Öffnen, Stufenpläne erst im dritten.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
