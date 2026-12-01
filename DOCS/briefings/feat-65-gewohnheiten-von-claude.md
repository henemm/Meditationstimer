---
spec_file: docs/specs/features/feature-65-gewohnheiten-von-claude.md
spec_sha256: 6d8aec23d5f25a4a5e9d088050defaadb1b4240cdaea2d9bbae370b1d26cf942
spec_frozen_sha256: d70de94f88ee1a7e45e0c1be02790edfe6b64f5fbf96b9b5046656b7ed36947c
---

# PO-Briefing: feat-65-gewohnheiten-von-claude

- **Spec:** docs/specs/features/feature-65-gewohnheiten-von-claude.md
- **Issue:** #65
- **Erstellt:** 2026-11-30

## Was gebaut wird

Claude kann auf Hennings Auftrag eine neue dauerhafte Gewohnheit anlegen, die in der Tracker-Liste erscheint.

## Definition of Done

Eine gelieferte Gewohnheit erscheint ohne Kennzeichen in der Liste; nach Rücknahme bleiben Gewohnheit und alle Einträge sichtbar.

## Wie geprüft wird

Automatische Tests prüfen Annahme, Doppellieferung, Rücknahme, Altdaten und Ablehnung ohne Schreiben; Simulator-Durchlauf folgt, kein Test auf Hennings Geräten.

## Kritische Anmerkungen

- Stufenpläne aus dem Ticket fehlen in dieser Runde; sie folgen laut Entscheidung vom 30.11. erst nach #63.
- Eine neuere Lieferung überschreibt Name, Symbol und Tagesziel, auch wenn Henning sie selbst geändert hat.
- Die Abschrift an Claude kennt neue Gewohnheiten noch nicht; das betrifft nur die Gesprächsqualität.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
