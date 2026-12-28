---
spec_file: docs/specs/fast/feat-191-mantra.md
spec_sha256: d9350efb39d107cf18f8a89b886e4870e690f2911371c6de90f5d699f24c556f
spec_frozen_sha256: b12aa8792b445b2de6c971ca4846524dcbdf4a420e900c212ed077341e653891
---

# PO-Briefing: feat-191-mantra

- **Spec:** DOCS/specs/fast/feat-191-mantra.md
- **Issue:** #191
- **Erstellt:** 2026-12-28

## Was gebaut wird

Dein Satz oder Mantra bleibt die ganze offene Meditation sichtbar, und nach dem Ende kannst du ein Thema festhalten.

## Sichtbare Änderung

- **Heute:** Der Einstiegstext (bis 140 Zeichen) steht nur in der Meditationsphase; im Ausklang steht „AUSKLANG“. Nach der Meditation fehlt ein Ort für ein Thema.
- **Danach:** Der Satz (bis 300 Zeichen) steht über dem Ring, Größe nach Länge, auch im Ausklang mit kleiner Zeile „Ausklang“. Nach dem Ende fragt ein Blatt nach dem Thema, etwa „Dankbarkeit“; es erscheint in der Tagesansicht und im Rückblick.
- **Was wegfällt oder schlechter wird:** Im Ausklang entfällt die große Überschrift „AUSKLANG“, sobald ein Satz gesetzt ist; sie wird zur kleinen Zeile.

## Definition of Done

Satz bleibt in Meditation und Ausklang sichtbar, das Thema erscheint in Tagesansicht und Rückblick, und der Server ist vor dem App-Build ausgerollt.

## Wie geprüft wird

Automatische Tests und ein Simulator-Durchlauf belegen Anzeige, Speicherung und Rückblick; der Server-Betrieb wird erst nach dem Ausrollen nachgewiesen.

## Kritische Anmerkungen

- Reihenfolge zwingend: Server zuerst ausrollen, sonst lehnt er Abschriften mit Thema ab.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
