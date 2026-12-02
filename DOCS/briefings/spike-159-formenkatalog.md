---
spec_file: DOCS/specs/features/spike-159-formenkatalog.md
spec_sha256: 6c3cfc812b32ed8d9be2ef1f05ca206e83065079a33f6c44d560a8bc082cffa7
spec_frozen_sha256: 18f7cfc71212c159077d933a673fb1f9ffbd17ebecfc59a84e58bc85787e9e93
---

# PO-Briefing: spike-159-formenkatalog

- **Spec:** DOCS/specs/features/spike-159-formenkatalog.md
- **Issue:** #159
- **Erstellt:** 2026-12-02

## Was gebaut wird

Ein verbindliches Dokument hält fest, dass die App vier gewählte Grundformen bekommt; an der App selbst ändert sich nichts.

## Definition of Done

Das Entscheidungsdokument liegt vor, nennt vier Grundformen, Alternativen, gekippte Altentscheidungen und alle Claude-Werkzeuge, und das Prüfskript läuft fehlerfrei durch.

## Wie geprüft wird

Ein Skript prüft nur, ob Überschriften, Stichwörter und Verweise im Dokument stehen; ob der Inhalt fachlich stimmt, prüft es nicht.

## Kritische Anmerkungen

- Inhaltliche Richtigkeit der Entscheidung bleibt ungeprüft; das Skript sucht nur Wörter, die Qualität beurteilt allein der PO.
- Die Prüfung „nur diese Dateien geändert“ (AC-10) lässt sich per Textsuche kaum belegen; Umsetzung unklar.
- Zwei frühere Konzept-Entscheidungen (Baukasten je Bildschirm, Werkzeug je Bausteinart) werden bewusst abgelöst.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
