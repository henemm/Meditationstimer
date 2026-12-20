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
