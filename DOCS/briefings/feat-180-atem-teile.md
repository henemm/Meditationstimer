---
spec_file: DOCS/specs/features/feature-180-atem-abschnitte.md
spec_sha256: b3f64ba25e783578ec7d137c8c8e8736abf1b54c2d56995a23d8da5bd6174ed0
spec_frozen_sha256: 5aa9d8e3d232c7a4f3402cdef25a2e89b9b7b614da59cf1eb3808af519a7a625
---

# PO-Briefing: feat-180-atem-teile

- **Spec:** DOCS/specs/features/feature-180-atem-abschnitte.md
- **Issue:** #180
- **Erstellt:** 2026-12-06

## Was gebaut wird

Claude kann mehrteilige Atemübungen mit Halten bis Tippen, Kreis und Wiederholungsrunden beschreiben, die die App ohne Zutun abspielt.

## Definition of Done

Von Claude gelieferte Wim-Hof-Runden laufen im Simulator mit Kreis, Halten bis Tippen und drei Runden durch; Box 4-4-4-4 läuft unverändert.

## Wie geprüft wird

Automatische Tests spielen drei Beispiele durch und prüfen abgelehnte Fehlerfälle; die Gesamtdauer im Katalog bleibt ungeprüft.

## Kritische Anmerkungen

- Wiederholungsrunden werden ausgerollt: Der Bearbeiten-Dialog zeigt Wim-Hof als neun Abschnitte, die Rundenzahl 3 ist nicht ablesbar.
- Katalog zeigt Wim-Hof mit 120 statt etwa 420 Sekunden; bestehender Fehler, bewusst nicht Teil dieses Schritts.
- Abschnittstitel werden erst in einem späteren Schritt angenommen.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
