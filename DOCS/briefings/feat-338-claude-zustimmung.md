---
spec_file: DOCS/specs/fast/feat-338-claude-zustimmung.md
spec_sha256: 0cd37e6acf95ef3f2e7a40914e0438240955ef9e1f81c1690f929d20be9c37b7
spec_frozen_sha256: 76c1add0d048c48ab922afcbbb8db720d6e344b26c04da4354e5590995ae20f5
---

# PO-Briefing: feat-338-claude-zustimmung

- **Spec:** DOCS/specs/fast/feat-338-claude-zustimmung.md
- **Issue:** #338
- **Erstellt:** 2026-12-20

## Was gebaut wird

Vor der Claude-Anmeldung erklärt die App die Datenweitergabe und holt die Zustimmung ein; die Einstellungen verlinken die Datenschutzerklärung.

## Sichtbare Änderung

- **Heute:** Die Claude-Seite sagt nur, dass Claude liefern kann. Angemeldete senden ohne Nachfrage. Einstellungen haben keinen Datenschutz-Link.
- **Danach:** Die Seite nennt beide Empfänger samt Daten und Gesundheitshinweis. Der Apple-Knopf bleibt gesperrt, bis der Schalter „Ich stimme der Weitergabe zu“ an ist. Schon Angemeldete sehen beim Start ein Blatt „Claude braucht deine Zustimmung“; bis zum Ja sendet die App nichts. Unten in den Einstellungen steht „Datenschutzerklärung“, deutsch oder englisch.
- **Was wegfällt oder schlechter wird:** Nichts. Jede Abmeldung oder Trennung löscht die Zustimmung; die nächste Anmeldung fragt neu.

## Definition of Done

Ohne Zustimmung ist der Anmeldeknopf gesperrt und die App sendet nichts; der Datenschutz-Link und das Zustimmungsblatt funktionieren in Deutsch und Englisch.

## Wie geprüft wird

Automatische Tests belegen Sperre, Blatt, Link und Textentwurf; ob die Texte auf dem Bildschirm gut aussehen, prüft kein Test.

## Kritische Anmerkungen

- Datenschutztext nur als Entwurf ergänzt; die Website zieht erst mit #336 nach (Vermerk dort).

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
