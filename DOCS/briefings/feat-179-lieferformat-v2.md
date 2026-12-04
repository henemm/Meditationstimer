---
spec_file: DOCS/specs/features/feature-179-lieferformat-v2.md
spec_sha256: 22efb0795035ab431bcce8c08470e91a9478597ff8d860669d06c5d342225270
spec_frozen_sha256: 0c57bba4c2743ad61945244177018ae7208fa6312abd06a954436bb23addc1c1
---

# PO-Briefing: feat-179-lieferformat-v2

- **Spec:** DOCS/specs/features/feature-179-lieferformat-v2.md
- **Issue:** #179
- **Erstellt:** 2026-12-04

## Was gebaut wird

Der Dienst liefert Claude-Inhalte nur in Formaten, die die App meldet; ohne Meldung bleibt alles wie bisher.

## Definition of Done

Alte Apps bekommen weiter nur das bisherige Format, neue Apps beide Formate; alle Tests von Dienst und Prüfer laufen grün.

## Wie geprüft wird

Tests gegen eine echte Warteschlange belegen Abholung mit und ohne Meldung; ein Simulator-Lauf bestätigt, dass die unveränderte App weiter annimmt.

## Kritische Anmerkungen

- Keine — Spec deckt die Anfrage ab, jede Anforderung hat einen Test.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
