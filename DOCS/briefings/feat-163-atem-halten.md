---
spec_file: DOCS/specs/features/feature-163-atem-halten.md
spec_sha256: 056a2a0faf748cc626ac84289e602de8c69221a6d254d322c03c4b0bb965c919
spec_frozen_sha256: 2f4a51608863e1188c0366431af03ad09353ef1c4bd614f8e4ea69149fd633ae
---

# PO-Briefing: feat-163-atem-halten

- **Spec:** DOCS/specs/features/feature-163-atem-halten.md
- **Issue:** #163
- **Erstellt:** 2026-12-02

## Was gebaut wird

Atemübungen bekommen einen Abschnitt „Halten bis Tippen“, dessen gehaltene Zeit angezeigt und im Tagebuch festgehalten wird.

## Definition of Done

Im Simulator lässt sich ein Halte-Abschnitt anlegen und durchspielen: Zeit läuft hoch, Tipp beendet, „Gehalten: m:ss“ erscheint, Tagebuch enthält die Zeit.

## Wie geprüft wird

Unit- und UI-Tests belegen Modell, Anzeige, Editor und Tagebuch; der Sperrbildschirm während des Haltens ist nur eingeschränkt genau und nicht geprüft.

## Kritische Anmerkungen

- Zusätzlich zum Ticket: Tipps in der ersten Sekunde des Haltens werden ignoriert (Schutz vor Fehltipps), nicht ausdrücklich vom PO entschieden.
- Sperrbildschirm zeigt während des Haltens nur eine Untergrenze der Endzeit; saubere Lösung erst mit späterem Ticket G9.
- Der äußere Ring pausiert während des Haltens; das ist im Ticket nicht verlangt.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
