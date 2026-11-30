---
spec_file: docs/specs/features/feature-61-2-erinnerung-antippen.md
spec_sha256: ad9542db9f2e7b47c9bafd93c24e7afc4946d24ae5a43bfff7391bfecc80bbe5
spec_frozen_sha256: abcbeed5878cf3c73a05a983fbfd2b17b9856984544cc2a1c59b54618ab79a92
---

# PO-Briefing: feat-61-2-erinnerung-antippen

- **Spec:** docs/specs/features/feature-61-2-erinnerung-antippen.md
- **Issue:** #61
- **Erstellt:** 2026-11-30

## Was gebaut wird

Tippt Henning eine Erinnerung an, öffnet die App den passenden Tab und hebt die Ziel-Zeile blau hervor, ohne zu starten.

## Definition of Done

Antippen einer Erinnerung zeigt im richtigen Tab die gerahmte Zeile, der Rahmen bleibt bis zum nächsten Tipp, nichts startet.

## Wie geprüft wird

Automatische Tests prüfen Tabwahl, Scrollen, stehenden Rahmen und laufende Einheit; echter Mitteilungstipp nur im Simulator durch Claude, Farbe und Pulsieren nicht.

## Kritische Anmerkungen

- Blaue Farbe und zweimaliges Pulsieren haben keinen Test; nur der Screenshot-Durchlauf belegt das Aussehen.
- Offener Editor oder Info-Fenster im Ziel-Tab: nicht behandelt, der Rahmen kann verdeckt sein (Spec nennt es als Risiko).

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
