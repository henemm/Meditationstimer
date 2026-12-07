---
spec_file: DOCS/specs/features/feature-177-karte-woche.md
spec_sha256: 1c474ae0f6c527bc8cce93d1a283e7b149d929b1e09030fe7b9f7c0ef7d277c6
spec_frozen_sha256: e08436a94021b78e72e27b77dd83dd7e834e2afabb3f9515c2a46232d26c79f9
---

# PO-Briefing: feat-177-karte-woche

- **Spec:** DOCS/specs/features/feature-177-karte-woche.md
- **Issue:** #177
- **Erstellt:** 2026-12-07

## Was gebaut wird

Von Claude lieferbar: ja – die Gewohnheitskarte zeigt „x von y diese Woche“ und füllt sich nach einem Workout selbst.

## Definition of Done

Die Lieferung „Kraft dreimal die Woche“ zeigt „0 von 3 diese Woche“, zählt nach 15 Minuten Workout hoch, nach 14 nicht.

## Wie geprüft wird

Automatische Tests in Dienst, App und Simulator belegen jede Angabe; der Wochenwechsel ist nur als Rechentest prüfbar, nicht am Bildschirm.

## Kritische Anmerkungen

- Nachträge betreffen nur den Testzugang, kein sichtbares Verhalten; die Spec nennt die Dateizahl widersprüchlich (fünf, sechs).
- „Wochenrückblick am Sonntag“ gilt an jedem Wochentag (PO-Entscheidung); ein fester Wochentag ist nicht enthalten.
- „Täglich“ als Rhythmus und selbstfüllende Karten ohne Wochenrhythmus lehnt der Dienst ab; täglich heißt: Angabe weglassen.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
