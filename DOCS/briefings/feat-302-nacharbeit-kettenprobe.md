---
spec_file: DOCS/specs/features/302-nacharbeit-kettenprobe.md
spec_sha256: f57a2e6f8df7cbc066284b269c0a585881e67c109191bc76ddd74ac8acdcefb0
spec_frozen_sha256: b7cba53035ee24592c3944a90bc87515cf1bef41a13624416f60e7e68346b9c4
---

# PO-Briefing: feat-302-nacharbeit-kettenprobe

- **Spec:** DOCS/specs/features/302-nacharbeit-kettenprobe.md
- **Issue:** #302
- **Erstellt:** 2026-12-14

## Was gebaut wird

Die App meldet Claude nur noch wirklich gespeicherte Gewohnheiten, sendet Abschriften bei Ablehnung gestuft nach, und der Rückweg wird gegengeprüft.

## Definition of Done

Speicherfehler lassen keinen Zustand zurück, Nachsendung und Erinnerungs-Lauf sind grün, und jeder der 12 Rückweg-Tests ist in der Gegenprobe rot oder begründet.

## Wie geprüft wird

Unit-, Dienst- und Kettenläufe samt Rohprotokollen weisen Speichern, Nachsendung und Gegenprobe nach; Hennings Gerät und der echte Betrieb werden nicht geprüft.

## Kritische Anmerkungen

- Abweichung: Ticket verlangt Erinnerungen mit der nächsten Abschrift; die Spec lässt sie in der dritten Stufe weg, bis zur nächsten gültigen Abschrift.
- Die Rückweg-Gegenprobe liefert erst im Lauf, welche Tests grün bleiben; die Gründe stehen noch nicht fest.

## Freigabe-Frage

Genügt dir, dass Claude nach zwei Ablehnungen bis zur nächsten gültigen Abschrift keine Erinnerungen sieht, oder sollen sie trotzdem ankommen?

## Ampel

Ampel: rot
