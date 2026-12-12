---
spec_file: DOCS/specs/features/feature-267-rueckmeldung-gewohnheiten.md
spec_sha256: 4454006a36f47a0488ffca552d6dc989775c75bb997ebb69dfce88edab37c3fa
spec_frozen_sha256: 3162332a7b9547a7383092c97a1d9abb771d51cfbafb6e8ca4692541fce0f4d6
---

# PO-Briefing: feat-267-d5-abgebrochen

- **Spec:** DOCS/specs/features/feature-267-rueckmeldung-gewohnheiten.md
- **Issue:** #267
- **Erstellt:** 2026-12-12

## Was gebaut wird

Ein vorzeitig beendeter Stufenplan bleibt für Claude im Rückblick sichtbar, mit Beendigungstag und dem bis dahin erreichten Stand.

## Definition of Done

Nach „Challenge beenden“ zeigt der Rückblick binnen 30 Sekunden den Plan als beendet und nicht abgeschlossen; alle Kettenproben laufen grün auf einem Stand.

## Wie geprüft wird

Unit-, Dienst- und Kettentests belegen Beenden, Nachholen nach Störung und Anstoß; Einheiten von der Uhr sind nur per Unit-Test belegt.

## Kritische Anmerkungen

- Ein beendeter Plan bleibt in der App verschwunden; nur Claude sieht ihn (dokumentierte Grenze, so gewollt).
- Der Anstoß nach Einheiten von der Uhr hat keinen Kettentest, nur Unit-Test.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
