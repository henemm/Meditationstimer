---
spec_file: docs/specs/fast/feat-324-modellprobe.md
spec_sha256: 3a8435ca34811d19b498ba8ea439f937ed878040be091fff9bdc62cdb8ea2df4
spec_frozen_sha256: 8af8e6a0d4b409f5cc6078fafff625263f5ba99d6622a2dffc5e6893e6bdc42d
---

# PO-Briefing: feat-324-modellprobe

- **Spec:** docs/specs/fast/feat-324-modellprobe.md
- **Issue:** #324
- **Erstellt:** 2026-12-16

## Was gebaut wird

Eine Probe ohne dich: Ein Modell liefert zehn Gewohnheitsarten selbstständig, und die App im Simulator zeigt sie.

## Definition of Done

Für jede der zehn Arten ist die Lieferung belegt, in der App sichtbar und zurückgenommen, oder ein Befund mit Beleg liegt vor.

## Wie geprüft wird

Echte Modell-Läufe und Simulator-Bilder weisen den Weg nach; Auswertungslogik wird ohne Modell getestet, nicht geprüft wird claude.ai oder ein echtes iPhone.

## Kritische Anmerkungen

- Geprüft wird nur Claude Code als Client; wie claude.ai die Angaben schickt, zeigt erst ein Lauf mit deinem Konto.
- Ein grüner Satz ist eine Stichprobe, keine Erfolgsquote; Modellschwankung wird nur durch eine einmalige Wiederholung aufgefangen.
- Die Spec ändert zusätzlich Prüfskripte und gemeinsame Testhilfen; App-Code, Dienst im Betrieb und Vertrag bleiben unberührt.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
