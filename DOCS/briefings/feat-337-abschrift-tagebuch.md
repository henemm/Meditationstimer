---
spec_file: docs/specs/fast/feat-337-abschrift-tagebuch.md
spec_sha256: de4639df4d6591a3bb49ab3066187f44c502738b6ebc354645e45b1bbc7379ff
spec_frozen_sha256: ea04d48057f4030d3f32f156a6b905e8e1dffb809db5d42a3a9aacd4fa8d9c8c
---

# PO-Briefing: feat-337-abschrift-tagebuch

- **Spec:** docs/specs/fast/feat-337-abschrift-tagebuch.md
- **Issue:** #337
- **Erstellt:** 2026-12-20

## Was gebaut wird

Die Abschrift für Claude rechnet Serien und Minutensummen nur noch aus dem App-Tagebuch der letzten 90 Tage, nicht aus Apple Health.

## Sichtbare Änderung

- **Heute:** Claude sieht Serien und Minutensummen, berechnet aus Apple Health.
- **Danach:** Claude sieht Werte aus dem App-Tagebuch, höchstens 90 Tage zurück. Eine Serie von 120 Tagen erscheint bei Claude als 90; die App zeigt weiter 120.
- **Was wegfällt oder schlechter wird:** Auf der Apple Watch gestartete Meditationen fehlen Claude. Pausen im freien Workout zählen nicht mit. Summen beendeter Pläne, die vor den 90 Tagen begannen, fehlen („unbekannt“). Die App-Anzeige bleibt unverändert.

## Definition of Done

Die Abschrift enthält keinen Wert aus Apple Health, die App zeigt unverändert, und der freigegebene Datenschutztext ist live.

## Wie geprüft wird

Automatische Tests mit unterschiedlichen Health- und Tagebuchwerten belegen die Quelle; die Freigabe des Datenschutz-Wortlauts durch Henning ist ein manueller Schritt.

## Kritische Anmerkungen

- Datenschutz-Wortlaut ist nur ein Vorschlag; Veröffentlichung erst nach Hennings Freigabe per Rückfrage (AC-4).
- Claude sieht künftig weniger: Watch-Meditationen fehlen, Serien sind bei 90 gedeckelt.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
