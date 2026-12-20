---
spec_file: DOCS/specs/features/feature-342-1-erinnerung-ohne-ziel.md
spec_sha256: 3da297af5bc886f1881fb65a484d1268f604e06f7d19879761b2e86f589f878e
spec_frozen_sha256: 78d1039528105285813466f489cb62f5ba2355e3e5e5f2a9a0d3eb360aa53bd1
---

# PO-Briefing: feat-342-erinnerung-stufenplan

- **Spec:** DOCS/specs/features/feature-342-1-erinnerung-ohne-ziel.md
- **Issue:** #342
- **Erstellt:** 2026-12-20

## Was gebaut wird

Claude kann Erinnerungen ohne Kopplung an Meditation, Workout oder Karte anlegen, die wie eigene Erinnerungen in der App erscheinen.

## Sichtbare Änderung

- **Heute:** Claude kann nur Erinnerungen liefern, die auf Meditation, Atemübung, Workout, Karte oder NoAlc zeigen. Ohne Ziel wird die Lieferung abgelehnt.
- **Danach:** Claude liefert zum Beispiel „07:00 Impuls des Tages“ ohne Ziel. Sie steht in der Liste „Smart Reminders“, meldet sich zur Uhrzeit, Antippen öffnet nur die App. Sie entfällt nie von selbst.
- **Was wegfällt oder schlechter wird:** Nichts. Bestehende Ziele und ihr Verhalten bleiben unverändert.

## Definition of Done

Eine von Claude gelieferte Erinnerung ohne Ziel erscheint in der Smart-Reminders-Liste, meldet sich zur Zeit und öffnet beim Antippen nur die App.

## Wie geprüft wird

Automatische Tests im Simulator und am lokalen Dienst prüfen Lieferung, Anzeige, Antippen und Bestandsziele; nichts läuft an Hennings Geräten.

## Kritische Anmerkungen

- Stufenplan als Ziel (Wunsch b, Kern der Anfrage) fehlt in dieser Runde und kommt erst in Runde 2.
- Tagesimpuls in der Mitteilung (Wunsch c, optional) wird bewusst nicht gebaut; Begründung: Text wäre beim Vorausplanen eingefroren.
- Ältere App-Versionen holen neue Erinnerungen ohne Ziel nicht ab, bis sie aktualisiert sind; sie bleiben wartend.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
