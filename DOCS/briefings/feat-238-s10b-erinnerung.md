---
spec_file: DOCS/specs/features/feature-238-s10b-erinnerung.md
spec_sha256: 643c022544081a495f1f9cb3f0a73164081548ea2f4cb93bf0d39b9b072bb56b
spec_frozen_sha256: b72033d0486f0055996db811e1eaee3215d8d211248cecd1241b5f0ec11efd78
---

# PO-Briefing: feat-238-s10b-erinnerung

- **Spec:** DOCS/specs/features/feature-238-s10b-erinnerung.md
- **Issue:** #238
- **Erstellt:** 2026-12-07

## Was gebaut wird

Von Claude lieferbar: ja – eine erledigte Erinnerung entfällt nur heute und kommt nächste Woche wieder.

## Definition of Done

Für einen heute erledigten Wochentag ist die Mitteilung der Folgewoche angemeldet, geänderte Uhrzeiten wirken, alle Tests laufen grün, Abschlussbericht liegt vor.

## Wie geprüft wird

Tests prüfen die tatsächlich angemeldeten Mitteilungen samt simuliertem Tageswechsel; das echte Erscheinen zur Uhrzeit und Hennings Geräte bleiben ungeprüft.

## Kritische Anmerkungen

- Restlücke bekannt: Öffnet niemand die App zwei Wochen lang, fehlt dieser Wochentag danach.
- Zusatz: kleine Dienst-Korrektur (F008) ist eingeplant; das Ticket verlangte nur Verbleib.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
