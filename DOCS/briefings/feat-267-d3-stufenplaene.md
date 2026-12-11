---
spec_file: DOCS/specs/features/feature-267-rueckmeldung-gewohnheiten.md
spec_sha256: 0f440967c79c324a6dc173b950f7d521310103fd47bad950b4a6b409764ec292
spec_frozen_sha256: 090abc3814476b646731d998669c1922eb7482d3f0096d0f9eb064b2443b25f9
---

# PO-Briefing: feat-267-d3-stufenplaene

- **Spec:** DOCS/specs/features/feature-267-rueckmeldung-gewohnheiten.md
- **Issue:** #267
- **Erstellt:** 2026-12-11

## Was gebaut wird

Stufenpläne von Claude melden ihren Stand bis zum letzten Tag zurück, und gekürzte Abschriften sagen das offen.

## Definition of Done

Im Rückblick stehen alle Tage, Notizen, Ziel-Summen und der Abschluss eines Stufenplans; bei Kürzung nennt er, ab wann der Verlauf vollständig ist.

## Wie geprüft wird

Kettenprobe am lokalen Dienst bis zum letzten Tag, App- und Dienst-Tests mit Goldendatei; Nachholen nach Netzfehler und echte Geräte nicht.

## Kritische Anmerkungen

- Nachholen nach Netzfehler (Nachtrag des Tech Leads) kommt erst in Durchgang 4; das Ticket schließt erst danach.
- Stufenpläne über 20 und einzelne ungültige Einträge fehlen weiterhin ohne Vermerk.
- Kein Wiederholungslauf aller vier Kettenproben-Klassen hier; der gemeinsame Lauf gehört zu #230.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
