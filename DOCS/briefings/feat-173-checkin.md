---
spec_file: DOCS/specs/features/feature-173-checkin.md
spec_sha256: c205665be105a62a01edce69458525e9638698d4ef3be4d10b7a8c4df0ecc02d
spec_frozen_sha256: 16755980a4e47aa53a6849a19bfafb3d68003a4023c0790219888c800f47c65d
---

# PO-Briefing: feat-173-checkin

- **Spec:** DOCS/specs/features/feature-173-checkin.md
- **Issue:** #173
- **Erstellt:** 2026-12-06

## Was gebaut wird

Von Claude lieferbar: ja – Claudes tägliche Frage erscheint als Karte unter „Heute“, beantwortbar mit Skala 1–5 oder Notiz.

## Definition of Done

Die drei Beispiele (Schlaf-Check, Abendrückblick, Dankbarkeit) erscheinen ohne Zutun unter „Heute“, Antworten stehen im Kalender, und Löschen entfernt die Karte.

## Wie geprüft wird

Automatische Tests spielen alle Fälle samt Dienst, Löschen und Neustart durch; Simulator-Durchlauf folgt, auf Hennings Geräten wird nichts getestet.

## Kritische Anmerkungen

- Die Erfüllt-Regel wird nur gespeichert und wirkt noch nirgends sichtbar; erst spätere Schritte nutzen sie. Sie stand nicht im Ticket.
- Sechs statt fünf Dateien werden angefasst, etwa 168 von 250 Zeilen; die Freigabe bestätigt das.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
