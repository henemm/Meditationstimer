---
spec_file: DOCS/specs/features/feature-246-s12d-erinnerung-systemgrenze.md
spec_sha256: be14bbc84fc3accf87be6ca4cb39db19d0b1a7b8a1207afd7eb1649f0d0fcc15
spec_frozen_sha256: 511a6dea5a44c0c2eb6d8911af9407514ebfcfaf186581f0d04853e4f124bab8
---

# PO-Briefing: s12d-erinnerung-systemgrenze

- **Spec:** DOCS/specs/features/feature-246-s12d-erinnerung-systemgrenze.md
- **Issue:** #246
- **Erstellt:** 2026-12-08

## Was gebaut wird

Von Claude lieferbar: ja – die App meldet iOS nie mehr als 60 Mitteilungen, egal wie viele Erinnerungen existieren.

## Definition of Done

Sechs Claude- plus vier oder zehn eigene tägliche, erledigte Erinnerungen ergeben höchstens 60 statt 70 bzw. 112 geplante Mitteilungen.

## Wie geprüft wird

Unit-Tests und ein Simulator-Test zählen die tatsächlich geplanten Mitteilungen; wie iOS bei über 64 reagiert, wird erst am Gerät geprüft.

## Kritische Anmerkungen

- Bei Platzmangel fehlt die heutige Einmal-Mitteilung bis zum nächsten App-Öffnen, ohne Hinweis (laut Anfrage so gewollt).
- Die Grenze liegt bei 60 statt 64, als Sicherheitsabstand; das Ticket nennt nur „nie über 64“.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
