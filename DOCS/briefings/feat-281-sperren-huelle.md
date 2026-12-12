---
spec_file: DOCS/specs/fast/feat-281-sperren-huelle.md
spec_sha256: 35968f3a3809cc0688c2790f210c2fc3ed374fdfb6471d593284e3570d608653
spec_frozen_sha256: e36c04af801d71ee70fd8ad6282c2bad51a027b2f21f15605ae6820a08dbef39
---

# PO-Briefing: feat-281-sperren-huelle

- **Spec:** DOCS/specs/fast/feat-281-sperren-huelle.md
- **Issue:** #281
- **Erstellt:** 2026-12-12

## Was gebaut wird

Ein Hüllskript nimmt beide rechnerweiten Sperren, führt einen Befehl aus und gibt die Sperren immer vollständig wieder frei.

## Definition of Done

Alle sieben Prüfungen laufen grün, ein echter Testlauf hinterlässt keine Sperrordner, und CLAUDE.md sowie Memory nennen nur noch dieses Skript.

## Wie geprüft wird

Ein Prüfskript simuliert Erfolg, Fehler, Signalabbruch und fremde Sperren mit Wegwerfpfaden; echte Simulator-Läufe prüft nur ein einzelner manueller Einsatz.

## Kritische Anmerkungen

- Zusätzlich zum Issue: Schutz gegen verschachtelte Aufrufe und Abbruch ohne Befehl; geringes Risiko, keine Entscheidung nötig.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
