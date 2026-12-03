---
spec_file: DOCS/specs/features/feature-164-atem-kreis.md
spec_sha256: aba400c96a01a0d24139d2cdf28bd59f9da45232aedca3c1f7cfd827fa5eca7b
spec_frozen_sha256: 4e87de7b003bf3491507f5007b9f60ab4e7e8abe3a7647be272b52fbc1eda599
---

# PO-Briefing: feat-164-atem-kreis

- **Spec:** DOCS/specs/features/feature-164-atem-kreis.md
- **Issue:** #164
- **Erstellt:** 2026-12-02

## Was gebaut wird

Pro Atemübung wählbar: statt der zwei Ringe ein Kreis im Sitzungsring, der beim Einatmen wächst und beim Ausatmen schrumpft.

## Definition of Done

Im Editor lässt sich „Kreis" wählen, die Sitzung zeigt den atmenden Kreis mit Phasenwort, Ringe bleiben Standard, alle Tests grün, Simulator-Durchlauf erfolgt.

## Wie geprüft wird

Unit- und UI-Tests belegen Wahl, Speicherung, Kreisgröße und Anzeige; das tatsächliche Aussehen der Bewegung prüft nur der Simulator-Durchlauf.

## Kritische Anmerkungen

- „Bewegung reduzieren" heisst hier: feste Größe, aber Deckkraft pulsiert weiter; nur als Rechenfunktion getestet, nicht in der Oberfläche.
- Phasenwort in der Kreismitte war im Ticket nicht verlangt, ist aber im freigegebenen Entwurf enthalten.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
