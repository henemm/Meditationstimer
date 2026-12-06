---
spec_file: DOCS/specs/features/feature-177-karte-woche.md
spec_sha256: 039608862936c0e615d35338eaf3b73176a31649340e60802760a52b30ee92a1
spec_frozen_sha256: 487b986d91fc869e13f67e8818f812b9ed8a8cb552a41ae93d0d08a8ac9ae91d
---

# PO-Briefing: feat-177-karte-woche

- **Spec:** DOCS/specs/features/feature-177-karte-woche.md
- **Issue:** #177
- **Erstellt:** 2026-12-06

## Was gebaut wird

Von Claude lieferbar: heute nein, nach diesem Schritt ja. Die Karte zeigt „x von y diese Woche“.

## Definition of Done

Die Lieferung „Kraft dreimal die Woche“ zeigt „0 von 3 diese Woche“ und zählt nach 15 Minuten Workout hoch, nach 14 nicht.

## Wie geprüft wird

Automatische Tests in Dienst, App und Simulator belegen jede Angabe; der Wochenwechsel ist nur als Rechentest prüfbar, nicht am Bildschirm.

## Kritische Anmerkungen

- „Täglich“ als Rhythmus-Angabe und selbstfüllende Karten ohne Wochenrhythmus lehnt der Dienst ab; täglich heißt: Angabe weglassen.
- „Wochenrückblick am Sonntag“ gilt an jedem beliebigen Wochentag (PO-Entscheidung); ein fester Wochentag ist nicht enthalten.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
