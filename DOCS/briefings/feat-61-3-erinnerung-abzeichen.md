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
