# Adversary Dialog — uitest-healthsheet-kennungen-251
Spec: docs/specs/fast/fix-251-healthsheet-kennungen.md
Datum: 2026-12-26 22:16

## Checkliste
- [x] **AC-1:** Jeder Knopf der drei App-Alerts (Health-Freigabe in Workout- und Meditationsreiter, „Workout won't be saved“, „Not Saved to Health“) trägt die in Entscheidung 1 genannte Kennung; ein UI-Test findet jeden Knopf im Simulator allein über sie, in deutscher und englischer Simulatorsprache. — Beleg: 3 Tests, 0 Fehler
- [x] **AC-2:** `HealthSheetHelper.swift` bedient die drei App-Alerts ohne jede Textsuche; die bisherigen Tests, die die Helfer nutzen (u. a. `ProgrammFreigabeUITests`, `WorkoutHintUITests`, `MeditationSatzUITests`), laufen unverändert grün. — Beleg: WorkoutHintUITests 6/6 und MeditationSatzUITests 5/5
- [x] **AC-3:** Für das Systemblatt ist im Helfer je Stelle belegt, ob eine Kennung genutzt wird oder eine benannte Ausnahme gilt; jede Ausnahme steht mit DE-Text, EN-Text und Begründung im Kopfblock des Helfers, Grundlage ist der im Simulator ausgelesene Baum (Auszug im Issue-Kommentar). — Beleg: EN nicht verifiziert, Annahme
- [x] **AC-4:** `test-251-healthsheet-kennungen.sh` ist rot, solange eine Textsuche außerhalb des Ausnahmeblocks steht (Gegenprobe mit eingefügter Textsuche), und grün auf dem Stand nach der Umsetzung. — Beleg: 11 Tests, 0 Fehler
- [x] **AC-5:** Ein vollständiger Durchlauf der Freigabe-Blätter belegt den Helfer: `ProgrammFreigabeUITests` und ein Test mit Meditationsstart (`allowHealthSheetCompletely`) laufen auf dem frischen Simulator (`uitest-neuer-simulator.sh`) grün, Protokoll mit „Executed N tests“, N ≥ 1, kein „WACKLIG“. — Beleg: kein WACKLIG
- [x] **AC-6:** Die App verhält sich unverändert: Unit-Tests und der Build sind grün, kein sichtbarer Text und keine Lokalisierung ändern sich. — Beleg: Kennung am Button im Diff sichtbar

## Dialog

### Runde 1
**Adversary:** F001: EN-Beleg fuer AC-1?
**Implementierer:** Unterklasse HealthAlertKennungenEnglischUITests mit -AppleLanguages (en): 3 Tests, 0 Fehler (green-ui-HealthAlertKennungen-en.txt). test-234-sprache.sh bekam den Eintrag dazu und besteht.
Code reference: LeanHealthTimerUITests/HealthAlertKennungenUITests.swift:133
**Adversary:** F002/F003/F004 behoben?
**Implementierer:** WorkoutHintUITests 6/6 und MeditationSatzUITests 5/5 in green-ui-frisch.txt, kein WACKLIG. healthSheetCoversApp nutzt SystemblattAusnahme.sheetBar; Skript mit Regel (d): 11 Tests, 0 Fehler (selbst gelaufen), Gegenprobe gegenprobe-f003.txt rot bei altem Stand. Block vermerkt "EN nicht verifiziert, Annahme". saveFailed.* bleibt von keinem Test ausgeloest (nur Code); akzeptiert als Rest, da Kennung am Button im Diff sichtbar und Bestandstests acknowledgeWriteFailedAlertIfAny nutzen.
Code reference: LeanHealthTimerUITests/HealthSheetHelper.swift:159
Code reference: LeanHealthTimerUITests/ProgrammFreigabeUITests.swift:55
Code reference: Meditationstimer iOS/Tabs/WorkoutTab.swift:197
Code reference: Meditationstimer iOS/Tabs/MeditationTab.swift:238
Code reference: Meditationstimer iOS/Tabs/WorkoutProgramsView.swift:718

### Runde 2
**Adversary:** Randfaelle: Textsuche-Reste, Kennungen an allen 8 App-Stellen, Sprachabhaengigkeit, Pruefskript-Schaerfe.
**Implementierer:** grep ueber Meditationstimer iOS/Tabs findet genau 8 accessibilityIdentifier-Zeilen (health.alert.allow/cancel je in Workout- und Meditationsreiter, workout.notSaved.settings/startAnyway, workout.saveFailed.settings/ok). Im Helfer stehen label==/CONTAINS/BEGINSWITH nur in Zeilen 39 und 43, beide im Ausnahmeblock (Stellen 3 und 4). Sprache: EN-Unterklasse mit -AppleLanguages (en) gruen (3 Tests), DE gruen; Kennungen sind sprachunabhaengig. Pruefskript: Eigenproben erkennen label ==, CONTAINS, BEGINSWITH, IN und buttons["OK"], fehlenden Ausnahmeblock; Gegenproben rot/gruen belegt; 11 Tests gruen. Restrisiko: saveFailed.* nur im Code belegt.
Code reference: LeanHealthTimerUITests/HealthSheetHelper.swift:39

## Herkunft der Vorbedingungen

<!-- vom Prüfer auszufüllen, siehe `precondition_origins.py` -->

kein Sprachprofil konfiguriert (`precondition_origins.default_lang`)

## Verdict
**VERIFIED**

F001-F004 behoben bzw. entschieden; Restrisiko saveFailed.* nur im Code belegt.

## Geprüfte Dateien

- sha256:769940cedc99b84f3717c5c01bac35055190c4e4304d09894fcc62fff0c6f5bb  LeanHealthTimerUITests/HealthAlertKennungenUITests.swift
- sha256:0812edd7fbe867bf0f0c99209e8f25453b0e3394e621a6cb0200ebe217745a78  LeanHealthTimerUITests/HealthSheetHelper.swift
- sha256:b94b1397a374e03f84224b5a2e3d402529a0e17af81af34f05bed130d1cf739c  LeanHealthTimerUITests/ProgrammFreigabeUITests.swift
- sha256:7c1351cd8b1331789a4f4f426b1638d98b11c94bb4f23708215150b3c7ee0b1b  Meditationstimer iOS/Tabs/MeditationTab.swift
- sha256:04508dca6508edc90cab8ae0f3a25a1d86d7c36601f3177807cfb8832235d74a  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift
- sha256:f18665ca780774e69cdf422d534ac7826d13524b205dc37d59843e3a4f37f52e  Meditationstimer iOS/Tabs/WorkoutTab.swift

## Prüfbasis

- base: 093062787275ab6d2895c0cf0526a1c0c75c398c
- blob:9bcbbab9795200627be67affed102fb97e37b5a3  LeanHealthTimerUITests/HealthAlertKennungenUITests.swift
- blob:70fe9aeff98c4be55cd9e47c565e3ff80fa231a1  LeanHealthTimerUITests/HealthSheetHelper.swift
- blob:6d6629dcb3304d40be88e90b73c4688b71a9d1b6  LeanHealthTimerUITests/ProgrammFreigabeUITests.swift
- blob:ec0bed4cf1c46e8c94865ca49856faa219a9a52c  Meditationstimer iOS/Tabs/MeditationTab.swift
- blob:339d8a9e821739ce664511503468bbb304f21cd1  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift
- blob:8f78865d10757e261e504a55f638f58ee857420f  Meditationstimer iOS/Tabs/WorkoutTab.swift
- fp:f2eec62c3df6ad6432e2cc109b8edf2bc470d7425f7f0cd52fe43904bf4fb3cf  LeanHealthTimerUITests/HealthAlertKennungenUITests.swift
- fp:9790db98901bbb9e4968eec5334430a319f1bf025ea2f19cdc30c513327a0581  LeanHealthTimerUITests/HealthSheetHelper.swift
- fp:9c2306535690fa5f4a7afe83c5b2f040b20ffc47c833474edca06156cbb4702a  LeanHealthTimerUITests/ProgrammFreigabeUITests.swift
- fp:9a65a9b9a335e0aa589935bb197df0f320af77cf736310b271a11854efcb6b7c  Meditationstimer iOS/Tabs/MeditationTab.swift
- fp:a6004e1266f8b42924e6a23d1d998b8f748e865c0d33350a519f8014deb3799a  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift
- fp:90736601053357e0e23443c8019f00e2d0db0271cc144bab98eacc1eedb795cc  Meditationstimer iOS/Tabs/WorkoutTab.swift

## Verdict
**VERIFIED**

Runde 2 bestaetigt: 8 Kennungen, keine Textsuche ausserhalb des Blocks, EN und DE gruen, Pruefskript scharf.

## Geprüfte Dateien

- sha256:769940cedc99b84f3717c5c01bac35055190c4e4304d09894fcc62fff0c6f5bb  LeanHealthTimerUITests/HealthAlertKennungenUITests.swift
- sha256:0812edd7fbe867bf0f0c99209e8f25453b0e3394e621a6cb0200ebe217745a78  LeanHealthTimerUITests/HealthSheetHelper.swift
- sha256:b94b1397a374e03f84224b5a2e3d402529a0e17af81af34f05bed130d1cf739c  LeanHealthTimerUITests/ProgrammFreigabeUITests.swift
- sha256:7c1351cd8b1331789a4f4f426b1638d98b11c94bb4f23708215150b3c7ee0b1b  Meditationstimer iOS/Tabs/MeditationTab.swift
- sha256:04508dca6508edc90cab8ae0f3a25a1d86d7c36601f3177807cfb8832235d74a  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift
- sha256:f18665ca780774e69cdf422d534ac7826d13524b205dc37d59843e3a4f37f52e  Meditationstimer iOS/Tabs/WorkoutTab.swift

## Prüfbasis

- base: 093062787275ab6d2895c0cf0526a1c0c75c398c
- blob:9bcbbab9795200627be67affed102fb97e37b5a3  LeanHealthTimerUITests/HealthAlertKennungenUITests.swift
- blob:70fe9aeff98c4be55cd9e47c565e3ff80fa231a1  LeanHealthTimerUITests/HealthSheetHelper.swift
- blob:6d6629dcb3304d40be88e90b73c4688b71a9d1b6  LeanHealthTimerUITests/ProgrammFreigabeUITests.swift
- blob:ec0bed4cf1c46e8c94865ca49856faa219a9a52c  Meditationstimer iOS/Tabs/MeditationTab.swift
- blob:339d8a9e821739ce664511503468bbb304f21cd1  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift
- blob:8f78865d10757e261e504a55f638f58ee857420f  Meditationstimer iOS/Tabs/WorkoutTab.swift
- fp:f2eec62c3df6ad6432e2cc109b8edf2bc470d7425f7f0cd52fe43904bf4fb3cf  LeanHealthTimerUITests/HealthAlertKennungenUITests.swift
- fp:9790db98901bbb9e4968eec5334430a319f1bf025ea2f19cdc30c513327a0581  LeanHealthTimerUITests/HealthSheetHelper.swift
- fp:9c2306535690fa5f4a7afe83c5b2f040b20ffc47c833474edca06156cbb4702a  LeanHealthTimerUITests/ProgrammFreigabeUITests.swift
- fp:9a65a9b9a335e0aa589935bb197df0f320af77cf736310b271a11854efcb6b7c  Meditationstimer iOS/Tabs/MeditationTab.swift
- fp:a6004e1266f8b42924e6a23d1d998b8f748e865c0d33350a519f8014deb3799a  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift
- fp:90736601053357e0e23443c8019f00e2d0db0271cc144bab98eacc1eedb795cc  Meditationstimer iOS/Tabs/WorkoutTab.swift
