# PO-Briefing: feat-49-tagebuch

- **Spec:** DOCS/specs/features/feature-49-tagebuch.md
- **Issue:** #49
- **Erstellt:** 2026-11-28

## Was gebaut wird

Nach einem Workout fragt die App im Anstrengungs-Blatt zusätzlich „Passte das Programm?“ und führt ein lokales 90-Tage-Tagebuch aller Einheiten.

## Definition of Done

Im Simulator erscheint nach einem Workout die Frage mit drei Antworten, Speichern und Überspringen funktionieren, und beendete wie abgebrochene Einheiten landen im Tagebuch.

## Wie geprüft wird

Automatische Tests prüfen Speichern, Aufräumen und Bedienung des Blatts; ob der spätere Rückblick für Claude passt, wird nicht geprüft.

## Kritische Anmerkungen

- Das Anstrengungs-Blatt öffnet künftig in voller statt halber Höhe, damit „Speichern“ sichtbar bleibt; im Entwurf nicht festgelegt.
- Ohne gespeichertes Health-Workout erscheint die Frage nicht (von dir entschieden).
- Eine eingetippte Notiz ohne gewählte Antwort wird verworfen.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
