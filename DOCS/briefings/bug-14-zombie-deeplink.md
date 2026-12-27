---
spec_file: DOCS/specs/fast/bug-14-zombie-deeplink.md
spec_sha256: 2835d3e929548c755b80231f3b062360668f5c3dc1cc6994e5c71f481e562b55
spec_frozen_sha256: 7a59ecc8b196f9d37b85ed38c28a3da522abd5ba67c0973c67d979881e033f55
---

# PO-Briefing: bug-14-zombie-deeplink

- **Spec:** DOCS/specs/fast/bug-14-zombie-deeplink.md
- **Issue:** #14
- **Erstellt:** 2026-12-27

## Was gebaut wird

Ein Workout-Programm endet sauber, wenn man aus dem Hintergrund per Link zu einem anderen Bereich springt.

## Sichtbare Änderung

- **Heute:** Nach mehr als 3 Sekunden Training bleibt beim Linksprung die Trainingskarte stehen, und der Bildschirm geht nicht mehr aus.
- **Danach:** Man kehrt zum Workout-Reiter zurück, die Karte ist weg, die Bildschirmsperre funktioniert wieder. Die Einheit ist gespeichert.
- **Was wegfällt oder schlechter wird:** In diesem Fall erscheint kein Bewertungsblatt und kein Hinweis „Not Saved to Health“.

## Definition of Done

Nach Linksprung aus dem Hintergrund ist die Trainingskarte weg, die Bildschirmsperre frei, und alle genannten Tests laufen grün.

## Wie geprüft wird

Ein UI-Test spielt den Linksprung nach; das Speichern ins Tagebuch und Health wird nur im Quelltext geprüft, nicht im Ablauf.

## Kritische Anmerkungen

- Freies Training (ohne Programm) bleibt unangefasst; ob dort derselbe Fehler auftritt, ist ungeprüft.
- Speichern in Tagebuch und Health ist nur per Quelltext-Prüfung belegt, nicht per Verhaltenstest.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
