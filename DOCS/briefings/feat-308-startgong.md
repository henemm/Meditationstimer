---
spec_file: docs/specs/features/feature-308-startgong.md
spec_sha256: 7541e37b7bbfb405972a945973199b1c30ab33ac0f6e4d55da869b3566b13b7e
spec_frozen_sha256: b5652e81c4c3b5e04d0b54e4bdd807bf6c2723197ecf1a34e95887e1552a6650
---

# PO-Briefing: feat-308-startgong

- **Spec:** docs/specs/features/feature-308-startgong.md
- **Issue:** #308
- **Erstellt:** 2026-12-13

## Was gebaut wird

Bei einer von Claude gelieferten Meditation beginnt die allererste Glocke mit dem großen Gong statt der kurzen Glocke.

## Definition of Done

Eine gelieferte Meditation beginnt im Simulator mit dem großen Gong; spätere Abschnittsglocken, Folgerunden und Intervallglocken bleiben die kurze Glocke.

## Wie geprüft wird

Automatische Tests lesen das Klangprotokoll und belegen die Klangwahl; wie der Gong tatsächlich klingt, wird dadurch nicht geprüft.

## Kritische Anmerkungen

- Intervallglocken bleiben kurz: im Kriterium genannt, aber die Lieferprobe enthält keine Intervallglocke, dieser Teil ist ungetestet.
- Hörprobe am Gerät fehlt; nur Henning kann bestätigen, dass der Anfang nun wie gewohnt klingt.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
