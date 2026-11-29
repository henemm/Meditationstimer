---
spec_file: docs/specs/features/feature-61-erinnerung-annehmen.md
spec_sha256: 591b6ce48180970519849723eb8433f79dcbf9cc3114e39e53eb9aa2786b614c
spec_frozen_sha256: 0458376e761c2a13d3b9113eb9fd848bd8187338306f8a49ca16d9a7d67f0a8b
---

# PO-Briefing: feat-61-erinnerung-baustein

- **Spec:** DOCS/specs/features/feature-61-erinnerung-annehmen.md
- **Issue:** #61
- **Erstellt:** 2026-11-29

## Was gebaut wird

Von Claude gelieferte Erinnerungen erscheinen in Smart Reminders, melden sich zur Zeit und tragen ihr Ziel; Zurücknehmen entfernt sie.

## Definition of Done

Eine gelieferte Erinnerung steht in der Liste, meldet sich bei eingeschaltetem Schalter zur gelieferten Zeit; höchstens sechs aktiv, Zurücknahme entfernt sie.

## Wie geprüft wird

Automatische Tests prüfen Annahme, Grenze sechs, Rücknahme und Mitteilungsinhalt; Antippen und sichtbare Liste werden in dieser Runde nicht getestet.

## Kritische Anmerkungen

- Ticket-Fertig (Antippen öffnet Programm, Abzeichen) ist erst nach Runde 2 und 3 erfüllt; diese Runde liefert nur Teil eins.
- Kein UI-Test, weil die Liste hinter der Rechte-Abfrage liegt; Sichtbarkeit belegt nur ein Simulator-Durchlauf durch Claude.
- Umfang kann die 250-Zeilen-Grenze überschreiten; dann wird der Schalter-Teil abgetrennt.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
