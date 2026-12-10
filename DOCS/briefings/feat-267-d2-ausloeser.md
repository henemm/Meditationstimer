---
spec_file: DOCS/specs/features/feature-267-rueckmeldung-gewohnheiten.md
spec_sha256: 7b1825c08fbf3afd3cfbc712f73c179da950d8fea2f2c2f81f43f44a6562a8b9
spec_frozen_sha256: 8f54a4b9b615d0df256a313dd947ac5879445d4bb706872397b17b7936d07e15
---

# PO-Briefing: feat-267-d2-ausloeser

- **Spec:** DOCS/specs/features/feature-267-rueckmeldung-gewohnheiten.md
- **Issue:** #267
- **Erstellt:** 2026-12-10

## Was gebaut wird

Antworten, Zähler und Sitzungen erscheinen bei Claude kurz nach der Eingabe, ohne App-Neustart und auch nach sofortigem Verlassen der App.

## Definition of Done

Karte, Zähler, Stufe oder Sitzung stehen binnen 30 Sekunden am Dienst; abgelehnte Gewohnheiten reißen Meditation und Workout nicht mit.

## Wie geprüft wird

Kettenprobe am lokalen Dienst, Unit-Tests und Skriptprüfung mit fester Testzahl; echte Geräte und Stufenpläne bis zum letzten Tag nicht.

## Kritische Anmerkungen

- Das Ticket nennt „gleichen Auslöser wie nach einer Sitzung“; den gibt es nicht, er wird für beides neu gebaut.
- Nachsenden ohne Gewohnheiten nach Ablehnung (AC-18) steht nicht im Ticket, schützt aber Meditation und Workout; unsichtbar.
- Feste Testzahl gilt nur für die neue Rückweg-Klasse, nicht für alle Kettenproben; Stufenpläne folgen erst in D3.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
