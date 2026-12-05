# Adversary Dialog — feat-215-vertrag
Spec: DOCS/specs/features/feature-215-vertrag-lieferformat.md
Datum: 2026-12-05 18:03

Belege (alle unter DOCS/artifacts/feat-215-vertrag/): adversary-script-run.txt (Skript, Exit 0, 10 Prüfungen), adversary-vertrag-test.txt (vertrag.test.ts 26/26), adversary-gegenproben.txt (sieben eigene Gegenproben), adversary-full-c4.txt, adversary-full-rerun.txt, adversary-full-ohne-vertrag.txt, adversary-paar-lauf.txt (Gesamtsuite).

## Checkliste

- AC-1 PROVEN: sieben `## ` in Reihenfolge (Skript AC-1 ok). Code reference: DOCS/vertrag/lieferformat.md:5
- AC-2 PROVEN: acht Begriffe, Feldnamen laut Spec, keiner doppelt (Skript AC-2 ok, Gegenprobe 2 FAIL wie erwartet). Code reference: DOCS/vertrag/lieferformat.md:15
- AC-3 PROVEN: 17 Bausteine 7/5/5, Werkzeug und Schritt je Zeile (Skript AC-3 ok, Gegenprobe 3). Code reference: DOCS/vertrag/lieferformat.md:34
- AC-4 PROVEN: 13 Dateien, acht Schlüssel, S1 bis S11 je einmal, Meditation 5, Workout 3, Gewohnheiten 5; Inhalte stichprobenartig gegen Spec geprüft (s. Runde 2). Code reference: Contracts/deliveries/vertrag/s4-zazen-25.json:7
- AC-5 PROVEN, mit Einschränkung F001: 26/26 im Vertragstest, Gegenproben P1 bis P7 fangen jede Verfälschung; die Gesamtsuite `npm test` ist mit dieser Datei lokal aber rot (F001). Code reference: server/test/vertrag.test.ts:27
- AC-6 PROVEN: `git diff --name-status cf41220...HEAD` zeigt unter server/test/ nur `A` (vertrag.test.ts); Skript AC-6 ok. Code reference: Scripts/test-vertrag.sh:17
- AC-7 PROVEN: Nachtrag mit sechs Entscheidungen, (a) bis (c), Pfad; „abgelöst“ und „entschieden“ in Z. 81/82 (Zusätze stehen allerdings mitten bzw. am Ende der Zeile, s. F002). Code reference: DOCS/adr/0002-inhaltsmodell-drei-bereiche.md:94
- AC-8 PROVEN: ein Satz, eine Zeile, Pfad und „im selben Änderungssatz“. Code reference: CLAUDE.md:198
- AC-9 PROVEN: Namensliste gegen cf41220 enthält nur A, plus M an server.yml, CLAUDE.md, ADR; kein .swift, nichts unter server/src, Contracts/schema, validator, valid, invalid. Code reference: .github/workflows/server.yml:14
- AC-10 PROVEN: Skript Exit 0 mit KEEP_GOING=1 BASE=origin/main, sieben Gegenproben wie erwartet. Code reference: Scripts/test-vertrag.sh:18
- felder.json PROVEN: 60 Einträge, formatVersion 2, Rückbezug und Namenspflicht im Test; Gegenprobe P3 (Name entfernt) rot. Code reference: DOCS/vertrag/felder.json:16
- server.yml PROVEN: beide paths-Listen je zwei neue Zeilen (Diff gelesen). Code reference: .github/workflows/server.yml:26

## Dialog

### Runde 1
**Adversary:** Behauptung: Alles ist grün. (1) Skript und Test selbst laufen lassen, nicht dem Beleg trauen. (2) Basisvergleich: nur Hinzufügungen? (3) Gesamtsuite im Dienst wirklich grün, wie behauptet bei Concurrency 4? (4) Stimmen die Beispielinhalte mit der Spec (S4 Glocke alle 5 Min, S5 acht Stationen, S3 sieben Impulse, S11 newFields)?
**Implementierer:** (belegt durch mich)
- `KEEP_GOING=1 BASE=origin/main Scripts/test-vertrag.sh` ergibt Exit 0, „Checks: 10 passed“, Gegenproben 1 bis 7 wie in der Spec (adversary-script-run.txt).
- `git diff --name-status cf41220...HEAD`: nur A, ausser M an .github/workflows/server.yml, CLAUDE.md, DOCS/adr/0002-… Keine Datei unter server/src, server/test (ausser neu), Contracts/schema|validator|valid|invalid, kein Swift.
- Vertragstest gegen Wegwerf-Postgres: 26 tests, 26 pass, 0 fail, 0 skipped; Typecheck sauber (adversary-vertrag-test.txt).
- Inhalte: S4 zwei Stille-Abschnitte 1500 s mit bell {atStart, everyMinutes 5} und 120 s Ausklang, endGong true. S5 acht Stationen in Spec-Reihenfolge, je 90 s, je ein Satz, nur der erste mit bell {atStart, soft}, endGong false. S3 sieben Impulse, Anlässe in Spec-Reihenfolge, startDate "+1". S11 input identisch zu S2 ausser why, newFields [sections, display]. S1: Teile 1/3/1 Runden mit 2/3/1 Schritten. S7 3/4/7 Tage, S8 7/7/14 Tage mit 2/5/10 Minuten, S9 und S6 wie Spec, S10 target {meditation, claude.zazen-25}.
- Gesamtsuite `npm test -- --test-concurrency=4` (mein eigener Lauf, adversary-full-c4.txt): 778 tests, 777 pass, **1 fail**: migrate.test.ts:208 „AC-3: after a failed run the lock is free …“ (lockIsFree false nach 5 s, Z. 217). Wiederholung c=4 und c=2: gleiches Ergebnis (adversary-full-rerun.txt). Das widerspricht dem Hinweis „nur bei voller Parallelität“ und dem Beleg test-run-c4-output.txt (778/778).

### Runde 2
**Adversary:** Ist der Fehler Vorbestand oder von der neuen Datei verursacht? Und halten Test und Skript Gegenproben aus?
**Implementierer:** (belegt durch mich)
- Suite OHNE vertrag.test.ts, c=4, zweimal: 752 tests, 752 pass, 0 fail (adversary-full-ohne-vertrag.txt). MIT der Datei: 3 von 3 eigenen Läufen rot (c=4, c=4, c=2), 1 von 1 Lauf des Implementierers grün. migrate.test.ts allein: 14/14. Paarlauf vertrag+migrate und mcp-challenge+migrate bei c=2: grün (adversary-paar-lauf.txt). Die Korrelation ist stark, der Mechanismus nicht bewiesen (vermutet: zusätzliche migrate-Aufrufe halten die globale Advisory-Lock-ID MIGRATE_LOCK_ID, die lockIsFree 5 s lang abfragt).
- Gegenproben im Scratchpad-Kopie (Test liest relativ zu import.meta.dirname, daher ganze Kopie): P1 s3 deliverableToday true->false: 2 Tests rot. P2 s4 false->true: Annahme-Test rot. P3 `everyMinutes` aus felder.json: Feldnamen-Test rot. P4 unbekanntes Feld `foo` im input von s7: Annahme- und Feldnamen-Test rot. P5 echtes Datum statt "+1": Startdatum-Test und Annahme rot. P6 `reps` in newFields von s1: Ablehnungs-Test rot. P7 Typfehler (`rounds: "x"`): Test „nur bekannte neue Felder“ rot. Alle sieben gefangen (adversary-gegenproben.txt).
- Skript: sieben Spec-Gegenproben laufen im Skript selbst (adversary-script-run.txt, G1 bis G7); BASE=gibt-es-nicht gibt FAIL mit Grund für AC-6 und AC-9, kein stilles Grün.
- Kleinigkeiten: CLAUDE.md-Satz steht als eigene Zeile direkt unter dem Absatz (ohne Leerzeile, rendert als derselbe Absatz); ADR-Zusatz „(abgelöst durch den Nachtrag 2026-12)“ steht vor „Annahme A-2“, mitten in der Zeile.

## Findings

Finding:
  ID: F001
  Severity: HIGH
  Category: regression
  Code reference: server/test/vertrag.test.ts:27
  Description: Die neue Testdatei migriert je Testfall ein frisches Schema (migrated, Z. 126 bis 128). In der Gesamtsuite `npm test -- --test-concurrency=4` und `=2` scheitert mit der Datei reproduzierbar server/test/migrate.test.ts:208 (lockIsFree, Z. 217, 5,2 s); ohne die Datei 752/752 grün bei c=4 (zwei Läufe). Belege: adversary-full-c4.txt, adversary-full-rerun.txt, adversary-full-ohne-vertrag.txt.
  Spec requirement: Definition of Done / AC-5 — `npm test` grün; „Bestehende Tests des Dienstes unverändert grün“
  Conflict: Der Hinweis, der Fehler trete nur bei 15 Kernen auf, trifft nicht zu; mit der neuen Datei ist die Suite schon bei c=2 rot, die CI (server.yml:58, `npm test`) kann damit rot werden. Der grüne c4-Beleg im Repo ist ein Einzelergebnis.
  Remediation: Ursache klären (Advisory-Lock-Kollision) und beheben, z. B. in vertrag.test.ts nur einmal migrieren oder nicht-lockende Schemaquelle nutzen, oder den Test in einem lockfreien Weg aufbauen; danach `npm test` mehrfach bei c=1,2,4 und Standard wiederholen und Belege erneuern. Vorhandene Tests nicht ändern.

Finding:
  ID: F002
  Severity: LOW
  Category: anti_pattern
  Code reference: DOCS/adr/0002-inhaltsmodell-drei-bereiche.md:81
  Description: Der Zusatz „(abgelöst durch den Nachtrag 2026-12)“ steht mitten in der Zeile vor „Annahme A-2“, sodass er sich lesbar auf A-2 statt auf den Werkzeugzuschnitt beziehen kann.
  Spec requirement: AC-7 — Satz zum Werkzeugzuschnitt als abgelöst markiert
  Conflict: Das Skript prüft nur das Wort in der Zeile; sinngemäß missverständlich, aber nicht falsch.
  Remediation: Zusatz direkt hinter „entschieden“ des Werkzeugzuschnitt-Satzes setzen, vor „Annahme A-2“ mit Punkt.

Confirmations (je Pflichtdatei):
Code reference: Scripts/test-vertrag.sh:17
Code reference: DOCS/vertrag/lieferformat.md:5
Code reference: DOCS/vertrag/felder.json:16
Code reference: server/test/vertrag.test.ts:27
Code reference: .github/workflows/server.yml:14
Code reference: CLAUDE.md:198
Code reference: DOCS/adr/0002-inhaltsmodell-drei-bereiche.md:94
Code reference: Contracts/deliveries/vertrag/s4-zazen-25.json:7
Code reference: Contracts/deliveries/vertrag/s1-kraft-zu-hause.json:1
Code reference: Contracts/deliveries/vertrag/s2-wim-hof-runden.json:1
Code reference: Contracts/deliveries/vertrag/s3-handy-beim-essen-weg.json:1
Code reference: Contracts/deliveries/vertrag/s5-koerperreise-am-abend.json:1
Code reference: Contracts/deliveries/vertrag/s6-schlaf-check.json:1
Code reference: Contracts/deliveries/vertrag/s7-dehnen-einfuehren.json:1
Code reference: Contracts/deliveries/vertrag/s8-meditation-einueben.json:1
Code reference: Contracts/deliveries/vertrag/s9-kraft-dreimal-die-woche.json:1
Code reference: Contracts/deliveries/vertrag/s10-zazen-25-erinnerung.json:1
Code reference: Contracts/deliveries/vertrag/s11-wim-hof-sperrbildschirm.json:1
Code reference: Contracts/deliveries/vertrag/zusatz-s1-huefte-oeffnen.json:1
Code reference: Contracts/deliveries/vertrag/zusatz-s1-tabata-klassisch.json:1

## Herkunft der Vorbedingungen

kein Sprachprofil konfiguriert (`precondition_origins.default_lang`). Der Schritt schreibt in keinem Produktionscode Felder (nur Dokumente, Daten, Test, Skript); keine verdächtigen Zeilen.

## Verdict

**BROKEN**

Alle zehn Akzeptanzkriterien und alle Gegenproben halten (Skript 10/10, Vertragstest 26/26, sieben eigene Gegenproben gefangen). Gebrochen ist die Definition of Done: Mit `server/test/vertrag.test.ts` ist die Gesamtsuite des Dienstes bei Concurrency 2 und 4 reproduzierbar rot (migrate.test.ts:208), ohne die Datei grün (F001, HIGH). F002 ist LOW.

## Geprüfte Dateien

- sha256:6dde5efb9cf035dc616f4bcaeb08478a0343b80a0a318301359a6bf33192cfd2  .github/workflows/server.yml
- sha256:a85108dae124ab3f96a314355498c471c1d47b365ff71d77846318985c603683  CLAUDE.md
- sha256:15f7beb9b6e6bcc20466166c6d0a0a3e18ab17ad4e5800a5eb2cf21b2c6173cf  Contracts/deliveries/vertrag/s1-kraft-zu-hause.json
- sha256:d3527e2fbd2e04bf24c6b7e365d566a4e15ea6f3c361abe7cc172652a62cc943  Contracts/deliveries/vertrag/s10-zazen-25-erinnerung.json
- sha256:b6454c363d03d0814c3dd3ba760bac715a5b69b4385d3b29e62e3564df21ca81  Contracts/deliveries/vertrag/s11-wim-hof-sperrbildschirm.json
- sha256:8e79d1d80c04f38c78cad66a80804d945477e9735554100dcbfda2a07924dbb4  Contracts/deliveries/vertrag/s2-wim-hof-runden.json
- sha256:1dea2eb25f06fd74aad1865d24fa88994d5bc8b4d79193d32ac77c74837f884e  Contracts/deliveries/vertrag/s3-handy-beim-essen-weg.json
- sha256:6a3705fffdbfb5c81075ef679ae8e7e72e8b6d9a8b4049627cdd6e54485ef306  Contracts/deliveries/vertrag/s4-zazen-25.json
- sha256:957335314a468881017c9577fddf434016189d138d93a15e86527225d9344765  Contracts/deliveries/vertrag/s5-koerperreise-am-abend.json
- sha256:b1b0bd0a6930a64419080d7cf4dd2e6d8477f82adabe4f9ad1ab7f11793fd002  Contracts/deliveries/vertrag/s6-schlaf-check.json
- sha256:ba94a0710fd4667071071cf1f88b4dd4d487e36d2d077589757c52b10c461e84  Contracts/deliveries/vertrag/s7-dehnen-einfuehren.json
- sha256:62b856b338204924710ed18baacda486527a4517f862473d62e88a657d5d4b48  Contracts/deliveries/vertrag/s8-meditation-einueben.json
- sha256:23c8e078899c651c6a9de01595085e592c5b6ad5c271f6512d5224a0ba2147bd  Contracts/deliveries/vertrag/s9-kraft-dreimal-die-woche.json
- sha256:66db21c280010d9d2ab69b7c769f0e897389d08ffe925e1f3943614b0ffe73bd  Contracts/deliveries/vertrag/zusatz-s1-huefte-oeffnen.json
- sha256:4c17ec5a467fc420ce9fd64b4082935faf29dc241bef2e15fafeb2df4bb3616f  Contracts/deliveries/vertrag/zusatz-s1-tabata-klassisch.json
- sha256:92fd593e4b0da327a4ceea6daeeddce4bbfc472e05acd1db6ffb4f0ddcf86e5b  DOCS/adr/0002-inhaltsmodell-drei-bereiche.md
- sha256:d783424e2bfb2a63e17be5e138a8fd15f9c7abf41eeba0228f661f7ac75a7de6  DOCS/vertrag/felder.json
- sha256:e4fc7f8c6331ae50ef5f6d3cff5aa73999c4c3b473b7c283e134efe1a615a1ff  DOCS/vertrag/lieferformat.md
- sha256:c8f05bbc0b0cb88d541e53cf53f0cf00d175e5437565060bc9447428b724bdc7  Scripts/test-vertrag.sh
- sha256:58e83f0fbb21821d7aed206eff97c443a4cc5af6eecf2228de2f318c376f9939  server/test/vertrag.test.ts

## Prüfbasis

- base: cf412202e9125425dcc3383a63c6590054b22e03
- blob:b953562f9b7161fc5d9f89d04115d96e228c866e  .github/workflows/server.yml
- blob:0a842d2d0586d190400e3e26fe6df06b93d65cc5  CLAUDE.md
- blob:2e3ce3492e3e4f3ff939cca1722bf8b744e065cf  Contracts/deliveries/vertrag/s1-kraft-zu-hause.json
- blob:0a85f1cea5b46588753b8abccd62abb441e3a0a3  Contracts/deliveries/vertrag/s10-zazen-25-erinnerung.json
- blob:407a8410bf1a10f77f05c3cd15a38478751249ac  Contracts/deliveries/vertrag/s11-wim-hof-sperrbildschirm.json
- blob:e6cd979acfe74332f61d8ee11d52abe9d96ee1f5  Contracts/deliveries/vertrag/s2-wim-hof-runden.json
- blob:a8afdef462721b28727d092612d5c76905adf3d1  Contracts/deliveries/vertrag/s3-handy-beim-essen-weg.json
- blob:e27d24ec1aa95e99b4398ac449a0f3462c4d6c07  Contracts/deliveries/vertrag/s4-zazen-25.json
- blob:6578522ac853f4312a994d16bc01502909c0b04c  Contracts/deliveries/vertrag/s5-koerperreise-am-abend.json
- blob:fe10a018a4c4c10e583487492116047d9fccedee  Contracts/deliveries/vertrag/s6-schlaf-check.json
- blob:532b72ce2d90f1fe89336f57750403645c194694  Contracts/deliveries/vertrag/s7-dehnen-einfuehren.json
- blob:75f1e7e61665e6e3317aabf08d64d2e6c161ec3f  Contracts/deliveries/vertrag/s8-meditation-einueben.json
- blob:abb2b56d702395bd4c3e2eaaa3f21d5e95c3cbaf  Contracts/deliveries/vertrag/s9-kraft-dreimal-die-woche.json
- blob:3ac3c1a86c3788b6af869229459f86a95e7a0e86  Contracts/deliveries/vertrag/zusatz-s1-huefte-oeffnen.json
- blob:c74fce168d207e66bf8939652c89d65319795535  Contracts/deliveries/vertrag/zusatz-s1-tabata-klassisch.json
- blob:4b91c43951ef1bfbe3db39919facef6f8bbe0a57  DOCS/adr/0002-inhaltsmodell-drei-bereiche.md
- blob:b99f8e1de8536d4c2a437659aba92bff03709059  DOCS/vertrag/felder.json
- blob:2a66aa21c3937b91c4da108516756a2bbee02492  DOCS/vertrag/lieferformat.md
- blob:ec3400eaf6d64d1a4f47f3eba6ec4afe352a7d49  Scripts/test-vertrag.sh
- blob:23ffd7b6b92a7333c9907e97024cc3b0165291d3  server/test/vertrag.test.ts
- fp:9bdfea4add9619d274e6023562ce76085782e7f90668915de3aaaca86da6cc38  .github/workflows/server.yml
- fp:57f0a5825ba16d846525e652698b676de1068dd2181017e07c3f1f20b0c284a9  CLAUDE.md
- fp:baa34fc06074f261b52b577aba0f1e92ef273e46c0397cdec3b8d26c6c84eba5  Contracts/deliveries/vertrag/s1-kraft-zu-hause.json
- fp:7aad7f32bcee166890b5aacbbf133b027b237c1181bc24c32d3b2d0977ed057b  Contracts/deliveries/vertrag/s10-zazen-25-erinnerung.json
- fp:ad5c71c5db02f3e28d6bd66b4fbd08b3cb6c5fb816580dd24c4dc7782019c6a2  Contracts/deliveries/vertrag/s11-wim-hof-sperrbildschirm.json
- fp:6a2aa34e8a400af7bc54dba928b253cf7bf3a3bd3d314b6c4cc44870b103949a  Contracts/deliveries/vertrag/s2-wim-hof-runden.json
- fp:9591aa52816973c04a95b0e1b9fd0368c5c6b9ec904d9dbe0d4706f3616381a9  Contracts/deliveries/vertrag/s3-handy-beim-essen-weg.json
- fp:45380c4b48e016227aa3704f6a1d995e94572ac7921aec37cecd8e3d710532b2  Contracts/deliveries/vertrag/s4-zazen-25.json
- fp:eb2e11292fae64195f4d7047941b74e945fcdbbe583f5a18a7059563b2a2d674  Contracts/deliveries/vertrag/s5-koerperreise-am-abend.json
- fp:9e1bb7daa1986b8054fbbbd42b9c8ce0827a729f1d3fad540df3e5c570b12d86  Contracts/deliveries/vertrag/s6-schlaf-check.json
- fp:18c2277ab41a125e2907dff3aa0f744b0d7ca7c4864d9d7456691a635d451c9c  Contracts/deliveries/vertrag/s7-dehnen-einfuehren.json
- fp:45165c08e78d8472cff0ff680e1454a99eb9771a832a6dde1c91fc04f094ab8d  Contracts/deliveries/vertrag/s8-meditation-einueben.json
- fp:0b0b93355595f5d4e96b8426bb300b1557ef4f8941dc2c2aab0691c3266af418  Contracts/deliveries/vertrag/s9-kraft-dreimal-die-woche.json
- fp:48dc62584fd76a64a7d4ddc563c4c1ccf7dbdf60c405e1782c71c286b59a2f8a  Contracts/deliveries/vertrag/zusatz-s1-huefte-oeffnen.json
- fp:daa1526ab2ec71c409890f2c204b275b0a8a73e78af68f963ac080d7105493f7  Contracts/deliveries/vertrag/zusatz-s1-tabata-klassisch.json
- fp:1eea2d76a512c1aecc29424110a9b36447acd9ca2245da7a6d13192175705b60  DOCS/adr/0002-inhaltsmodell-drei-bereiche.md
- fp:2271d47afdc35fdb3c5b3547b860b58cd862c8d86815bcde8697b2037f1dbd05  DOCS/vertrag/felder.json
- fp:7469a591475ac66fc08130d2f6251012ea76ebf64ea2679bde45627f02d2052e  DOCS/vertrag/lieferformat.md
- fp:bb6207e575a91ca155bdc272f14e6bf222d9125a5244b1d90cae515825ec3e70  Scripts/test-vertrag.sh
- fp:dc47e05e6f4da3f486e91633a8a98657c0ad655191f1b564fa220f33579390e2  server/test/vertrag.test.ts
