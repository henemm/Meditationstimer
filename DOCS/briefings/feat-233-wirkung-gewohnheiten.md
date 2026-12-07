---
spec_file: DOCS/specs/features/feature-233-wirkung-gewohnheiten.md
spec_sha256: 85796c6cf902a0a6692e9a1fa787ce5a7b4973149d02f5c4897184e53caa008a
spec_frozen_sha256: d6e82e871c06c89fcfd9d098750305c6fffe277c5973dd7224ea7049af98a512
---

# PO-Briefing: feat-233-wirkung-gewohnheiten

- **Spec:** DOCS/specs/features/feature-233-wirkung-gewohnheiten.md
- **Issue:** #233
- **Erstellt:** 2026-12-07

## Was gebaut wird

Von Claude lieferbar: ja. Jede Gewohnheits-Angabe von Claude wirkt nachweislich in der App oder wird begründet abgelehnt.

## Definition of Done

Sichtbar ändert sich nichts; fertig ist es, wenn alle Tests laufen und jede Angabe in der Tabelle einen benannten Wirkungstest hat.

## Wie geprüft wird

Tests spielen echte Lieferungen ein, vergleichen je zwei Varianten, prüfen Neustart, ältere App und Rücknahme; nicht geprüft: echtes Gerät.

## Kritische Anmerkungen

- Neue Vorschrift: Claude darf "Saboteur"-Gewohnheiten nicht mehr mit Skala liefern; bisher gültige Lieferung wird abgelehnt.
- Umfang deutlich über der Ticket-Schätzung (53 Kriterien, 16 Beispielpaare); Risiko für Verzug, keine Entscheidung nötig.
- NoAlc gilt künftig immer als Stufenziel; alle sechs Maßstab-Punkte und Zusatz (S9, Neustart, Sprache, kein Überspringen) sind gedeckt.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
