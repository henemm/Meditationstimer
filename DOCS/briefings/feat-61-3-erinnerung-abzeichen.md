---
spec_file: DOCS/specs/features/feature-61-3-erinnerung-abzeichen.md
spec_sha256: d75083a739ef7600e80be4a4e3fc52a607da70ca0cf2468a30d798ca1d9364a1
spec_frozen_sha256: a7e6bde6ed0e51e1f71acedd95ba7313589ea5245c3ab7a11b290acf51ca9fc9
---

# PO-Briefing: feat-61-3-erinnerung-abzeichen

- **Spec:** DOCS/specs/features/feature-61-3-erinnerung-abzeichen.md
- **Issue:** #61
- **Erstellt:** 2026-11-30

## Was gebaut wird

Im Erinnerungs-Editor wählt Henning, welches Programm oder welche Atemübung beim Antippen der Mitteilung öffnet, oder keins.

## Definition of Done

Ziel wählen, wechseln und entfernen funktioniert im Simulator, das Antippen öffnet das gewählte Ziel, und die Liste zeigt keinen Herkunftshinweis.

## Wie geprüft wird

Automatische Tests prüfen Zielwahl, Speichern und Entfernen; Claude spielt den Ablauf im Simulator durch, nicht auf Hennings Geräten.

## Kritische Anmerkungen

- Tracker-Teil der Prüfung „Zielwahl unsichtbar" läuft nur, falls im Test ein Tracker vorhanden ist; sonst ungetestet.
- Zielwahl gibt es nur für Workout und Meditation; NoAlc und Tracker bleiben ohne Ziel (PO-Entwurf A).

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
