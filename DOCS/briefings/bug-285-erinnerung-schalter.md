---
spec_file: DOCS/specs/bugfix/erinnerung-schalter-neuinstallation.md
spec_sha256: 106682b239195381468ddc83dd786ef679596df67a3e272c9735c7703a1bf47e
spec_frozen_sha256: 1fdc6cf71a3101cb405211a8887eb0d650fee4bfd301abb2a19be2aa219fd420
---

# PO-Briefing: bug-285-erinnerung-schalter

- **Spec:** DOCS/specs/bugfix/erinnerung-schalter-neuinstallation.md
- **Issue:** #285
- **Erstellt:** 2026-12-15

## Was gebaut wird

Nach Neuinstallation lässt sich der Erinnerungs-Schalter einschalten, fragt selbst nach Mitteilungen und plant danach Erinnerungen.

## Definition of Done

Auf frischem Simulator Schalter umlegen, Mitteilungen erlauben: Schalter bleibt an, Liste sichtbar, Claude-Erinnerung angemeldet; auch bei gespeichert eingeschaltetem Schalter fragt die Ansicht selbst.

## Wie geprüft wird

Automatische Tests belegen Schalter, Systemfrage, Ablehnung, Hinweis, Claude-Erinnerung und Fragen beim Öffnen; ob die App sich insgesamt richtig anfühlt, zeigt nur Durchspielen.

## Kritische Anmerkungen

- AC-11 kam nach der ersten Freigabe hinzu, steht nicht im Ticket; PO hat "Beim Öffnen fragen" am 2026-12-15 entschieden.
- Hinweis-Banner wird umbenannt; im Ticket nicht verlangt, aber Teil der freigegebenen Variante A.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
