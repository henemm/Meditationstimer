---
spec_file: docs/specs/fast/feat-380-impuls-frage.md
spec_sha256: 8ccd59b1d4eb8c745b6ee4c75bac7e605d73634397e8f7adc04b87e441217117
spec_frozen_sha256: 7aa78b5d88681f6a39a5169001adc27672d907022cd084776a479e1c804d8d19
---

# PO-Briefing: impuls-frage-380

- **Spec:** docs/specs/fast/feat-380-impuls-frage.md
- **Issue:** #380
- **Erstellt:** 2026-12-27

## Was gebaut wird

Fehlt in einer Impuls-Challenge ein Tag, fragt die Karte einmal: nachholen, um einen Tag verlängern oder so lassen.

## Sichtbare Änderung

- **Heute:** Ein ausgelassener Tag ist nur ein grauer Punkt; die App fragt nichts, Entscheidungen werden nirgends gespeichert.
- **Danach:** In der Karte „Heute“ steht unter den Punkten: „Tag 3 ist ausgefallen. Was möchtest du tun?“ mit drei Knöpfen. Nach der Antwort verschwindet die Frage für diesen Tag dauerhaft.
- **Was wegfällt oder schlechter wird:** Nichts. Nach einer Verlängerung zeigt die Stufenzeile nur noch „Tag x von y“.

## Definition of Done

Auf dem Simulator erscheint bei einem ausgelassenen Tag die Frage, und jede der drei Antworten wirkt und bleibt nach Neustart erhalten.

## Wie geprüft wird

Neue Oberflächen- und Einzeltests prüfen Frage, drei Antworten, Neustart und Altdaten; Aussehen im Simulator bleibt Sichtprüfung.

## Kritische Anmerkungen

- Keine Abweichung vom Ticket; zusätzlich meldet die Abschrift an Claude nun die echte Verlängerung, vom PO als zugehörig bestätigt.
- Mehrere ausgelassene Tage nacheinander sind nur im Kern per Einzeltest belegt, nicht per Oberflächentest.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
