---
spec_file: DOCS/specs/features/feature-178-erinnerung.md
spec_sha256: 4cb72b3579b260b33acbdb21c7c1a4fcc28720c941db05142f5b2d0a5f38683a
spec_frozen_sha256: ba56aa76dafcb655f2f111c297c942ed62c78ead4000f6cc61e5d4fc7682ed38
---

# PO-Briefing: feat-178-erinnerung

- **Spec:** DOCS/specs/features/feature-178-erinnerung.md
- **Issue:** #178
- **Erstellt:** 2026-12-06

## Was gebaut wird

Von Claude lieferbar: ja – jede Erinnerung zeigt auf einen Inhalt und öffnet ihn; die Auswahlliste in der App entfällt.

## Definition of Done

Antippen einer Erinnerung öffnet genau Zazen 25, Kraft zu Hause oder Schlaf-Check; erledigte Inhalte lösen am Tag keine Mitteilung aus.

## Wie geprüft wird

Automatische Tests im Simulator prüfen geplante Mitteilung und simulierten Tipp; nicht geprüft: tatsächliches Erscheinen zur Uhrzeit und Hennings Geräte.

## Kritische Anmerkungen

- Auswahlliste entfällt: Henning kann keine Erinnerung mehr selbst anlegen; seine bisherigen bleiben, Zeit und Tage sind änderbar, löschbar.
- Umfang: acht App-Dateien statt Richtzahl vier bis fünf, plus eine gelöschte; rund 200 von 250 Zeilen.
- Eine zweite Prüfung mit echt durchgespielter Meditation gilt nur, falls tragfähig; sonst genügt simulierte Sitzung.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
