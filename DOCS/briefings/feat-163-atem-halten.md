---
spec_file: DOCS/specs/features/feature-163-atem-halten.md
spec_sha256: a3f0e767bac3d6100f0d9bd18fe76db2da92e1bcd7d2016813e27c29af3302c4
spec_frozen_sha256: c2b239f8c91f4c3a0d126f56ce6e16ff504f9be351e50a920336283fd6624a4b
---

# PO-Briefing: feat-163-atem-halten

- **Spec:** DOCS/specs/features/feature-163-atem-halten.md
- **Issue:** #163
- **Erstellt:** 2026-12-02

## Was gebaut wird

Atemübungen bekommen einen Abschnitt, in dem man die Luft anhält, bis man tippt; die Zeit wird angezeigt und gespeichert.

## Definition of Done

Im Simulator lässt sich ein Halte-Abschnitt anlegen, die Zeit läuft hoch, Tippen beendet ihn, „Gehalten“ erscheint und das Tagebuch speichert die Zeit.

## Wie geprüft wird

Automatische Tests prüfen Speicherung, Ablauf, Anzeige, Editor und Tagebuch; nicht geprüft werden Fehltipp-Gefühl und Claude-Lieferung von Halte-Abschnitten.

## Kritische Anmerkungen

- Zusatz ohne Ticketwunsch: erste Sekunde Tipp-Sperre und pausierender äußerer Ring; Folge: Kurz-Tipp wirkungslos.
- Gehaltene Zeit steht nur im Tagebuch, Claude sieht sie erst später; Sperrbildschirm-Endzeit während Halten nur ungefähr.
- AC-15 (höchstens 250 Zeilen) hat keinen Test, nur Prüfung des Umfangs beim Abschluss.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
