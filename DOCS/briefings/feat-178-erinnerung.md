# PO-Briefing: feat-178-erinnerung

- **Spec:** DOCS/specs/features/feature-178-erinnerung.md
- **Issue:** #178
- **Erstellt:** 2026-12-06

## Was gebaut wird

Claude liefert eine Erinnerung an Meditation, Atemübung, Workout oder Karte; Antippen öffnet genau diesen Inhalt, die Auswahlliste entfällt.

## Definition of Done

Eine gelieferte Zazen-25-Erinnerung öffnet beim Antippen Zazen 25; ein erledigter Inhalt löst am Tag keine Mitteilung aus, auch nach App-Neustart.

## Wie geprüft wird

Automatische Simulator-Tests belegen Planung, Antippen, Entfallen und Neustart; nicht geprüft: Erscheinen zur Uhrzeit und Hennings Geräte.

## Kritische Anmerkungen

- Auswahlliste entfällt: Henning legt keine Erinnerung selbst an; bestehende bleiben änderbar und löschbar.
- Umfang: acht App-Dateien statt vier bis fünf, rund 200 von 250 Zeilen; bei Überschreitung wird der Kartenteil abgetrennt.
- Echt durchgespielte Meditation als Test nur, falls im Simulator tragfähig; sonst gilt die simulierte Sitzung.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
