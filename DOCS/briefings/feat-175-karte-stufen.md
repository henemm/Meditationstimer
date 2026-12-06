---
spec_file: DOCS/specs/features/feature-175-karte-stufen.md
spec_sha256: dc2a8698af1b2d4360eb4b16faa851ec82e0d9544c70eadcd16a7173a3d9a157
spec_frozen_sha256: 4e3f2f1586e53d852ebee5d0f8af79979a98709ea7b63d37f8e819e327f5f578
---

# PO-Briefing: feat-175-karte-stufen

- **Spec:** DOCS/specs/features/feature-175-karte-stufen.md
- **Issue:** #175
- **Erstellt:** 2026-12-06

## Was gebaut wird

Claude liefert Gewohnheiten mit bis zu sechs Stufen; die Karte zeigt Stufe und Tag.

## Definition of Done

Die drei Beispiele (Dehnen, Meditation, Abendroutine) laufen ohne Zutun auf der Karte, Stufenwechsel stimmen, einstufige Karten bleiben unverändert.

## Wie geprüft wird

Automatische Tests belegen Annahme, Stufenwechsel, Beenden und unveränderte Einstufen-Karten; Ziel-Stufen bleiben bewusst abgelehnt, Wortlaut der Beispieltexte wird nicht geprüft.

## Kritische Anmerkungen

- Zusätzlich: Die Punktereihe zeigt nur Tage der laufenden Stufe; das Ticket verlangt das nicht.
- Ziel-Stufen (Minuten, Tracker) lehnt die App bis zum Folgeschritt weiter ab; solche Lieferungen scheitern vorerst.
- Texte der Beispiele Meditation und Abendroutine existieren noch nicht; sie entstehen erst in der Testphase.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
