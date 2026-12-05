---
spec_file: docs/specs/release/testflight-3-2-0-build-5.md
spec_sha256: b7873b63d795bf1af66db4d8e033d236aba65ee17449cfde067d01fc81d2a21a
spec_frozen_sha256: 6e31a68d5e383dcfeddf69970e90a6fb9a0d47fca9be56c5dddc0e479cf91623
---

# PO-Briefing: chore-207-testflight

- **Spec:** DOCS/specs/release/testflight-3-2-0-build-5.md
- **Issue:** #207
- **Erstellt:** 2026-12-05

## Was gebaut wird

Die App erhält Build-Nummer 5 und ein Werkzeug für den TestFlight-Upload; hochgeladen wird noch nichts.

## Definition of Done

Nummer 5 und das Upload-Werkzeug sind übernommen, alle Tests laufen bis auf den bekannten Altfehler, und der Upload steht ausdrücklich noch aus.

## Wie geprüft wird

Ein Prüfskript belegt Nummer, Verschlüsselungsangabe und Werkzeug-Einstellungen, die Testsuiten laufen; der echte Upload wird nicht nachgewiesen.

## Kritische Anmerkungen

- Upload entfällt auf deine Entscheidung; Version 3.2.0 erreicht Tester erst, wenn ein Apple-Konto in Xcode angemeldet ist.
- Ein Oberflächentest bleibt wegen Altfehler #124 rot; das Upload-Skript ist nur bis zum Abbruch erprobt.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
