---
spec_file: docs/specs/fast/fix-97-namen-uebersetzt.md
spec_sha256: e4525e6d1222ca55cf804aa826bb8ab69ae8e5368089e8d0ef6a2f7fdd435477
spec_frozen_sha256: b7d5e206c4b71b109ccdf7ea8153553e5f2dd0a5f9c5a801efb16ade98cf6db1
---

# PO-Briefing: fix-97-namen-uebersetzt

- **Spec:** DOCS/specs/fast/fix-97-namen-uebersetzt.md
- **Issue:** #97
- **Erstellt:** 2026-12-27

## Was gebaut wird

Namen der Vorlagen-Tracker und Stimmungsstufen erscheinen überall in derselben Übersetzung wie in der Tracker-Liste.

## Sichtbare Änderung

- **Heute:** Stufenauswahl, Erinnerungsauswahl, Tagesdetail und Gewohnheitsleiste zeigen teils den englischen Namen, etwa „Drink Water“, auch bei deutscher Sprache.
- **Danach:** Überall steht derselbe übersetzte Name wie in der Tracker-Liste, etwa „Wasser trinken“.
- **Was wegfällt oder schlechter wird:** Nichts.

## Definition of Done

In Stufenauswahl, Erinnerungsauswahl, Tagesdetail und Gewohnheitsleiste erscheinen Vorlagen- und Stufennamen übersetzt; eigene Namen und Lieferungen von Claude bleiben unverändert.

## Wie geprüft wird

Ein automatischer Test prüft Katalog, Namenslogik und Quelltext der vier Ansichten; das tatsächliche Aussehen auf dem Gerät prüft er nicht.

## Kritische Anmerkungen

- Zusatz: Tagesdetail und Gewohnheitsleiste kamen nachträglich hinzu, weil „überall“ sie verlangt; die Ziel-Zeile der Challenge-Karte bleibt bewusst unverändert.
- Fehlende Katalogeinträge für Vorlagen und Stufen werden ergänzt; Eigennamen bleiben unberührt.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
