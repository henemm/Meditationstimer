# Validation Report fix-241-probe-stand (#241), 2026-12-14

| Check | Ergebnis |
|---|---|
| Adversary-Dialog (`adversary_dialog.py validate`) | PASS: 11 Punkte bewiesen, Verdict VERIFIED |
| QA-Stempel | PASS (`QA_STAMP=ok`): Unit-Suite 1419 Tests, 1 übersprungen, 0 Fehler |
| Server `npm test` (Wegwerf-Postgres, inkl. AC-11-Fix im Arbeitsstand) | PASS: 1642 Tests, 1642 bestanden, 0 übersprungen |
| `release-test-lauf.sh Tests/release/test-241-probe.sh` vor Probelauf | 87 OK, 1 FAIL (AC-9 „ein Stand“, erwartet bis Probelauf auf Stand C) |
| Umfang | kein App-Code; nur server/test/probe*, DOCS/probe/, DOCS/specs, DOCS/briefings, Artefakte |
| Doku (docs-updater) | DOCS/probe/auftragsliste.md: getrenntes Verb „ziehe/nehme … zurück“ bei Weg Platz schaffen ergänzt |

Befunde F001–F003 (LOW) aus der Gegenprüfung Runde 3: nur dokumentiert, nicht behoben (Auflage Tech Lead).

Auflage F004 (AC-7): Commit C enthält Code und alle Arbeitsdateien unter docs/artifacts/fix-241-probe-stand/; danach
probe-auftraege.sh und probe-vorbedingungen.sh auf C, als zweiter Commit nur DOCS/probe/.
