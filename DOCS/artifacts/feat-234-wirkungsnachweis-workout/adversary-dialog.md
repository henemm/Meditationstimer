# Adversary Dialog — feat-234-wirkungsnachweis-workout
Spec: DOCS/specs/fast/feat-234-wirkungsnachweis-workout.md
Datum: 2026-12-08

## Checkliste

- AC-1 Wirkungstabellen (Programm und Übung): jede Angabe hat benannten Test oder begründeten Beleg
- AC-2 Lieferprobe: Paare mit delivery aus dem Dienst, UI-Tests nur über ChainDelivery
- AC-3 D9: test-234-sprache.sh grün, Wortlaut-Tests verlegt, Prüfinhalt nicht abgeschwächt (D7)
- AC-4 nameEn-Fehler behoben (Unit zuerst rot), Fallback name, Info-Blatt nutzt displayName
- AC-5 Kennungen ohne sichtbare Änderung, App-Code ≤ 250 Zeilen und ≤ 5 Dateien
- AC-6 Tabu-Dateien unverändert, S10-Dateien nur additiv
- AC-7 Belege: Unit 0 Fehler, UI-Klassen grün, testHinweisWirktImTraining reihenfolgeunabhängig

## Dialog

### Runde 1
**Adversary:** Angriff auf Vollständigkeit und Grenzen.

- App-Code gegen merge-base origin/main: 5 Dateien (`git diff --numstat`: 10+1, 19+2, 2, 2, 2) = 40 Zeilen. Grenze eingehalten.
- Tabu-Dateien: `git diff --name-only` gefiltert auf ChainDelivery, kette.ts, kette-geruest, ChallengeTodayCard, TrackerRow, HealthSheetHelper, LoeschenRueckfrage, ReminderListUITests, s10-*.json, deliveries/valid, server/src: keine Treffer.
- vertrag.test.ts / test-vertrag.sh / s10-stock.ts: nur additiv (Werkzeugliste um `exercise_define`; neue Funktionen `pairExercises`, `pairExerciseContext`; eine Zeile in vertrag.test.ts ersetzt durch Kontext-Aufruf, bisheriger Fall `undefined`/`after` bleibt gleich). `Scripts/test-vertrag.sh` lokal ausgeführt: 8 Checks bestanden.
- `Tests/release/test-234-sprache.sh` lokal ausgeführt: ALLE PRÜFUNGEN BESTANDEN, alle elf Dateien sprachfrei, fünf Atem-Ausnahmen namentlich und existierend. Regeln a, b, c im awk-Block (Zeilen mit `-Apple…`, `label ==/CONTAINS/BEGINSWITH/MATCHES/ENDSWITH/LIKE`, `buttons[…]` usw. mit Literal ohne Punkt) implementiert; Hilfsfunktionen sind nie ausgenommen.
- Paare: alle sechs Workout-Dateien tragen `delivery`; Varianten Tabata 10, Kraft 2, Physio 1, Hüfte 0, Wandengel 6, Programm-eigene-Übung 6; Update und Withdraw für Tabata und Wandengel.
- Wirkungstabelle Programm: name (Bestand), symbol, description, hint, exerciseId, rounds/workSeconds/restSeconds (Unit), parts, reps, bothSides jeweils mit benanntem Test in KetteWorkoutUITests bzw. KetteWorkoutTests; ältere-App-Fassung in kette-workout.test.ts (testNurPartsHebtAufFassung2 usw.).
- Wirkungstabelle Übung: name (`testEigeneUebungLaeuftImProgramm`), nameEn (Unit `testNameEnWirktBeiEnglischerSprache`), category, effect, instructions, notes (je ein UI-Test), Neustart, Änderung, Rücknahme. `package`: kein UI-Test, Beleg über die Abwesenheit des Paketnamens (`assertInfoSheet`, ClaudeKennzeichenUITests) und Rücknahme je Paket. Grenzen: Bestand mcp-write.test.ts (`exercise_define` in WRITE_TOOLS).

Befunde der Runde 1:

Finding:
  ID: F001
  Severity: LOW
  Category: edge_case
  Code reference: LeanHealthTimerUITests/ClaudeKennzeichenUITests.swift:340
  Description: Die Zusicherung „Fallback 'Übungsinformationen nicht verfügbar' darf nicht erscheinen" wurde gestrichen und durch einen Kommentar ersetzt. Die Ersatzprüfung (Wirkung und Anleitung über Kennungen vorhanden, direkt davor) deckt den Fall äquivalent ab, weil der Fallback beide ersetzt.
  Spec requirement: Abschnitt 8 / D7 — Prüfinhalt nicht abgeschwächt
  Conflict: Formal eine entfernte Zusicherung; inhaltlich gedeckt.
  Remediation: Optional `XCTAssertFalse(element("exerciseDetail.fallback").exists)` ergänzen, falls eine Kennung existiert. Kein Blocker.

Finding:
  ID: F002
  Severity: LOW
  Category: edge_case
  Code reference: LeanHealthTimerUITests/ClaudeUebungsauswahlUITests.swift:311
  Description: Die drei UI-Zusicherungen „angezeigte Auswahl enthält nicht 'von Claude'" sind entfernt. Ersatz: Abwesenheit der Herkunfts-Kennungen (`assertNoClaudeHint`) und Unit-Test `WorkoutSpracheTests.testKeinHerkunftshinweisImWortlaut` (kein String mit „von/from Claude" in beiden Übersetzungsdateien). Ein zusammengesetzter Text zur Laufzeit würde nicht mehr erkannt. Der Quelltext der App baut keinen solchen Text (Abschnitt 8 und 11 der Spec sehen genau diese Verlegung vor).
  Spec requirement: Abschnitt 11, „Abwesenheit eines Hinweises von Claude über Abwesenheit der Kennungen; Wortlaut je Sprache auf Unit-Ebene"
  Conflict: Schwächer als vorher, aber spezifikationsgemäß.
  Remediation: Optional `XCTAssertEqual(shown, names.exercise)` statt `contains`.

### Runde 2
**Adversary:** Angriff auf Beleglage, Regression und Sprachweg.

- Rot-Beleg nameEn: `unit-kette-workout-rot.txt` zeigt `testNameEnWirktBeiEnglischerSprache` fehlschlagend („Wandengel" ≠ „Wall Angel"), Suite 7 Tests, 1 Fehler; `unit-kette-workout-gruen.txt`: 7 Tests, 0 Fehler. Fix in `ExerciseDatabase.displayName`: Fallback auf `name`, wenn `nameEn` fehlt oder leer.
- Info-Blatt-Schrittzeile nutzt `displayName` (WorkoutProgramsView.swift:1696) mit Kennung `…exerciseName.<i>`; UI-Test `testLieferungZeigtSchrittzeile` bzw. Schrittzeile in ClaudeKennzeichenUITests prüft `names.exercise`.
- Unit-Gesamtlauf `unit-sprache.txt` und `test-run-output.txt`: `Executed 1149 tests, with 1 test skipped and 0 failures`; der eine Skip ist `TrackerSchemaMigrationTests.testGeneratorSchreibtFixture` (Generator, TRACKER_FIXTURE_GENERATE nicht gesetzt), kein Workout-Bezug.
- Dienst-Lauf `server-nach-rebase.txt`: 1090 Tests, 1089 bestanden, 0 fehlgeschlagen, 1 übersprungen (der bekannte `valid/exercise-update-same-name.json`-Fall laut Spec Abschnitt 9, durch Update des Übungs-Paars belegt).
- UI-Belege: je Klasse `ui-sprache-*.txt` mit „ALLE TESTS BESTANDEN"; alle Läufe zeigen „VERSUCH 1/2" ohne zweiten Versuch (kein verdecktes Wiederholen). `ui-sprache-KetteWorkoutUITests.txt` (05:13) hatte genau einen Fehlschlag, `testHinweisWirktImTraining` (Start nach „verweigert"-Zustand zu spät). Behoben in 2bbbcac (Wartezeit eine Runde plus 15 s, Zeile 266–280); danach `ui-nachb-2…` und `ui-nachb-3…` (nach letzter Änderung der Datei um 06:07) grün, auch nach ProgrammFreigabeUITests (Reihenfolgeprobe) und einzeln. Die Gesamtklasse wurde nach dem Fix nicht noch einmal komplett gefahren; die übrigen 19 Tests liefen im 05:13-Lauf grün, die Datei wurde seitdem nur im Hinweis-Test geändert.
- Eigene Hinweisfenster: HealthSheetHelper (unverändert, Tabu) erkennt `app.healthAccessAlert`/`workoutNotSavedAlert` zweisprachig und bedient per Knopfposition. Das genügt Abschnitt 8 („über Fenster und Position des Knopfs, nicht über den Wortlaut"). Nachweis: ProgrammFreigabeUITests und ui-nachb-1-freigabe grün, ohne `-Apple…`.
- Verlegte Tests auf Unit-Ebene vorhanden (`WorkoutSpracheTests`: Hinweisfeld de/en, Auswahl ohne englische Namen, gelieferte Übung englisch, kein Herkunftshinweis, Empfohlene Anwendung, beide Seiten, Rundenzeile) und prüfen denselben Gegenstand. Abgeschwächt, aber gemäß Abschnitt 11 zulässig: WorkoutSidesUITests (Seite „Rechte"/„Linke" jetzt als Wechsel des Textes statt Wortlaut; „45s je Seite" als Präfix „45s " plus Änderung der Zeile), Wortlaut in `testBeideSeitenWortlautJeSprache`.
- Regression: `displayName` ersetzt in der Info-Blatt-Schrittzeile `LocalizedStringKey(phase.name)`. Builtin-Namen werden über die Katalog-ID lokalisiert (die ID wird beim Dekodieren aus dem Namen abgeleitet), eigene und gelieferte Namen waren vorher ohnehin nicht übersetzbar.

Finding:
  ID: F003
  Severity: LOW
  Category: anti_pattern
  Code reference: Meditationstimer iOS/Services/ExerciseDatabase.swift:757
  Description: Für `claude.*`-Übungen liest `displayName` bei englischer Sprache jedes Mal den gesamten Claude-Zustand aus UserDefaults (`ClaudeStore.readState`) und dekodiert ihn. Aufruf aus dem Training (WorkoutProgramsView.swift:1220) liegt in einem View-Körper, der mit dem Sekundentakt neu berechnet wird.
  Spec requirement: Abschnitt 11 — nameEn wirkt, Fallback name, Grenze App-Code
  Conflict: Korrektheit gegeben; mögliche unnötige Arbeit pro Aktualisierung nur bei englischer Sprache und gelieferter Übung.
  Remediation: Name beim Start der Phase einmal auflösen (Nebenbefund, kein Blocker).

Finding:
  ID: F004
  Severity: LOW
  Category: edge_case
  Code reference: Meditationstimer iOS/Tabs/WorkoutProgramsView.swift:1696
  Description: Die Schrittzeile im Info-Blatt zeigt den Namen jetzt `verbatim`; ein Name ohne Katalog-ID (own.*) wird nicht mehr über Übersetzungsschlüssel aufgelöst. Bisher gab es dafür keine Schlüssel, daher keine sichtbare Änderung.
  Spec requirement: Abschnitt „Was darf sich nicht ändern" — nur Kennungen und Anzeige von nameEn
  Conflict: Theoretische Abweichung bei einem eigenen Namen, der zufällig einem Übersetzungsschlüssel entspricht.
  Remediation: Keine nötig.

Weitere Code-Belege (Dateien der Abschnitt-8-Kennungen):

Code reference: Meditationstimer iOS/Services/ExerciseDatabase.swift:757
Code reference: Meditationstimer iOS/Tabs/WorkoutProgramsView.swift:1226
Code reference: Meditationstimer iOS/Tabs/WorkoutProgramsView.swift:1696
Code reference: Meditationstimer iOS/Tabs/WorkoutTab.swift:389
Code reference: Meditationstimer iOS/Views/CountdownOverlayView.swift:63
Code reference: Meditationstimer iOS/Views/ExerciseDetailSheet.swift:36
Code reference: Meditationstimer iOS/Views/ExerciseDetailSheet.swift:87

### Confirmations

Confirmation:
  AC: AC-1
  Code reference: LeanHealthTimerUITests/KetteWorkoutUITests.swift:503
  Evidence: Je Angabe ein benannter Test (UI KetteWorkoutUITests, Unit KetteWorkoutTests, Dienst kette-workout.test.ts); package und Grenzen per Beleg.
  Status: CONFIRMED

Confirmation:
  AC: AC-2
  Code reference: Tests/release/test-234-sprache.sh:1
  Evidence: Paare tragen delivery; KetteWorkoutUITests speist über ChainDelivery; vertrag-nach-rebase.txt und lokaler Lauf von Scripts/test-vertrag.sh grün.
  Status: CONFIRMED

Confirmation:
  AC: AC-3
  Code reference: LeanHealthTimerTests/WorkoutSpracheTests.swift:132
  Evidence: Skript lokal grün; verlegte Wortlaut-Tests vorhanden; zwei LOW-Lockerungen (F001, F002) sind spezifikationsgemäß ersetzt.
  Status: CONFIRMED

Confirmation:
  AC: AC-4
  Code reference: LeanHealthTimerTests/KetteWorkoutTests.swift:213
  Evidence: Rot (unit-kette-workout-rot.txt) dann grün (unit-kette-workout-gruen.txt); Fallback name im Code.
  Status: CONFIRMED

Confirmation:
  AC: AC-5
  Code reference: Meditationstimer iOS/Tabs/WorkoutTab.swift:389
  Evidence: Nur `.accessibilityIdentifier`-Zeilen und die displayName-Änderung; 40 Zeilen, 5 Dateien.
  Status: CONFIRMED

Confirmation:
  AC: AC-6
  Code reference: server/test/s10-stock.ts:18
  Evidence: Tabu-Dateien nicht im Diff; S10-Dateien nur additiv.
  Status: CONFIRMED

Confirmation:
  AC: AC-7
  Code reference: LeanHealthTimerUITests/KetteWorkoutUITests.swift:266
  Evidence: Unit 1149 Tests 0 Fehler; UI-Klassen grün ohne Wiederholung; Hinweis-Test wartet Runde plus 15 s und lief nach Freigabe und einzeln grün.
  Status: CONFIRMED

## Herkunft der Vorbedingungen

Kein Sprachprofil konfiguriert (`precondition_origins.default_lang`); keine Tabelle angehängt. Die neue Feldlesung `nameEn` (ExerciseDatabase.displayName) wird nur bei englischer Sprache gelesen; die Bedingung davor (`id.hasPrefix("claude.")` und Sprache `en`) wird vom Test `KetteWorkoutTests.testNameEnWirktBeiEnglischerSprache` über ein englisches Sprach-Bundle erzwungen.

## Verdict

**VERIFIED**

## Geprüfte Dateien

- sha256:1a198f2ec5e1f98bc2d02a554a087e7c0865ab4e0947da2992b4b7a2a84ebadb  LeanHealthTimerTests/KetteWorkoutTests.swift
- sha256:5258443fde3a8e4fcb8e7a224b3e9b4426ba06ca07d8e0f43501bed8b21f96f7  LeanHealthTimerTests/WorkoutSpracheTests.swift
- sha256:d52015c254e290c4c27c5eb5bccbd883404d9aabfb1ae704bdd41988771b0651  LeanHealthTimerUITests/ClaudeKennzeichenUITests.swift
- sha256:268529e65a1ad9c52196942920895e9f9fe08bb83469445a4f6919b400ef1395  LeanHealthTimerUITests/ClaudeUebungsauswahlUITests.swift
- sha256:eac61324061197c49b9b16a04a03e308dbd856f260774ef587dfa8c79acdd649  LeanHealthTimerUITests/KetteWorkoutUITests.swift
- sha256:038172661a1233a6b0b5b20478bd2beeab966632f8030900ccaa30670ef58e84  Meditationstimer iOS/Services/ExerciseDatabase.swift
- sha256:a1c528e166b10fd29b30f5ac7474044469abe9dce0c5fb38fc0f7e17f89098f2  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift
- sha256:4943ec1098b3df1b8dc0d1d36c7727864128b89c98d725777dd57839bbfb2961  Meditationstimer iOS/Tabs/WorkoutTab.swift
- sha256:233161aa4041a9579d39837163ddb1d88c1805ac8470257d24876d1c30f77ef5  Meditationstimer iOS/Views/CountdownOverlayView.swift
- sha256:4ab0efc40590964b94b3bb21692e44d8ddc6b96557d820b78a72de8089ea5feb  Meditationstimer iOS/Views/ExerciseDetailSheet.swift
- sha256:f58f0e1e1c93e07d3611c0c39fbf65bdbf28c3e0284237405c60785a24b65068  Tests/release/test-234-sprache.sh
- sha256:89a4b85b849ccf2995f2e235f31a61e41657e229d073241523ce1118c5b7d556  server/test/s10-stock.ts

## Prüfbasis

- base: 48145156499f1f87fcfbcb7608eb6c464fe18a52
- blob:e44d2a0ba3b2778634c5d77c9dd7baff767089d1  LeanHealthTimerTests/KetteWorkoutTests.swift
- blob:6fcb3561234185583b717e3d393cb3564238a6ae  LeanHealthTimerTests/WorkoutSpracheTests.swift
- blob:4f99a18bff395fef43cf74c8639b37e60e7b65ee  LeanHealthTimerUITests/ClaudeKennzeichenUITests.swift
- blob:ccf9554f5b364c1529bc119a7ccaabbd1c991a85  LeanHealthTimerUITests/ClaudeUebungsauswahlUITests.swift
- blob:41356fd324a68e50ce4bf6199c761060df2eb037  LeanHealthTimerUITests/KetteWorkoutUITests.swift
- blob:94a5e0030f3cb653a9d4a5312022276c7fcb749e  Meditationstimer iOS/Services/ExerciseDatabase.swift
- blob:994a60336aeac62ba127440407fbfc078df4edfb  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift
- blob:c449837f672543acb08bd9c23f3deb152dbfbfba  Meditationstimer iOS/Tabs/WorkoutTab.swift
- blob:3168d4c309563b9e77df52760fca9a00342a970a  Meditationstimer iOS/Views/CountdownOverlayView.swift
- blob:5b82e0cae714289cc9a05b3534b8c36e4d0226f4  Meditationstimer iOS/Views/ExerciseDetailSheet.swift
- blob:54912a2685ddf172ec899895599a00f559aaa963  Tests/release/test-234-sprache.sh
- blob:ad42ed6e6ad4ccffffda2a30470ae5f59a4d393c  server/test/s10-stock.ts
- fp:f9259e857b74b6ddf470afb6d975bcc39645c65b1759995dd604df936676dd63  LeanHealthTimerTests/KetteWorkoutTests.swift
- fp:194d61e59869391627b81875484b20a38273006fe8a1f22e9ba061cc4f2eb322  LeanHealthTimerTests/WorkoutSpracheTests.swift
- fp:14aebfa8e885db714558e29f4b95092bf2af11be34cf42a07e305b7522cb55dd  LeanHealthTimerUITests/ClaudeKennzeichenUITests.swift
- fp:0bc0b2e00849ffb7618abdbc4106eb97a2bb77256d5232bd6f8e032cd80fc726  LeanHealthTimerUITests/ClaudeUebungsauswahlUITests.swift
- fp:64f45f0f2e5011f4310284140261c1a5593071b22324e719a1f4180fc7ea8ed8  LeanHealthTimerUITests/KetteWorkoutUITests.swift
- fp:2918d42ca99b52f4672387b4c88b939da46dec46087528a8fd483ea6920af9d7  Meditationstimer iOS/Services/ExerciseDatabase.swift
- fp:1168fb75cf58a384bfbca8d2199ed8af40b7b7274972411e9070fa1c918f6841  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift
- fp:d5731223a6998afefc92560717e861a6f788906c7ed997e392e959bc12c003d4  Meditationstimer iOS/Tabs/WorkoutTab.swift
- fp:f17a9ec6701bfd6cde42c758c279bdd7773a1d958121fb00e2a0573528d74d11  Meditationstimer iOS/Views/CountdownOverlayView.swift
- fp:4685a0f323afd8e6e628d18079a31aba6dc80260b0444124bc7aabe67fcc867c  Meditationstimer iOS/Views/ExerciseDetailSheet.swift
- fp:9393595b8309f5a24cf31120c037e3ac36dbc8db896b393ecc4c699290a6dcbf  Tests/release/test-234-sprache.sh
- fp:605afffdb281265b487045eb35819584c2ef600aa3eaae667032d0f57e316d92  server/test/s10-stock.ts

## Geprüfte Dateien

- sha256:1a198f2ec5e1f98bc2d02a554a087e7c0865ab4e0947da2992b4b7a2a84ebadb  LeanHealthTimerTests/KetteWorkoutTests.swift
- sha256:5258443fde3a8e4fcb8e7a224b3e9b4426ba06ca07d8e0f43501bed8b21f96f7  LeanHealthTimerTests/WorkoutSpracheTests.swift
- sha256:d52015c254e290c4c27c5eb5bccbd883404d9aabfb1ae704bdd41988771b0651  LeanHealthTimerUITests/ClaudeKennzeichenUITests.swift
- sha256:268529e65a1ad9c52196942920895e9f9fe08bb83469445a4f6919b400ef1395  LeanHealthTimerUITests/ClaudeUebungsauswahlUITests.swift
- sha256:eac61324061197c49b9b16a04a03e308dbd856f260774ef587dfa8c79acdd649  LeanHealthTimerUITests/KetteWorkoutUITests.swift
- sha256:038172661a1233a6b0b5b20478bd2beeab966632f8030900ccaa30670ef58e84  Meditationstimer iOS/Services/ExerciseDatabase.swift
- sha256:a1c528e166b10fd29b30f5ac7474044469abe9dce0c5fb38fc0f7e17f89098f2  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift
- sha256:4943ec1098b3df1b8dc0d1d36c7727864128b89c98d725777dd57839bbfb2961  Meditationstimer iOS/Tabs/WorkoutTab.swift
- sha256:233161aa4041a9579d39837163ddb1d88c1805ac8470257d24876d1c30f77ef5  Meditationstimer iOS/Views/CountdownOverlayView.swift
- sha256:4ab0efc40590964b94b3bb21692e44d8ddc6b96557d820b78a72de8089ea5feb  Meditationstimer iOS/Views/ExerciseDetailSheet.swift
- sha256:f58f0e1e1c93e07d3611c0c39fbf65bdbf28c3e0284237405c60785a24b65068  Tests/release/test-234-sprache.sh
- sha256:89a4b85b849ccf2995f2e235f31a61e41657e229d073241523ce1118c5b7d556  server/test/s10-stock.ts

## Prüfbasis

- base: 48145156499f1f87fcfbcb7608eb6c464fe18a52
- blob:e44d2a0ba3b2778634c5d77c9dd7baff767089d1  LeanHealthTimerTests/KetteWorkoutTests.swift
- blob:6fcb3561234185583b717e3d393cb3564238a6ae  LeanHealthTimerTests/WorkoutSpracheTests.swift
- blob:4f99a18bff395fef43cf74c8639b37e60e7b65ee  LeanHealthTimerUITests/ClaudeKennzeichenUITests.swift
- blob:ccf9554f5b364c1529bc119a7ccaabbd1c991a85  LeanHealthTimerUITests/ClaudeUebungsauswahlUITests.swift
- blob:41356fd324a68e50ce4bf6199c761060df2eb037  LeanHealthTimerUITests/KetteWorkoutUITests.swift
- blob:94a5e0030f3cb653a9d4a5312022276c7fcb749e  Meditationstimer iOS/Services/ExerciseDatabase.swift
- blob:994a60336aeac62ba127440407fbfc078df4edfb  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift
- blob:c449837f672543acb08bd9c23f3deb152dbfbfba  Meditationstimer iOS/Tabs/WorkoutTab.swift
- blob:3168d4c309563b9e77df52760fca9a00342a970a  Meditationstimer iOS/Views/CountdownOverlayView.swift
- blob:5b82e0cae714289cc9a05b3534b8c36e4d0226f4  Meditationstimer iOS/Views/ExerciseDetailSheet.swift
- blob:54912a2685ddf172ec899895599a00f559aaa963  Tests/release/test-234-sprache.sh
- blob:ad42ed6e6ad4ccffffda2a30470ae5f59a4d393c  server/test/s10-stock.ts
- fp:f9259e857b74b6ddf470afb6d975bcc39645c65b1759995dd604df936676dd63  LeanHealthTimerTests/KetteWorkoutTests.swift
- fp:194d61e59869391627b81875484b20a38273006fe8a1f22e9ba061cc4f2eb322  LeanHealthTimerTests/WorkoutSpracheTests.swift
- fp:14aebfa8e885db714558e29f4b95092bf2af11be34cf42a07e305b7522cb55dd  LeanHealthTimerUITests/ClaudeKennzeichenUITests.swift
- fp:0bc0b2e00849ffb7618abdbc4106eb97a2bb77256d5232bd6f8e032cd80fc726  LeanHealthTimerUITests/ClaudeUebungsauswahlUITests.swift
- fp:64f45f0f2e5011f4310284140261c1a5593071b22324e719a1f4180fc7ea8ed8  LeanHealthTimerUITests/KetteWorkoutUITests.swift
- fp:2918d42ca99b52f4672387b4c88b939da46dec46087528a8fd483ea6920af9d7  Meditationstimer iOS/Services/ExerciseDatabase.swift
- fp:1168fb75cf58a384bfbca8d2199ed8af40b7b7274972411e9070fa1c918f6841  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift
- fp:d5731223a6998afefc92560717e861a6f788906c7ed997e392e959bc12c003d4  Meditationstimer iOS/Tabs/WorkoutTab.swift
- fp:f17a9ec6701bfd6cde42c758c279bdd7773a1d958121fb00e2a0573528d74d11  Meditationstimer iOS/Views/CountdownOverlayView.swift
- fp:4685a0f323afd8e6e628d18079a31aba6dc80260b0444124bc7aabe67fcc867c  Meditationstimer iOS/Views/ExerciseDetailSheet.swift
- fp:9393595b8309f5a24cf31120c037e3ac36dbc8db896b393ecc4c699290a6dcbf  Tests/release/test-234-sprache.sh
- fp:605afffdb281265b487045eb35819584c2ef600aa3eaae667032d0f57e316d92  server/test/s10-stock.ts
