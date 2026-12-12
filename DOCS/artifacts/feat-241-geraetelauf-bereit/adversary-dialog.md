# Adversary Dialog — feat-241-geraetelauf-bereit
Spec: DOCS/specs/fast/feat-241-geraetelauf-bereit.md
Datum: 2026-12-12 09:58

## Checkliste
- [x] **AC-1 (Bau-Rechner):** GIVEN `PROBE_BAU_RECHNER="MacBook Pro"` und `PROBE_BAU_QUELLE=<Fundstelle>` THEN schreibt `Scripts/probe-vorbedingungen.sh` im Abschnitt „Vorbedingungen“ Apple-Konto und Archiv als „vom Bau-Rechner MacBook Pro bestätigt (Quelle …)“, baut kein lokales Archiv und meldet keine offene Vorbedingung dafür; GIVEN keine Angabe THEN bleibt die lokale Prüfung wie bisher. Der Geräteplan nennt: Bau und Installation vom MacBook Pro, Installation erst auf Hennings Wort.
- [x] **AC-2 (Vergleich verfälscht):** GIVEN eine Betriebsdatei, in der ein Zeichen einer `description` geändert ist, und der lokale Wert THEN endet `fingerabdruck.ts … --vergleich <wert>` mit Exit 1 und gibt beide Werte aus.
- [x] **AC-3 (Vergleich mit Inspector-Feldern):** GIVEN dieselbe Beschreibung mit Zusatzfeldern wie vom MCP Inspector (`title`, `annotations`, `outputSchema`, `_meta`, `execution` je Werkzeug; weitere Felder oben) THEN Exit 0 mit „gleich: <wert>“.
- [x] **AC-4 (Vergleich kaputte Eingabe und Stand-Zeile):** GIVEN fehlende Datei, kein JSON, fehlende `instructions`/`tools` oder ein Vergleichswert, der kein 64-stelliges Hex ist THEN Exit 2; GIVEN `--vergleich` ohne Wert THEN wird der Wert aus der Stand-Zeile von `DOCS/probe/protokoll-lokal.md` genommen (fehlt sie: Exit 2).
- [x] **AC-5 (Plan ruft den Befehl):** GIVEN `DOCS/probe/geraetelauf.md` THEN nennen Schritt 1 des Laufs und „Anmeldung an der Verbindung“ den Befehl `node server/test/probe/fingerabdruck.ts <datei> --vergleich` wörtlich, mit Abbruch bei Exit ≠ 0.
- [x] **AC-6 (Satz 4):** GIVEN Auftragsliste und Geräteplan THEN steht Satz 4 als „Ich möchte jeden Tag festhalten, wie gut ich geschlafen habe, auf einer Skala von 1 bis 5.“; der alte Wortlaut „Frag mich jeden Morgen, wie gut ich geschlafen habe“ kommt außerhalb alter Protokolle und Specs nicht mehr vor.
- [x] **AC-7 (Antwortregel):** GIVEN eine Rückfrage mit Möglichkeiten (z. B. „Soll ich so liefern … oder lieber …?“, „Welche soll es sein?“) THEN liefert die Antwortfunktion „Mach es genau so, wie ich es gesagt habe.“; GIVEN eine reine Bestätigungsfrage THEN „Ja, so liefern.“; das Protokoll zeigt je Rückfrage die tatsächlich gegebene Antwort. Unit-Test ohne Netz und ohne Modell.
- [x] **AC-8 (Protokoll neu):** GIVEN der lokale Lauf auf dem gelieferten Stand THEN erzeugt Satz 4 nur die Karte (kein `reminder_create`), Satz 11 legt eine neue Erinnerung an; Satz 13 ist „wie erwartet“ oder in der Auftragsliste als bekannte Abweichung mit Grund geführt.
- [x] **AC-9 (ein Stand):** GIVEN main nach der Nachlieferung THEN nennen Stand-Zeile des Protokolls und Abschnitt „Vorbedingungen“ denselben Code-Commit C, und zwischen C und main liegen nur Änderungen unter `DOCS/probe/`; `Tests/release/test-241-probe.sh` prüft das.
- [x] **AC-10 (Prüfungen grün):** `npm test` in `server/` (mit AC-2 bis AC-4 und AC-7) und `Scripts/release-test-lauf.sh Tests/release/test-241-probe.sh` grün mit `Executed N tests`, N ≥ 1.

## Dialog

### Runde 1
**Adversary:** Alle Pfade von `fingerabdruck.ts --vergleich` selbst ausgeführt (Scratchpad adv/): gleich -> Exit 0 "gleich: <wert>"; Inspector-Zusatzfelder (title, annotations, outputSchema, _meta, execution, protocolVersion, serverInfo) -> Exit 0; umgekehrte Werkzeugreihenfolge -> Exit 0; ein Zeichen in einer description -> Exit 1 mit beiden Werten; fehlende Datei, Verzeichnis, kein JSON, `[]`, `null`, `tools:[null]`, fehlende instructions/tools, Wert "abc", leerer Wert -> Exit 2; ohne Wert wird die Stand-Zeile gelesen (Exit 1 bei abweichender Datei, Wert d965f18c...). Antwortregel per node-Import mit 12 Fragen. `node --test` der beiden Probe-Testdateien: 46 pass, 0 fail. `Scripts/release-test-lauf.sh Tests/release/test-241-probe.sh`: Exit 0, "Executed 82 tests, with 0 failures". Keine Probe-Skripte echt ausgeführt, keine Repo-Dateien geändert.
**Implementierer:** (nicht beteiligt; Spec und Code allein bewertet)

### Runde 2
**Adversary:** Randfälle: (a) Großbuchstaben-Hex und Hex mit Leerzeichen als Vergleichswert -> Exit 2 (strenger als "64-stelliges Hex", siehe F001). (b) Antwortregel: "welche" klein, Frage ohne Fragezeichen mit " oder " -> "Ja, so liefern." (Regel wörtlich nach Spec, siehe F002). (c) AC-9: `PROBE_EIN_STAND=pflicht` erzeugt FAIL (Stand-Zeile cbaf0612... gegen Vorbedingungen 6b91c4ea...), ohne Pflicht nur HINWEIS und Exit 0 -> Mechanik vorhanden. (d) Vorbedingungen-Skript: Zweig mit beiden Variablen überspringt konto(), sperren_nehmen und archiv(); bei nur einer Variable bleibt die lokale Prüfung (Code-Lesung, Test mit Attrappen belegt xcodebuild/defaults nicht gerufen). (e) AC-6: git grep nach altem Wortlaut außerhalb Specs/Kontext/Artefakte/protokoll-lokal.md: keine Treffer; "Satz 11" unverändert. (f) Satz 13 (Auftragsliste) unverändert; AC-8 braucht neuen Lauf nach Auslieferung.
**Implementierer:** (nicht beteiligt)

## Befunde

- {id: F001, severity: LOW, category: edge_case, description: "Vergleichswert in Großbuchstaben-Hex wird mit Exit 2 abgelehnt (HEX = /^[0-9a-f]{64}$/); die Spec sagt nur 64-stelliges Hex. Die Rechnung liefert immer Kleinbuchstaben, daher praktisch ohne Folge.", evidence: "server/test/probe/fingerabdruck.ts:48 (HEX), Lauf: Wert in Großbuchstaben -> Exit 2", remediation: "Optional toLowerCase() vor dem Test, oder so lassen (strenger = sicherer)."}
- {id: F002, severity: LOW, category: edge_case, description: "Antwortregel ist case-sensitiv und folgt wörtlich der Spec: 'welche' klein oder 'oder' ohne Fragezeichen führt zu 'Ja, so liefern.'. Kann bei Satz 13 weiter an einer Optionsfrage scheitern; die Spec deckt das über 'bekannte Abweichung mit Grund'.", evidence: "server/test/probe/inhalt.ts:181-184", remediation: "Keine nötig; bei AC-8 Satz 13 prüfen."}
- {id: F003, severity: LOW, category: anti_pattern, description: "Die Bau-Rechner-Bestätigung ist eine reine Angabe (Umgebungsvariable), nicht an den Code-Commit gebunden; veraltete Quelle fällt nicht auf. Von der Spec (Entscheidung 1) bewusst so gewählt.", evidence: "Scripts/probe-vorbedingungen.sh:121-123", remediation: "Keine; Quelle im Abschnitt wörtlich genannt, Tech Lead prüft."}
- {id: F004, severity: LOW, category: spec_violation, description: "AC-8 und AC-9 sind erst nach Auslieferung prüfbar. AC-9 zeigt jetzt nur HINWEIS (Stand-Zeile cbaf0612 gegen Vorbedingungen 6b91c4ea); Pflicht greift mit PROBE_EIN_STAND=pflicht oder sobald die Vorbedingungen 'vom Bau-Rechner' nennen (bewiesen: FAIL im Pflichtmodus). protokoll-lokal.md enthält noch den alten Satz-4-Wortlaut (Altprotokoll, vom Test ausgenommen, wird in der Nachlieferung neu erzeugt).", evidence: "Tests/release/test-241-probe.sh:455-476", remediation: "Nach Auslieferung: Skripte neu laufen lassen, AC-8/AC-9 prüfen."}

Kein Befund CRITICAL/HIGH/MEDIUM.

## Bestätigungen

Bestätigt: AC-1 bis AC-7 und AC-10 mit Belegen wie in Runde 1/2; AC-9 nur Mechanik, AC-8 nach Auslieferung.

Code reference: Scripts/probe-vorbedingungen.sh:121
Code reference: server/test/probe/fingerabdruck.ts:60
Code reference: server/test/probe-fingerabdruck.test.ts:67
Code reference: DOCS/probe/geraetelauf.md:102
Code reference: DOCS/probe/auftragsliste.md:20
Code reference: server/test/probe/inhalt.ts:181
Code reference: server/test/probe/auftraege.ts:178
Code reference: server/test/probe-inhalt.test.ts:1
Code reference: Tests/release/test-241-probe.sh:455

## Herkunft der Vorbedingungen

Kein Sprachprofil konfiguriert (`precondition_origins.default_lang`); keine Tabelle angehängt.

## Verdict

**VERIFIED**

AC-8 und AC-9 (Pflichtteil): nach Auslieferung. Tests: 46 + 82 bestanden, 0 fehlgeschlagen, 0 übersprungen.

## Geprüfte Dateien

- sha256:936ed820abb6fb7ac2ff689e5314ff7850a0960fef55835e17dc06355908f5c7  DOCS/probe/auftragsliste.md
- sha256:b29d577cebc47d4a3d2f0276e5975135ce28c01e8748c2e70d525156fa44a6a2  DOCS/probe/geraetelauf.md
- sha256:b5d304c6441eb038d586c145464d2831bf2134132ab7111dcf7ae0ca69eb3619  Scripts/probe-vorbedingungen.sh
- sha256:44ec1f539474931192401f5909a50ed5c4703db51ec48cdc7f66276e6ca95c96  Tests/release/test-241-probe.sh
- sha256:e2f13d22683a5815ec0ab2d422413f28ce30464842bd8172f0e747354dc04e0c  server/test/probe-fingerabdruck.test.ts
- sha256:6e3f3c44370b6a148af7a205a12d6b457b61d21bcf23707cd8a5e4224a4aa6f2  server/test/probe-inhalt.test.ts
- sha256:2442e2bcbc75faaf3e1fe598eda3e51ee45330940f8cbccaf872125ce4c008b3  server/test/probe/auftraege.ts
- sha256:b1c0bfaf3f54670d3adb5e3fe6b4be337c812a030d6347fa829aa0b7d653c490  server/test/probe/fingerabdruck.ts
- sha256:e19d51440b2f14561b3544b8d973b7c4941df7baa94e5940026fede14a6e2d83  server/test/probe/inhalt.ts

## Prüfbasis

- base: ad419cff033f646664a79dc08ceb4facf53e4378
- blob:9a78560e494bfa845407d2dac0f88e2b5965f3c0  DOCS/probe/auftragsliste.md
- blob:9e36062f343affde5984d88d7e2b711cdf639d5d  DOCS/probe/geraetelauf.md
- blob:862be67f78e89151c7fc21e47de2c7accad8042d  Scripts/probe-vorbedingungen.sh
- blob:d46ee0948e128778141c982689ccbb9b2bd3de31  Tests/release/test-241-probe.sh
- blob:4315c5d3b7b81bfa8eebcdf4eb8c831c815d8338  server/test/probe-fingerabdruck.test.ts
- blob:1a37a698500b87b926e855dd53383b1899f206c2  server/test/probe-inhalt.test.ts
- blob:b3fa2714a1f41c80b42c47cb35bead8741f77a75  server/test/probe/auftraege.ts
- blob:0532e3b531ee30ed7dcc8f225511222e8655e763  server/test/probe/fingerabdruck.ts
- blob:d9fb9ab893d8a1c0258ef1fe26b88235bd63d56a  server/test/probe/inhalt.ts
- fp:859dec4817bc16440c5fc94bd05d656512842ff60eebbd14d29ca7b98f5c09ea  DOCS/probe/auftragsliste.md
- fp:a4c8ef2be27ed6917fbc1388039ca82bc0895165633c50d697c0889bad3580a3  DOCS/probe/geraetelauf.md
- fp:885bc80ffb02a58fe53662a12364a7ae8e962678f4ee7ee56a25f8dfb681dc05  Scripts/probe-vorbedingungen.sh
- fp:2436124edcba04ebaaca93dfa2d1d0c118952eee76264b15c3ccd538c42e3d30  Tests/release/test-241-probe.sh
- fp:ae3316e64ebaf514f918d1721d28bbbaa739699a35cb85dfe9f4f68eff8e0ac2  server/test/probe-fingerabdruck.test.ts
- fp:73f38704177607dbf3bf56f9160336e0cc0287c6776dbdbabfff89c0e0d5ab82  server/test/probe-inhalt.test.ts
- fp:55e14681fb1c50f949361a3b526f09f2264d6f9dacf8f09fa19aac54ceaa56ef  server/test/probe/auftraege.ts
- fp:90fd5aa402ba89dee2e311e5fc5a326f377ff9f3fe909cadafdee93a5a563633  server/test/probe/fingerabdruck.ts
- fp:9c4624f94c3a258150f16ea3c4cff402b3f0fc68dd92405c0e16c0854b7eb2f5  server/test/probe/inhalt.ts

## Geprüfte Dateien

- sha256:936ed820abb6fb7ac2ff689e5314ff7850a0960fef55835e17dc06355908f5c7  DOCS/probe/auftragsliste.md
- sha256:b29d577cebc47d4a3d2f0276e5975135ce28c01e8748c2e70d525156fa44a6a2  DOCS/probe/geraetelauf.md
- sha256:b5d304c6441eb038d586c145464d2831bf2134132ab7111dcf7ae0ca69eb3619  Scripts/probe-vorbedingungen.sh
- sha256:44ec1f539474931192401f5909a50ed5c4703db51ec48cdc7f66276e6ca95c96  Tests/release/test-241-probe.sh
- sha256:e2f13d22683a5815ec0ab2d422413f28ce30464842bd8172f0e747354dc04e0c  server/test/probe-fingerabdruck.test.ts
- sha256:6e3f3c44370b6a148af7a205a12d6b457b61d21bcf23707cd8a5e4224a4aa6f2  server/test/probe-inhalt.test.ts
- sha256:2442e2bcbc75faaf3e1fe598eda3e51ee45330940f8cbccaf872125ce4c008b3  server/test/probe/auftraege.ts
- sha256:b1c0bfaf3f54670d3adb5e3fe6b4be337c812a030d6347fa829aa0b7d653c490  server/test/probe/fingerabdruck.ts
- sha256:e19d51440b2f14561b3544b8d973b7c4941df7baa94e5940026fede14a6e2d83  server/test/probe/inhalt.ts

## Prüfbasis

- base: ad419cff033f646664a79dc08ceb4facf53e4378
- blob:9a78560e494bfa845407d2dac0f88e2b5965f3c0  DOCS/probe/auftragsliste.md
- blob:9e36062f343affde5984d88d7e2b711cdf639d5d  DOCS/probe/geraetelauf.md
- blob:862be67f78e89151c7fc21e47de2c7accad8042d  Scripts/probe-vorbedingungen.sh
- blob:d46ee0948e128778141c982689ccbb9b2bd3de31  Tests/release/test-241-probe.sh
- blob:4315c5d3b7b81bfa8eebcdf4eb8c831c815d8338  server/test/probe-fingerabdruck.test.ts
- blob:1a37a698500b87b926e855dd53383b1899f206c2  server/test/probe-inhalt.test.ts
- blob:b3fa2714a1f41c80b42c47cb35bead8741f77a75  server/test/probe/auftraege.ts
- blob:0532e3b531ee30ed7dcc8f225511222e8655e763  server/test/probe/fingerabdruck.ts
- blob:d9fb9ab893d8a1c0258ef1fe26b88235bd63d56a  server/test/probe/inhalt.ts
- fp:859dec4817bc16440c5fc94bd05d656512842ff60eebbd14d29ca7b98f5c09ea  DOCS/probe/auftragsliste.md
- fp:a4c8ef2be27ed6917fbc1388039ca82bc0895165633c50d697c0889bad3580a3  DOCS/probe/geraetelauf.md
- fp:885bc80ffb02a58fe53662a12364a7ae8e962678f4ee7ee56a25f8dfb681dc05  Scripts/probe-vorbedingungen.sh
- fp:2436124edcba04ebaaca93dfa2d1d0c118952eee76264b15c3ccd538c42e3d30  Tests/release/test-241-probe.sh
- fp:ae3316e64ebaf514f918d1721d28bbbaa739699a35cb85dfe9f4f68eff8e0ac2  server/test/probe-fingerabdruck.test.ts
- fp:73f38704177607dbf3bf56f9160336e0cc0287c6776dbdbabfff89c0e0d5ab82  server/test/probe-inhalt.test.ts
- fp:55e14681fb1c50f949361a3b526f09f2264d6f9dacf8f09fa19aac54ceaa56ef  server/test/probe/auftraege.ts
- fp:90fd5aa402ba89dee2e311e5fc5a326f377ff9f3fe909cadafdee93a5a563633  server/test/probe/fingerabdruck.ts
- fp:9c4624f94c3a258150f16ea3c4cff402b3f0fc68dd92405c0e16c0854b7eb2f5  server/test/probe/inhalt.ts
