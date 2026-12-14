---
spec_file: DOCS/specs/fast/fix-241-probe-stand.md
spec_sha256: 8a18c783ca907c411db6fffee12a4a8b97ad7d5216eba2d60a3986a3d962bcee
spec_frozen_sha256: 8eeaa7b227a516829c30bf4159a821f2905e576021eb4e9210d42ae0d3ef40c0
---

# PO-Briefing: fix-241-probe-stand

- **Spec:** DOCS/specs/fast/fix-241-probe-stand.md
- **Issue:** #241
- **Erstellt:** 2026-12-14

## Was gebaut wird

Die Probe zeigt einen einheitlichen Stand und wertet beim Erinnerungs-Limit beide richtigen Modellverhalten als erwartet.

## Definition of Done

Die Prüfung der Probe ist ganz grün, Protokoll und Vorbedingungen nennen denselben Stand, der Fingerabdruck bleibt gleich, und #241 ist kommentiert.

## Wie geprüft wird

Automatische Tests bewerten beide Wege und die verbliebenen Abweichungen; der echte Probelauf am Stand wird nur per Skript, nicht von Menschen abgenommen.

## Kritische Anmerkungen

- Zusatz: Für den Budget-Satz wird eine Wasser-Karte als Werkzeug erlaubt; das stand nicht im Auftrag.
- Wird Pull Request #314 nach uns eingespielt, wird die Stand-Prüfung wieder rot.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
