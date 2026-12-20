---
spec_file: DOCS/specs/fast/feat-318-verbindung-haelt.md
spec_sha256: 8d7e856cb20e605ea9a03eb657b4ea5abf4ec30b8d4b01784fd6a887b713ef46
spec_frozen_sha256: aaf2c2526f47133b2dd21f2efd4fdbb810579faa1f9f8adf3beaefe972f6a492
---

# PO-Briefing: feat-318-verbindung-haelt

- **Spec:** DOCS/specs/fast/feat-318-verbindung-haelt.md
- **Issue:** #318
- **Erstellt:** 2026-12-20

## Was gebaut wird

Eine genutzte Claude-Verbindung bricht nicht mehr nach 14 Tagen ab, sondern erst nach 90 Tagen ohne Nutzung.

## Definition of Done

Genutzte Verbindung bleibt bestehen, endet nach 90 Tagen Pause, bestehende laufen ohne Neuverbinden weiter.

## Wie geprüft wird

Tests gegen echte Datenbank prüfen Dauer, Verlängerung, Abweisung und Umstellung; Betriebsverhalten wird erst nach dem Ausrollen abgelesen.

## Kritische Anmerkungen

- Das Ticket nennt auch gesperrte Zugänge; die Spec lässt sie weg, weil es hier keine Kontosperre gibt.
- Gestohlener oder vergessener Zugang bleibt bis zu 90 Tage nutzbar, vom PO entschieden.
- Bestehende Verbindungen erhalten die volle Dauer erst nach nächster Erneuerung.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
