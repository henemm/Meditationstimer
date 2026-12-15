---
spec_file: DOCS/specs/bugfix/fix-286-stufenplan-breite.md
spec_sha256: 59d9d72298572134e01c2ade78d15096f6ba966f200be424b0a2b9f2b9c09945
spec_frozen_sha256: 354cf59ab3c2b7b34041a1b6c59025572aa547fedf78768990af3451e475ee56
---

# PO-Briefing: fix-286-stufenplan-breite

- **Spec:** DOCS/specs/bugfix/fix-286-stufenplan-breite.md
- **Issue:** #286
- **Erstellt:** 2026-12-15

## Was gebaut wird

Von Claude lieferbar: ja – lange Stufenpläne zeigen Tagespunkte auf „Heute“ in mehreren Zeilen und bleiben im Bildschirm.

## Definition of Done

Ein 30- und ein 90-Tage-Plan liegen auf „Heute“ vollständig im Bildschirm, Pläne bis 24 Tage bleiben einzeilig und unverändert.

## Wie geprüft wird

Automatische Oberflächentests mit gelieferten Plänen (7, 24, 25, 30, 90 Tage) prüfen Breite, Zeilenzahl und Wischen; Hell/Dunkel nur manuell.

## Kritische Anmerkungen

- Das im Issue genannte seitliche Verschieben trat im roten Lauf nicht auf; belegt ist nur die zu breite, abgeschnittene Karte. Wisch-Test bleibt als Schutz.
- Umbruchgrenze hängt vom Gerät ab; die Zahlen gelten für das iPhone 17 Pro.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
