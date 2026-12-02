---
spec_file: DOCS/specs/features/feature-162-atem-abschnitte.md
spec_sha256: 3c6e20bdf85cf0e6a964dfc23dfbab6f4ee4bdf7c0141691cfd181482f4bfc15
spec_frozen_sha256: 664c06fabc4ba953efa3ce43492c2488d517fa165fdc676c7a2381e5f8822d80
---

# PO-Briefing: feat-162-atem-abschnitte

- **Spec:** DOCS/specs/features/feature-162-atem-abschnitte.md
- **Issue:** #162
- **Erstellt:** 2026-12-02

## Was gebaut wird

Eine Atemübung kann aus bis zu fünf Abschnitten mit eigenem Muster und eigenen Runden bestehen, angezeigt als „Abschnitt 2 von 3“.

## Definition of Done

Eine eigene Übung mit zwei Abschnitten lässt sich anlegen und durchspielen, bestehende Vorgaben laufen unverändert, alle Tests sind grün und der Simulator-Durchlauf liegt vor.

## Wie geprüft wird

Automatische Tests prüfen Altdaten, Dauer, Abspielreihenfolge, Editor und Abschnittsanzeige; Klang und Live-Activity-Ablauf im Detail bleiben ungeprüft.

## Kritische Anmerkungen

- Claude sieht bei Übungen mit Abschnitten nur den ersten Abschnitt; Lieferformat folgt erst später (bekannte, dokumentierte Einschränkung).
- Der Sperrbildschirm zeigt weiter nur vier Phasen und die Gesamtdauer, nicht die Abschnitte.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
