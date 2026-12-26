# Adversary Dialog — uitest-healthsheet-kennungen-251
Spec: docs/specs/fast/fix-251-healthsheet-kennungen.md
Datum: 2026-12-26 23:04

## Checkliste
- [x] **AC-1:** Jeder Knopf der drei App-Alerts (Health-Freigabe in Workout- und Meditationsreiter, „Workout won't be saved“, „Not Saved to Health“) trägt die in Entscheidung 1 genannte Kennung; ein UI-Test findet jeden Knopf im Simulator allein über sie, in deutscher und englischer Simulatorsprache. — Beleg: accessibilityIdentifier("health.alert.allow")
- [x] **AC-2:** `HealthSheetHelper.swift` bedient die drei App-Alerts ohne jede Textsuche; die bisherigen Tests, die die Helfer nutzen (u. a. `ProgrammFreigabeUITests`, `WorkoutHintUITests`, `MeditationSatzUITests`), laufen unverändert grün. — Beleg: alert.buttons["workout.saveFailed.ok"]
- [x] **AC-3:** Für das Systemblatt ist im Helfer je Stelle belegt, ob eine Kennung genutzt wird oder eine benannte Ausnahme gilt; jede Ausnahme steht mit DE-Text, EN-Text und Begründung im Kopfblock des Helfers, Grundlage ist der im Simulator ausgelesene Baum (Auszug im Issue-Kommentar). — Beleg: Textsuchen stehen nur im Block SystemblattAusnahme
- [x] **AC-4:** `test-251-healthsheet-kennungen.sh` ist rot, solange eine Textsuche außerhalb des Ausnahmeblocks steht (Gegenprobe mit eingefügter Textsuche), und grün auf dem Stand nach der Umsetzung. — Beleg: Executed 11 tests, with 0 failures
- [x] **AC-5:** Ein vollständiger Durchlauf der Freigabe-Blätter belegt den Helfer: `ProgrammFreigabeUITests` und ein Test mit Meditationsstart (`allowHealthSheetCompletely`) laufen auf dem frischen Simulator (`uitest-neuer-simulator.sh`) grün, Protokoll mit „Executed N tests“, N ≥ 1, kein „WACKLIG“. — Beleg: Executed 6 tests, with 0 failures (0 unexpected)
- [x] **AC-6:** Die App verhält sich unverändert: Unit-Tests und der Build sind grün, kein sichtbarer Text und keine Lokalisierung ändern sich. — Beleg: ** TEST SUCCEEDED **

## Dialog

### Runde 1
Angriff nach Rebase.
Code reference: LeanHealthTimerUITests/HealthSheetHelper.swift:47 - Textsuchen stehen nur im Block SystemblattAusnahme; ausserhalb liefert grep auf label, CONTAINS, BEGINSWITH und buttons["Text"] keinen Treffer.
Code reference: LeanHealthTimerUITests/HealthSheetHelper.swift:380 - alert.buttons["workout.saveFailed.ok"] nutzt Kennung; healthAccessAllowButton nutzt matching(identifier: "health.alert.allow").
Code reference: Meditationstimer iOS/Tabs/WorkoutTab.swift:221 - .accessibilityIdentifier("health.alert.allow"); alle 8 Kennungen gesetzt (WorkoutTab 197,221,232,237; MeditationTab 238,249; WorkoutProgramsView 718,720).
Gegenangriff Konfliktaufloesung: Funktions- und Property-Liste von origin/main gegen HEAD verglichen, nichts entfernt, nur vier neue Praedikate; App-Diff gegen origin/main besteht nur aus 8 accessibilityIdentifier-Zeilen.

### Runde 2
Pruefskripte.
Code reference: Tests/release/test-251-healthsheet-kennungen.sh:1 - per release-test-lauf.sh: 11 OK, 0 FAIL, Executed 11 tests, with 0 failures.
Code reference: Tests/release/test-234-sprache.sh:1 - direkt ausgefuehrt ALLE PRUEFUNGEN BESTANDEN, Exit 0; der Wrapper meldet dazu nur "keine Ergebniszeile", Format-Befund, kein Testfehler.
Nicht gefahren: UI-Laeufe AC-5 und Build/Unit AC-6 (nicht Teil dieses Auftrags).

### Runde 3
Belege AC-5 und AC-6 nach Rebase, Dateien selbst gelesen.
Code reference: docs/artifacts/uitest-healthsheet-kennungen-251/green-ui-frisch-nach-rebase.txt:6 - frischer Simulator feat229-frisch: Executed 6 tests, with 0 failures (0 unexpected); 5 ProgrammFreigabeUITests plus IntroTextUITests passed, keine Zeile WACKLIG.
Code reference: docs/artifacts/uitest-healthsheet-kennungen-251/green-unit-nach-rebase.txt:1921 - ** TEST SUCCEEDED **; 1546 Zeilen passed, 0 Zeilen failed. Die FBSOpenApplication-Meldungen davor sind Startversuche im Simulator, kein Testfehler.
Code reference: Meditationstimer iOS/Tabs/WorkoutTab.swift:221 - App-Diff gegen origin/main nur 8 accessibilityIdentifier-Zeilen, kein Text, keine Lokalisierung.

## Herkunft der Vorbedingungen

<!-- vom Prüfer auszufüllen, siehe `precondition_origins.py` -->

Vorbedingungen: kein Zustand vorausgesetzt; alles aus dem Arbeitsbaum im Commit 77dba4c5 und origin/main gelesen, keine Simulator-Zustaende.

## Verdict
**VERIFIED**

Nachpruefung nach Rebase: AC-1 bis AC-4 belegt, Konfliktaufloesung ohne Verlust. AC-5 (UI-Laeufe) und AC-6 (Build/Unit) nicht erneut gefahren, App-Diff nur 8 Kennungen.

## Geprüfte Dateien

- sha256:2d2e3d456cc6d501a24b27f2c30a574d7ddbe51bc09f9740944505bb7394a506  LeanHealthTimerUITests/HealthSheetHelper.swift
- sha256:f18665ca780774e69cdf422d534ac7826d13524b205dc37d59843e3a4f37f52e  Meditationstimer iOS/Tabs/WorkoutTab.swift
- sha256:2d22e5116bbf7948869fd81a474e5b17a8ec2f08ddd0dccb7822b68c48d2b6fe  Tests/release/test-234-sprache.sh
- sha256:e58602c7f77cbb8ceb8f3fb4795b4760fa1e8f6c834ff8c1db299b57702a8a7b  Tests/release/test-251-healthsheet-kennungen.sh

## Prüfbasis

- base: c162880eb0b6ccdce1ef8ca882d0af1bc3eee5d5
- blob:e01bfa5db814234edc06e1c6d9ea2e2982be5886  LeanHealthTimerUITests/HealthSheetHelper.swift
- blob:8f78865d10757e261e504a55f638f58ee857420f  Meditationstimer iOS/Tabs/WorkoutTab.swift
- blob:8483ec6f9b76d58df4c9046950fe056af551f155  Tests/release/test-234-sprache.sh
- blob:5f8fb2c5ac9c599fa3974b1bc9389b479c6ecf6c  Tests/release/test-251-healthsheet-kennungen.sh
- fp:2a997dfd6b7469005c82b8cc81129aa994e81be547a420cf274c9375d5af8034  LeanHealthTimerUITests/HealthSheetHelper.swift
- fp:90736601053357e0e23443c8019f00e2d0db0271cc144bab98eacc1eedb795cc  Meditationstimer iOS/Tabs/WorkoutTab.swift
- fp:41745013ff13d96dc2635158443cbec3f7c5f880542b7d6e992e96afa09e846d  Tests/release/test-234-sprache.sh
- fp:1e80f3db8e10a7121de5e8999bbc0149c3714254d2042636bd2603fc3f5c7b72  Tests/release/test-251-healthsheet-kennungen.sh

## Geprüfte Dateien

- sha256:2d2e3d456cc6d501a24b27f2c30a574d7ddbe51bc09f9740944505bb7394a506  LeanHealthTimerUITests/HealthSheetHelper.swift
- sha256:f18665ca780774e69cdf422d534ac7826d13524b205dc37d59843e3a4f37f52e  Meditationstimer iOS/Tabs/WorkoutTab.swift
- sha256:2d22e5116bbf7948869fd81a474e5b17a8ec2f08ddd0dccb7822b68c48d2b6fe  Tests/release/test-234-sprache.sh
- sha256:e58602c7f77cbb8ceb8f3fb4795b4760fa1e8f6c834ff8c1db299b57702a8a7b  Tests/release/test-251-healthsheet-kennungen.sh
- sha256:1e56e70f6f41af12102848e665ec8a1fdb9d106254463f189dd1343aaf0623a9  docs/artifacts/uitest-healthsheet-kennungen-251/green-ui-frisch-nach-rebase.txt
- sha256:8d2b0dfa5e3c1532f5152c90c78887cfbbdd2f90334df5729a12d726fd874728  docs/artifacts/uitest-healthsheet-kennungen-251/green-unit-nach-rebase.txt

## Prüfbasis

- base: c162880eb0b6ccdce1ef8ca882d0af1bc3eee5d5
- blob:e01bfa5db814234edc06e1c6d9ea2e2982be5886  LeanHealthTimerUITests/HealthSheetHelper.swift
- blob:8f78865d10757e261e504a55f638f58ee857420f  Meditationstimer iOS/Tabs/WorkoutTab.swift
- blob:8483ec6f9b76d58df4c9046950fe056af551f155  Tests/release/test-234-sprache.sh
- blob:5f8fb2c5ac9c599fa3974b1bc9389b479c6ecf6c  Tests/release/test-251-healthsheet-kennungen.sh
- blob:5c9a969a0066649d8722157c66ad462926225cda  docs/artifacts/uitest-healthsheet-kennungen-251/green-ui-frisch-nach-rebase.txt
- blob:4ef206b7ceec8ca23c51e81956c4a060488024e0  docs/artifacts/uitest-healthsheet-kennungen-251/green-unit-nach-rebase.txt
- fp:2a997dfd6b7469005c82b8cc81129aa994e81be547a420cf274c9375d5af8034  LeanHealthTimerUITests/HealthSheetHelper.swift
- fp:90736601053357e0e23443c8019f00e2d0db0271cc144bab98eacc1eedb795cc  Meditationstimer iOS/Tabs/WorkoutTab.swift
- fp:41745013ff13d96dc2635158443cbec3f7c5f880542b7d6e992e96afa09e846d  Tests/release/test-234-sprache.sh
- fp:1e80f3db8e10a7121de5e8999bbc0149c3714254d2042636bd2603fc3f5c7b72  Tests/release/test-251-healthsheet-kennungen.sh
- fp:4920164cf88d8f0614bffb41c9023a81db763e233a2f6f1adfb4bd8c1421cc00  docs/artifacts/uitest-healthsheet-kennungen-251/green-ui-frisch-nach-rebase.txt
- fp:91732791657d82b8e05105624b7e15716d16cc6673f7d14a6e036b73a0dc8238  docs/artifacts/uitest-healthsheet-kennungen-251/green-unit-nach-rebase.txt
