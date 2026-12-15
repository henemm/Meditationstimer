---
spec_file: DOCS/specs/bugfix/fix-287-karten-erinnerung-text.md
spec_sha256: 5fa042f09ce5ce6de1796705199a9fa8410cb1ebbe0dcb10b61c41aa918c9044
spec_frozen_sha256: 8511e136a7b151ff248ff8b9aa8ec937efde768cdc08848de17f19b6ae51e21b
---

# PO-Briefing: fix-287-karten-erinnerung-text

- **Spec:** DOCS/specs/bugfix/fix-287-karten-erinnerung-text.md
- **Issue:** #287
- **Erstellt:** 2026-12-15

## Was gebaut wird

Von Claude lieferbar: ja, Karten-Erinnerungen zeigen in der Liste „wenn an diesem Tag noch kein Eintrag da ist“.

## Definition of Done

Schlaf-Check-Zeile zeigt auf Deutsch und Englisch („there is no entry for that day yet“) keine Meditation mehr; Bilder liegen am Ticket.

## Wie geprüft wird

Oberflächentest auf Deutsch und Englisch plus Einzeltests für Karte, unveränderte andere Erinnerungsarten und Übersetzung; andere Bildschirme werden nicht geprüft.

## Kritische Anmerkungen

- Kartenname steht nicht im Text, sondern eine allgemeine Formulierung; Ticket verlangte nur „passend zur Karte“. Bewusst so gewählt.
- Der Erinnerungs-Editor zeigt bei Karten weiter „Meditation“ und einen Stundenrückblick; nur am Ticket vermerkt, nicht behoben.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
