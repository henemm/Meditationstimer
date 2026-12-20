---
spec_file: docs/specs/fast/feat-336-datenschutz-manifest.md
spec_sha256: fbcbf4dc94902fd2438cb038359b9cdfa5d3e6812abb4b3ed1541a1b9a3b844d
spec_frozen_sha256: bfd146d965df581e55d202cbeb21efc37364c77e608404177f949f54f2fc47be
---

# PO-Briefing: feat-336-datenschutz-manifest

- **Spec:** DOCS/specs/fast/feat-336-datenschutz-manifest.md
- **Issue:** #336
- **Erstellt:** 2026-12-20

## Was gebaut wird

Die App legt Apple offen, welche Daten sie an den Dienst überträgt, und geht als neue Testfassung nach TestFlight.

## Definition of Done

Testfassung 3.2.1 (8) ist hochgeladen, die Manifeste liegen nachweislich im Archiv, und die zwei Zustimmungs-Absätze stehen online.

## Wie geprüft wird

Skripte prüfen Manifeste, Archiv und Store-Vorlage automatisch; Upload und Website-Vergleich sind nur durch tatsächliches Ausführen belegt.

## Kritische Anmerkungen

- Abweichung vom Vorbild Loose Ends: Health und Diagnosedaten werden zusätzlich angegeben, damit Store-Angaben dem Datenschutztext entsprechen.
- Ob die Watch-App im Archiv liegt, ist offen; ein Umbau wäre eigenes Thema.

## Freigabe-Frage

Keine – Ampel gruen.

## Ampel

Ampel: gruen
