---
spec_file: docs/specs/fast/feat-262-kettenprobe-abschluss.md
spec_sha256: 8a489a6b651e5b658758a00313c8ceffd8478285fd4291bdf8ebeb384cdc3434
spec_frozen_sha256: 6fa73997c9b21d98f1b519690acae80b8cd87ab9d23ae21f92347241a738680f
---

# PO-Briefing: s13-kettenprobe-abschluss-262

- **Spec:** docs/specs/fast/feat-262-kettenprobe-abschluss.md
- **Issue:** #262
- **Erstellt:** 2026-12-11

## Was gebaut wird

Eine Testprobe beweist, dass jedes von Claude lieferbare Beispiel, auch Erinnerungen, vollständig bis in die App ankommt.

## Definition of Done

Alle Testklassen laufen mit fester Testzahl zweimal hintereinander grün, ohne Übersprungenes, und die Abschlüsse D1 bis D14 stehen an #262 und #230.

## Wie geprüft wird

Simulator-Proben fahren jedes Paar echt über die Kette, Gegenproben müssen rot werden; die Proben laufen nicht in der automatischen Auslieferungsprüfung.

## Kritische Anmerkungen

- AC-5 verlangt eine echte Systemmitteilung; sonst genügt ein nachgestellter Tipp. Die Abdeckung ist dadurch schwächer.
- AC-19 und AC-20 haben keinen eigenen Test, nur den Hinweis „keine erzwungene Sprache, keine eingespeiste Lieferung“.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
