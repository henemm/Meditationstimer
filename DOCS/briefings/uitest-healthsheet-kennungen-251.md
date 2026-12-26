---
spec_file: docs/specs/fast/fix-251-healthsheet-kennungen.md
spec_sha256: 917e9b012e437021a1ac8f4b459520f8abb091dce6da77c0d3f63c29c491519e
spec_frozen_sha256: 09c63dac097fcc8c709f572d0b0fcd88756a34d164dc4a42cec56c7ed9552463
---

# PO-Briefing: uitest-healthsheet-kennungen-251

- **Spec:** docs/specs/fast/fix-251-healthsheet-kennungen.md
- **Issue:** #251
- **Erstellt:** 2026-12-26

## Was gebaut wird

Der Test-Helfer findet die Hinweisfenster der App künftig über feste Kennungen statt über sprachabhängige Texte.

## Definition of Done

Alle Tests laufen auf frischem Simulator grün, und eine Prüfung schlägt an, sobald im Helfer wieder eine Textsuche außerhalb der dokumentierten Ausnahmen steht.

## Wie geprüft wird

Rot-zuerst-Tests, Gegenprobe der Prüfung und Durchlauf der Freigabe-Tests belegen es; sichtbares App-Verhalten wird nur indirekt über Build und Unit-Tests abgesichert.

## Kritische Anmerkungen

- Kennungen an Alert-Knöpfen sind in SwiftUI evtl. nicht verlässlich findbar; das zeigt erst der Simulatorlauf, die Spec nimmt es an.
- Für das Systemfenster bleiben vermutlich Textsuchen (OK, „Alle Dateneinträge“) als dokumentierte Ausnahme; das deckt das Ticket.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
