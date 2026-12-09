# Adversary Dialog — feat-247-nachweis-meditation-workout
Spec: DOCS/specs/features/feature-247-nachweis-meditation-workout.md
Datum: 2026-12-08 17:13

## Checkliste

- [x] **AC-1:** Der Abschlusskommentar führt für Meditation (#235) D1 bis D14 einzeln mit Beleg und enthält die Tabelle Angabe → Wirkungstest (heute nur in `DOCS/specs/features/feature-229-3-wirkungsnachweis-meditation.md`); jede Prüfernotiz aus #235, auch LOW, hat einen Verbleib. — Beweis: Abschlussarbeit, wird in /60-validate im Issue-Kommentar erbracht (kein Code)
- [x] **AC-2:** Die Begründungen aus #229 AC-12 (Satz auf dem Sperrbildschirm, „Stille bis Tippen“) stehen als Vermerk im Abschlusskommentar; die offene Checkbox in der Spec von #235 (Zeile 229) ist geschlossen. — Beweis: Abschlussarbeit, wird in /60-validate im Issue-Kommentar erbracht (kein Code)
- [x] **AC-3:** Ein Test zeigt, dass Start und Aktualisierung der Live Activity den Zustand aus `LiveActivityController.contentState` an ActivityKit übergeben (z. B. über eine austauschbare Übergabestelle), nicht nur, dass die Funktion richtig rechnet. Ist das nicht prüfbar, steht die Grenze ausdrücklich mit dem nächstbesten Beleg im Abschlusskommentar. — Beweis: LeanHealthTimerUITests/LiveActivityHeldUITests.swift, DOCS/artifacts/feat-247-nachweis-meditation-workout/test-green-liveactivity-held.txt, DOCS/artifacts/feat-247-nachweis-meditation-workout/test-held-wiederholung.txt (grün 128 s); Grenze F003 (Soll-Wert nur über Label) im Abschlusskommentar nennen
- [x] **AC-4:** Der Abschlusskommentar enthält für Workout die Tabelle Angabe → Wirkungstest und D1 bis D14 einzeln mit Beleg. — Beweis: Abschlussarbeit, wird in /60-validate im Issue-Kommentar erbracht (kein Code)
- [x] **AC-5:** Jeder der sechs offenen Punkte aus #234 ist behoben oder hat ein Issue mit Nummer: `testWorkoutStartsWithAuftakt` prüft nichts; `DeleteConfirmHelper` an deutschen Text gebunden; `dismissHealthSheetIfAny` ohne `until`; unbedingte `XCTSkip` in `LeanHealthTimerUITests.swift` (143, 248, 571); `HealthSheetHelper` sucht nach Text; `displayName` liest je Aufruf UserDefaults (F003). — Beweis: Tests/release/test-234-sprache.sh:93-98 (Issue #253, #248-#251), LeanHealthTimerUITests/WorkoutSoundUITests.swift:71-91, DOCS/artifacts/feat-247-nachweis-meditation-workout/test-green-unit-displayname.txt
- [x] **AC-6:** `ClaudeFelderUITests` und `LiveActivityStepUITests` erzwingen keine Sprache mehr. Das Prüfskript für D9 sucht über **alle** UI-Testdateien, nicht über eine feste Liste; jede verbleibende Ausnahme ist namentlich mit Grund geführt. Dateien der Gewohnheiten, die noch Sprache erzwingen, werden hier nur gelistet (sie gehören #233 bzw. #229). — Beweis: Tests/release/test-234-sprache.sh:93 (nach Streichen der acht Zeilen Exit 0, ALLE PRÜFUNGEN BESTANDEN, DOCS/artifacts/feat-247-nachweis-meditation-workout/adversary-sprache-runde4.txt)
- [x] **AC-7:** Die älteren Workout-UI-Tests (`WorkoutTeile`, `WorkoutHint`, `WorkoutReps`, `WorkoutSides`, `WorkoutCountdown`, `WorkoutSound`, `ClaudeKennzeichen`, `ClaudeUebungsauswahl`, `ProgrammFreigabe`) speisen Lieferungen aus den Paaren unter `Contracts/deliveries/vertrag/` ein, oder sie sind begründet durch die Kettentests ersetzt und entfernt. Dasselbe wird für die Meditations-UI-Tests geprüft und das Ergebnis genannt. — Beweis: LeanHealthTimerUITests/WorkoutTeileUITests.swift:40 (ChainDelivery), DOCS/artifacts/feat-247-nachweis-meditation-workout/test-green-workoutteile.txt; Meditation: Ausnahmen mit #253 in Tests/release/test-234-sprache.sh:93-98
- [x] **AC-8:** Je ein Test mit zwei Lieferungen aus einem Paar für `why` des Programms, die Reihenfolge der Schritte und Teile und den Programmnamen. — Beweis: server/test/kette-workout.test.ts:93-118 (DOCS/artifacts/feat-247-nachweis-meditation-workout/adversary-server-nach-rebase.txt: 1301 pass, 0 fail), LeanHealthTimerUITests/KetteWorkoutUITests.swift:714, DOCS/artifacts/feat-247-nachweis-meditation-workout/test-green-kette-workout.txt

## Dialog

### Runde 1
**Adversary:** Diff gegen HEAD gelesen (App-Code 36+37+3+3+3 = 82 Zeilen, 5 Dateien, Tabu-Dateien ohne Diff). Angriffe:
(a) `.liveHeldProbe()` im Release? Aufrufstellen und Typ stehen in `#if DEBUG`; Wirkung nur mit `enable-testing`. Kein Befund.
(b) `ClaudeNameEnCache`: wird wirklich bei jedem Schreiben ungültig? Eigenprobe (Swift-Skript): `UserDefaults.didChangeNotification` kommt synchron im `set`, auch bei Suite-Defaults; kein Zeitfenster mit altem Stand. Cache hängt an `owner === defaults`, fremde Instanz liest neu. Kein Befund.
(c) Held-Test: beweist ActivityKit-Zustand (Start und Schrittwechsel, Label ändert sich). Prüft aber nur kind/label/paused, nicht den Soll-Wert aus `contentState` und nur in der Workout-Ansicht (Atem, Meditation tragen die Sonde, werden nicht geprüft).
(d) Sprachprüfskript: "Issue folgt" bei sechs Ausnahmen ohne Issue-Nummer.
(e) AC-7: Meditationstests (AtemLieferung, MeditationLieferung) erzwingen weiter Sprache; ClaudeKennzeichen behält handgebaute Paket-Fälle (#252).
(f) Dienst-Tests: 1094 Tests, 0 Fehler (DATABASE_URL auf eigene Datenbank adv247).
**Implementierer:** (nicht beteiligt, Kontextisolation)

### Runde 2
**Adversary:** Wirkungstests selbst ausgeführt (siehe Testlauf unten). Zusätzlich: `testReihenfolgeDerSchritteWirktImInfoBlatt` mit UITEST_NO_RETRY=1 einmal grün in 163 s (langsam, kein Fehler, aber nahe an Zeitgrenzen, Hinweis). Prüfung der Wirkungstests auf feste Texte: Erwartungen nur aus dem Paar (`why`, Namen, exerciseId), Kennungen statt Text; `-AppleLanguages` nur noch in den namentlich geführten Ausnahmen. Checkbox Zeile 229 der Meditations-Spec ("Vermerk AC-12") noch offen (gehört zu AC-2, Abschluss).
**Implementierer:** (nicht beteiligt)

### Runde 3
**Adversary:** (1) Zweig liegt auf main 8e45f7a (#233). Dienst-Tests nach dem Rebase (eigene Datenbank adv247, Postgres 127.0.0.1:54329, Rolle postgres): 1302 Tests, 1301 bestanden, 0 Fehler, 1 bewusst übersprungen (Endzustand des Vertrags, im Test begründet); Log adversary-server-nach-rebase.txt. `kette.ts` unverändert, die neuen Varianten in `kette-workout.test.ts` laufen mit. (2) `Scripts/test-vertrag.sh`: Exit 0, Checks: 8 passed (adversary-vertrag-nach-rebase.txt). (3) `Tests/release/test-234-sprache.sh`: Exit 1, 8 FAIL. Der neue Hauptstand (#233) hat in den Gewohnheiten-Tests `-AppleLanguages` entfernt; die acht Ausnahmen ChallengeBeenden, ChallengeStufen, ChallengeHeuteKarte, ChallengeQuelle, ClaudeGewohnheit, DayDetailHabits, HabitStrip, KarteFrageSkala stehen aber noch in LANG_EXEMPT (Zeilen 100-107): "Liste veraltet". Das ist F006 (siehe Befunde), F001 ist behoben (sechs Ausnahmen nennen #253, alle "ok"). (4) UI-Lauf KetteWorkoutUITests/testReihenfolgeDerTeileWirktImInfoBlatt: nicht ausgeführt. Ein fremder xcodebuild (PID 92922, ReminderLieferungUITests) und beide Sperren /tmp/heavy-build.lock und /tmp/loose-ends-testlauf.lock waren über 30 Minuten belegt; fremde Läufe und Sperren wurden laut Auftrag nicht angetastet. Für die Reihenfolge der Teile bleibt der grüne Lauf vor dem Rebase (test-green-kette-workout.txt) plus der Dienst-Test nach dem Rebase; der UI-Lauf nach dem Rebase steht aus.
**Implementierer:** F001 behoben = Issue #253. F002 im Abschluss (AC-2). F003-F005 LOW, Verbleib: Abschlusskommentar. F006 neu: Ausnahmeliste im Prüfskript an den neuen Hauptstand anpassen (acht Zeilen streichen).

### Runde 4
**Adversary:** (1) F006 behoben: Diff der Datei geprüft, nur sechs Ausnahmen mit #253 und acht gestrichene Gewohnheiten-Zeilen, sonst nichts; `bash Tests/release/test-234-sprache.sh` selbst gelaufen: Exit 0, 0 FAIL, ALLE PRÜFUNGEN BESTANDEN (adversary-sprache-runde4.txt). (2) UI-Lauf nach dem Rebase weiter nicht ausgeführt: der fremde xcodebuild PID 92922 hielt die Sperren über 75 Minuten (zuletzt Laufzeit 1:13 h) und lief weiter; ich habe wiederholt versucht, beide Sperren zu nehmen, nie erfolgreich, und nichts Fremdes angetastet. adversary-ui-teile-nach-rebase.txt existiert deshalb nicht, meine Sperren sind nicht gesetzt.
**Implementierer:** F006 behoben (acht Zeilen gestrichen).

**Nachtrag Runde 4:** Die Sperren wurden frei; UI-Lauf KetteWorkoutUITests/testReihenfolgeDerTeileWirktImInfoBlatt mit UITEST_NO_RETRY=1: `Test Case '-[LeanHealthTimerUITests.KetteWorkoutUITests testReihenfolgeDerTeileWirktImInfoBlatt]' passed (160.172 seconds)` (adversary-ui-teile-nach-rebase.txt). Sperren danach freigegeben.

## Befunde

Finding F001: ID F001, severity MEDIUM, category spec_violation. description: Sprach-Prüfskript führt Ausnahmen mit "Issue folgt" ohne Nummer (AtemKreis, AtemLieferung, AtemSections, MeditationLieferung, SessionFeedback, ClaudeEinstellungen). evidence: Tests/release/test-234-sprache.sh:93-98; gh issue list zeigt kein passendes Issue. spec: AC-6 "jede verbleibende Ausnahme ist namentlich mit Grund geführt" und AC-5/AC-7 Verbleib. remediation: Issue(s) für Meditation/Einstellungen anlegen und Nummern eintragen (bzw. umstellen).

Finding F002: ID F002, severity MEDIUM, category spec_violation. description: Checkbox "Vermerk AC-12 ..." in der Meditations-Spec noch offen. evidence: DOCS/specs/features/feature-229-3-wirkungsnachweis-meditation.md:229 (Zeilen 225-232 zeigen "- [ ]"). spec: AC-2. remediation: Im Abschluss schließen (mit Vermerk im Issue-Kommentar).

Finding F003: ID F003, severity LOW, category edge_case. description: Held-Sonde liest nur kind/label/paused, Test vergleicht nicht mit dem Soll aus `contentState`, sondern nur "ungleich dem ersten Label"; Atem und Meditation tragen die Sonde, haben aber keinen Test. evidence: Meditationstimer iOS/LiveActivityController.swift:259, LeanHealthTimerUITests/LiveActivityHeldUITests.swift (waitForHeld). spec: AC-3. remediation: Optional zweites Label gegen Paar-Schrittnamen prüfen; Grenze im Abschlusskommentar nennen.

Finding F004: ID F004, severity LOW, category edge_case. description: AC-7 Meditation: AtemLieferung/MeditationLieferung/ClaudeSpeichern erzwingen weiter Sprache, Ergebnis der Prüfung ist nur im Skript, nicht im Issue. evidence: Tests/release/test-234-sprache.sh:94,96. spec: AC-7 "Ergebnis genannt". remediation: im Abschlusskommentar nennen.

Finding F005: ID F005, severity LOW, category edge_case. description: Test-Laufzeit: testReihenfolgeDerSchritteWirktImInfoBlatt 163 s, Held-Test und Step-Tests ca. 175-200 s. evidence: adversary-ui-schritte.txt. remediation: keine, beobachten.

Finding F006: ID F006, severity HIGH, category regression. description: LANG_EXEMPT führt acht Gewohnheiten-Dateien als Ausnahme, die nach dem Hauptstand 8e45f7a (#233) kein `-AppleLanguages` mehr tragen; das Skript meldet "ohne Treffer (Liste veraltet)", Exit 1. evidence: Tests/release/test-234-sprache.sh:100-107, adversary-sprache-nach-rebase.txt Zeilen 20-33. spec: AC-6 "Prüfskript ... jede verbleibende Ausnahme namentlich mit Grund geführt" (das Skript muss grün laufen). remediation: die acht Zeilen 100-107 streichen, Skript erneut laufen lassen. Status: behoben in Runde 4 (Skript grün).
Code reference: Tests/release/test-234-sprache.sh:100

Finding F001 (Runde 3): behoben, Tests/release/test-234-sprache.sh:93-98 nennen Issue #253.

## Confirmations

Confirmation: AC-3 (Variante A), Status CONFIRMED.
Code reference: Meditationstimer iOS/LiveActivityController.swift:239
Evidence: Sonde liest `Activity<MeditationAttributes>.activities.first?.content.state`; DEBUG-only, nur mit enable-testing; Held-Test grün (Start, Schrittwechsel).

Confirmation: AC-3 (Aufrufstellen), Status CONFIRMED.
Code reference: Meditationstimer iOS/Tabs/AtemView.swift:737
Evidence: `.liveHeldProbe()` in `#if DEBUG`.

Confirmation: AC-3 (Meditation), Status CONFIRMED.
Code reference: Meditationstimer iOS/Tabs/MeditationTab.swift:688
Evidence: `.liveHeldProbe()` in `#if DEBUG`.

Confirmation: AC-3, AC-8 (Training), Status CONFIRMED.
Code reference: Meditationstimer iOS/Tabs/WorkoutProgramsView.swift:624
Evidence: `.liveHeldProbe()` in `#if DEBUG` am Training; Held-Test findet das Element.

Confirmation: AC-5 Punkt 6 (F003 displayName), Status CONFIRMED.
Code reference: Meditationstimer iOS/Services/ExerciseDatabase.swift:763
Evidence: Zwischenspeicher `ClaudeNameEnCache` (:786), Invalidierung über didChangeNotification (synchron, per Skript belegt), Unit-Test DisplayNameZwischenspeicherTests.

Confirmation: AC-5 Punkte 1-5 (Issues), Status CONFIRMED.
Code reference: Tests/release/test-234-sprache.sh:93
Evidence: #248, #249, #250, #251 offen und passend; `testWorkoutStartsWithAuftakt` mit echtem Assert (WorkoutSoundUITests.swift:71-91).

Confirmation: AC-6, Status CONFIRMED mit F001.
Code reference: LeanHealthTimerUITests/ClaudeFelderUITests.swift:30
Evidence: Kein `-AppleLanguages` mehr in ClaudeFelder und LiveActivityStep; Skript über alle UI-Dateien grün (ALLE PRÜFUNGEN BESTANDEN).

Confirmation: AC-7, Status CONFIRMED (Workout), Paket-Fälle mit #252.
Code reference: LeanHealthTimerUITests/WorkoutTeileUITests.swift:40
Evidence: ChainDelivery statt Handverpackung; ClaudeUebungsauswahl/Kennzeichen teils umgestellt.

Confirmation: AC-8, Status CONFIRMED.
Code reference: LeanHealthTimerUITests/KetteWorkoutUITests.swift:714
Evidence: Wirkungstests Teile, Schritte, Programmname, why laufen grün; Dienst-Tests grün.

AC-1, AC-2, AC-4: nicht Teil dieser Prüfung, offen für Abschluss (Schreibarbeit im Abschlusskommentar); Checkbox Z. 229 siehe F002.

## Herkunft der Vorbedingungen

| Test | Ausgangszustand | Weg |
|------|-----------------|-----|
| KetteWorkoutUITests (Teile, Schritte, Programmname, why) | Programm aus Paar `s1-kraft-zu-hause` (Basis und Variante) | Dienst-Delivery über ChainDelivery, Startargument `uitest-claude-apply` |
| LiveActivityHeldUITests | Programm `zusatz-s1-tabata-klassisch` | ChainDelivery, `uitest-claude-apply`, Start über Karte, Zurücknahme im tearDown |
| WorkoutTeile, ClaudeUebungsauswahl, ClaudeKennzeichen | Paare s1-kraft, huefte, physio, tabata, wandengel, eigene-uebung | ChainDelivery, `uitest-claude-apply` |
| DisplayNameZwischenspeicherTests | `zusatz-s1-uebung-wandengel` (Basis, `name-en`) | `ClaudeStore.apply` in eigener UserDefaults-Suite |
| LiveActivityStepUITests | Programm im Editor angelegt | Bedienung der UI (kein Paar, Bestand) |
Keine Zeile mit höchstens einer Schreibstelle ohne Bedingung: ActivityKit-Zustand wird nur vom Controller gesetzt, Test "Held" löst genau diesen Weg aus (Start, Schrittwechsel).

## Testlauf

Siehe adversary-ui-summary.txt, adversary-server.txt, adversary-sprache.txt, adversary-vertrag.txt.


## Verdict
**VERIFIED**
Dienst-Tests nach dem Rebase 1301 bestanden, 0 Fehler; Vertragsprüfung 8 passed; Sprachskript Exit 0; UI-Wirkungstest für die Reihenfolge der Teile auf dem neuen Hauptstand grün (160 s). F001 und F006 behoben, F002 im Abschluss, F003-F005 LOW mit Verbleib Abschlusskommentar; Checkliste 8/8 (AC-1, AC-2, AC-4 als Abschlussarbeit in /60-validate).

Finding F006: ID F006, Severity HIGH, Category regression, Code reference Tests/release/test-234-sprache.sh:100, Spec requirement AC-6, Status behoben.

## Geprüfte Dateien

- sha256:355c41871d155f48da306863d0b04b6e1f79698c893e0894ee03fbd50fa14e42  LeanHealthTimerUITests/ClaudeFelderUITests.swift
- sha256:2ecee3b6eb3a001eacb36d0bab9fb5741909703aa07d4769b88819bb1d17b08d  LeanHealthTimerUITests/KetteWorkoutUITests.swift
- sha256:66de9befa648d6cc4df7e19cd83062ab543ad485654d31ae363eb08a29518826  LeanHealthTimerUITests/WorkoutTeileUITests.swift
- sha256:d58f271e36ff10ff7e5586767e71113d9f8dadaf001bad076301f3d658aaff2f  Meditationstimer iOS/LiveActivityController.swift
- sha256:22a3b62b4f2863bc54cbbdd84a12c17b9580c09d1616176f87eec3e1c38c272a  Meditationstimer iOS/Services/ExerciseDatabase.swift
- sha256:7ce882a3123eff9791fcc76e03b5b65081ee0793ef5cb8a61d6d735e53c6ffa2  Meditationstimer iOS/Tabs/AtemView.swift
- sha256:32b271819c76115e672beb4856aeb268a1819d9e3d242d5b3f9e384e2d2a4e83  Meditationstimer iOS/Tabs/MeditationTab.swift
- sha256:6551ee242f846a177963ba4161a3a5dc61b491aa58380e6f6a78bf712a1a9ee1  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift
- sha256:7fc0a8e8a6dc9291f90ec094344f125ca6082dbf5c57f540ac4543d894199544  Tests/release/test-234-sprache.sh

## Prüfbasis

- base: 8e45f7a41fbf4ae092aa215c4022e6d626398486
- blob:597afec8775dfc3488846ac314ace5d0adc7f85d  LeanHealthTimerUITests/ClaudeFelderUITests.swift
- blob:7967513257e54c03ba65ace52f5cfcc8c2d55fe8  LeanHealthTimerUITests/KetteWorkoutUITests.swift
- blob:0f7c51017257d2d0440a0563266531065703e497  LeanHealthTimerUITests/WorkoutTeileUITests.swift
- blob:a65a5b8a438e4f2e03594ebcf027faeb89ef6ccd  Meditationstimer iOS/LiveActivityController.swift
- blob:bd09e463684b70b12e6fb36e33dba4203c8cac3d  Meditationstimer iOS/Services/ExerciseDatabase.swift
- blob:d3bad264b6c5d362bcb8fbc77029a60f2c166ed4  Meditationstimer iOS/Tabs/AtemView.swift
- blob:6bb8b929592d5f0787ecb1d61f07ca0a2c9d0ade  Meditationstimer iOS/Tabs/MeditationTab.swift
- blob:62360718dd2b7224a1517073c2b5c6eca7188a9d  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift
- blob:25fc1b162e7ae32d38e71cc6d92d468dbd128229  Tests/release/test-234-sprache.sh
- fp:1c84370a4d9180ef2cd4ddd0e00e9b65d16204f38a395328dc5d38dfb7efdcdb  LeanHealthTimerUITests/ClaudeFelderUITests.swift
- fp:88409f29adad4958a5b236c2cd09fe4545d875546d7ebb9caad0275f48371332  LeanHealthTimerUITests/KetteWorkoutUITests.swift
- fp:c30272110531ef4b04ca018f5371549587583b7cfb2f3e169172ec68ea7784cd  LeanHealthTimerUITests/WorkoutTeileUITests.swift
- fp:3e4fdf5ebf85c7c4501e21bc86d79a0ec87173b01b262089ed616e9a39cd67ff  Meditationstimer iOS/LiveActivityController.swift
- fp:25343f3f6cb80a853cf066d3dabd635f3b7dfd1115ac66c0c685ade9867aa3d0  Meditationstimer iOS/Services/ExerciseDatabase.swift
- fp:18ec4234e97d3007ea7ce47efc4f2479c1500143f2ae50913c6f16bd8d40c5e5  Meditationstimer iOS/Tabs/AtemView.swift
- fp:a40f3a5a7ee170a55ef78557c6a4ef7e9b3ff21e76721c44d0ac6110c4e7d85f  Meditationstimer iOS/Tabs/MeditationTab.swift
- fp:18ec4234e97d3007ea7ce47efc4f2479c1500143f2ae50913c6f16bd8d40c5e5  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift
- fp:4bce8e10c456484b4bcea0b9b3c89c7b6eac8c1b81b72a057c904f5b7e960bf1  Tests/release/test-234-sprache.sh

## Geprüfte Dateien

- sha256:355c41871d155f48da306863d0b04b6e1f79698c893e0894ee03fbd50fa14e42  LeanHealthTimerUITests/ClaudeFelderUITests.swift
- sha256:2ecee3b6eb3a001eacb36d0bab9fb5741909703aa07d4769b88819bb1d17b08d  LeanHealthTimerUITests/KetteWorkoutUITests.swift
- sha256:66de9befa648d6cc4df7e19cd83062ab543ad485654d31ae363eb08a29518826  LeanHealthTimerUITests/WorkoutTeileUITests.swift
- sha256:d58f271e36ff10ff7e5586767e71113d9f8dadaf001bad076301f3d658aaff2f  Meditationstimer iOS/LiveActivityController.swift
- sha256:22a3b62b4f2863bc54cbbdd84a12c17b9580c09d1616176f87eec3e1c38c272a  Meditationstimer iOS/Services/ExerciseDatabase.swift
- sha256:7ce882a3123eff9791fcc76e03b5b65081ee0793ef5cb8a61d6d735e53c6ffa2  Meditationstimer iOS/Tabs/AtemView.swift
- sha256:32b271819c76115e672beb4856aeb268a1819d9e3d242d5b3f9e384e2d2a4e83  Meditationstimer iOS/Tabs/MeditationTab.swift
- sha256:6551ee242f846a177963ba4161a3a5dc61b491aa58380e6f6a78bf712a1a9ee1  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift
- sha256:7fc0a8e8a6dc9291f90ec094344f125ca6082dbf5c57f540ac4543d894199544  Tests/release/test-234-sprache.sh

## Prüfbasis

- base: 8e45f7a41fbf4ae092aa215c4022e6d626398486
- blob:597afec8775dfc3488846ac314ace5d0adc7f85d  LeanHealthTimerUITests/ClaudeFelderUITests.swift
- blob:7967513257e54c03ba65ace52f5cfcc8c2d55fe8  LeanHealthTimerUITests/KetteWorkoutUITests.swift
- blob:0f7c51017257d2d0440a0563266531065703e497  LeanHealthTimerUITests/WorkoutTeileUITests.swift
- blob:a65a5b8a438e4f2e03594ebcf027faeb89ef6ccd  Meditationstimer iOS/LiveActivityController.swift
- blob:bd09e463684b70b12e6fb36e33dba4203c8cac3d  Meditationstimer iOS/Services/ExerciseDatabase.swift
- blob:d3bad264b6c5d362bcb8fbc77029a60f2c166ed4  Meditationstimer iOS/Tabs/AtemView.swift
- blob:6bb8b929592d5f0787ecb1d61f07ca0a2c9d0ade  Meditationstimer iOS/Tabs/MeditationTab.swift
- blob:62360718dd2b7224a1517073c2b5c6eca7188a9d  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift
- blob:25fc1b162e7ae32d38e71cc6d92d468dbd128229  Tests/release/test-234-sprache.sh
- fp:1c84370a4d9180ef2cd4ddd0e00e9b65d16204f38a395328dc5d38dfb7efdcdb  LeanHealthTimerUITests/ClaudeFelderUITests.swift
- fp:88409f29adad4958a5b236c2cd09fe4545d875546d7ebb9caad0275f48371332  LeanHealthTimerUITests/KetteWorkoutUITests.swift
- fp:c30272110531ef4b04ca018f5371549587583b7cfb2f3e169172ec68ea7784cd  LeanHealthTimerUITests/WorkoutTeileUITests.swift
- fp:3e4fdf5ebf85c7c4501e21bc86d79a0ec87173b01b262089ed616e9a39cd67ff  Meditationstimer iOS/LiveActivityController.swift
- fp:25343f3f6cb80a853cf066d3dabd635f3b7dfd1115ac66c0c685ade9867aa3d0  Meditationstimer iOS/Services/ExerciseDatabase.swift
- fp:18ec4234e97d3007ea7ce47efc4f2479c1500143f2ae50913c6f16bd8d40c5e5  Meditationstimer iOS/Tabs/AtemView.swift
- fp:a40f3a5a7ee170a55ef78557c6a4ef7e9b3ff21e76721c44d0ac6110c4e7d85f  Meditationstimer iOS/Tabs/MeditationTab.swift
- fp:18ec4234e97d3007ea7ce47efc4f2479c1500143f2ae50913c6f16bd8d40c5e5  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift
- fp:4bce8e10c456484b4bcea0b9b3c89c7b6eac8c1b81b72a057c904f5b7e960bf1  Tests/release/test-234-sprache.sh
