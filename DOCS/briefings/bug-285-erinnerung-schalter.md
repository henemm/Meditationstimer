---
spec_file: DOCS/specs/bugfix/erinnerung-schalter-neuinstallation.md
spec_sha256: f022a97b44a6af9f6d62ede089bf9f5c17c75bbe0241691d72c88e5f17223bf6
spec_frozen_sha256: 83c7189a95c237bd9efb6827456f2955d63e66fe4f30ffc5595589223157cafa
---

# PO-Briefing: bug-285-erinnerung-schalter

- **Spec:** DOCS/specs/bugfix/erinnerung-schalter-neuinstallation.md
- **Issue:** #285
- **Erstellt:** 2026-12-14

## Was gebaut wird

Nach Neuinstallation lässt sich der Erinnerungs-Schalter umlegen, fragt nach Mitteilungen und meldet danach Erinnerungen an.

## Definition of Done

Auf frischem Simulator Schalter umlegen, Mitteilungen erlauben: Schalter bleibt an und eine Claude-Erinnerung ist angemeldet.

## Wie geprüft wird

Automatische Tests belegen Schalter, Systemfrage, Ablehnung, Hinweis, Claude-Erinnerung und die Abläufe; die Erinnerung wird erst nach App-Neustart im Diagnose-Modus nachgewiesen.

## Kritische Anmerkungen

- Hinweis-Banner wird umbenannt und neu formuliert; im Ticket nicht verlangt, aber Teil der gewählten Variante A.
- Ohne Health-Recht fehlt nur die Absage "heute schon geübt"; die Erinnerung selbst kommt trotzdem.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
