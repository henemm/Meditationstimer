---
spec_file: DOCS/specs/fast/feat-229-runde4-saubere-laeufe.md
spec_sha256: fc49c6ba68226dba53704d18491408ac04b93fb9994889e011e65b84e5e528ca
spec_frozen_sha256: bf6764909d46647593f355862ea60cce4f7242ca068eecd9f371bd0b616b0dc7
---

# PO-Briefing: feat-229-runde4-saubere-laeufe

- **Spec:** DOCS/specs/fast/feat-229-runde4-saubere-laeufe.md
- **Issue:** #229
- **Erstellt:** 2026-12-10

## Was gebaut wird

Automatische Tests starten ohne Reste früherer Läufe, wacklige Tests werden als Rot gemeldet, und der Countdown-Test findet den Countdown sofort.

## Definition of Done

Die drei Karten-Tests laufen dreimal hintereinander grün, ein wackliger Test beendet den Lauf nicht mehr grün, und der Countdown erscheint in höchstens 10 Sekunden.

## Wie geprüft wird

Neue Tests belegen Zurücksetzen, Wackel-Erkennung und Countdown-Zeit; die ausgelieferte App bleibt unverändert, was nur der bestehende Testlauf, nicht ein Nutzer, bestätigt.

## Kritische Anmerkungen

- Wacklige Tests zählen immer als nicht grün (Abschlusscode 3); das Ticket erlaubte Grün nach genannter Ursache. Strenger, kein Nachteil.
- Zusätzlich: Auch Tests, die in festen Wiederholungsläufen einmal rot sind, gelten als wacklig; so nicht verlangt.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
