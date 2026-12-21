---
spec_file: DOCS/specs/features/feature-342-2-erinnerung-stufenplan.md
spec_sha256: 08cf59f68412bdd14614235830f27d650f641dce624026a2ce4d70bb97d63cc3
spec_frozen_sha256: 333e1830c297aa7046116ca05616eba60754727c8fa6c42611b8c85a913b4784
---

# PO-Briefing: feat-342-2-erinnerung-stufenplan

- **Spec:** DOCS/specs/features/feature-342-2-erinnerung-stufenplan.md
- **Issue:** #342
- **Erstellt:** 2026-12-21

## Was gebaut wird

Von Claude lieferbar: ja. Erinnerungen können auf einen Stufenplan zeigen und kommen nur an offenen Plantagen.

## Sichtbare Änderung

- **Heute:** Claude kann keine Erinnerung an einen Stufenplan knüpfen und koppelt sie falsch an die Meditation.
- **Danach:** Eine 07:00-Erinnerung zum 14-Tage-Plan kommt vom ersten bis letzten Plantag. Antippen öffnet „Heute“ mit blauem Rahmen am Plan. Ist der Tag schon erledigt, entfällt sie.
- **Was wegfällt oder schlechter wird:** Im Editor fehlt für diese Erinnerung die Rückblick-Auswahl. Der gewünschte Tagesimpuls im Mitteilungstext (Teil c) wird nicht gebaut. Nach Planende belegt die Erinnerung weiter einen der sechs Plätze.

## Definition of Done

Claude legt eine Erinnerung auf einen aktiven Stufenplan; sie kommt an offenen Plantagen, öffnet den Plan und entfällt an erledigten Tagen.

## Wie geprüft wird

Automatische Tests und eine Kettenprobe belegen Lieferung, Antippen und Entfallen; der Betriebsnachweis folgt erst nach dem Ausrollen, Meditation von der Uhr bleibt ungeprüft.

## Kritische Anmerkungen

- Teil (c) fehlt; das ist deine Entscheidung vom 21.12. und damit gedeckt.
- Bei Minuten-Zielen kommt die Erinnerung trotzdem, wenn die Meditation nur auf der Uhr lief; bewusst hingenommen.
- Das Budget von 60 Mitteilungen reicht bei zwei Erinnerungen etwa 30 Tage ohne App-Öffnen.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
