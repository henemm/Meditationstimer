---
spec_file: DOCS/specs/features/feature-178-erinnerung.md
spec_sha256: 8e694d48cc2eb2db02fab989329edf5c02bf071f41be1a5f30925305db1a2ee5
spec_frozen_sha256: 94b5f58eb56128ec811ce0850be3d3cef698674b8ba221f0996c0e37fa9b1ab2
---

# PO-Briefing: feat-178-erinnerung

- **Spec:** DOCS/specs/features/feature-178-erinnerung.md
- **Issue:** #178
- **Erstellt:** 2026-12-07

## Was gebaut wird

Claude liefert eine Erinnerung an Meditation, Atemübung, Workout oder Karte; Antippen öffnet genau diesen Inhalt, die Auswahlliste entfällt.

## Definition of Done

Eine gelieferte Zazen-25-Erinnerung öffnet beim Antippen Zazen 25; ein erledigter Inhalt löst am Tag keine Mitteilung aus, auch nach App-Neustart.

## Wie geprüft wird

Automatische Simulator-Tests belegen Planung, Antippen, Entfallen und Neustart; nicht geprüft: Erscheinen zur Uhrzeit und Hennings Geräte.

## Kritische Anmerkungen

- Auswahlliste entfällt: Henning legt Erinnerungen nicht mehr selbst an; bestehende bleiben änderbar und löschbar.
- Umfang: zehn App-Dateien statt vier bis fünf, gemessen 210 von 250 Zeilen; Spec-Text nennt teils noch acht.
- Gelöschter Zielinhalt: Erinnerung wird übersprungen, nicht gelöscht, und bleibt in der Liste; die Karte springt nicht ins Bild.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
