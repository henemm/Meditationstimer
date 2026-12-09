---
spec_file: DOCS/specs/features/feature-229-4-hoerbare-technik.md
spec_sha256: d5eb770f9fe880a5cbe0244592fb91005609408641c1dfae033c3dac2df1c859
spec_frozen_sha256: 0dfe8e0953cbf481b79ec053c810240c52a544e83d87dcb4ecd2fb3675813df8
---

# PO-Briefing: feat-229-technik-uhr

- **Spec:** DOCS/specs/features/feature-229-4-hoerbare-technik.md
- **Issue:** #229
- **Erstellt:** 2026-12-09

## Was gebaut wird

Von Claude lieferbar: ja. VoiceOver liest an Karten, Tagesansicht und Glockenmarken keine Prüfwerte mehr vor, nur noch sprechende Texte.

## Definition of Done

Ohne Testmodus liest VoiceOver an allen elf Stellen nur sprechenden Text; sichtbar ändert sich nichts, Tests und Beschriftungen auf Deutsch und Englisch sind grün.

## Wie geprüft wird

Unit-Tests prüfen Testmodus-Schalter, Einbau an elf Stellen und Übersetzungen; echtes VoiceOver-Vorlesen wird nicht automatisch getestet, nur per Durchlauf mit Bildern.

## Kritische Anmerkungen

- Zusatz zum Ticket: Sonne/Mond-Zeichen, Punktreihen und Glockenmarken werden für VoiceOver verborgen; sichtbar bleibt alles gleich.
- Verhaltenstest des Schalters entsteht erst nach dem Rot-Lauf; ob die Arbeitsregeln das erlauben, ist ungeklärt, Ausweichweg beschrieben.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
