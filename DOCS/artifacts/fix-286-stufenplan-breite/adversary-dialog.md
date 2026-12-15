# Adversary Dialog — fix-286-stufenplan-breite
Spec: DOCS/specs/bugfix/fix-286-stufenplan-breite.md
Datum: 2026-12-15 17:52

## Checkliste
- [x] **Input:** laufender Plan mit n Tagen in der laufenden Stufe (1 bis 90).
- [x] **Output:** eine Zeile, solange sie in die Karte passt; sonst ⌈n/15⌉ Zeilen (30 Tage: 2, 90 Tage: 6).
- [x] **Side effects:** Die Karte wird bei langen Plänen höher. Keine Änderung an Daten, Berechtigungen, gespeicherten Einstellungen oder Texten.
- [x] **AC-1:** Given ein von Claude gelieferter Plan mit 30 Tagen in einer Stufe läuft / When Henning „Heute“ öffnet / Then liegen die Karte, ihr Titel, die Punkte und das Menü „…“ vollständig innerhalb der Bildschirmbreite.
- [x] **AC-2:** Given derselbe 30-Tage-Plan ist auf „Heute“ zu sehen / When Henning die Seite nach links und nach rechts wischt / Then bleibt die Karte seitlich an derselben Stelle, die Seite rollt nur senkrecht.
- [x] **AC-3:** Given ein gelieferter Plan mit 90 Tagen in einer Stufe, dem längsten erlaubten, läuft / When Henning „Heute“ öffnet / Then liegt die Karte vollständig innerhalb der Bildschirmbreite und die Punkte stehen in sechs Zeilen zu 15.
- [x] **AC-4:** Given ein Plan, dessen Punkte in eine Zeile passen (7 Tage, sowie 24 Tage auf dem iPhone 17 Pro) / When Henning „Heute“ öffnet / Then stehen die Punkte wie bisher in genau einer Zeile mit unveränderter Größe und unverändertem Abstand.
- [x] **AC-5:** Given ein Plan mit 25 Tagen, dem ersten, der auf dem iPhone 17 Pro nicht mehr in eine Zeile passt / When Henning „Heute“ öffnet / Then stehen die Punkte in zwei Zeilen (15 und 10) und die Karte bleibt in der Bildschirmbreite.
- [x] **AC-6:** Given ein Plan mit umgebrochenen Punkten, gestartet vor einigen Tagen / When die Karte angezeigt wird / Then steht jeder Tag genau einmal und in der richtigen Reihenfolge, mit denselben Zuständen (erledigt, heute, offen) wie bisher.

## Dialog

Prüfer: implementation-validator (eigener Agent, ohne eigene Läufe). Implementierer-Belege: `test-red-output.txt`, `green-targeted.txt`, Stand 707b09ad.

### Runde 1
**Adversary:** Beweis je Checklistenpunkt gefordert.

Code reference: Meditationstimer iOS/Tracker/ChallengeTodayCard.swift:390
Code reference: Meditationstimer iOS/Tracker/ChallengeTodayCard.swift:401
Code reference: Meditationstimer iOS/Tracker/ChallengeTodayCard.swift:409
Code reference: Meditationstimer iOS/Tracker/ChallengeTodayCard.swift:414

**Implementierer:**
- Input (1 bis 90 Tage): `item.dots` unverändert. Belegt (statisch).
- Output: rot 25 Tage 344 x 8 pt, grün 204 x 22 pt; 90 Tage 204 x 78 pt. Belegt.
- Side effects: nur `runningBody` und zwei Hilfsfunktionen geändert, kein Text, keine Daten, keine Berechtigungen. Belegt.
- AC-1: rot Karte von -22 bis 424 pt bei 402 pt Fenster, grün im Bildschirm. Belegt.
- AC-2: vor und nach dem Fix grün (Schutztest), senkrechte Gegenprobe im grünen Lauf erstmals gelaufen und bestanden. Belegt.
- AC-3: rot Karte von -442 bis 844 pt, grün im Bildschirm, 204 x 78 pt. Belegt.
- AC-4: 7 Tage 92 x 8 pt, 24 Tage 330 x 8 pt, vor und nach dem Fix grün. Belegt.
- AC-5: rot Breite 344 statt 204 pt, grün 204 x 22 pt. Belegt.
- AC-6: Prüfwert je Tag unverändert, `KetteZielStufeUITests` 15/15 und `ChallengeStufenUITests` 4/4 grün. Belegt; `TestProbeTests` zum Zeitpunkt der Prüfung nur statisch, Lauf durch das Prüftor (Unit-Suite).

### Runde 2
**Adversary:** Eigene Angriffe: leerer Plan, Grenze 15/16 und 24/25 Punkte, andere Gerätebreiten, Lücken oder Dopplungen in der Reihenfolge, abweichende Farben zwischen den Kandidaten, doppelte Kennung durch `ViewThatFits`, Testlücken.

**Implementierer:** Kein Angriff bricht die Umsetzung. Befunde:
- F001 (LOW, edge_case): Umbruch mit schon erledigten Tagen ist nicht eigens getestet; der Prüfwert kommt aus `item.dots`, nicht aus den Zeilen. Abhilfe optional.
- F002 (LOW, edge_case): Feste Maße gelten nur für das iPhone 17 Pro; in der Spec als Grenze genannt, der Test meldet es eindeutig. Keine Abhilfe nötig.

Offen zum Zeitpunkt der Prüfung: Unit-Suite und Bilder in Hell und Dunkel mit dem fertigen Stand.

## Herkunft der Vorbedingungen

Die Pläne kommen als Claude-Lieferung in die App (Paar `zusatz-s8-noalc`, für 7, 24, 25 und 90 Tage nur `days` ersetzt), nicht durch direktes Setzen eines Zustands.

## Verdict
**VERIFIED**

Alle neun Punkte belegt, kein Befund über LOW.

## Geprüfte Dateien

- sha256:cfb74d4363f42b5b1502343e31877702775ffd86e6a960adaa4fc06f007899ee  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift

## Prüfbasis

- base: 94847c9292b17fe8e199037db0f8d4cbb8f43078
- blob:a52fc5ecaea2a2dd6357257959eb629c84d19c47  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
- fp:16c22c0ad98435029eb69440e750a4199d191845a54425fbe07ccaa6ad09a8cf  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
