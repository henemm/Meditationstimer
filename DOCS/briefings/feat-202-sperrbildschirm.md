---
spec_file: DOCS/specs/features/feature-202-sperrbildschirm.md
spec_sha256: 1d03ede88071202d99a61d03a279a209c735cc45a93fdbb88bf10f54693c3619
spec_frozen_sha256: 736a4bebcaf788302d1cd2bf0d3aa300b784bd7926097f835168c8f2856a460b
---

# PO-Briefing: feat-202-sperrbildschirm

- **Spec:** DOCS/specs/features/feature-202-sperrbildschirm.md
- **Issue:** #202
- **Erstellt:** 2026-12-06

## Was gebaut wird

Sperrbildschirm und Dynamic Island zeigen bei jeder Meditation Abschnitt, Titel und Restzeit; beim Halten bis Tippen zählt die Zeit hoch.

## Definition of Done

Eine Wim-Hof-Lieferung zeigt gesperrt im Simulator Abschnitt, Restzeit und hochzählendes Halten; alle Tests grün, Bilder des Sperrbildschirms liegen im Issue.

## Wie geprüft wird

Unit- und UI-Tests prüfen die an die Anzeige gesendeten Werte; wie das Widget sie zeichnet, belegt nur das Simulator-Bild.

## Kritische Anmerkungen

- Darstellung im Widget liegt in keinem Test; nur das Simulator-Bild belegt sie (dokumentierte Grenze).
- Issue nennt „Stille bis Tippen“; Spec sagt, der Vertrag kenne das nicht, daher kein Test.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
