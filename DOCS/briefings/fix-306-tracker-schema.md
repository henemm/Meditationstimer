---
spec_file: docs/specs/fast/fix-306-tracker-schema.md
spec_sha256: 0acfba27cc2749a39848540c55b4c8043eda47961c1c2866373844df2a7499d7
spec_frozen_sha256: 65d8b0a398df3584e08241c326852e929f719c8825b09ad7454213e0461c0523
---

# PO-Briefing: fix-306-tracker-schema

- **Spec:** docs/specs/fast/fix-306-tracker-schema.md
- **Issue:** #306
- **Erstellt:** 2026-12-13

## Was gebaut wird

Claude kann über die Verbindung wieder Karten mit Frage, Rhythmus und Erfüllungsregel liefern, ohne dass der Dienst sie ablehnt.

## Definition of Done

Alle automatischen Tests sind grün, und nach der Auslieferung zeigt der Dienst im Betrieb die vier bisher fehlenden Felder in seiner Werkzeugliste.

## Wie geprüft wird

Automatische Tests prüfen Felder, Lieferung dreier Beispielkarten und Ablehnung ungültiger Werte; ob claude.ai die Objekte wirklich korrekt sendet, zeigt nur die spätere Lieferprobe.

## Kritische Anmerkungen

- Betriebsnachweis (AC-5) ist erst nach der Auslieferung möglich; die Lieferprobe im Betrieb macht danach der Tech Lead.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
