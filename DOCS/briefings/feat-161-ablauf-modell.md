---
spec_file: DOCS/specs/features/feature-161-ablauf-modell.md
spec_sha256: cca6b6ec074ae309283a0ead8d437e80b04f22ac69e541e6aca13fb03774c792
spec_frozen_sha256: 6000b61ed8465870125e279b0944c01d0fd35ae387285c56e1b1edac6c057b6d
---

# PO-Briefing: feat-161-ablauf-modell

- **Spec:** DOCS/specs/features/feature-161-ablauf-modell.md
- **Issue:** #161
- **Erstellt:** 2026-12-02

## Was gebaut wird

Ein gemeinsames Unterbau-Modell, das Atemübungen und Workouts als Ablauf aus Schritten lesen kann; für Nutzer bleibt alles unverändert.

## Definition of Done

Alle Tests laufen grün, Box Breathing und Tabata Classic starten im Simulator unverändert, und die Abschlussprüfung lautet „bestanden“.

## Wie geprüft wird

Tests belegen für alle zehn eingebauten Vorgaben und alte gespeicherte Daten den erwarteten Ablauf; die Abspielbildschirme selbst werden nur über vorhandene Tests geprüft.

## Kritische Anmerkungen

- Die Schlusspause der letzten Runde fehlt im Ablauf; seine Dauer weicht daher von der angezeigten Programmdauer ab. Klärung erst später.
- „Seite“ aus dem Ticket-Modell ist bewusst nicht enthalten; das Ticket nennt es nur als „später“.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
