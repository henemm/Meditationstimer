---
spec_file: DOCS/specs/infra/oauth-ablehnung-protokoll.md
spec_sha256: 94afc760062b63913d89354e7c350b4a5c0ee9c92968248c3d3049ab592f5dee
spec_frozen_sha256: 110e7fdca33d7c683a9c84831b80dfda0ee8344cfd62291ddb1b77c5d99774a1
---

# PO-Briefing: fix-307-oauth-ablehnung

- **Spec:** DOCS/specs/infra/oauth-ablehnung-protokoll.md
- **Issue:** #307
- **Erstellt:** 2026-12-13

## Was gebaut wird

Wird die Anmeldung abgelehnt, nennt der Dienst den Grund künftig im Protokoll, ohne Kontodaten oder Freitext.

## Definition of Done

Jede Ablehnung schreibt genau eine Grundzeile ins Protokoll, der Dienst ist ausgerollt, und Hennings echter Anmeldeversuch zeigt Erfolg oder nennt den Grund.

## Wie geprüft wird

Automatische Tests prüfen jede Ablehnung samt Geheimnisschutz; ob Hennings Apple-Anmeldung tatsächlich gelingt, beweisen sie nicht.

## Kritische Anmerkungen

- Die Ursache bleibt unbelegt: Das alte Protokoll ging beim Neustart verloren. Die Anmeldung wird nicht repariert, nur diagnostizierbar.
- Der echte Anmeldeversuch liegt außerhalb des Workflows beim Tech Lead mit Henning; liegt der Fehler bei Apple, folgt eine Korrektur.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
