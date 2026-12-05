---
spec_file: DOCS/specs/features/feature-169-sperrbildschirm.md
spec_sha256: e1201ce024ba41c18eb2a8d59834d621bb9e1fd318a33e2877bf393427510600
spec_frozen_sha256: 424e5d0a754d974836aa56cc2cf467b18b39f46901cae9a1b1687ea17ba45593
---

# PO-Briefing: feat-169-sperrbildschirm

- **Spec:** DOCS/specs/features/feature-169-sperrbildschirm.md
- **Issue:** #169
- **Erstellt:** 2026-12-05

## Was gebaut wird

Der Sperrbildschirm zeigt bei Workout-Programmen Übungsname, Wiederholungen, Seite und Seitenwechsel passend zum laufenden Schritt.

## Definition of Done

Im Simulator zeigen Sperrbildschirm und Dynamic Island Name, „12×“ mit hochzählender Zeit, Seite und „Seite wechseln“; alle Tests sind grün.

## Wie geprüft wird

Unit-Tests belegen Anzeigedaten und Regeln, ein Simulator-Test den Ablauf; der Sperrbildschirm selbst wird nur per Bildschirmfoto belegt, nicht automatisch.

## Kritische Anmerkungen

- Sperrbildschirm-Inhalt ist nicht automatisch prüfbar; Atem ist wie entschieden ausgeklammert (#202).
- Zusatz ohne Ticketbezug: Offene Wiederholungs-Schritte gelten nie als veraltet; rein technisch.
- Issue-Text nicht direkt lesbar; geprüft gegen das Kontext-Dokument mit der PO-Entscheidung.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
