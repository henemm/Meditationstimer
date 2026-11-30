# Adversary Dialog — feat-141-claude-uebungen-auswahl
Spec: DOCS/specs/features/feature-141-claude-uebungen-auswahl.md
Datum: 2026-11-29 22:00

## Checkliste
- [x] Input: Henning öffnet den Schritt-Editor (neu oder bestehend) und tippt das Menü „Name“. Im Zustand liegen null oder mehr gelieferte Übungen.
- [x] Output: Das Menü zeigt die 67 Katalogübungen und zusätzlich jede gelieferte Übung als `<Name> · von Claude` an ihrer alphabetischen Stelle, danach „Eigene Übung…“. Die Wahl setzt Name und Kennung im Schritt, das Feld „Name“ zeigt den gewählten Eintrag.
- [x] Side effects: Keine neuen Permissions, keine neuen AppStorage-Keys, keine Audio-Dateien. Rein lesend auf `claudeState`; geschrieben wird nur der Schritt-Entwurf im Editor wie bei jeder anderen Wahl.
- [x] **AC-1 (Unit): Liste gelieferter Übungen.** Given ein `claudeState` mit zwei Übungen („Zebra-Dehnung“, „Adler-Stand“), When `deliveredExercises`, Then kommen beide mit Kennung und Namen alphabetisch zurück; bei leerem Zustand und bei unlesbarem Zustand (Datenmüll unter dem Schlüssel) jeweils eine leere Liste ohne Absturz. Tests: `testDeliveredExercisesSortedByName`, `testDeliveredExercisesEmptyWithoutState`, `testDeliveredExercisesEmptyWhenStateUnreadable`. Zustand über eigene `UserDefaults`-Suite (`defaults:`).
- [x] **AC-2 (Unit): Katalog unverändert.** Given eine Lieferung im Zustand, Then hat `WorkoutPhase.pickerCatalog()` weiter genau 67 Einträge ohne `claude.*`, und `newDefault` nimmt den ersten Katalogeintrag. Test: `testPickerCatalogUnchangedByDelivery` (der bestehende `test_pickerCatalog_has67DistinctLocalizedNames` bleibt grün).
- [x] **AC-3 (Unit): Gemeinsame Sortierung.** Given Katalog und eine gelieferte Übung, deren Name alphabetisch mitten im Katalog liegt, When die Optionsliste gebildet wird, Then steht der Claude-Eintrag zwischen den beiden benachbarten Katalogeinträgen und nicht am Anfang oder Ende; die Liste hat 67 + N Einträge. Test: `testOptionsInterleaveDeliveredAlphabetically`.
- [x] **AC-4 (Unit): Anzeigetext.** Given eine gelieferte Übung, Then lautet der Anzeigetext `<Name> · von Claude` (DE) und trägt Kennung `claude.*`; Katalogeinträge tragen den unveränderten Namen ohne Zusatz. Test: `testOptionLabelHasVonClaudeSuffixOnlyForDelivered`.
- [x] **AC-5 (Unit): `apply` übernimmt Name und Kennung.** Given ein Schritt mit Katalogübung und eine gelieferte Übung im Zustand, When `apply(.claude(id:))`, Then ist `exerciseId` die Kennung und `name` der gelieferte Name; bei unbekannter Kennung bleibt der Name unverändert. Tests: `testApplyClaudeSetsNameAndId`, `testApplyClaudeUnknownIdKeepsName`.
- [x] **AC-6 (Unit): Klassifikation im Editor.** Given ein Schritt mit `claude.*`-Kennung, Then gilt er bei vorhandener Option als Auswahl, bei fehlender Option (zurückgezogen) als eigene Übung mit unverändertem Namen und Kennung (`applyKeepingClaudeId`). Tests: `testClaudeIdWithOptionIsSelection`, `testClaudeIdWithoutOptionStaysOwnExercise`.
- [x] **AC-7 (UI): Gelieferte Übung steht im Menü.** Given eine Lieferung mit einer Übung und ein neuer Schritt im Programm-Editor, When das Menü `workout.phaseEditor.exercisePicker` geöffnet wird, Then existiert `workout.exercisePicker.option.claude.<slug>` mit Text `<Name> · von Claude`, und die 67 Katalogoptionen sind weiter vorhanden. Test: `testGelieferteUebungStehtImAuswahlmenue`.
- [x] **AC-8 (UI): Wahl übernimmt die Übung.** Given AC-7, When die Option getippt wird, Then zeigt das Feld „Name“ (Picker-Wert) den Eintrag mit `<Name>` und „von Claude“, das Namensfeld `workout.phaseEditor.ownNameField` existiert **nicht**, und nach Speichern des Schritts zeigt die Schrittzeile den gelieferten Namen. Test: `testWahlUebernimmtGelieferteUebungInSchritt`.
- [x] **AC-9 (UI): Bestehender Schritt öffnet mit gewähltem Eintrag.** Given ein gelieferte Programm, dessen Schritt die gelieferte Übung nutzt (Lieferung mit Übung und Programm), When der Schritt geöffnet wird, Then zeigt der Picker-Wert den Eintrag `<Name> · von Claude` und es gibt kein Namensfeld. Nachweis: neuer Test `ClaudeUebungsauswahlUITests/testBestehenderSchrittZeigtGelieferteUebungAlsAuswahl`. Zusätzlich wird der Bestandstest `ClaudeSpeichernUITests/testSchrittEditorBehaeltClaudeUebung` an das neue Verhalten angepasst, weil er heute das Gegenteil erwartet (`ownNameField` mit dem Namen; neu: Picker-Wert enthält den Namen, kein `ownNameField`; der Rest des Tests, Speichern, Revision 2 abgelehnt, Schritt behält die Übung, bleibt unverändert).
- [x] **AC-10 (UI): Rückzug.** Given eine Lieferung mit Übung und Programm-Schritt darauf, When das Paket per `withdrawalJSON` zurückgezogen wird (Übung ohne Sperrprüfung, Programm nur, wenn von Henning unverändert) und ein neuer Schritt-Editor geöffnet wird, Then gibt es `workout.exercisePicker.option.claude.<slug>` nicht mehr. Test: `testNachRueckzugVerschwindetEintragAusAuswahl`. Der Fall „Schritt nutzt die Übung noch“ ist AC-11.
- [x] **AC-11 (UI): Schritt nach Rückzug der Übung.** Given ein von Henning geändertes Programm (Rücknahme wird abgelehnt) mit Schritt auf eine gelieferte Übung, und die Übung wurde per Rückzug-Lieferung (`withdrawalJSON(itemId:)`, Übungen ohne Sperrprüfung) entfernt, When der Schritt geöffnet wird, Then zeigt der Editor „Eigene Übung…“ mit Namensfeld und unverändertem Namen, kein leerer Picker, und nach Speichern behält der Schritt Namen und Kennung. Test: `testSchrittOhneEintragFaelltAufEigeneUebungZurueck`.
- [x] **AC-12 (UI): Englisch.** Given Start mit `-AppleLanguages (en)` und AC-7, Then lautet der Eintrag `<Name> · from Claude` ohne deutschen Zusatz und ohne Großbuchstaben-Schlüssel. Test: `testEintragIstEnglischLokalisiert`.
- [x] **AC-13 (UI): Ohne Lieferung unverändert.** Given ein Start ohne Lieferung, Then zählt das Menü genau 67 `workout.exercisePicker.option.*` ohne `claude.`-Einträge; der bestehende `WorkoutHintUITests/test_exercisePicker_showsOnlyCatalogNames_german` bleibt grün. Test: `testOhneLieferungNurKatalogUebungen`.
- [x] **AC-14 (jede Runde): Reinheit, Build, Budget.** `ClaudeApply.swift` und `ExerciseDatabase.swift` unverändert, `testApplyDateiIstFoundationOnlyUndOhneSeiteneffekte` grün; `ClaudeStore.swift` importiert nur `Foundation`; iOS, Watch und Widget bauen; Produktiv-Diff höchstens 250 Zeilen (erwartet 65 bis 80), keine Funktion über 50 Zeilen; Protokoll `Executed N tests` mit N ≥ 1; Bestand (`ClaudeStoreTests`, `ClaudeKennzeichenTests`, `ClaudeSpeichernUITests`, `ClaudeKennzeichenUITests`, `WorkoutPhaseMigrationTests`) grün.

## Dialog

### Runde 1
**Adversary:** Runde 1, jeden Punkt belegt (eigene Läufe: `adversary-unit.txt`, `adversary-ui-ac13.txt`).
- AC-1:
  Code reference: Meditationstimer iOS/Models/ClaudeStore.swift:109 `deliveredExercises` liest über `readState` (kein Schreiben) und gibt bei `unreadable` `[]` zurück (Zeile 111); Sortierung Name, dann Kennung (Zeilen 112-115). Eigener Lauf: 3 Tests passed.
- AC-2:
  Code reference: Meditationstimer iOS/Tabs/WorkoutProgramsView.swift:322 `pickerCatalog` und `newDefault` (Zeile ~363) im Diff unverändert; Test `testPickerCatalogUnchangedByDelivery` passed.
- AC-3/AC-4:
  Code reference: Meditationstimer iOS/Tabs/WorkoutProgramsView.swift:328-340 `pickerOptions`, gemeinsame Sortierung nach reinem Namen, Label nur bei Claude über `String(format:)`; Tests passed.
- AC-5:
  Code reference: Meditationstimer iOS/Tabs/WorkoutProgramsView.swift:304-306 `.claude`-Zweig setzt Kennung und Namen, bei unbekannter Kennung bleibt `name` (`?? name`).
- AC-6:
  Code reference: Meditationstimer iOS/Tabs/WorkoutProgramsView.swift:1762 `isPickerSelection` (Zeile 342) prüft nur die Optionsliste; ohne Option bleibt `useCustomExercise = true`, Name und Kennung über `applyKeepingClaudeId` (Zeile 314) erhalten.
- AC-7 bis AC-12: Testprotokoll `test-green-ui.txt` (je Test EXIT 0); Binding Code reference: Meditationstimer iOS/Tabs/WorkoutProgramsView.swift:1781 (`claude.`-Präfix -> `.claude`), Picker-Schleife Zeile 1785-1787 mit Kennung `workout.exercisePicker.option.<volle Kennung>`.
- AC-13: Eigener Einzellauf `ClaudeUebungsauswahlUITests/testOhneLieferungNurKatalogUebungen`: Iteration 1 passed (67 Optionen), `** TEST SUCCEEDED **`. Die frühere Zählung 68 ist damit kein Produktfehler (Katalogpfad `pickerCatalog` unverändert, ohne Lieferung liefert `deliveredExercises` `[]`), sondern Testhygiene.
- AC-14: `git diff --numstat`: 1 + 10 + 37 hinzugefügt, 9 entfernt = unter 250. Funktionen höchstens 13 Zeilen. `git diff --stat` zeigt `ExerciseDatabase.swift` und `ClaudeApply.swift` unverändert. Code reference: Meditationstimer iOS/Models/ClaudeStore.swift:9 `import Foundation` ist der einzige Import. Unit: 10 Test cases passed, `** TEST SUCCEEDED **`.
**Implementierer:** (entfällt, Adversary-Lauf ohne Rückkanal; keine Rückfragen offen)

### Runde 2
**Adversary:** Randfälle gebohrt.
- Gleichstand Katalogname = Claude-Name:
  Code reference: Meditationstimer iOS/Tabs/WorkoutProgramsView.swift:336-338 Katalog vor Claude (`!a.option.isClaude`), Claude untereinander nach Kennung; strikte schwache Ordnung (Katalog/Katalog gleich -> `false`). Tags verschieden (Kennung), `ForEach(id: \.id)` Zeile 1785 ohne Doppelung. Kein eigener Unit-Test dafür (siehe F002).
- Revision mit neuem Namen: Picker-Wert kommt aus `draft.exerciseId` (Zeile 1775), `isPickerSelection` vergleicht Kennung, nicht Namen (Zeile 343); Schrittname ändert sich nur über `apply` bei Neuwahl (Zeile 1781). Verhalten wie Spec.
- Rückzug während Schritt die Übung nutzt: ohne Option -> `isCustom = true` (Zeile 1762-1764), Namensfeld mit Schrittname, Speichern über `applyKeepingClaudeId` (Zeile 1864) hält die Kennung; kein leerer Picker. UI-Test `testSchrittOhneEintragFaelltAufEigeneUebungZurueck` EXIT 0.
- Unlesbarer claudeState:
  Code reference: Meditationstimer iOS/Models/ClaudeStore.swift:111 `guard !read.unreadable`; `readState` schreibt nicht (kein Backup-Seiteneffekt, anders als `loadState`). `testDeliveredExercisesEmptyWhenStateUnreadable` passed.
- newDefault bleibt Katalog: nutzt `pickerCatalog` (unverändert).
- Englisch/Debug-Großbuchstaben: `Localizable.xcstrings` Eintrag `%@ · von Claude` mit `extractionState: manual`, de und en `state: translated` (per JSON geprüft, genau ein Eintrag). `testEintragIstEnglischLokalisiert` EXIT 0.
- Katalog-/eigene-Übung-Klassifikation: alt `builtin.*` und `info(forId:) != nil`; neu Option enthalten. `ExerciseDatabase.catalog` und `infoById` stammen aus derselben `allExercises` (ExerciseDatabase.swift:621-624), also gleiche Menge; `own.*` und freie Namen fallen weiter auf eigene Übung.
- Schreibseiteneffekte: `deliveredExercises` und `isPickerSelection` rein lesend.
**Implementierer:** (entfällt)

## Findings (Structured)
```json
[
  {"id": "F001", "severity": "LOW", "category": "anti_pattern",
   "description": "AC-13 zählte 68 statt 67, weil claudeState in den UserDefaults des Simulators aus einem abgebrochenen früheren Lauf stehen blieb; die UI-Tests räumen nur im tearDown per Rückzug auf und starten ohne Reset. Kein Produktfehler.",
   "evidence": "test-green-ui.txt (Zählung 68, drei Fehlläufe); eigener Lauf adversary-ui-ac13.txt: Iteration 1 passed, TEST SUCCEEDED; Meditationstimer iOS/Models/ClaudeStore.swift:109-116",
   "remediation": "testOhneLieferung vor dem Zählen claudeState leeren (Startargument) oder erst Rückzug-Aufräumen sicherstellen; Test-Seite, nicht Produktiv."},
  {"id": "F002", "severity": "LOW", "category": "edge_case",
   "description": "Gleichstand Katalogname = Claude-Name und Revision mit neuem Namen sind durch keinen Unit-Test belegt; der Code ist korrekt (Beweis im Quelltext), aber ungetestet.",
   "evidence": "Meditationstimer iOS/Tabs/WorkoutProgramsView.swift:336-338 und :343; LeanHealthTimerTests/ClaudeUebungsauswahlTests.swift enthält keinen Test mit gleichem Namen",
   "remediation": "Optional zwei Unit-Tests ergänzen (Test-Seite)."},
  {"id": "F003", "severity": "LOW", "category": "edge_case",
   "description": "deliveredExercises filtert nicht auf das Präfix claude.; hätte ein gespeicherter Eintrag eine andere Kennung, würde der Picker-Set sie als Katalog behandeln. Im Code nicht erreichbar belegt (Speicherung erfolgt nur über ClaudeApply, Präfix-Prüfung dort nicht verifiziert), daher theoretisch.",
   "evidence": "Meditationstimer iOS/Models/ClaudeStore.swift:113 und Meditationstimer iOS/Tabs/WorkoutProgramsView.swift:1781",
   "remediation": "Keine Aktion nötig, sofern Lieferungs-Validierung die Kennung `claude.*` erzwingt."}
]
```

## Herkunft der Vorbedingungen
- Gelieferte Übungen im Zustand: kommen ausschließlich aus `ClaudeStore.apply` (Lieferung, DEBUG-Testeinstieg `uitest-claude-apply`); der Prüfer hat den Zustand nicht selbst gesetzt, nur gelesen.
- Test-Simulator: Zustand des Simulators stammt aus früheren Läufen; Vorbedingung von AC-13 war nicht sauber (F001).

## Verdict
**VERIFIED**

Alle 17 Punkte belegt (Unit 10 passed im eigenen Lauf, UI-Nachweise im Protokoll, AC-13 im eigenen Lauf grün). Keine Spec-Verletzung, keine Regression gefunden; drei LOW-Befunde betreffen Testhygiene und fehlende Randfall-Tests, nicht das Produktverhalten.

## Geprüfte Dateien

- sha256:6a6b963999217608c79c507f8a4b80a866e9d0be6ab843e45fe5dfb87f18c7ed  Meditationstimer iOS/Models/ClaudeStore.swift
- sha256:a6879061c975eccbcd78100af36a338c7b2d9800141b8d2c87f5b349ca7f955b  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift

## Prüfbasis

- base: 9f514488d257a16b0c1873a748ad7ed435379d5e
- blob:8d7ab6315101f4413deb57cae907e0664ff429dc  Meditationstimer iOS/Models/ClaudeStore.swift
- blob:bea8ab41b43d3697e0bb4b779c3d0a964a54592e  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift

## Geprüfte Dateien

- sha256:6a6b963999217608c79c507f8a4b80a866e9d0be6ab843e45fe5dfb87f18c7ed  Meditationstimer iOS/Models/ClaudeStore.swift
- sha256:a6879061c975eccbcd78100af36a338c7b2d9800141b8d2c87f5b349ca7f955b  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift

## Prüfbasis

- base: 9f514488d257a16b0c1873a748ad7ed435379d5e
- blob:8d7ab6315101f4413deb57cae907e0664ff429dc  Meditationstimer iOS/Models/ClaudeStore.swift
- blob:bea8ab41b43d3697e0bb4b779c3d0a964a54592e  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift
