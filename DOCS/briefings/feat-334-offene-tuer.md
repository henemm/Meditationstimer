---
spec_file: docs/specs/fast/feat-334-offene-tuer.md
spec_sha256: 23572382db7ee198e35b39e55258245701ed4dabb36846c81c4fe9ab17f1b5bf
spec_frozen_sha256: 05e5f1df3ec50dbbc404ffbe53e59c46b0e072c6a8002c654bf49483ba58a161
---

# PO-Briefing: feat-334-offene-tuer

- **Spec:** docs/specs/fast/feat-334-offene-tuer.md
- **Issue:** #334
- **Erstellt:** 2026-12-19

## Was gebaut wird

Jedes Apple-Konto kann sich künftig anmelden, mit höchstens 20 neuen Konten in 24 Stunden; ausgerollt wird zunächst bei geschlossener Tür.

## Definition of Done

Die Tests und die CI sind grün, und der ausgerollte Dienst antwortet gesund und meldet im Protokoll weiterhin geschlossene Tür.

## Wie geprüft wird

Automatische Tests belegen Grenze, Bestandskonten, Kontotrennung und Start; das Öffnen und der Test mit fremdem Konto folgen später.

## Kritische Anmerkungen

- Issue-Text lag nicht vor; Abgleich nur gegen die in der Spec wiedergegebene Anfrage.
- Wie ein fremdes Konto nach dem Öffnen geprüft wird, ist offen und wird vor dem Öffnen im Issue festgelegt.
- Kontotrennungs-Test läuft nicht zuerst rot, sondern per Gegenprobe abgesichert; gelöschte Konten zählen nicht zur Grenze.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
