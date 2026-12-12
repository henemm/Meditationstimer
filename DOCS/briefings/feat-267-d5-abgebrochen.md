---
spec_file: DOCS/specs/features/feature-267-rueckmeldung-gewohnheiten.md
spec_sha256: 7e79581e9aec30fba840d5eb788688b11ccf4e66fe2a4c3e00abae398ce62660
spec_frozen_sha256: 95de25432eb22417ff79024545e86218b855cee842b95ee671f4b75cb65fd3de
---

Von Claude lieferbar: ja

# PO-Briefing: feat-267-d5-abgebrochen

- **Spec:** DOCS/specs/features/feature-267-rueckmeldung-gewohnheiten.md
- **Issue:** #267
- **Erstellt:** 2026-12-12

## Was gebaut wird

Ein vorzeitig beendeter Stufenplan bleibt für Claude im Rückblick sichtbar, mit Beendigungstag und erreichtem Stand.

## Definition of Done

Nach „Challenge beenden“ zeigt der Rückblick binnen 30 Sekunden den Plan als beendet und nicht abgeschlossen, auch Tage später unverändert.

## Wie geprüft wird

Unit-, Dienst- und Kettentests belegen Beenden, Anstoß und Nachholen nach Störung; die Uhr-Einheiten gehören nicht dazu.

## Kritische Anmerkungen

- Ausgelagert in D5b: Anstoß nach Einheiten von der Uhr und voller Lauf aller Kettenproben; #267 bleibt bis dahin offen.
- Ein beendeter Plan bleibt in der App verschwunden; nur Claude sieht ihn (dokumentiert).
- Issue-Text war nicht lesbar; Abgleich nur gegen Spec-Verweise.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
