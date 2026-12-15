---
spec_file: DOCS/specs/bugfix/fix-286-stufenplan-breite.md
spec_sha256: 6c4faab4e3e7f5d0b3f63be010e6b3ae17977a0c644a94a6fccbe84ce112ee88
spec_frozen_sha256: b0e8e8cfdacfaa3258266454b2c45f444749ec14aa99661fdc5f3835ffd6b15e
---

# PO-Briefing: fix-286-stufenplan-breite

- **Spec:** DOCS/specs/bugfix/fix-286-stufenplan-breite.md
- **Issue:** #286
- **Erstellt:** 2026-12-15

## Was gebaut wird

Von Claude lieferbar: ja. Lange Stufenpläne zeigen ihre Tagespunkte auf „Heute“ in mehreren Zeilen und passen in die Bildschirmbreite.

## Definition of Done

Ein 30- und ein 90-Tage-Plan bleiben auf „Heute“ im Bildschirm, die Seite rollt nicht seitlich, kurze Pläne sehen unverändert aus.

## Wie geprüft wird

Automatische Oberflächentests mit gelieferten Plänen (7, 24, 25, 30, 90 Tage) prüfen Breite, Zeilenzahl und Wischen; Hell/Dunkel-Aussehen nur manuell.

## Kritische Anmerkungen

- Bis 24 Tage bleibt es eine Zeile, erst darüber 15 je Zeile; das passt zu „Kürzere Pläne nicht betroffen“.
- Umbruchgrenze hängt vom Gerät ab; die Zahlen gelten für das iPhone 17 Pro.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
