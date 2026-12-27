---
spec_file: DOCS/specs/features/feature-379-ruhiger-abschluss.md
spec_sha256: 6b1ba0de2ca847b883c03a335b2334f8ff0a34e2c55534757104bc1b6f7ca28b
spec_frozen_sha256: 5fa4f082e098a820e1b30f20bea91ee49140a164bb0d28f37500194384676392
---

# PO-Briefing: feat-379-ruhiger-abschluss

- **Spec:** DOCS/specs/features/feature-379-ruhiger-abschluss.md
- **Issue:** #379
- **Erstellt:** 2026-12-27

## Was gebaut wird

Nach dem Erledigen des letzten Challenge-Tages zeigt die Heute-Karte ruhig „7 von 7 Tagen – geschafft“.

## Sichtbare Änderung

- **Heute:** Am letzten Tag kommt nach „Abschließen“ keine Rückmeldung. Erst am Folgetag steht dort ein Satz ohne Zahl („Die N Tage sind vorbei …“).
- **Danach:** Sofort nach dem Erledigen des letzten Tages steht groß „7 von 7 Tagen – geschafft“, auch am Folgetag. Bei Lücken steht „5 von 7 Tagen“, ohne „geschafft“ und ohne Wertung.
- **Was wegfällt oder schlechter wird:** Der alte Satz „Die N Tage sind vorbei …“ entfällt. Die frühere Regel „keine Zahl außer der Tageszahl“ ist ersetzt. Der Kalender-Hinweis bleibt.

## Definition of Done

Nach „Abschließen“ am letzten Tag erscheint im Simulator sofort „x von y Tagen“ auf der Karte, auch am Folgetag.

## Wie geprüft wird

Automatische Tests prüfen Zählung, Phasen und Text auf fester App-Uhr; das Erscheinen ohne Neustart prüft nur der Simulator-Durchlauf.

## Kritische Anmerkungen

- Spec 155 wird mitgeändert: Zahl im Abschluss ersetzt die frühere Regel „keine Zahl“. Das deckt Ihre Entscheidung Variante A.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
