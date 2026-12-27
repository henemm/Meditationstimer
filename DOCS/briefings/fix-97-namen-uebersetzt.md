---
spec_file: docs/specs/fast/fix-97-namen-uebersetzt.md
spec_sha256: 4984a64bc1d2b0df2c698590844c1e7f2cea389e519881c26f3588af36e46703
spec_frozen_sha256: ad8e6a1d81294914ca8e8c112137f5a0a08d6481182d4bd14a1773978592f633
---

# PO-Briefing: fix-97-namen-uebersetzt

- **Spec:** DOCS/specs/fast/fix-97-namen-uebersetzt.md
- **Issue:** #97
- **Erstellt:** 2026-12-27

## Was gebaut wird

Namen der Vorlagen-Tracker und Stimmungsstufen erscheinen überall in derselben Übersetzung wie in der Tracker-Liste.

## Sichtbare Änderung

- **Heute:** Stufenauswahl und Erinnerungsauswahl zeigen den englischen Namen, etwa „Drink Water“, auch bei deutscher Sprache.
- **Danach:** Dort steht derselbe übersetzte Name wie in der Tracker-Liste, etwa „Wasser trinken“.
- **Was wegfällt oder schlechter wird:** Nichts.

## Definition of Done

In Stufenauswahl und Erinnerungsauswahl erscheinen Vorlagen- und Stufennamen übersetzt, selbst gewählte Namen und Lieferungen von Claude bleiben unverändert.

## Wie geprüft wird

Ein automatischer Test prüft Katalog, Namenslogik und Quelltext der beiden Ansichten; das tatsächliche Aussehen auf dem Gerät prüft er nicht.

## Kritische Anmerkungen

- Zusatz: Fehlende Katalogeinträge für Vorlagen und Stufen werden ergänzt; das dient dem Ziel, bleibt unsichtbar für Eigennamen.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
