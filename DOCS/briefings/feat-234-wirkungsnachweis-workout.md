---
spec_file: DOCS/specs/fast/feat-234-wirkungsnachweis-workout.md
spec_sha256: 671bd0b11a9a3e2f0053ec1e8c39eee8c314facc5a1761d6bfb5f3811f3fd91b
spec_frozen_sha256: 87c500b2f5f09ab95b7a75455cee98a95b060389ca73e3de18791c48f89253e4
---

# PO-Briefing: feat-234-wirkungsnachweis-workout

- **Spec:** DOCS/specs/fast/feat-234-wirkungsnachweis-workout.md
- **Issue:** #234
- **Erstellt:** 2026-12-07

## Was gebaut wird

Von Claude lieferbar: ja. Jede Workout-Angabe von Claude wirkt nachweislich in der App oder wird begründet abgelehnt.

## Definition of Done

Alle neuen Prüfungen laufen grün, jede Workout-Angabe hat einen benannten Test, und ein Simulator-Durchlauf belegt es mit Bildern.

## Wie geprüft wird

Automatische Tests prüfen je Angabe zwei Lieferungen mit sichtbarem Unterschied, Neustart, Ändern, Zurücknehmen und Sprachunabhängigkeit; die Paketangabe bleibt in der App unsichtbar.

## Kritische Anmerkungen

- Die Übersetzung eines Übungsnamens wirkt heute nicht; Behebung ist in dieser Runde eingeplant.
- Die Vertragsprüfung aus dem Vorgängerschnitt wird nur hinzufügend erweitert, abgestimmt mit der Parallelsitzung.
- Die Paketangabe ist unsichtbar, daher dort kein Wirkungstest; Beleg steht nur im Abschlusskommentar.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
