---
spec_file: docs/specs/release/testflight-3-2-0-build-5.md
spec_sha256: b8c54be40be66bf68870d026df6adb37f01b2aeb32209d24718fffa13c8fa994
spec_frozen_sha256: 6da91f80e1c364877fb061babfe0e3d64a2d160a311fe2b8674de37390ffa1d0
---

# PO-Briefing: chore-207-testflight

- **Spec:** docs/specs/release/testflight-3-2-0-build-5.md
- **Issue:** #207
- **Erstellt:** 2026-12-05

## Was gebaut wird

Eine neue Testversion 3.2.0 (Build 5) mit allen Ablauf-Änderungen wird für interne Tester in TestFlight bereitgestellt.

## Definition of Done

Die Version erscheint in TestFlight als verarbeitet und installierbar, alle Tests sind grün, und der Versionsstand ist auf dem Hauptzweig markiert.

## Wie geprüft wird

Ein Skript prüft Versionsnummern und Upload-Einstellungen, die volle Test-Suite läuft; ob TestFlight den Build annimmt, zeigt erst der echte Upload.

## Kritische Anmerkungen

- Zusätzlich zum Ticket: Die App erklärt gegenüber Apple, nur Standard-Verschlüsselung zu nutzen, damit keine Rückfrage kommt.
- Lehnt Apple 3.2.0 ab, wird die Version automatisch auf 3.2.1 erhöht; der Grund steht dann im Issue.
- Verarbeitungsstatus in TestFlight ist nicht automatisch abfragbar; die Bereitstellung wird nur beim Upload geklärt.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
