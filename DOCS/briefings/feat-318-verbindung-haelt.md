---
spec_file: DOCS/specs/fast/feat-318-verbindung-haelt.md
spec_sha256: 625804be0416622af7c9d349e0547ba7f6458cd4edb515b5bb13bac9dcf12a44
spec_frozen_sha256: ddbb8198f0b0bc1730570692646c9bf43ded3ef87c53e1119e33124fe602acb9
---

# PO-Briefing: feat-318-verbindung-haelt

- **Spec:** DOCS/specs/fast/feat-318-verbindung-haelt.md
- **Issue:** #318
- **Erstellt:** 2026-12-20

## Was gebaut wird

Eine genutzte Claude-Verbindung bricht nicht mehr nach 14 Tagen ab, sondern erst nach 90 Tagen ohne Nutzung.

## Definition of Done

Nach Auslieferung bleibt eine Verbindung bei Nutzung bestehen, endet nach 90 Tagen Pause, und bestehende Verbindungen laufen ohne Neuverbinden weiter.

## Wie geprüft wird

Automatische Tests gegen echte Datenbank prüfen Dauer, Verlängerung, Widerruf und Umstellung; das Verhalten im Betrieb wird erst nach dem Ausrollen abgelesen.

## Kritische Anmerkungen

- Ich konnte das Issue nicht selbst lesen; die 90 Tage stützen sich nur auf die Angabe in der Spec.
- Ein gestohlener oder vergessener Zugang bleibt bis zu 90 Tage nutzbar, bei Nutzung länger.
- Bestehende Verbindungen erhalten die volle Dauer erst nach ihrer nächsten Erneuerung.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
