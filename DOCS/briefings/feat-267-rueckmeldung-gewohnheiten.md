---
spec_file: DOCS/specs/features/feature-267-rueckmeldung-gewohnheiten.md
spec_sha256: 37180a27d359974f2a949d3fc9f40074342c61b48d25de9e5ec762ffa9e5d73e
spec_frozen_sha256: 0fcfcf52a0284863a2b66ffca3bc86510f3fa4fc91bd98d850c28ca27fdd244c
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

- Zustimmungsseite des Dienstes wird neu formuliert (Symbol, Einstellungen, Antworten werden lesbar); bestehende Verbindungen sehen sie erst nach neuer Verbindung.
- Bei sehr großem Inhalt zeigt der Rückblick weniger als 90 Tage; Lieferung in drei Durchgängen, Stufenpläne erst im dritten.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
