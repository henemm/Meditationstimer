---
spec_file: DOCS/specs/features/feature-238-s10b-erinnerung.md
spec_sha256: f2afd14716f08fde9dd9daea01813c78cd6a8349a60fe820fd3ef6e8e21faee8
spec_frozen_sha256: 4452d467482adbc521bd9735a7b2b11f85ac051e159db2ed171019accec43e93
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
