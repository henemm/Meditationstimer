---
spec_file: DOCS/specs/features/feature-170-tageskarte-frage.md
spec_sha256: d2d5a12e5943b32f958f212bfe2289491b1c8b5aae2c9a1a83ac054fcec915cf
spec_frozen_sha256: 43fba7ae4700e7ece88b91fe1120c5cc6e4e3d61452a712fe40ed58e7e87cb9f
---

# PO-Briefing: feat-170-tageskarte-frage

- **Spec:** DOCS/specs/features/feature-170-tageskarte-frage.md
- **Issue:** #170
- **Erstellt:** 2026-12-05

## Was gebaut wird

Die Karte „Heute“ stellt an Frage-Tagen eine Frage mit Notizfeld; im Kalender steht die Frage über der Antwort.

## Definition of Done

Im Simulator zeigt eine eingespeiste Frage-Challenge Karte, Notizfeld und Kalender-Tagesblatt wie freigegeben, Impuls-Tage bleiben unverändert, alle Tests laufen grün.

## Wie geprüft wird

Unit- und UI-Tests belegen Lesen, Karte, Abschließen und Tagesblatt; Frage-Tage erreichen Henning erst, wenn die Cloud-Seite nachzieht.

## Kritische Anmerkungen

- Vertrag und Cloud-Dienst fehlen bewusst (Folgeticket #183): Henning sieht echte Frage-Tage erst danach, bis dahin nur per Testeinspeisung.
- Tippen auf „Erledigt“ öffnet an Frage-Tagen ein Blatt ohne Fragetitel; bekannte Einschränkung dieser Runde.
- Wird eine Challenge zurückgenommen, zeigt das Tagesblatt nur noch die Antwort, nicht die Frage.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
