---
spec_file: DOCS/specs/fast/feat-229-runde7-abdeckung-paare.md
spec_sha256: 579d0104d2f1e5083eaec6d4d6e3274c925da8739ff358f890ef2e763d00d6ab
spec_frozen_sha256: 7892b43ed74770b42fb30b2d6ed5594f3a673753ea672b4d701be2d5313c1fbf
---

# PO-Briefing: feat-229-runde7-abdeckung-paare

- **Spec:** DOCS/specs/fast/feat-229-runde7-abdeckung-paare.md
- **Issue:** #229
- **Erstellt:** 2026-12-12

## Was gebaut wird

Jede Angabe in Claude-Lieferungen bekommt einen Einzel-Wirkungstest oder begründeten Vermerk, Testlieferungen stammen aus Paaren, Wochenkarten-Tests laufen unabhängig von der Uhrzeit.

## Definition of Done

Die Wirkungstabelle hat keine offene Angabe mehr, alle Prüfskripte sind grün, und die Wochenkarten-Tests laufen uhrzeitunabhängig grün.

## Wie geprüft wird

Je Angabe vergleicht ein Test Basis und Variante; Vermerke und Ausnahmen werden nur auf vorhandene Begründung geprüft, nicht inhaltlich.

## Kritische Anmerkungen

- Ob eine Angabe getestet oder nur vermerkt wird, entscheidet erst die Umsetzung; der Anteil der Vermerke ist offen.
- Ausnahmen für Handtext-Lieferungen und Uhr-abhängige Klassen sind noch nicht benannt; geprüft wird nur, dass ein Grund dasteht.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
