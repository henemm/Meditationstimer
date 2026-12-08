# Bestandsaufnahme für Abschnitt 8 (Sprache, D9) und Abschnitt 7 App-Seite (#234)

Erhoben am 2026-12-07 (nur gelesen). Test-Pfade relativ zu `LeanHealthTimerUITests/`, App-Pfade relativ zu
`Meditationstimer iOS/`. Zeilennummern Stand a324488; vor Gebrauch per Suche bestätigen.

## Erzwungene Sprache je Datei

| Datei | Tests | `-AppleLanguages` |
|---|---|---|
| WorkoutCountdownUITests | 1 | Z.27 (en) |
| WorkoutHintUITests | 8 | Z.27 (Parameter, Standard de; en in Z.435) |
| WorkoutRepsUITests | 5 | Z.22 (de) |
| WorkoutSidesUITests | 5 | Z.23 (de) |
| WorkoutSoundUITests | 2 | keine, sucht aber deutschen und englischen Text; Z.68 `XCTAssertTrue(true)` |
| WorkoutTeileUITests | 6 | Z.101 (de) |
| ClaudeUebungsauswahlUITests | 7 | Z.114 (Parameter; en in Z.396) |
| ClaudeSpeichernUITests | 10 (7 Workout, 3 Atem: Z.240, 282, 529) | Z.109 (de) |
| ClaudeKennzeichenUITests | 7 (5 Workout, 2 Atem: Z.257, 278) | Z.127 (Parameter; en in Z.355) |
| ProgrammFreigabeUITests | 5 | Z.26 (en); Z.33–40 Neustart, falls trotzdem deutsch (`["Erfolge"]`) |
| KetteWorkoutUITests | 10 | keine (Vorbild) |

## Fehlende Kennungen (Element, App-Stelle)

Datei `Tabs/WorkoutProgramsView.swift`, soweit nicht anders genannt.

| # | Element | Stelle |
|---|---|---|
| A1 | Countdown-Text („Get ready...“), Zahl | `Views/CountdownOverlayView.swift:60`, Zahl `:51` |
| A2 | Ring-Text der Arbeitsphase („Exercise“) | `:1102` |
| A3 | Übungszähler „Exercise n / m“ | `:1135` |
| A4 | Schließen des Trainings (xmark; es gibt keinen Beenden-Knopf) | `:611-613`; frei `Tabs/WorkoutTab.swift:582-583` |
| A5 | Abbrechen im Countdown | `Views/CountdownOverlayView.swift:65-75` |
| A6 | Pause/Weiter (ein Knopf, Titel wechselt) | `:579-584`; frei `Tabs/WorkoutTab.swift:565` |
| A7 | Segmente Zeit/Wiederholungen | `:1999-2001` (Picker hat `workout.phaseEditor.modePicker`) |
| A8 | Überspringen im Belastungsblatt | `:751`; frei `Tabs/WorkoutTab.swift:667` |
| A9 | Gesamtdauer-Zeile im Schrittdialog („je Seite“) | `:2033-2037` |
| A10 | Fußzeile „Erst rechts, dann links.“ (steht unbedingt da) | `:1996` |
| A11 | Löschen im Programm-Editor / Schrittdialog | `:1828-1832`, `:2041-2044`, Bestätigung `:1833` |
| A12 | „Übung hinzufügen“ | `:1810-1817` |
| A13 | Textfeld Programmname | `:1770` |
| A14 | Programmname als Text in der Zeile | `:1490` |
| A15 | Info-Blatt: Überschriften und Claude-Text | `:1618`, `:1630`, `:1644`, `:1655-1658` |
| A16 | Schrittzeile im Programm-Info-Blatt (öffnet Übungs-Blatt) | `:1684-1710` |
| A17 | Kategorie im Übungs-Blatt | `Views/ExerciseDetailSheet.swift:33-39` |
| A18 | eigene Hinweisfenster (Health Access, Workout won't be saved, Not Saved to Health) | `Tabs/WorkoutTab.swift:195-236`, `:~636-646`; SwiftUI-`alert`, per Fenster und Knopfposition ansprechen |
| A19 | nächste Übung in der Pause (Name, Info-Knopf) | `:1243-1264` |
| A20 | freier Workout-Start | `Tabs/WorkoutTab.swift:382-389` |
| A22 | Fertig-Knöpfe in Blättern | `Views/ExerciseDetailSheet.swift:123`, `:1669` |
| – | Notizen im Übungs-Blatt | `Views/ExerciseDetailSheet.swift:77-91` |

Vorhanden sind u. a.: `workout.training.{doneButton,hint,roundLabel,repsCount,repsLabel,sideLabel,switchLabel,switchNext,
switchCountdown,exerciseName,infoButton}`, `workout.programRow.<Name>.{symbol,start,info,edit}`,
`workout.programInfo.description`, `workout.setEditor.{phaseRow.<i>,save}`, `workout.exercisePicker.{option.<id>,own}`,
`workout.phaseEditor.{exercisePicker,ownNameField,hintField,modePicker,repsPicker,bothSidesToggle,save}`,
`exerciseDetail.{effect,instructions}`, `diaryReadout`. Tabs: nur positionsbasiert.

## Tests, deren Gegenstand der Wortlaut ist (laut Spec auf Unit-Ebene verlegen)

- `WorkoutHintUITests`: `test_hintField_localized_german` (Z.427), `…_localized_english` (Z.434),
  `test_exercisePicker_showsOnlyCatalogNames_german` (Z.365); Katalognamen als Sollwert in
  `test_exercisePickerOption_isTappableById` (Z.281 „Liegestütze“) und `test_pickedExercise_persistsAfterRelaunch` (Z.308).
- `ClaudeUebungsauswahlUITests.testEintragIstEnglischLokalisiert` (Z.394).
- `ClaudeKennzeichenUITests.testNoClaudeHintInEnglish` (Z.353); `assertInfoSheet` (Z.202-220) sucht Überschriften.
- `WorkoutSidesUITests.testBeideSeitenAnlegenZeigtJeSeite` (Z.166); Seitenwechsel-Tests vergleichen „Rechte Seite“,
  „Linke Seite“, „Seite wechseln“, „als Nächstes: Linke Seite“ (Z.188-196, 214, 226, 257), wollen aber nur den Wechsel.
- `WorkoutTeileUITests`: Sollwerte der Rundenzeile mit „Runde“ (Z.315-357, 369-372), Seiten (Z.258-274),
  Textsuche nach Teilnamen im Editor (Z.395-397).
- `assertNoClaudeHint` in mehreren Dateien sucht „von Claude“/„from Claude“; `claudeOrigin.*`-Kennungen gibt es in der
  App nicht mehr.

## App-Befunde zur eigenen Übung

- `nameEn` wird gelesen (`Models/ClaudeDelivery.swift:14, 181`) und gespeichert (`Models/ClaudeApply.swift:54, 178`),
  aber nirgends angezeigt. Anzeige läuft über `ClaudeStore.storedExercise` (`Models/ClaudeStore.swift:100-104`) und
  `deliveredExercises` (`:107-114`), immer mit `name`. Katalognamen: `ExerciseDatabase.displayName(exerciseId:
  storedName:bundle:)` (`Services/ExerciseDatabase.swift:756-761`).
- `notes` wird im Übungs-Blatt angezeigt (ohne Kennung); Kategorie als `rawValue` (deutsches Literal,
  `Models/ExerciseInfo.swift:58-67`), Zuordnung `mapCategory` (`Models/ClaudeApply.swift:152-154`).
- `package` ist nirgends sichtbar; intern in `ClaudeOrigin` (`Models/ClaudeApply.swift:15-16, 66, 137-138`),
  Rücknahme je Paket (`:248-259`).
- `HealthSheetHelper.swift` sucht Systemdialoge und die eigenen Hinweisfenster zweisprachig über Text (Z.72-84,
  268-269, 290); gemeinsamer Helfer aller Bereiche.

## Dienst-Seite (erledigt, Commit 92b209b)

Paare `zusatz-s1-uebung-wandengel.json` (Basis `claude.wandengel-s1u0a0`, Varianten `name`, `name-en`, `kategorie`,
`wirkung`, `anleitung`, `notizen` mit `…s1u0a1` bis `…s1u0a6`, `update` mit gleichem Namen ändert `effect` und setzt
`notes`, `withdraw`) und `zusatz-s1-programm-eigene-uebung.json` („Schultern kurz“, Basis `claude.schultern-kurz-s1e0a0`,
je Übungs-Variante eine Programm-Variante `uebung-…` mit `…s1e0a1` bis `…s1e0a6`; 4 s Arbeit, 2 s Pause, eine Runde).
Dienst-Suite 1004 Tests, 0 rot. Übung und Programm mit eigener Übung bleiben Fassung `/1`.

Offen aus dem Dienst-Lauf: Die Spec nennt in Abschnitt 7 „nach `update()` der neue Name im Training“, Abschnitt 9
verlangt das Update mit gleichem Namen. Gewählt: gleicher Name; der UI-Test prüft nach `update()` die neue Wirkung im
Übungs-Blatt. Im Abschlusskommentar als Abweichung mit Grund nennen. `package` hat noch keinen Beleg in einem Paar.
