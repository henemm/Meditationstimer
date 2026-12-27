---
spec_file: DOCS/specs/bugfix/fix-127-setactive-abseits-hauptablauf.md
spec_sha256: c667e6fe4c389ce90051775218698e63c72203b53a8565ab94e2135c19f885b6
spec_frozen_sha256: 7bd53e3f6bfb307e8bf775b76303a65017b6cb124098e4cbf449275d3ac558f6
---

# PO-Briefing: fix-127-setactive-offmain

- **Spec:** DOCS/specs/bugfix/fix-127-setactive-abseits-hauptablauf.md
- **Issue:** #127
- **Erstellt:** 2026-12-27

## Was gebaut wird

Meditation, Atmen und freies Workout stocken beim Tonstart nicht mehr, weil die Tonanmeldung im Hintergrund läuft.

## Definition of Done

Neue Tests sind erst rot, dann grün, der Startgong kommt weiter zuerst, und die Messung vorher/nachher steht im Issue.

## Wie geprüft wird

Tests belegen, dass der Aufruf trotz 0,5 Sekunden Wartezeit sofort zurückkehrt und der Klang danach spielt; echtes Ruckeln auf dem Gerät bleibt ungeprüft.

## Kritische Anmerkungen

- Die Regel, dass Klangdaten nur auf der Hintergrundwarteschlange angefasst werden, hat keinen eigenen Test; nur indirekt abgedeckt.
- Hintergrundton und Ambientklang bleiben bewusst unverändert und können weiter stocken.
- Die Messung vorher/nachher steht nur in der Fertig-Definition, nicht als Prüfkriterium.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
