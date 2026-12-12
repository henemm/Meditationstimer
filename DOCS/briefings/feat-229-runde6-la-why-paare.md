---
spec_file: DOCS/specs/fast/feat-229-runde6-la-why-paare.md
spec_sha256: efdd096703624ecb15f3eec28b828f74deb87821f7b03f247d15b710d3b470fc
spec_frozen_sha256: 971035d691fea6969b13f0cbd62d44ff5a9e72639c51c2fb40226e8b9fa9d7cf
---

# PO-Briefing: feat-229-runde6-la-why-paare

- **Spec:** DOCS/specs/fast/feat-229-runde6-la-why-paare.md
- **Issue:** #229
- **Erstellt:** 2026-12-12

## Was gebaut wird

Von Claude lieferbar: ja – Tests belegen Sperrbildschirm-Zeit und Begründung bei Meditation und Atem, nutzen echte Lieferpaare und feste Knopfkennungen.

## Definition of Done

Alle Tests und vier Prüfskripte laufen grün, Protokolle liegen im Repository, und Gegenproben mit altem Stand schlagen rot an.

## Wie geprüft wird

Automatische Oberflächentests im Simulator prüfen Zeitwerte, Texte und Knöpfe; wie es auf einem echten iPhone-Sperrbildschirm aussieht, zeigen sie nicht.

## Kritische Anmerkungen

- Beim Atem-Test wird nur geprüft, dass das Ende in der Zukunft liegt, nicht die Gesamtdauer; Zeitspielraum bis 15 Sekunden.
- Übrige Handtext-Lieferungen in anderen Testdateien bleiben bewusst für Runde 7 offen.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
