---
spec_file: DOCS/specs/features/feature-49-tagebuch.md
spec_sha256: 16281133ecdc1cc30702d2e9142d801c2cd83427c281cc073a726d65edb0cf2e
spec_frozen_sha256: b7063c9ea539405d97aac81c33ec696b2d86910357a7d03d90f62d8a1143a9fb
---

# PO-Briefing: feat-49-tagebuch

- **Spec:** DOCS/specs/features/feature-49-tagebuch.md
- **Issue:** #49
- **Erstellt:** 2026-11-28

## Was gebaut wird

Nach einem Workout fragt die App im Anstrengungs-Blatt zusätzlich „Passte das Programm?“ und speichert alle Einheiten 90 Tage lokal.

## Definition of Done

Nach einem Workout im Simulator erscheint die Frage mit drei Antworten, Überspringen funktioniert, und beendete wie abgebrochene Einheiten landen im Tagebuch.

## Wie geprüft wird

Automatische Tests prüfen Speichern, Aufräumen und Bedienung des Blatts; ob der Rückblick für Claude später passt, wird nicht geprüft.

## Kritische Anmerkungen

- Ohne gespeichertes Health-Workout erscheint die Frage nicht; solche Einheiten stehen im Tagebuch ohne Rückmeldung (von dir entschieden).
- Eine eingetippte Notiz ohne gewählte Antwort wird verworfen.
- Das Tagebuch ist in der App nirgends sichtbar; es dient erst später dem Rückblick.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
