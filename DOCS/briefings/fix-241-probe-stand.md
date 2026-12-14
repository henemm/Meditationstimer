---
spec_file: DOCS/specs/fast/fix-241-probe-stand.md
spec_sha256: 5fa80f4aec55cf3168506bd489180037fa531552d3a6232c5e37407dc01e6190
spec_frozen_sha256: 68a9a48e76255dc4162952eab788066d687ece3d76461e4640af0e6048d19d3c
---

# PO-Briefing: fix-241-probe-stand

- **Spec:** DOCS/specs/fast/fix-241-probe-stand.md
- **Issue:** #241
- **Erstellt:** 2026-12-14

## Was gebaut wird

Die Probe wertet beim Erinnerungs-Limit drei richtige Modell-Verhaltensweisen als erwartet und zeigt einen einheitlichen Stand.

## Definition of Done

Stand-Prüfung der Probe ist ganz grün, Protokoll und Vorbedingungen nennen denselben Stand, Fingerabdruck bleibt gleich, #241 ist kommentiert.

## Wie geprüft wird

Automatische Tests bewerten alle Wege, Abweichungen und das getrennte „ziehe … zurück“; der echte Probelauf am Stand läuft nur per Skript.

## Kritische Anmerkungen

- Zusatz: Eine Wasser-Karte ist im Erinnerungs-Limit-Satz erlaubt; im Issue nicht verlangt, aber Teil der Spec.
- Wird Pull Request #314 nach uns eingespielt, wird die Stand-Prüfung wieder rot.
- Issue-Text lag nur gekürzt vor; der Abgleich beruht auf dessen Anfang.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
