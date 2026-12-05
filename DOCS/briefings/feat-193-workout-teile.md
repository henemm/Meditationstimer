---
spec_file: DOCS/specs/features/feature-193-workout-teile.md
spec_sha256: c9b918ebcf6729ffde8a5155dd1fe5c0c7c96aa7f419ab74f222f3b409882135
spec_frozen_sha256: 543b91f03c3b5ca529bf77805187c86d60483888eff04edbf0a73e7af6c590ac
---

# PO-Briefing: feat-193-workout-teile

- **Spec:** DOCS/specs/features/feature-193-workout-teile.md
- **Issue:** #193
- **Erstellt:** 2026-12-05

## Was gebaut wird

Von Claude lieferbar: ja. Claude beschreibt Workouts mit Teilen, Runden, Wiederholungsschritten und beiden Seiten; die App spielt sie ohne Zutun ab.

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
