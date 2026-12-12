---
spec_file: DOCS/specs/fast/feat-241-nachtraege.md
spec_sha256: 9cc1cd17105a41c68a6845a85ebbeafddc13347f1a18441e41902462ace13a6d
spec_frozen_sha256: 876f5cace423379370585094cae4d5cd05bbbf80e4ee80245ae6bdaa0737ef13
---

# PO-Briefing: feat-241-nachtraege

- **Spec:** DOCS/specs/fast/feat-241-nachtraege.md
- **Issue:** #241
- **Erstellt:** 2026-12-12

## Was gebaut wird

Die Probe im Betrieb weist nach, auf welchem Stand sie lief, und prüft Inhalte, Geräteplan und Vorbedingungen strenger.

## Definition of Done

Neues Protokoll nennt seinen Stand, Geräteplan hat höchstens acht Handgriffe mit messbaren Kriterien, Vorbedingungen sind geprüft, und alle Tests sind grün.

## Wie geprüft wird

Selbsttests belegen Fingerabdruck und Inhaltsprüfung mit richtigen und verfälschten Fällen; Geräteplan, Stand-Zeile und Rückfrage-Pfad werden nur auf Vorhandensein geprüft, nicht auf Wirkung.

## Kritische Anmerkungen

- Verlangt war die Dienst-Version im Betrieb per Health-Abfrage; die Spec liest dort nur Erreichbarkeit und ersetzt Version durch Fingerabdruck.
- Rückfrage-Zug und Geräteplan-Kriterien sind nur statisch geprüft; echtes Verhalten zeigt erst der lokale Lauf.

## Freigabe-Frage

Reicht dir der Fingerabdruck der Beschreibung statt einer abgelesenen Dienst-Version als Nachweis des Betriebsstands?

## Ampel

Ampel: rot
