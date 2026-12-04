---
entity_id: feature-165-wiederholungen
type: feature
created: 2026-12-03
updated: 2026-12-03
status: draft
workflow: feat-165-wiederholungen
issue: 165
epic: 160
parent: workouts
---

# Workout-Übung mit Wiederholungen statt Sekunden (#165, Epic #160 G5)

## Approval

- [ ] Approved

Freigabe dieser Spec durch den PO.

## Purpose

Eine Workout-Übung kann statt einer Sekundendauer eine Wiederholungszahl haben („12×“). Im Abspieler läuft dafür kein Countdown: Henning führt die Wiederholungen aus und tippt „Fertig“, dann geht es mit Pause oder nächster Übung weiter. Die tatsächliche Dauer misst die App wie bisher nach Wanduhr (mit Pausen) und übergibt sie an Apple Health. Zeitbasierte Übungen bleiben unverändert.

Was Henning merkt: Im Bearbeiten-Blatt einer Übung wählt er „Zeit“ oder „Wiederholungen“. Beim Abspielen steht „12×“ groß in den Ringen, daneben „Pause“ und „Fertig“.

## Source

- Analyse: `DOCS/context/feat-165-wiederholungen.md` (Abschnitt „Analysis“, Variante A gewählt)
- PO-Freigabe des Entwurfs 2026-12-03 (Kommentar am Issue #165, wörtliche Texte unten verbindlich); Entwurfsseite `DOCS/artifacts/feat-165-wiederholungen/entwurf.html`
- Design-Grundlage: `DOCS/adr/0001-inhaltsmodell-grundformen.md` (Grundform Ablauf), Vorbild „bis Tippen“: #163 (`AtemView`, Fehltipp-Sperre 1 s)
- Bestehende Spec: `openspec/specs/features/workouts.md` (Programme, HealthKit)

## PO-Entscheidungen (verbindlich, wörtlich)

Anzeige während der Übung (in den Ringen):

- Ringmitte: große „12×“ statt der Flamme; darunter Übungsname mit ⓘ und die Zeile „Wiederholungen“.
- Innerer Ring voll.
- Darunter „Übung n / m“ und „Runde n / m“.
- Knöpfe nebeneinander: „Pause“ (rot) und „Fertig“ (violett).

Bearbeiten:

- Im Abschnitt „Belastung“ ein Umschalter „Zeit | Wiederholungen“.
- Bei „Wiederholungen“ ein Rad „Anzahl“ von 1 bis 99, Zahlen mit „×“.
- Die Pause (Erholung) bleibt in Sekunden.

Texte (wörtlich, DE; EN-Übersetzung ergänzt der Localizer):

| Ort | Text |
|---|---|
| Umschalter | „Zeit“, „Wiederholungen“ |
| Rad | „Anzahl“, Werte „12×“ |
| Unter der Zahl im Abspieler | „Wiederholungen“ |
| Ringmitte | „12×“ |
| Knopf | „Fertig“ |
| Gesamtdauer einer Übung im Editor | „12× + 15s“ (Wiederholungen + Erholung) |
| Übungsliste (Phasenzeile) | „12×“ statt „30s“ |
| Programm-Gesamtdauer bei Wiederholungsübungen | „… min + Wdh.“ |

Verhalten:

- „Fertig“ wirkt erst 1 s nach Übungsbeginn (Fehltipp-Sperre) und ist während „Pause“ gesperrt.
- Kein Countdown-Ton bei Wiederholungsübungen.
- Ansage zu Übungsbeginn: nur der Name (keine gesprochene Zahl).
- Sperrbildschirm (Live Activity) zeigt die Programm-Restzeit; Widget bleibt unverändert.
- Health: Dauer wie bisher über `WorkoutSessionClock` (Wanduhr mit Pausen), keine Änderung.

## Architektur-Entscheidung (ADR)

**ADR-Nr.:** keine.

**Entscheidung (Variante A):** Ein optionales Feld `reps` an `WorkoutPhase` (Arbeitsphase) plus `FlowStep.reps`. `reps` hat Vorrang vor `workDuration`. Kein Enum-Datenmodell, kein Versions-Schema: Das JSON in UserDefaults `workoutProgramSets` wird um ein optionales Feld erweitert, Altdaten bleiben ohne Migration gültig. Ein Wiederholungs-Arbeitsschritt hat keine feste Dauer und zählt 0 s in der Gesamtdauer (wie „Halten bis Tippen“ in #163).

**Health:** Keine Änderung. `WorkoutSessionClock` misst Start, Ende und Pausen nach Wanduhr; ein per Tipp beendeter Schritt erzeugt dieselbe Messung wie ein zeitgesteuerter.

## Alternativen (verworfen)

- **Variante B (A + Claude-Lieferformat mit `reps` in `program_create`):** 5–6 Dateien, ~200–240 Zeilen; der Server-Vertrag liegt außerhalb dieses Repos und muss abgestimmt werden. Eigenes Issue #193.
- **Variante C (Modell und Abspieler ohne Editor):** ~80 Zeilen, aber für Henning nicht nutzbar, weil er Wiederholungsübungen nicht anlegen kann.
- **Anzeige als Karte ohne Ringe (Formenkatalog-Entwurf A2):** vom PO verworfen; die Ringe bleiben wie bei allen Übungen, nur die Mitte ändert sich.
- **Schalter statt Umschalter im Editor („Wiederholungen verwenden“):** verworfen; der Umschalter „Zeit | Wiederholungen“ zeigt beide Möglichkeiten gleichrangig.
- **Geschätzte Dauer je Wiederholung im Gesamtring:** verworfen; erfunden und unzuverlässig. Stattdessen 0 s und der Zusatz „+ Wdh.“.
- **Enum-Datenmodell (`enum Exertion { time, reps }`):** verworfen; würde das gespeicherte JSON brechen und Altdaten-Migration erzwingen.

## Dependencies

| Abhängigkeit | Art | Hinweis |
|---|---|---|
| #161 FlowSpec-Brücke, #163 `untilTap` | Bestand | Vorbild für optionales Feld, Golden-Test Pflicht |
| `WorkoutSessionClock`, `HealthKitManager.logWorkout` | Bestand | unverändert |
| Live Activity (`phaseEndDate`, Widget) | Bestand | `phaseEndDate = nil` bei Wiederholungen; Widget fällt auf `endDate` zurück, Widget unverändert |
| #166 (G6 Seitenwechsel) | Folge | baut auf demselben Abspieler auf; nicht Teil dieses Schritts |
| #193 Claude-Lieferformat mit Wiederholungen | Folge | nicht Teil dieses Schritts |

## Scope

In Scope:

- `WorkoutPhase.reps: Int?` mit Decoding/Encoding und Gültigkeitsgrenze 1…99.
- Schrittdauer-Helper statt der fünf Stellen `isWork ? workDuration : restDuration`.
- Abspieler: „12×“ in der Ringmitte, Knopf „Fertig“ neben „Pause“, 1-s-Sperre, kein Countdown-Ton, kein Auto-Ende bei Wiederholungs-Arbeitsschritten, Live Activity ohne Phasenende.
- Editor: Umschalter „Zeit | Wiederholungen“, Rad „Anzahl“, Gesamtdauer-Text.
- Übungsliste und Programm-Gesamtdauer-Texte.
- `FlowStep.reps` und Brücke `FlowSpec(WorkoutSet)`.

Nicht in Scope:

- Claude-Lieferformat mit Wiederholungen (#193), Seitenwechsel (#166).
- Schätzung der Wiederholungsdauer im Gesamtring, gesprochene Zahl, Widget-Umbau, Enum-Datenmodell.
- Watch-App und Widget.

## Affected Files

App-Code, erwartet **≈ 120–160 Zeilen** (Grenze 250; Tests zählen nicht). Funktionen ≤ 50 Zeilen.

- `Meditationstimer iOS/Tabs/WorkoutProgramsView.swift` (MODIFY, ca. +110–140): `WorkoutPhase.reps`, Helper `stepSeconds(isWork:)`, Gesamtdauer; Abspieler (`checkProgress`, `advancePhase`, Fertig-Knopf, Ringmitte, Live Activity); Editor (`PhaseEditorView`: Umschalter, Rad, Texte); Phasenzeile.
- `Meditationstimer iOS/Models/FlowSpec.swift` (MODIFY, ca. +6): `FlowStep.reps: Int? = nil`; Brücke `FlowSpec(WorkoutSet)` setzt bei `reps` `seconds: 0, untilTap: true, reps: n`.
- `Meditationstimer iOS/Tabs/WorkoutTab.swift` (MODIFY, ca. +5, falls die Listen-Gesamtdauer dort gebildet wird): Text „… min + Wdh.“.
- `Meditationstimer iOS/Localizable.xcstrings` (MODIFY): neue Texte DE und EN (`extractionState: manual`, `state: translated`, siehe Memory zu Großbuchstaben im Debug).

Tests (zählen nicht zum Budget):

- `LeanHealthTimerTests/WorkoutPhaseMigrationTests.swift` (MODIFY)
- `LeanHealthTimerTests/FlowSpecBridgeTests.swift` (MODIFY)
- `LeanHealthTimerTests/WorkoutRepsFinishGateTests.swift` (CREATE)
- `LeanHealthTimerUITests/WorkoutRepsUITests.swift` (CREATE, Vorbild `AtemSectionsUITests`)

## Festlegungen (Tech Lead)

Verbindlich ist das beschriebene Verhalten; Namen dürfen nur mit Begründung im RED-Bericht abweichen.

1. **Modell:** `WorkoutPhase.reps: Int?`. Decoding mit `decodeIfPresent`; ein Wert außerhalb 1…99 wird zu `nil` (Phase bleibt zeitbasiert). Encoding mit `encodeIfPresent`: `nil` wird nicht kodiert. `reps` hat Vorrang vor `workDuration`; `workDuration` bleibt gespeichert (Rückschalten im Editor auf „Zeit“ setzt `reps = nil`, `workDuration` behält den letzten Wert).
2. **Helper:** `stepSeconds(isWork:)` liefert `0` für Arbeitsschritt mit `reps`, sonst `workDuration` bzw. `restDuration`. Alle fünf Stellen im Abspieler nutzen ihn. `WorkoutSet.totalSeconds` zählt Wiederholungs-Arbeitsschritte mit 0 s.
3. **Wiederholungs-Arbeitsschritt im Abspieler:** `checkProgress` löst kein Auto-Ende aus und spielt keinen Countdown-Ton. Erholungsschritte derselben Phase bleiben zeitbasiert, einschließlich Countdown-Ton und Auto-Ende. „Fertig“ ruft `advancePhase` auf.
4. **Fehltipp-Sperre:** reine Funktion (z. B. `RepsFinishGate.isAllowed(stepElapsed:isPaused:)`): erlaubt nur bei `stepElapsed >= 1.0` und nicht pausiert. Vorbild Atem (`AtemView`, 1 s). Der Knopf „Fertig“ bleibt sichtbar, ist gesperrt aber `disabled`.
5. **Ringe:** Der innere Ring ist bei Wiederholungs-Arbeitsschritten voll. Der äußere Gesamtring bleibt wie bisher (Programmfortschritt über zeitbasierte Anteile).
6. **Ansage und Ton:** Zu Übungsbeginn wird nur der Name gesprochen. Kein Countdown-Ton. Die Gongs für Programmstart/-ende bleiben.
7. **Live Activity:** Bei Wiederholungs-Arbeitsschritt `phaseEndDate = nil`; das Widget zeigt dann die Programm-Restzeit aus `endDate`. Das Widget wird nicht geändert.
8. **Editor:** Umschalter „Zeit | Wiederholungen“ im Abschnitt „Belastung“. „Zeit“ zeigt das bisherige Rad (1…600 s), „Wiederholungen“ das Rad „Anzahl“ (1…99, Anzeige „n×“, Standard 12). Rad „Erholung“ bleibt unverändert.
9. **Gesamtdauer im Editor:** bei Wiederholungen „12× + 15s“, sonst wie bisher. **Phasenzeile:** „12×“ statt „30s“. **Programm-Gesamtdauer:** enthält das Programm mindestens eine Wiederholungsübung, steht „… min + Wdh.“ (Minuten aus den zeitbasierten Anteilen).
10. **FlowSpec:** `FlowStep.reps: Int? = nil`. Brücke `FlowSpec(WorkoutSet)`: Arbeitsschritt mit `reps` wird `FlowStep(seconds: 0, untilTap: true, reps: n)`, Erholungsschritt bleibt zeitbasiert. Zählt 0 s in `FlowSpec.totalSeconds`.
11. **Health:** keine Codeänderung; die Dauer ergibt sich aus `WorkoutSessionClock`.

## Accessibility-Kennungen (neu)

| Kennung | Element |
|---|---|
| `workout.phaseEditor.modePicker` | Umschalter „Zeit | Wiederholungen“ im Phasen-Editor |
| `workout.phaseEditor.repsPicker` | Rad „Anzahl“ |
| `workout.training.repsCount` | große „12×“ in der Ringmitte (Label = „12×“) |
| `workout.training.repsLabel` | Zeile „Wiederholungen“ unter der Zahl |
| `workout.training.doneButton` | Knopf „Fertig“ |
| `workout.setEditor.phaseRow.<index>` | Bestand; Zeilentext „12×“ prüfbar |

Bestehende Kennungen (`workout.programRow.<Name>.start`, `workout.setEditor.save`, `workout.phaseEditor.save` usw.) bleiben unverändert.

## Expected Behavior

- Input: Eine Phase mit `reps = n` (1…99) in einem Programm; Start des Programms.
- Output: Im Abspieler zeigt die Ringmitte „n×“, der Name nennt die Übung, „Fertig“ beendet die Übung nach frühestens 1 s; es folgen Erholung (zeitbasiert) und nächste Übung. Ohne `reps` verhält sich alles wie heute.
- Side effects: Ein optionales Feld im JSON `workoutProgramSets`; Health-Eintrag mit gemessener Wanduhrdauer wie bisher. Keine neuen Permissions, keine neuen AppStorage-Keys, keine neuen Audio-Dateien, neue Texte in `Localizable.xcstrings` (DE/EN).

## Acceptance Criteria

„Unit-M“ = `WorkoutPhaseMigrationTests`, „Unit-F“ = `FlowSpecBridgeTests`, „Unit-G“ = `WorkoutRepsFinishGateTests`, „UI“ = `WorkoutRepsUITests`.

- **AC-1 (Unit-M): Altdaten bleiben gültig.** Given gespeichertes JSON einer Phase ohne `reps`, When dekodiert, Then ist `reps == nil` und `workDuration`/`restDuration` unverändert. Test: `testLegacyPhaseWithoutRepsDecodes`.
- **AC-2 (Unit-M): Round-Trip.** Given eine Phase mit `reps = 12`, When kodiert und dekodiert, Then ist `reps == 12`; Given `reps == nil`, Then enthält das JSON den Schlüssel `reps` nicht. Test: `testRepsRoundTripAndNilNotEncoded`.
- **AC-3 (Unit-M): Gültigkeitsgrenze.** Given JSON mit `reps` 0, -3, 100, 500, When dekodiert, Then `reps == nil`; bei 1 und 99 bleibt der Wert. Test: `testRepsOutsideRangeBecomesNil`.
- **AC-4 (Unit-M): Vorrang und Schrittdauer.** Given Phase mit `reps = 12`, `workDuration = 30`, `restDuration = 15`, Then `stepSeconds(isWork: true) == 0` und `stepSeconds(isWork: false) == 15`; ohne `reps` ist der Arbeitsschritt 30 s. Test: `testRepsTakesPrecedenceOverWorkDuration`.
- **AC-5 (Unit-M): Gesamtdauer.** Given ein Set mit zeitbasierter Phase (30 s + 10 s) und einer Wiederholungsphase (`reps` 12, Erholung 15 s), 2 Runden, Then ist `totalSeconds` = Summe der zeitbasierten Anteile plus Erholung ohne Arbeitszeit der Wiederholungsphase. Test: `testTotalSecondsCountsRepsStepAsZero`.
- **AC-6 (Unit-F): Golden-Test Brücke.** Given `WorkoutSet` mit einer Wiederholungsphase, When `FlowSpec(WorkoutSet)`, Then enthält der Arbeitsschritt `seconds == 0`, `untilTap == true`, `reps == n`, der Erholungsschritt `seconds == restDuration`, `reps == nil`, und `totalSeconds` zählt 0 für den Arbeitsschritt; zeitbasierte Sets liefern unverändert dieselbe Struktur wie bisher (Altgolden). Tests: `testWorkoutRepsPhaseBridgesToUntilTapStepWithReps`, `testTimedWorkoutBridgeUnchanged`.
- **AC-7 (Unit-G): Fehltipp-Sperre.** Given Schrittbeginn, When `RepsFinishGate.isAllowed` bei 0,0 s, 0,99 s, 1,0 s, 5 s und jeweils pausiert/nicht pausiert, Then ist „Fertig“ nur bei ≥ 1,0 s und nicht pausiert erlaubt. Test: `testFinishGateRespectsOneSecondAndPause`.
- **AC-8 (Unit-G): Kein Ton, kein Auto-Ende.** Given ein Wiederholungs-Arbeitsschritt (reiner Entscheidungshelfer des Abspielers), When 0, 3, 60, 3600 s vergangen sind, Then meldet der Helfer weder „Countdown-Ton fällig“ noch „Schritt beendet“; bei einem Erholungsschritt derselben Phase (15 s) meldet er Ton bei ≤ 3 s und Ende bei ≥ 15 s. Test: `testRepsWorkStepNeverAutoEndsOrBeeps`, `testRestStepOfRepsPhaseStaysTimed`.
- **AC-9 (UI): Wiederholungsübung anlegen.** Given Start mit `enable-testing`, When in einem neuen Programm eine Phase angelegt, `workout.phaseEditor.modePicker` auf „Wiederholungen“ gestellt und die Anzahl 12 gewählt wird, Then zeigt die Phasenzeile „12×“ und nicht „30s“. Test: `testWiederholungsuebungAnlegenZeigt12x`.
- **AC-10 (UI): Programm abspielen mit „Fertig“.** Given ein Programm mit Wiederholungsübung (12×, Erholung 5 s) und einer zweiten Übung, When gestartet (Health-Blätter über `HealthSheetHelper`), Then sind `workout.training.repsCount` mit „12×“ und `workout.training.repsLabel` sichtbar, `workout.training.doneButton` ist nach > 1 s tippbar, nach Tipp folgt die Erholung, und die Ringmitte zeigt nicht mehr „12×“; es springt nicht von selbst weiter (Beobachtung ≥ 6 s vor dem Tipp). Test: `testFertigBeendetWiederholungsuebungUndGehtWeiter`.
- **AC-11 (UI): „Fertig“ gesperrt in Pause und in der ersten Sekunde.** Given AC-10 während der Wiederholungsübung, When „Pause“ getippt wird, Then ist `workout.training.doneButton` nicht aktiv (`isEnabled == false`); nach „Weiter“ wird er wieder aktiv. Test: `testFertigWaehrendPauseGesperrt`.
- **AC-12 (UI): Zeitübung unverändert.** Given ein Programm nur mit zeitbasierten Phasen, When gestartet, Then gibt es weder `workout.training.repsCount` noch `workout.training.doneButton`. Test: `testZeitUebungZeigtKeinFertig`.
- **AC-13 (Build, Budget): Reinheit, Build, Budget.** iOS, Watch und Widget bauen; Widget-Dateien unverändert (Diff leer); App-Diff höchstens 250 Zeilen (erwartet 120–160), keine Funktion über 50 Zeilen; neue Texte DE und EN vorhanden; Protokoll `Executed N tests` mit N ≥ 1; Bestand (`WorkoutCountdownUITests`, `WorkoutHintUITests`, `ProgrammFreigabeUITests`, `AtemSectionsUITests`, `WorkoutSessionClockTests`, `ClaudeApplyTests`, `ClaudeDeliveryDecodingTests`) grün.

## Randfälle

- **Programm nur mit Wiederholungsübungen:** Gesamtdauer „0 min + Wdh.“ ist zulässig; die Live-Activity-Restzeit ergibt sich aus den Erholungen.
- **Pause während der Wiederholungsübung:** die Wanduhr-Pause wird wie bisher von `WorkoutSessionClock` ausgeklammert.
- **Doppeltipp auf „Fertig“:** der zweite Tipp trifft die Sperre der nächsten Übung (1 s) und springt nicht über sie hinweg.
- **Letzte Übung der letzten Runde:** „Fertig“ beendet das Programm wie das Ablaufen einer zeitbasierten Phase (Ende-Gong, Health-Eintrag).
- **Rückschalten auf „Zeit“ im Editor:** `reps = nil`, vorheriger `workDuration`-Wert bleibt.
- **Claude-Lieferung (heute):** liefert kein `reps`; unveränderte Lieferungen bleiben gültig, vorhandene Wiederholungsübungen werden von einer Lieferung nicht berührt.

## Test Plan

- [ ] Unit (`WorkoutPhaseMigrationTests`): AC-1 bis AC-5
- [ ] Unit (`FlowSpecBridgeTests`): AC-6 Golden-Test (Pflicht für neue Vorgaben)
- [ ] Unit (`WorkoutRepsFinishGateTests`, neu): AC-7, AC-8
- [ ] UI (`LeanHealthTimerUITests/WorkoutRepsUITests.swift`, neu, Vorbild `AtemSectionsUITests`): AC-9 bis AC-12; Aufruf `./Scripts/run-uitests.sh WorkoutRepsUITests/<Methode>` (immer mit Klasse); Startargument `enable-testing`; Health-Blätter über `HealthSheetHelper.swift` (`handleProgramStartHealthPrompts`); Tab-Knöpfe positionsbasiert; Nachweis nur mit `Executed N tests`, N ≥ 1
- [ ] Bestand grün (AC-13)
- [ ] RED-Beleg: neue Tests scheitern zuerst (Feld `reps`, Helper und Kennungen fehlen)
- [ ] Durchlauf als Nutzer im Simulator vor Übergabe: Wiederholungsübung anlegen, Programm starten, „12×“ in den Ringen sehen, „Fertig“ tippen, Programm beenden, Screenshots Dunkel und Hell (kein Gerät von Henning)

## Risiken

- **Altdaten im UserDefaults-JSON (kein Schema-Versioning):** optionales Feld mit `decodeIfPresent`, abgesichert durch AC-1 bis AC-3.
- **Abspieler ist zentral und groß (~1900 Zeilen):** Änderung bleibt lokal (Helper, ein Zweig in `checkProgress`, ein Knopf). Bei Überschreitung von 250 App-Zeilen STOP.
- **Live Activity ohne Phasenende:** Widget-Rückfall auf `endDate` ist im Code vorhanden, wird im Durchlauf im Simulator per Konsolen-Diagnose belegt (Live Activity im Simulator nur so belegbar).
- **Countdown-Ton:** darf nur bei Wiederholungs-Arbeitsschritten entfallen; AC-8 sichert die Erholung ab.
- **Subagent-Hintergrundläufe und Sperrdatei der UI-Tests:** vor jedem UI-Lauf `/tmp/meditationstimer-uitest.lock` prüfen.

## Definition of Done

- [ ] Build grün für iOS, Watch und Widget
- [ ] AC-1 bis AC-13 nachgewiesen, im Protokoll `Executed N tests` mit N ≥ 1
- [ ] Vollständige Unit-Suite und die genannten UI-Tests grün
- [ ] App-Diff ≤ 250 Zeilen, Funktionen ≤ 50 Zeilen, Widget unverändert
- [ ] Adversary-Prüfung: Verdict VERIFIED
- [ ] `openspec/specs/features/workouts.md` um Wiederholungsübungen ergänzt; `CLAUDE.md` Abschnitt Ablauf-Modell um `FlowStep.reps`
- [ ] Durchlauf als Nutzer im Simulator belegt
- [ ] Änderungen am Gerät von Henning: keine, kein Start auf seinen Geräten

## Changelog

- 2026-12-03: Initial spec created (G5, Variante A; PO-Freigabe des Entwurfs 2026-12-03).
