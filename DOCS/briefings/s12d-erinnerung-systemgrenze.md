---
spec_file: DOCS/specs/features/feature-246-s12d-erinnerung-systemgrenze.md
spec_sha256: 6148ccf453046d9b24edaa8867635ca2a5dfa4736757cd5e25167ae6c4e03ecb
spec_frozen_sha256: 923ce72fdf15fb91215ea0b3975c7cbcb046b7266c7f5e5b604509f8bc35df28
---

# PO-Briefing: s12d-erinnerung-systemgrenze

- **Spec:** DOCS/specs/features/feature-246-s12d-erinnerung-systemgrenze.md
- **Issue:** #246
- **Erstellt:** 2026-12-08

## Was gebaut wird

Von Claude lieferbar: ja – die App übergibt iOS nie mehr als 60 Erinnerungs-Mitteilungen, egal wie viele Erinnerungen existieren.

## Definition of Done

Sechs Claude- und vier eigene tägliche, erledigte Erinnerungen ergeben in der Testanzeige höchstens 60 statt 70 anstehende Mitteilungen.

## Wie geprüft wird

Ein Oberflächentest und Rechentests belegen die Grenze im Simulator; Verhalten von iOS selbst und auf dem Gerät bleibt ungeprüft.

## Kritische Anmerkungen

- Zehn eigene Erinnerungen prüft nur ein Rechentest, nicht die echte Planung; das Ticket verlangte beides.
- Bei Kappung fehlen für heute erledigte Wochentage Mitteilungen bis zum nächsten App-Öffnen, ohne Hinweis; dokumentiert.
- Gerätenachweis folgt erst später (#241).

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
