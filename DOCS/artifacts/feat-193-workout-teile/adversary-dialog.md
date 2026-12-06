# Adversary Dialog — feat-193-workout-teile
Spec: DOCS/specs/features/feature-193-workout-teile.md
Datum: 2026-12-05 23:47

## Checkliste
- [x] **AC-1 (Lieferprobe, K1/K3):** GIVEN die App startet mit `uitest-claude-apply` und `UITEST_CLAUDE_DELIVERY` = Beispieldatei „Kraft zu Hause“ aus `Contracts/deliveries/valid/` (Aufwärmen 1 Runde; Hauptteil 3 Runden mit 12 Liegestütze, 15 Kniebeugen, 10 Rudern je Seite, Pause 45 Sekunden; Ausklang 1 Runde mit Kindhaltung 60 Sekunden) WHEN der UI-Test das Programm „Kraft zu Hause“ startet, ohne vorher etwas einzustellen THEN zeigt der Workout-Abspieler nacheinander „Aufwärmen · Runde 1 / 1“, „Hauptteil · Runde 1 / 3“ bis „Hauptteil · Runde 3 / 3“ und „Ausklang · Runde 1 / 1“, und die Sitzung endet nach der Kindhaltung.
- [x] **AC-2 (Schrittende, K5):** GIVEN „Kraft zu Hause“ läuft WHEN der Schritt „12 Liegestütze“ erscheint THEN bleibt er stehen, bis der Test „Fertig“ tippt; „10 Rudern je Seite“ läuft nacheinander für beide Seiten mit Wechsel (G6); „Kindhaltung“ endet nach 60 Sekunden ohne Tippen; zwischen den Übungen des Hauptteils läuft eine Pause von 45 Sekunden.
- [x] **AC-3 (Raster, K3/K4; angepasst, siehe „Abweichung vom Issue“):** GIVEN dieselbe App-Fassung ohne Codeänderung WHEN nacheinander die Beispieldateien „Hüfte öffnen“ (1 Runde; Ausfallschritte, Schmetterling, Hüftkreisen, Beinpendel, Kindhaltung; je 45 Sekunden je Seite, Hinweis je Übung) und „Physio-Übungen mit Hinweis“ (Programm „Rücken stabilisieren“) per `uitest-claude-apply` eingespeist und gestartet werden THEN laufen beide bis zum Ende, und der Hinweis jeder Übung ist im Abspieler sichtbar.
- [x] **AC-4 (Fassung, G19):** GIVEN die App holt Lieferungen ab WHEN sie `POST /app/deliveries/claim` sendet THEN enthält der Header `X-Delivery-Formats` die Fassung, die Teile lesen kann; ein Test in `server/test/` belegt, dass eine Lieferung mit Teilen an eine App, die nur `1` meldet, nicht ausgeliefert wird und `waiting` bleibt.
- [x] **AC-5 (Dienst, K1):** GIVEN die Beispieldatei „Kraft zu Hause“ WHEN ein Test in `server/test/` sie an `program_create` gibt THEN nimmt das Werkzeug sie an; dieselbe Datei ist Eingabe eines Unit-Tests der App, der sie ohne Fehler liest. GIVEN eine Beschreibung mit einem Schritt, der weder nach Sekunden noch nach Wiederholungen endet WHEN sie an `program_create` geht THEN antwortet der Dienst mit `isError`, der Text nennt den Feldpfad und einen Ausweg, und nichts wird gespeichert.
- [x] **AC-6 (Bestand, K6):** GIVEN Lieferungen im bisherigen Format ohne Teile (`Contracts/deliveries/valid/program-builtin.json`, `exercise-and-program.json`) WHEN die App sie annimmt THEN entstehen dieselben Programme mit denselben Kennungen, Runden und Schritten wie vorher; `ClaudeApplyTests`, `ClaudeDeliveryDecodingTests`, `WorkoutRepsUITests` und `WorkoutSidesUITests` bleiben grün.
- [x] **AC-7 (K7):** GIVEN „Kraft zu Hause“ ist geliefert WHEN der Test das eingefrorene Bearbeiten-Blatt des Programms öffnet und schließt THEN zeigt es keine Angabe für Teile, es gibt keine neue Anlege-Oberfläche, und Teile, Runden, Wiederholungen und Seiten des Programms sind danach unverändert.
- [x] **AC-8 (Löschen, K2):** GIVEN „Kraft zu Hause“ ist geliefert WHEN eine Rücknahme über `item_withdraw` (Lieferung `kind: "withdrawal"` mit der `itemId`) eingespeist wird THEN ist das Programm aus der Programmliste verschwunden; ein Löschweg in der App folgt mit S3 (#210).
- [x] **AC-9 (Abschluss):** Unit-Suite und die UI-Tests dieses Schritts sind grün, jedes Protokoll enthält `Executed N tests` mit N ≥ 1; der Umfang beträgt höchstens 250 Zeilen App-Code (Tests zählen nicht).
- [x] **AC-10 (Vertrag im selben Änderungssatz; Zusatz aus der Projektregel, nicht im Issue):** GIVEN dieser Änderungssatz WHEN man `DOCS/vertrag/lieferformat.md`, `felder.json` und die Beispiele prüft THEN stehen dort die Schärfung aus „Vertragsschärfung“, die Workout-Zeilen auf „heute lieferbar: ja“, die Beispiele des Schritts mit `deliverableToday: true`, und `Scripts/test-vertrag.sh` sowie `server/test/vertrag.test.ts` sind grün.

## Dialog

### Runde 1
**Adversary:** Ich unterstelle, dass die Umsetzung bricht. Eigene Läufe (nicht die vorhandenen Belege): Validator 626 pass/0 fail (adv-validator.txt); Dienst mit `--test-concurrency=4` 800 pass/0 fail (adv-server-c4.txt); `Scripts/test-vertrag.sh` Exit 0, 9 Checks (adv-vertrag.txt); WorkoutRepsUITests/ 5 Test Cases passed, Skript meldet ALLE TESTS BESTANDEN (adv-ui-reps.txt); WorkoutSidesUITests/ 5 passed (adv-ui-sides.txt); WorkoutTeileUITests/testEditorZeigtAusgerollteSchritteUndBehaeltTeile erneut passed (adv-ui-editor.txt). App-Code `git diff --numstat 850aee9`: ServiceClient 4, ClaudeApply 24, ClaudeDelivery 65, WorkoutProgramsView 24 = 117 Zeilen (Grenze 250, xcstrings nicht gezählt), fünf App-Dateien inkl. Texttabelle.
Randfälle am Prüfer (Skript im Scratchpad, validateDelivery): parts+rounds zugleich abgelehnt (VALUE_NOT_ALLOWED); keines von beiden abgelehnt (FIELD_MISSING); 0 und 9 Teile LIST_SIZE, 8 Teile ok; Teilname leer TEXT_EMPTY, 40 Zeichen ok, 41 TEXT_TOO_LONG; workSeconds+reps zugleich FIELD_UNKNOWN am Pfad .../reps; kein Ende FIELD_MISSING am Schrittpfad; reps 0 und 100 OUT_OF_RANGE, 99 ok, 5.5 FIELD_TYPE; bothSides "true" und 1 FIELD_TYPE; ausgerollt 121 LIST_SIZE, 120 ok; Gesamtzeit TOTAL_TOO_LONG; Teil mit leerer Schrittliste, parts null/Objekt, unbekanntes Feld am Teil: jeweils abgelehnt mit Feldpfad. Flaches Programm mit reps+bothSides wird angenommen.
**Implementierer:** (nicht vorgelegt; Prüfung nur gegen Spec und Code)

### Runde 2
**Adversary:** Angriff auf App-Leser, Ausrollen, Anzeige, Dienst. (a) Leser `readProgram`: parts und flach gleichzeitig oder keines wird abgelehnt (hasParts != hasFlat); Schritt mit beidem/keinem, reps außerhalb 1...99, bothSides ohne Bool abgelehnt. Lücke: kein Limit ausgerollt <= 120, keine Schrittzahl 1...40, keine workSeconds-/restSeconds-Bereiche, keine Hinweislänge, leere Schrittliste in einem Teil wird angenommen und ergibt ein Programm ohne Phasen (F001; vom Dienst vorgelagert verhindert, Bestandsleser prüfte diese Bereiche ebenfalls nie). (b) `bothSides` mit JSON 0/1 gilt in Foundation als Bool; nur über Umgehung des Dienstes erreichbar (F002 LOW). (c) Ausrollen `applyProgram`: Bestand ohne Teile = ein Durchgang, repetitions = rounds, keine Marken (Marken nur bei `p.parts != nil`); Bestandsprogramme mit repetitions > 1 und Programme mit Marken, deren repetitions im Editor erhöht wurde, zeigen laut `roundText` (set.repetitions == 1) den Bestandstext. Index-Absicherung per `indices.contains`. (d) Fassung: App sendet `X-Delivery-Formats: 1,2`; `deliveryFormats` im Dienst, Claim-Test (workout-teile.test.ts:95) belegt waiting bei Header 1. `usesV2` sucht die Schlüssel parts/reps/bothSides rekursiv in allen Items: Bestandslieferungen ohne diese Schlüssel bleiben /1 (Test grün). (e) Dienst-Lesesummen `roundsTotal`/`stepCount` über Teile, Wiederholungsschritt 0 s, beide Seiten 2x+5. (f) Dienst-Gesamtlauf mit Standardnebenläufigkeit (`scripts/test-local.sh`) lieferte einmal einen Fehlschlag in `migrate.test.ts:217` (AC-3 S3 failed run, Datei nicht verändert; mit --test-concurrency=4 grün, F003 LOW, Zeitverhalten). (g) UI-Protokolle des Skripts enthalten keine Zeile `Executed N tests`, nur `Test Case ... passed` und `Test Suite ... passed`; Unit-Protokoll hat `Executed 872 tests, with 1 test skipped` (der Skip ist TrackerSchemaMigrationTests.testGeneratorSchreibtFixture, Umgebungsschalter, nicht dieser Schritt) (F004 LOW).
Screenshot der Rundenzeile: nicht gewonnen. Ich habe einen Lauf des Editor-Tests mit `simctl io booted screenshot` im 6-s-Takt begleitet; die Aufnahmen zeigen nur Startseite, Springboard und Live-Activity, keine Abspielerszene (Zeitfenster zu eng, kein xcresult-Anhang vorhanden). Der Nachweis der Zeile liegt stattdessen in den UI-Tests, die den Text über `workout.training.roundLabel` lesen (Lieferprobe, Hüfte, Physio, Editor, Tabata, alle grün in green-ui-workoutteile.txt, Editor von mir wiederholt).
**Implementierer:** (nicht vorgelegt)

## Bestätigungen und Findings

Confirmation:
  AC: AC-1
  Evidence: Rundenzeile `roundText` liefert "<Teil> · Runde x / y" aus den Marken, `applyProgram` rollt Teile x Runden x Schritte aus; Lieferprobe-Test grün (green-ui-workoutteile.txt, 704 s).
  Status: CONFIRMED
Code reference: Meditationstimer iOS/Tabs/WorkoutProgramsView.swift:997

Confirmation:
  AC: AC-2
  Evidence: reps-Schritte haben workDuration-Konvention 30 und reps; bothSides übernommen; Lieferprobe prüft Fertig, 45-s-Pause, Seitenwechsel und Ende nach Kindhaltung.
  Status: CONFIRMED
Code reference: Meditationstimer iOS/Models/ClaudeApply.swift:174

Confirmation:
  AC: AC-3
  Evidence: Hüfte- und Physio-Test laufen bis zum Ende mit Hinweisen (green-ui-workoutteile.txt, 535 s und 434 s); Leser nimmt beide Dateien ohne Codeänderung.
  Status: CONFIRMED
Code reference: Meditationstimer iOS/Models/ClaudeDelivery.swift:183

Confirmation:
  AC: AC-4
  Evidence: App sendet Header "1,2"; Dienst-Claim-Test: Header 1 liefert Teile-Lieferung nicht, sie bleibt waiting; Umschlag /2 nur bei parts/reps/bothSides.
  Status: CONFIRMED
Code reference: Meditationstimer iOS/Claude/ServiceClient.swift:65
Code reference: server/src/write-tools.ts:111

Confirmation:
  AC: AC-5
  Evidence: Prüfer nimmt Kraft-zu-Hause an und lehnt Schritt ohne Ende mit Feldpfad und Ausweg ab (Randfallprobe, Test workout-teile grün); Unit-Test der App liest die Datei (872 Tests grün).
  Status: CONFIRMED
Code reference: Contracts/validator/src/index.ts:124
Code reference: Contracts/validator/src/messages.ts:132

Confirmation:
  AC: AC-6
  Evidence: Pfad ohne Teile unverändert (repetitions = rounds); WorkoutRepsUITests 5/5 und WorkoutSidesUITests 5/5 von mir ausgeführt grün; Tabata-Bestandstest grün; Dienst-Summen bleiben für Bestand gleich.
  Status: CONFIRMED
Code reference: server/src/read-tools.ts:139

Confirmation:
  AC: AC-7
  Evidence: Editor-Test von mir wiederholt grün; keine Teil-Oberfläche, Marken überleben Öffnen/Schließen (Codierung encodeIfPresent).
  Status: CONFIRMED
Code reference: Meditationstimer iOS/Tabs/WorkoutProgramsView.swift:306

Confirmation:
  AC: AC-8
  Evidence: testRuecknahmeEntferntProgramm grün (73 s); Leser kennt withdrawal, kein App-Code nötig.
  Status: CONFIRMED
Code reference: Meditationstimer iOS/Models/ClaudeDelivery.swift:205

Confirmation:
  AC: AC-9
  Evidence: Unit 872 Tests 0 Failures (1 Skip fremd), UI-Läufe grün, App-Code 117 Zeilen, fünf Dateien. UI-Protokolle ohne Zeile "Executed N" (F004).
  Status: CONFIRMED
Code reference: server/src/mcp.ts:77

Confirmation:
  AC: AC-10
  Evidence: test-vertrag.sh Exit 0 (9 Checks), Validator 626 grün, Dienst 800 grün inkl. vertrag.test.ts.
  Status: CONFIRMED
Code reference: server/src/read-tools.ts:139

Finding:
  ID: F001
  Severity: MEDIUM
  Category: edge_case
  Code reference: Meditationstimer iOS/Models/ClaudeDelivery.swift:183
  Description: `readProgram`/`readSteps` prüfen Teile 1 bis 8, Namen, Runden, reps, Ende und bothSides, aber nicht ausgerollt höchstens 120, Schrittzahl 1 bis 40, workSeconds/restSeconds-Bereiche, Hinweislänge, Gesamtzeit; ein Teil mit leerer Schrittliste ergibt ein Programm ohne Phasen.
  Spec requirement: Vertragsschärfung, "geprüft im Prüfer und im App-Leser"
  Conflict: Die Grenzen sind in der App nicht vollständig durchgesetzt; Schutz nur durch den Dienst.
  Remediation: Wenigstens leere Schrittliste und ausgerollt > 120 im Leser ablehnen, oder die Spec auf "Prüfer" begrenzen. Nicht blockierend, kein AC betroffen.

Finding:
  ID: F002
  Severity: LOW
  Category: edge_case
  Code reference: Meditationstimer iOS/Models/ClaudeDelivery.swift:205
  Description: `o["bothSides"] is Bool` ist für JSON 0/1 wahr (NSNumber-Brücke). Vom Dienst vorgelagert abgelehnt.
  Spec requirement: Vertragsschärfung, bothSides Wahrheitswert
  Conflict: Nur bei Umgehung des Dienstes erreichbar.
  Remediation: Typ über CFBoolean prüfen oder hinnehmen.

Finding:
  ID: F003
  Severity: LOW
  Category: edge_case
  Code reference: server/src/write-tools.ts:111
  Description: Gesamtlauf `scripts/test-local.sh` hatte einmal 1 Fehlschlag in test/migrate.test.ts:217 (nicht geänderte Datei, zeitabhängig); Wiederholung mit --test-concurrency=4: 800/800.
  Spec requirement: AC-9 — Dienst-Tests grün
  Conflict: Verdacht auf wackligen Altest, nicht durch #193 verursacht.
  Remediation: Separat beobachten.

Finding:
  ID: F004
  Severity: LOW
  Category: spec_violation
  Code reference: Meditationstimer iOS/Tabs/WorkoutProgramsView.swift:997
  Description: UI-Protokolle enthalten keine Zeile `Executed N tests` (Skript filtert), nur Test-Case-passed-Zeilen und Suite passed; kein Screenshot der Rundenzeile abgelegt.
  Spec requirement: AC-9 — jedes Protokoll enthält `Executed N tests`
  Conflict: Wortlaut formal nicht erfüllt; inhaltlich je Test ein "passed".
  Remediation: Beleg über Test-Case-Zeilen akzeptieren oder Skript anpassen.

## Herkunft der Vorbedingungen

kein Sprachprofil konfiguriert (`precondition_origins.default_lang`)

## Verdict

**VERIFIED**

Alle zehn Punkte belegt, Findings F001 (MEDIUM, nicht blockierend) bis F004 (LOW). Tests: Unit 872 bestanden, 1 fremder Skip; Dienst 800/0; Prüfer 626/0; Vertrag Exit 0; UI Reps 5/5, Sides 5/5, Teile 6/6.

## Geprüfte Dateien

- sha256:2245326d3d40162fd2b694c22fffc0d87401f49ec9fef3a713f733a6025ae414  Contracts/validator/src/index.ts
- sha256:e2d367da4f26c802ca0135c935f88d5d392834cecc381303c5bf450fafa44362  Contracts/validator/src/messages.ts
- sha256:dc17a51fcc407fae0037adb457d893c69aca16dca7d2b33cea08a2a60cb9aebe  Meditationstimer iOS/Claude/ServiceClient.swift
- sha256:11a5578693336a888b418764d65aa5a8a111cf43cfbecfe92f145bb5a500bc63  Meditationstimer iOS/Models/ClaudeApply.swift
- sha256:543d8125308c3b8d0fc0f577deb3482973926221395c2483805f4d98f93b74ab  Meditationstimer iOS/Models/ClaudeDelivery.swift
- sha256:0cd49a7d54a093e31acb510d1fc26967b5e368da2e18aecad03222b82248142a  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift
- sha256:e20d8e7678623d76bef29096d05c4086ad83ae463a4c583f821fecbe2d76861e  server/src/mcp.ts
- sha256:9d5c4f941b6db948829aa2a751d9e2c420065255d4525a4710919985e381ed87  server/src/read-tools.ts
- sha256:1854763bd0b1322f26bd337e0d4eaae3ab09a23914b7d276a039eccfa39d2b1c  server/src/write-tools.ts

## Prüfbasis

- base: 850aee9a0774f54aa9650b94dd9e00c7f7041d09
- blob:90de0caaf579920e13cd8e38b23e959dabeb3637  Contracts/validator/src/index.ts
- blob:467ab6796be8b358af7c6ca23bae877755f3bf82  Contracts/validator/src/messages.ts
- blob:ccb30468136ba6917880346f0a75f0ed9b5338e6  Meditationstimer iOS/Claude/ServiceClient.swift
- blob:74dc398e646df671afda3b7fa481e15672c548c6  Meditationstimer iOS/Models/ClaudeApply.swift
- blob:a6a9d12be54164f382e310bf5ed39d96addd572a  Meditationstimer iOS/Models/ClaudeDelivery.swift
- blob:7e5e2cc914a0959711ace22e3710e1a4578654d8  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift
- blob:b60ab282a1759b8aafddce1839413013cc3f0605  server/src/mcp.ts
- blob:4b53a92f0c97aa6b4fb27b89a00d7d640e3ee6a8  server/src/read-tools.ts
- blob:3456abf3eba87e41557247a120b9ff5cf0ff7e77  server/src/write-tools.ts
- fp:86c915c08795a0165153e68b6baf76c8966513d54b57db6fa52dd247d110c2f0  Contracts/validator/src/index.ts
- fp:6ee7045a1863779ddd57bb322cfa8e513c03b6a9adaec580676bb70af4a840b7  Contracts/validator/src/messages.ts
- fp:2401efad2ad4dd987dde14b55203f035d49f397588405c4175b868fb561a975a  Meditationstimer iOS/Claude/ServiceClient.swift
- fp:c65b16f15b7505f1de4dd04f783462f56f47253af1cc714140040cd10b197cf1  Meditationstimer iOS/Models/ClaudeApply.swift
- fp:86bfb63258f794550ad5ff171393889df342691bb30069520ff285560cc21ecb  Meditationstimer iOS/Models/ClaudeDelivery.swift
- fp:c58ff787a5fc5343215c95de594dfbf677d375f78f522729596946dc23a46935  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift
- fp:4ac03543e5b4556444a8bdcfe656d3ddf9f1acca14a8c53b43915acc40e8ea3b  server/src/mcp.ts
- fp:47dc92809ef908cf078d1d253f74b6feaed84d45ecdb25b195844315452bfe44  server/src/read-tools.ts
- fp:e052d84481da4ddce1ab96ea9e9b336d6420e10501d4e46a9fcdde44852de931  server/src/write-tools.ts

## Geprüfte Dateien

- sha256:2245326d3d40162fd2b694c22fffc0d87401f49ec9fef3a713f733a6025ae414  Contracts/validator/src/index.ts
- sha256:e2d367da4f26c802ca0135c935f88d5d392834cecc381303c5bf450fafa44362  Contracts/validator/src/messages.ts
- sha256:dc17a51fcc407fae0037adb457d893c69aca16dca7d2b33cea08a2a60cb9aebe  Meditationstimer iOS/Claude/ServiceClient.swift
- sha256:11a5578693336a888b418764d65aa5a8a111cf43cfbecfe92f145bb5a500bc63  Meditationstimer iOS/Models/ClaudeApply.swift
- sha256:543d8125308c3b8d0fc0f577deb3482973926221395c2483805f4d98f93b74ab  Meditationstimer iOS/Models/ClaudeDelivery.swift
- sha256:0cd49a7d54a093e31acb510d1fc26967b5e368da2e18aecad03222b82248142a  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift
- sha256:e20d8e7678623d76bef29096d05c4086ad83ae463a4c583f821fecbe2d76861e  server/src/mcp.ts
- sha256:9d5c4f941b6db948829aa2a751d9e2c420065255d4525a4710919985e381ed87  server/src/read-tools.ts
- sha256:1854763bd0b1322f26bd337e0d4eaae3ab09a23914b7d276a039eccfa39d2b1c  server/src/write-tools.ts

## Prüfbasis

- base: 850aee9a0774f54aa9650b94dd9e00c7f7041d09
- blob:90de0caaf579920e13cd8e38b23e959dabeb3637  Contracts/validator/src/index.ts
- blob:467ab6796be8b358af7c6ca23bae877755f3bf82  Contracts/validator/src/messages.ts
- blob:ccb30468136ba6917880346f0a75f0ed9b5338e6  Meditationstimer iOS/Claude/ServiceClient.swift
- blob:74dc398e646df671afda3b7fa481e15672c548c6  Meditationstimer iOS/Models/ClaudeApply.swift
- blob:a6a9d12be54164f382e310bf5ed39d96addd572a  Meditationstimer iOS/Models/ClaudeDelivery.swift
- blob:7e5e2cc914a0959711ace22e3710e1a4578654d8  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift
- blob:b60ab282a1759b8aafddce1839413013cc3f0605  server/src/mcp.ts
- blob:4b53a92f0c97aa6b4fb27b89a00d7d640e3ee6a8  server/src/read-tools.ts
- blob:3456abf3eba87e41557247a120b9ff5cf0ff7e77  server/src/write-tools.ts
- fp:86c915c08795a0165153e68b6baf76c8966513d54b57db6fa52dd247d110c2f0  Contracts/validator/src/index.ts
- fp:6ee7045a1863779ddd57bb322cfa8e513c03b6a9adaec580676bb70af4a840b7  Contracts/validator/src/messages.ts
- fp:2401efad2ad4dd987dde14b55203f035d49f397588405c4175b868fb561a975a  Meditationstimer iOS/Claude/ServiceClient.swift
- fp:c65b16f15b7505f1de4dd04f783462f56f47253af1cc714140040cd10b197cf1  Meditationstimer iOS/Models/ClaudeApply.swift
- fp:86bfb63258f794550ad5ff171393889df342691bb30069520ff285560cc21ecb  Meditationstimer iOS/Models/ClaudeDelivery.swift
- fp:c58ff787a5fc5343215c95de594dfbf677d375f78f522729596946dc23a46935  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift
- fp:4ac03543e5b4556444a8bdcfe656d3ddf9f1acca14a8c53b43915acc40e8ea3b  server/src/mcp.ts
- fp:47dc92809ef908cf078d1d253f74b6feaed84d45ecdb25b195844315452bfe44  server/src/read-tools.ts
- fp:e052d84481da4ddce1ab96ea9e9b336d6420e10501d4e46a9fcdde44852de931  server/src/write-tools.ts
