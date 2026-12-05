---
spec_file: DOCS/specs/features/feature-173-checkin.md
spec_sha256: b2a5d8add2e9b79e6abd5a1a9c55bc5f45ad0d07cbec10f6f0b32d69e3684b1c
spec_frozen_sha256: d746b4b6782e8fac6acc0096241a8495cf7b43189ad4e105040f310f7619a9f3
---

# PO-Briefing: feat-173-checkin

- **Spec:** DOCS/specs/features/feature-173-checkin.md
- **Issue:** #173
- **Erstellt:** 2026-12-05

## Was gebaut wird

Henning legt eine tägliche eigene Frage an, antwortet mit 1 bis 5 plus Notiz, und sieht die Antwort im Kalender.

## Definition of Done

Im Simulator lässt sich ein Check-in anlegen, beantworten, ändern und erscheint im Tagesblatt des Kalenders; alle Tests sind grün.

## Wie geprüft wird

Automatische Tests prüfen Anlegen, Antworten, Ersetzen am selben Tag, Bearbeiten und Kalenderanzeige; das Aussehen beurteilt nur der Durchlauf im Simulator.

## Kritische Anmerkungen

- Check-ins stehen als Karte oben unter „Heute“, nicht in der Gewohnheiten-Liste (deine Variante B, bereits entschieden).
- Im Kalender nur im Tagesblatt sichtbar: kein Ring, kein Zahlenverlauf; „Rückblick“ aus dem Ticket ist damit eng ausgelegt.
- Kleine Annahmen (Standardfrage „Wie geht es dir heute?“, kompakte Karte nach Antwort) gelten mit deiner Freigabe als bestätigt.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
