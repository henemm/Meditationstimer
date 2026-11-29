---
spec_file: DOCS/specs/features/feature-59-abschrift-v2.md
spec_sha256: 5bd94c46c44407893df1de9fb8816b76a0ad9d78f0f3eb8eb67ddc7b51081632
spec_frozen_sha256: 85a39975bc4e5aea2d976eb1810c0b5e30643a0f764a4bf01a35ee190147f79e
---

# PO-Briefing: feat-59-abschrift-tagebuch

- **Spec:** DOCS/specs/features/feature-59-abschrift-v2.md
- **Issue:** #59
- **Erstellt:** 2026-11-29

## Was gebaut wird

Claude sieht künftig den Trainingsverlauf der letzten 90 Tage samt Rückmeldungen und Serien und kann Programme daran anpassen.

## Definition of Done

Der Habits-Dienst nimmt die neue Abschrift mit Verlauf und Serien an; in der App ändert sich nichts Sichtbares.

## Wie geprüft wird

Automatische Tests belegen Inhalt und Dienst-Annahme der Abschrift; ein Simulatorlauf gegen den echten Dienst ist vorgesehen, nicht auf Hennings Geräten.

## Kritische Anmerkungen

- Freie Intervall-Workouts und Einheiten gelöschter Programme fehlen für Claude (von dir entschieden, A1).
- Die längste Serie zählt erst ab jetzt; Claude sieht anfangs nur die aktuelle Serie als Rekord.
- Sehr große Abschriften über 256 KiB sind nicht behandelt; im Alltag unwahrscheinlich, Spec benennt es.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
