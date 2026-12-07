---
spec_file: DOCS/specs/features/feature-233-wirkung-gewohnheiten.md
spec_sha256: 354f9c9414cf0442eaa766b8e577152a7e30eb077543d7aeda090f1a44ce41c2
spec_frozen_sha256: 278ce8b7c51eee9be3901071ddb9d62ebe0437ae45b9b53c1099c28d8770f92f
---

# PO-Briefing: feat-233-wirkung-gewohnheiten

- **Spec:** DOCS/specs/features/feature-233-wirkung-gewohnheiten.md
- **Issue:** #233
- **Erstellt:** 2026-12-07

## Was gebaut wird

Von Claude lieferbar: ja – jede Gewohnheits-Angabe wirkt nachweislich in der App oder wird mit Grund abgelehnt.

## Definition of Done

Alle Tests und ein Simulator-Durchlauf zeigen: zehn Beispiel-Gewohnheiten laufen von Claude bis auf den Heute-Bildschirm, überstehen Neustart, Ändern und Zurücknehmen.

## Wie geprüft wird

Automatische Tests prüfen jede Angabe einzeln; nur Begründungstext und Ziele auf eigene Tracker sind als Grenze dokumentiert, nicht am Bildschirm getestet.

## Kritische Anmerkungen

- Verengung: „Saboteur“-Gewohnheiten mit Skala-Antwort lehnt der Dienst künftig ab; bisher wurden sie angenommen.
- NoAlc gilt künftig immer als gültiges Stufen-Ziel; fällt das aus, entfällt das zugehörige Beispiel.
- App-Code rund 10 statt höchstens 5 Zeilen, nur unsichtbare Test-Kennungen; kein neuer Text.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
