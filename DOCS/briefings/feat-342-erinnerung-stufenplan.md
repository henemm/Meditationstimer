---
spec_file: DOCS/specs/features/feature-342-1-erinnerung-ohne-ziel.md
spec_sha256: 63a82198aafda202b6647e70cbf809c6843d3825a64607c6f412c05ce315a7d9
spec_frozen_sha256: 3dbf2093fc09ff72f58510720585cc8fcf83ae3fd8401b116cdb545a8856a589
---

# PO-Briefing: feat-342-erinnerung-stufenplan

- **Spec:** DOCS/specs/features/feature-342-1-erinnerung-ohne-ziel.md
- **Issue:** #342
- **Erstellt:** 2026-12-21

## Was gebaut wird

Claude kann Henning Erinnerungen ohne Verknüpfung liefern, die in der Liste erscheinen und sich zur gelieferten Zeit melden.

## Sichtbare Änderung

- **Heute:** Claude-Erinnerungen brauchen ein Ziel. Eine ohne Ziel fiele nach einer Meditation weg, die Liste nennte eine falsche Bedingung („keine Meditation in den letzten 12 Stunden“), und der Editor zeigte einen Rückblick-Zeitraum.
- **Danach:** Eine Erinnerung ohne Ziel steht als „Mo um 08:00“ ohne Bedingung in der Liste, bleibt nach einer Meditation bestehen, und der Editor zeigt keinen Rückblick-Zeitraum. Stellt Henning sie auf Workout um, erscheint er wieder.
- **Was wegfällt oder schlechter wird:** Nichts.

## Definition of Done

Eine Erinnerung ohne Ziel von Claude erscheint in der Liste, meldet sich pünktlich, bleibt nach einer Meditation bestehen und zeigt im Editor keinen Rückblick.

## Wie geprüft wird

Automatische Tests im Simulator belegen Annahme, Anzeige, Erhalt und Editor; Hennings Geräte und der Alltagsbetrieb bleiben ungeprüft.

## Kritische Anmerkungen

- Stufenplan als Ziel (Ticket-Teil b) fehlt bewusst und folgt in Runde 342-2; das Ticket bleibt danach offen.
- Tagesimpuls im Mitteilungstext (Teil c) entfällt; das Ticket nennt ihn selbst unter „Nicht dabei“.
- Früher auf Meditation umgestellte Claude-Erinnerungen gelten künftig als ungekoppelt (dokumentierte Grenze); sie kommen trotzdem pünktlich.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
