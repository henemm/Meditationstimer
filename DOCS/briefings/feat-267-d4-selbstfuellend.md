---
spec_file: DOCS/specs/features/feature-267-rueckmeldung-gewohnheiten.md
spec_sha256: 3b6fd98b69aab994ddf3d8815871d19729b08b2991a1a94a6881346464551e91
spec_frozen_sha256: b52274322178efe2ab94738f16eba8b7de1ed53202db7d2ce9fa85d131bde4c8
---

# PO-Briefing: feat-267-d4-selbstfuellend

- **Spec:** DOCS/specs/features/feature-267-rueckmeldung-gewohnheiten.md
- **Issue:** #267
- **Erstellt:** 2026-12-11

## Was gebaut wird

Von Claude lieferbar: ja, unverändert; selbstfüllende Karten melden ihren Stand nach einer Einheit ohne Zutun an Claude zurück.

## Definition of Done

Nach einer Stille-Einheit zeigt der Rückblick binnen 30 Sekunden Tag und Wochenstand der Karte; Ziel-Stufen sind erklärt, Plan-Abschluss stimmt.

## Wie geprüft wird

Kettenprobe am lokalen Dienst, App- und Dienst-Tests samt Goldendateien; Ziel-Stufen auf Minuten nur per Unit-Test, echte Geräte nicht.

## Kritische Anmerkungen

- Beendete Stufenpläne und Einheiten von der Uhr kommen erst in Durchgang 5; das Ticket schließt erst danach.
- Nachholen nach Netzfehler funktioniert voraussichtlich schon heute; der Test dazu wird nur ausgewiesen, nicht rot-grün belegt.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
