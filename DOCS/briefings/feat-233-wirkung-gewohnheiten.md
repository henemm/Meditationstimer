---
spec_file: DOCS/specs/features/feature-233-wirkung-gewohnheiten.md
spec_sha256: 661ff81f7cd52549c706c4bdb5c1fec95b3d41a0e00bf71aa0443259c4804661
spec_frozen_sha256: 282b5f99775fb98b4e20d1f8fb153bb64f9ee7bd7b998d7d2fc06e0a2fe69164
---

# PO-Briefing: feat-233-wirkung-gewohnheiten

- **Spec:** DOCS/specs/features/feature-233-wirkung-gewohnheiten.md
- **Issue:** #233
- **Erstellt:** 2026-12-07

## Was gebaut wird

Von Claude lieferbar: ja – Jede Gewohnheits-Angabe von Claude wirkt nachweislich in der App oder wird begründet abgelehnt.

## Definition of Done

Alle Tests grün, die Tabelle "Angabe → Wirkungstest" hat keine Lücke, und im Simulator läuft Dehnen-einführen von Stufe 1 bis Zurücknehmen.

## Wie geprüft wird

Automatische Tests belegen Wirkung, Ablehnung, Neustart, Ändern und Zurücknehmen je Angabe; eigene Tracker als Stufen-Ziel sind am Bildschirm nicht testbar.

## Kritische Anmerkungen

- Umfang über Schätzung: 48 statt 32 Dienst-Tests, 41 statt 20 Oberflächentests, rund 10 statt 5 App-Zeilen; Läufe dauern länger.
- Zwei Regeln ändern sich: Saboteur-Gewohnheit mit Skala wird abgelehnt (bisher angenommen), NoAlc als Stufen-Ziel immer erlaubt.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
