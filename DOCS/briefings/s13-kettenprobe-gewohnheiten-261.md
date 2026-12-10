---
spec_file: docs/specs/fast/feat-261-kettenprobe-gewohnheiten.md
spec_sha256: 11c223e5055cf575cc82e02b9ce3b0e33c6f56ff6422ef0a2a25000b866e33a9
spec_frozen_sha256: 134866fad6402c6e8827e3d02f9dc9711c24b27f5377399d609a33f11444463e
---

# PO-Briefing: s13-kettenprobe-gewohnheiten-261

- **Spec:** docs/specs/fast/feat-261-kettenprobe-gewohnheiten.md
- **Issue:** #261
- **Erstellt:** 2026-12-10

## Was gebaut wird

Eine Probe liefert Gewohnheiten über den echten Dienst bis zur Antwort, zum erreichten Ziel und zum Ende des Plans.

## Definition of Done

Alle acht Proben laufen ohne Wiederholung grün, das Video liegt im Ticket, Meditation und Workout bleiben grün.

## Wie geprüft wird

Acht automatische Oberflächentests fahren die Kette; eine Gegenprobe mit verfälschter Lieferung beweist die Aussagekraft; der Rückblick der gefüllten Karte wird nicht geprüft.

## Kritische Anmerkungen

- Das Ticket verlangt, dass der Rückblick die gefüllte Karte zeigt; die Spec lässt das offen. Keine PO-Entscheidung dazu liegt vor.
- Bildruhe, Beleg und Sprache haben keinen eigenen Test, nur Skript- und Laufprüfung.

## Freigabe-Frage

Darf die Probe ohne den Nachweis auskommen, dass der Rückblick die gefüllte Karte zeigt, und der Punkt als nicht erfüllt gemeldet werden?

## Ampel

Ampel: rot
