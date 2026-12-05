---
spec_file: DOCS/specs/features/feature-193-workout-teile.md
spec_sha256: 6cf159a9be2f5d6cc52df02466e03e58e595cbc4cdd8ae0657773d6bc2855cd4
spec_frozen_sha256: 7f9bfafa04e7191699862f3a4f245409293cb43831aac6314f3599f7dc8fbce8
---

# PO-Briefing: feat-193-workout-teile

- **Spec:** DOCS/specs/features/feature-193-workout-teile.md
- **Issue:** #193
- **Erstellt:** 2026-12-05

## Was gebaut wird

Von Claude lieferbar: ja – Workouts mit Teilen, Runden, Wiederholungen und beiden Seiten laufen ohne Zutun in der App.

## Definition of Done

„Kraft zu Hause“ läuft nach der Lieferung komplett durch, mit Anzeige „Hauptteil · Runde 2 / 3“, Fertig-Tippen und Seitenwechsel.

## Wie geprüft wird

Automatische Tests spielen drei Beispielprogramme vollständig ab und prüfen den Dienst; nicht geprüft wird das Bearbeiten von Teilen, denn dafür gibt es keine Oberfläche.

## Kritische Anmerkungen

- „Hüfte öffnen“ nutzt andere Übungen als im Ticket, weil Taube und Figur Vier im Katalog fehlen.
- Claude sieht gelieferte Programme beim Zurücklesen weiter ohne Teile und Wiederholungen; Folgearbeit, nicht Teil dieses Schritts.

## Freigabe-Frage

Ist es in Ordnung, dass „Hüfte öffnen“ andere Übungen nutzt als im Ticket genannt?

## Ampel

Ampel: rot
