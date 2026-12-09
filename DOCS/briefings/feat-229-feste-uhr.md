---
spec_file: DOCS/specs/features/feature-229-5-feste-uhr.md
spec_sha256: ac831fa8e330feee86dc8c0969f79cd03cd487cebde3dc4d7c742e588586cc87
spec_frozen_sha256: 8db60e4b9c6f673bfbb2734b7e274823384d05cf572c8e268b816afcccfac935
---

# PO-Briefing: feat-229-feste-uhr

- **Spec:** DOCS/specs/features/feature-229-5-feste-uhr.md
- **Issue:** #229
- **Erstellt:** 2026-12-09

## Was gebaut wird

Im Testmodus lässt sich die App-Uhr festlegen, damit uhrzeitabhängige UI-Tests beide Zweige in jedem Durchgang prüfen.

## Definition of Done

Jeder Zweig (vor und ab 18 Uhr, Wochenwechsel) hat einen eigenen Test, der zu jeder echten Tageszeit grün läuft; Nutzer sehen nichts Neues.

## Wie geprüft wird

Unit-Tests belegen, dass die normale App die echte Zeit nutzt; UI-Zweigtests laufen vor und nach 18 Uhr; unveränderte Oberfläche nur manuell.

## Kritische Anmerkungen

- Antworten auf der Karte nutzen bewusst weiter die echte Uhr; Tests, die das mit fester Uhr berühren, sind nicht abgedeckt.
- Die Zeilenangabe des Tickets (Datei KetteUITestCase, Zeile 269) ist veraltet; die Spec behandelt die tatsächlichen Stellen, Ziel bleibt erfüllt.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
