---
spec_file: DOCS/specs/features/feature-229-7-kappung-poster.md
spec_sha256: 5ed796a186aa20e7dd8489e6891a1a83fb7416d9be759641376a78a07d9c3740
spec_frozen_sha256: feb4d74babc28139f4d712d3b44ef6b2c3f92a1138831aab353426ae974c3d3e
---

# PO-Briefing: feat-229-runde5-kappung

- **Spec:** DOCS/specs/features/feature-229-7-kappung-poster.md
- **Issue:** #229
- **Erstellt:** 2026-12-12

## Was gebaut wird

Erinnerungen überschreiten auch bei zwei schnellen Planläufen nie 60 anstehende Mitteilungen; Testläufe räumen aufgeblähten Simulator-Speicher automatisch.

## Definition of Done

Die Tests mit Mitteilungszentrum-Ersatz zeigen höchstens 60 Mitteilungen, die Skripte löschen Simulatoren über 1 GB, und der UI-Lauf der Erinnerungsliste ist grün.

## Wie geprüft wird

Automatische Tests mit Attrappen belegen Kappung, Zeitrennen und Löschlogik; das echte iPhone-Mitteilungszentrum wird dabei nicht gezählt.

## Kritische Anmerkungen

- Vorrangregel bleibt unverändert und weicht vom Wortlaut „wiederholende zuerst“ ab; das Ticket erlaubt stattdessen einen Vermerk, er steht in Spec und Vertrag.
- Ticket-Text nicht direkt abrufbar; Abgleich stützt sich auf den Wortlaut im Kontext-Dokument.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
