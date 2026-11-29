---
spec_file: DOCS/specs/features/feature-57-e2e-dienst.md
spec_sha256: 6e8df16570ae2c8ff8262d9bf3a1a213dc3a406c3d412efcce6b6ecf2a077dca
spec_frozen_sha256: bf4265d4ff685f2d81413c45f5e65af066096d68c9f5750a873f2cbf4d26d3e9
---

# PO-Briefing: e2e-57-claude-dienst

- **Spec:** DOCS/specs/features/feature-57-e2e-dienst.md
- **Issue:** #57
- **Erstellt:** 2026-11-29

## Was gebaut wird

Eine von Claude gelieferte Übung erscheint im Simulator von selbst und lässt sich wieder zurückziehen.

## Definition of Done

Anmeldung, Abgleich, Lieferung und Rückzug laufen einmal echt gegen den Dienst, belegt durch Screenshots und Dienstmeldungen.

## Wie geprüft wird

Ein echter Durchlauf im Simulator gegen den echten Dienst; neue automatische Tests entstehen nicht, die bestehenden müssen grün bleiben.

## Kritische Anmerkungen

- Henning muss einmal seine Apple-ID im Simulator eingeben und den Wortlaut der Testübung bestätigen; ohne ihn kein Durchlauf.
- Scheitert die Apple-Anmeldung im Simulator, bleibt nur ein Teilnachweis oder das iPhone (nur auf dein Wort); #57 bliebe offen.
- Die Anmeldung löst keinen Abgleich aus; Lieferungen erscheinen erst beim nächsten Öffnen der App.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
