---
spec_file: DOCS/specs/features/feature-63-4a-tagesaufgabe.md
spec_sha256: d7a82ee28ca815ee383d5666f18190cb09324fdc364cfa8ac45c3790c9380f37
spec_frozen_sha256: 3d10cbd99cec53ee6bc1cd63620ccfaa65ce91b13dfe54afbe790817a02e7670
---

# PO-Briefing: feat-63-4-heute-karte

- **Spec:** DOCS/specs/features/feature-63-4a-tagesaufgabe.md
- **Issue:** #63
- **Erstellt:** 2026-12-01

## Was gebaut wird

Unsichtbare Grundlage: Challenges werden in Stufen gespeichert und als einheitliche Tagesaufgabe beschrieben, damit die Heute-Karte später beliebige Aufgaben zeigen kann.

## Definition of Done

Alle bisher angenommenen Challenges sind nach dem App-Start im Simulator unverändert vorhanden, die App zeigt nichts Neues, und alle Tests laufen grün.

## Wie geprüft wird

Automatische Tests gegen echte Altdaten und ein Simulator-Durchlauf belegen, dass nichts verloren geht; sichtbare Oberfläche gibt es noch nicht und wird nicht geprüft.

## Kritische Anmerkungen

- Das Ticket verlangte Heute-Ansicht und Kalender-Leiste; diese Runde liefert beides noch nicht, bewusst auf Folgerunde 63-4b verschoben (PO-Entscheidung).
- Ältere App-Stände können das neue Speicherformat nicht lesen; Rückkehr zu alten Versionen ist nicht vorgesehen.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
