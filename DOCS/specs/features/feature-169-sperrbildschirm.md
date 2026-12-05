---
entity_id: feature-169-sperrbildschirm
type: feature
created: 2026-12-05
updated: 2026-12-05
status: draft
workflow: feat-169-sperrbildschirm
issue: 169
epic: 160
parent: widget
---

# Sperrbildschirm und Dynamic Island bei Workout-Schritten (#169, Epic #160 G9)

## Approval

- [ ] Approved

Freigabe dieser Spec durch den PO.

## Purpose

Der Sperrbildschirm und die aufgeklappte Dynamic Island zeigen bei Workout-Programmen, was gerade zu tun ist: bei einer Wiederholungs-Übung den Namen und „12×“ mit der Zeit seit Beginn, bei einer beidseitigen Übung die Seite, im Wechsel-Fenster „Seite wechseln“. Heute zeigt der Sperrbildschirm nur zwei Zeiten; bei „12×“ läuft die Programm-Restzeit vor dem Ende auf 0:00, weil Wiederholungen 0 Sekunden zählen, und die Seite ist nicht zu sehen.

Was Henning merkt: Über den Zeiten steht eine farbige Zeile mit dem Namen der Übung. Bei „12×“ steht groß „12×“, rechts klein, wie lange er schon dabei ist. Die Programm-Restzeit fehlt, solange noch eine Wiederholungs-Übung kommt.

## Source

- Kontext, Analyse, Variante B: `DOCS/context/feat-169-sperrbildschirm.md`
- PO-Freigabe des Entwurfs 2026-12-05 (Issue-Kommentar „Entwurf freigegeben (PO, 2026-12-05)“, #169); Entwurfsseite `DOCS/artifacts/feat-169-sperrbildschirm/entwurf.html`
- Basis: `DOCS/specs/features/feature-165-wiederholungen.md` (`WorkoutPhase.reps`, „Fertig“), `feature-166-seitenwechsel.md` (`SidePart`, Wechselzeit 5 s, `LiveStep`)
- Bestehende Spezifikation: `openspec/specs/platforms/widget.md`

Hinweis zum Wortlaut: Die Texte unten folgen dem Entwurf (Entwurfsseite) und dem Auftrag des PO. Der Wortlaut im Issue-Kommentar ist verbindlich; weicht er ab, gilt der Kommentar.

## PO-Entscheidungen (verbindlich)

Umfang:

- Nur Workout-Programme (`WorkoutProgramsView`). Atem (Abschnitte, „Halten bis Tippen“) ist abgespalten nach **#202 (G9b)**. Meditation, Atem und das alte Workout (`WorkoutTab`) bleiben unverändert: die neuen Felder sind dort `nil`, es gilt die heutige Darstellung.
- Tabu: `Tabs/MeditationTab.swift` (gehört #168), `Tabs/AtemView.swift`, `Tabs/WorkoutTab.swift`.
- Gilt für Sperrbildschirm und aufgeklappte Dynamic Island. Kompakt und minimal bekommen nur das, was unten ausdrücklich steht.

Darstellung (Schrift, Größen, Farben wie heute; neu ist die farbige Zeile in Workout-Orange):

- **W1 Wiederholungs-Übung:** farbige Zeile = Name der Übung, darunter groß „12×“; rechts klein die Zeit seit Schrittbeginn (zählt hoch, steht bei Pause still). Die Programm-Restzeit entfällt, solange im Programm noch eine Wiederholungs-Übung kommt, die aktuelle eingeschlossen.
- **W2 Seite läuft:** farbige Zeile „Ausfallschritt · Rechts“ bzw. „… · Links“ (EN „· Right“ / „· Left“); die Zeiten wie heute (Schrittzeit groß, Programm-Restzeit klein). Bei einer beidseitigen Wiederholungs-Übung gilt W1 mit dem Seitenzusatz in der Zeile.
- **W3 Wechsel-Fenster:** farbige Zeile „⇄ Seite wechseln“ (EN „⇄ Switch sides“); in der Dynamic Island steht das Wechsel-Zeichen (`arrow.left.arrow.right`) statt des Pause-Symbols.
- **Übung nur mit Zeit, einseitig:** farbige Zeile = Name der Übung, sonst wie heute.
- **Pause-Phase (Erholung):** keine farbige Zeile, Darstellung wie heute (Pause-Symbol, zwei Zeiten); die Programm-Restzeit entfällt auch hier, solange noch eine Wiederholungs-Übung kommt.

Texte (DE / EN):

| Ort | DE | EN |
|---|---|---|
| Seitenzusatz | Rechts | Right |
| Seitenzusatz | Links | Left |
| Wechsel-Zeile | ⇄ Seite wechseln | ⇄ Switch sides |
| Anzahl | 12× | 12× |

Der Übungsname steht, wie Henning ihn angelegt hat.

## Alternativen (verworfen)

- **Restzeit „≥ m:ss“ („mind. 6:20“) statt Ausblenden:** verworfen; die Zahl suggeriert ein Ende, das bei offenen Schritten nicht feststeht.
- **Nur Seite („Rechts“) ohne Namen der Übung:** verworfen; ohne Namen fehlt bei Wiederholungs-Übungen der Bezug.
- **Wechsel als „Gleich: Links“:** verworfen; „Seite wechseln“ sagt, was jetzt zu tun ist.
- **Nur `endDate` korrigieren (Variante A der Analyse):** verworfen; zeigt weder Seite noch Anzahl.
- **Atem im selben Issue (Variante C):** verworfen, siehe #202.
- **Regelmäßig minütlich aktualisieren, damit der Aufwärtszähler nicht selbst läuft:** verworfen; `Text(date, style: .timer)` läuft im Widget ohne App-Updates (Apple-Forum 733305/735124), Updates bleiben ereignisgesteuert.

## Architektur-Entscheidung (ADR)

**ADR-Nr.:** keine.

**Entscheidung:** `MeditationAttributes.ContentState` bekommt sechs optionale Felder; beide Kopien (`Meditationstimer iOS/MeditationActivityAttributes.swift` und `MeditationstimerWidget/MeditationActivityAttributes.swift`) bleiben im `ContentState` zeichengleich. Die App baut den fertig lokalisierten Text der farbigen Zeile selbst (`stepLabel`); das Widget zeigt nur an und braucht keine eigenen Texte (die Widget-Extension hat kein eigenes String-Katalog). Die Weiche im Widget läuft über `stepKind` statt nur über `phaseEndDate`. Fehlt `stepKind`, gilt exakt die bisherige Darstellung.

Neue Felder (alle optional, Synthesized-Codable, alte JSON ohne die Felder dekodiert weiter):

| Feld | Typ | Bedeutung |
|---|---|---|
| `stepLabel` | `String?` | Text der farbigen Zeile (Name, ggf. „ · Rechts“, oder „⇄ Seite wechseln“); nil = keine Zeile |
| `stepKind` | `String?` | `"timed"`, `"reps"` oder `"switch"`; nil = heutige Darstellung |
| `stepReps` | `Int?` | Anzahl für „12×“, nur bei `reps` |
| `stepStartDate` | `Date?` | Beginn des Wiederholungs-Schritts, um Pausenzeit bereinigt; Quelle des Aufwärtszählers, nur bei `reps` |
| `stepElapsed` | `Int?` | eingefrorene Sekunden seit Schrittbeginn, nur bei `reps` und Pause |
| `totalOpen` | `Bool?` | true = Programm-Restzeit ausblenden (noch eine Wiederholungs-Übung offen) |

**staleDate (festgelegt):** `LiveActivityController.update` setzt heute `staleDate` = jetzt + 15 s. Das Widget liest `isStale` nicht, die Anzeige wird also vom Code nicht abgeblendet; das System darf aber eine veraltete Aktivität kennzeichnen. Deshalb: Ist `stepKind == "reps"` oder die Aktivität pausiert, wird `staleDate = nil` gesetzt (offene Schritte haben kein Ende). Alle anderen Updates behalten 15 s (Verhalten wie heute, auch für Atem und Meditation).

**Gewählter Aktualisierungsweg:** ereignisgesteuert, kein Takt. Updates bei Schrittwechsel, Seitenwechsel (inkl. Wechsel-Fenster), „Fertig“ (löst Schritt- bzw. Seitenwechsel aus, deckt der bestehende `LiveStep`-Beobachter ab), Pause, Weiter, Rundenwechsel. Der Rundenwechsel braucht eine Erweiterung: `LiveStep` bekommt `round`, damit auch ein Programm mit nur einer Übung und Pause 0 s je Runde ein Update auslöst (neues `stepStartDate`).

**Health:** keine Änderung.

## Scope

### Affected Files

App-Code, erwartet **≈ 170–200 Zeilen** (Grenze 250; Tests zählen nicht). Funktionen ≤ 50 Zeilen. Fünf Swift-Dateien; die Text-Einträge im String-Katalog (`Meditationstimer iOS/Localizable.xcstrings`, zwei Schlüssel) sind Ressource, keine Programmzeilen, und zählen wie in #166 nicht zu den Dateien.

- `Meditationstimer iOS/MeditationActivityAttributes.swift` (MODIFY, ca. +10): sechs optionale Felder mit Kommentar.
- `MeditationstimerWidget/MeditationActivityAttributes.swift` (MODIFY, ca. +10): identische Felder.
- `Meditationstimer iOS/LiveActivityController.swift` (MODIFY, ca. +35): `struct LiveStepFields` (die sechs Felder, `static let none`), Parameter `step: LiveStepFields = .none` bei `start`, `requestStart`, `forceStart`, `update`; Weiterreichen in den `ContentState`; `staleDate`-Regel. Bestehende Aufrufer (Atem, Meditation, WorkoutTab) bleiben unverändert und übersetzbar.
- `MeditationstimerWidget/MeditationstimerWidgetLiveActivity.swift` (MODIFY, ca. +80): farbige Zeile, Weiche über `stepKind`, Aufwärtszähler `Text(stepStartDate, style: .timer)` bzw. eingefrorener Text, Programm-Restzeit ausblenden bei `totalOpen`, Wechsel-Zeichen statt Pause in Expanded-Leading, Compact und Minimal; Compact-Trailing zeigt bei `reps` den Aufwärtszähler statt `endDate`; Vorschau-Zustände für Wiederholungen, Seite, Wechsel.
- `Meditationstimer iOS/Tabs/WorkoutProgramsView.swift` (MODIFY, ca. +45): reiner Builder `LiveStepFields.workout(set:phase:part:round:stepStart:pausedElapsed:paused:)` (liegt als Erweiterung in dieser Datei, weil `SessionPhase`, `SidePart`, `WorkoutPhase` hier wohnen), Aufruf an den vier Stellen (Programmstart, `LiveStep`-Wechsel, Pause, Weiter), `LiveStep` um `round` erweitert.
- `Meditationstimer iOS/Localizable.xcstrings` (Ressource): Schlüssel `Right`, `Left` (DE „Rechts“, „Links“; `extractionState: manual`, `state: translated`, siehe Memory zu Großbuchstaben im Debug). „Switch sides“ besteht seit #166.

Nicht angefasst: `Tabs/MeditationTab.swift`, `Tabs/AtemView.swift`, `Tabs/WorkoutTab.swift`, `Services/SessionManager.swift`, Watch.

Tests (zählen nicht zum Budget):

- `LeanHealthTimerTests/LiveActivityContentStateTests.swift` (MODIFY): Decode alter JSON, Round-Trip, Feldgleichheit der Kopien
- `LeanHealthTimerTests/LiveStepFieldsTests.swift` (CREATE): Builder
- `LeanHealthTimerUITests/LiveActivityStepUITests.swift` (CREATE, Muster `testWorkoutLiveActivityDualTimerOnLockScreen` in `LeanHealthTimerUITests.swift` l.3206 und `WorkoutRepsUITests`)

## Dependencies

| Abhängigkeit | Art | Wofür |
|---|---|---|
| #165 Wiederholungen (`WorkoutPhase.reps`, `RepsFinishGate`) | erledigt | Wiederholungs-Schritt, „Fertig“ |
| #166 Seitenwechsel (`SidePart`, `switchSeconds`) | erledigt | Seite rechts/links, Wechsel-Fenster |
| ActivityKit, Widget-Extension (`MeditationActivityAttributes` in App und Widget) | System | Datenübergabe an Sperrbildschirm |
| #202 G9b Atem | Folge-Issue | nutzt dieselben neuen Felder |
| #168 Einstiegstext (`Tabs/MeditationTab.swift`) | parallel, andere Sitzung | nicht anfassen |

## Festlegungen (Tech Lead)

Verbindlich ist das beschriebene Verhalten; Namen dürfen nur mit Begründung im RED-Bericht abweichen.

1. **Felder:** wie Tabelle oben; `LiveStepFields` ist `Equatable` und trägt dieselben sechs Werte.
2. **Builder, Fälle** (Eingabe: Programm, aktuelle Phase `work(i)`/`rest(i)`, `SidePart`, Runde, Schrittbeginn, eingefrorene Sekunden, Pause):
   - Arbeit, Zeit, einseitig: `stepKind = "timed"`, `stepLabel = Name`.
   - Arbeit, Zeit, beidseitig, `.right`/`.left`: `"timed"`, `stepLabel = "<Name> · <Rechts|Links>"` (lokalisiert, Trenner „ · “ mit Leerzeichen).
   - Arbeit, Wiederholungen (`reps != nil`), `.right`/`.left` oder einseitig: `"reps"`, `stepReps = reps`, `stepLabel` wie oben (beidseitig mit Seitenzusatz), `stepStartDate = Schrittbeginn` (nicht pausiert) bzw. `stepElapsed = Sekunden` und `stepStartDate = nil` (pausiert).
   - Wechsel-Fenster (`.switching`), Zeit oder Wiederholungen: `"switch"`, `stepLabel = "⇄ " + „Switch sides“ lokalisiert`, keine Anzahl.
   - Erholung (`rest(i)`): `stepKind = nil`, `stepLabel = nil` (heutige Darstellung), `totalOpen` wird trotzdem gesetzt.
3. **`totalOpen`-Regel:** true, wenn ab dem aktuellen Schritt noch ein Wiederholungs-Arbeitsschritt offen ist: (a) die aktuelle Phase `work(i)` hat `reps != nil` (auch `.switching` und `.left` einer beidseitigen Wiederholungs-Übung, weil danach die linke Seite offen ist; nach dem Ende von `.left` schaltet der Zustand auf Erholung); (b) eine Phase mit Index > i in der aktuellen Runde hat `reps`; (c) bei Runde < `repetitions` hat irgendeine Phase `reps`. Programme ohne Wiederholungen: immer false (Wert false oder nil, Anzeige wie heute).
4. **`phaseEndDate` bleibt wie heute** (nil bei Wiederholungs-Arbeit, gesetzt in Wechselzeit und Zeit-Schritten, `SessionPhase.endDate(in:part:from:remaining:)`). `endDate` (Programm-Ende) bleibt unverändert berechnet; bei `totalOpen` wird es nicht angezeigt.
5. **Phasenwert** (`phase`): unverändert (1 = Arbeit, 2 = Erholung oder Wechsel). Das Wechsel-Zeichen wird aus `stepKind == "switch"` abgeleitet, nicht aus dem Phasenwert.
6. **Widget-Weiche:**
   - `stepKind == nil`: Code-Pfade wie heute (kein Unterschied in der Darstellung).
   - `stepLabel != nil`: farbige Zeile (Workout-Orange, Schrift klein, `.lineLimit(1)`, `.minimumScaleFactor(0.7)`) über dem großen Wert.
   - `reps`: links groß „<n>×“, rechts klein der Aufwärtszähler; pausiert als statischer Text aus `stepElapsed` (m:ss). Kein Programm-Countdown.
   - `timed`/`switch`: großer Wert = `Text(phaseEnd, style: .timer)`, rechts klein die Programm-Restzeit, sofern nicht `totalOpen == true`; dann entfällt die kleine Zeit (der große Wert bleibt).
   - Dynamic Island Expanded: wie Sperrbildschirm; Leading-Symbol: Flamme bei `timed`/`reps`, `arrow.left.arrow.right` bei `switch`, Pause bei Erholung; Compact- und Minimal-Symbol folgen derselben Regel; Compact-Trailing: `reps` → Aufwärtszähler.
7. **Aufwärtszähler:** `Text(stepStartDate, style: .timer)` (zählt bei vergangenem Datum aufwärts, ohne App-Updates). Eingefrorene Zahl nur bei Pause über `stepElapsed`.
8. **Fortsetzen nach Pause:** `stepStartDate = Jetzt − stepElapsed`, damit der Zähler dort weiterläuft, wo er stand.
9. **Aufrufstellen** in `WorkoutProgramsView`: `beginSessionAfterCountdown` (Start, Schritt 1, Runde 1), `onChange(of: LiveStep…)`, `togglePause` (Pause und Weiter). Schrittbeginn kommt aus `phaseStart` abzüglich `pausedPhaseAccum`.
10. **Lokalisierung:** Seitenzusatz über `NSLocalizedString("Right"|"Left", …)`, Wechsel-Zeile über `NSLocalizedString("Switch sides", …)` mit Präfix „⇄ “. Das Widget braucht keine neuen Schlüssel.
11. **Kompatibilität:** `LiveActivityController`-Signaturen behalten alle bisherigen Parameter; der neue Parameter hat den Vorgabewert `.none`. Der Nicht-iOS-Stub bleibt unverändert.

## Accessibility-Kennungen

Das Widget ist im UI-Test nicht ansprechbar (eigener Prozess). Keine neuen Kennungen. Der UI-Test nutzt die bestehenden Kennungen des Abspielers (`workout.training.doneButton`, `workout.training.repsCount`, `workout.training.sideLabel`, `workout.training.switchLabel`).

## Expected Behavior

- Input: Ein Workout-Programm (`WorkoutProgramsView`) läuft; Schritte wechseln, Seiten wechseln, „Fertig“, Pause, Weiter.
- Output: Sperrbildschirm und aufgeklappte Dynamic Island zeigen die farbige Zeile und die Zeiten nach W1 bis W3; ohne Wiederholungs-Übung im Programm und ohne beidseitige Übung sieht es bis auf die farbige Namenszeile aus wie heute.
- Side effects: sechs optionale Felder im `ContentState` (nur über die Prozessgrenze App ↔ Widget, nicht gespeichert); zwei neue Schlüssel im String-Katalog; keine neuen Permissions, keine neuen AppStorage-Keys, keine neuen Audio-Dateien, Health unverändert.

## Acceptance Criteria

„Unit-C“ = `LiveActivityContentStateTests`, „Unit-B“ = `LiveStepFieldsTests`, „UI“ = `LiveActivityStepUITests`. Je Kriterium ein Test.

- **AC-1 (Unit-C): Alte JSON bleibt gültig.** Given JSON eines `ContentState` ohne die neuen Felder (mit und ohne `phaseEndDate`), When dekodiert, Then sind alle sechs neuen Felder `nil`, die übrigen unverändert. Test: `testContentState_decode_withoutStepFields_backwardCompatible`.
- **AC-2 (Unit-C): Round-Trip.** Given ein `ContentState` mit allen sechs Feldern, When kodiert und dekodiert, Then sind sie gleich; Given alle `nil`, Then enthält das JSON keinen der sechs Schlüssel. Test: `testContentState_stepFields_roundTrip`.
- **AC-3 (Unit-C): Beide Attribut-Kopien gleich.** Given die Quelltexte der App-Kopie und der Widget-Kopie, When die `ContentState`-Felddeklarationen (alle `var`-Zeilen innerhalb von `ContentState`, ohne Kommentare und Leerraum) verglichen werden, Then sind sie gleich und enthalten die sechs Namen. Test: `testAttributeCopiesDeclareIdenticalContentStateFields`.
- **AC-4 (Unit-B): Zeit-Schritt einseitig.** Given eine Übung ohne `reps`, ohne `bothSides`, Phase `work`, Then `stepKind == "timed"`, `stepLabel == Name`, `stepReps == nil`, `stepStartDate == nil`. Test: `testTimedWorkStepHasNameLabel`.
- **AC-5 (Unit-B): Seite rechts und links.** Given eine beidseitige Zeitübung „Ausfallschritt“, When `.right` bzw. `.left`, Then `stepLabel` ist „Ausfallschritt · Rechts“ bzw. „Ausfallschritt · Links“ (DE-Bundle) und „… · Right“/„… · Left“ (EN-Bundle), `stepKind == "timed"`. Test: `testBothSidesStepLabelsContainSide`.
- **AC-6 (Unit-B): Wiederholungs-Schritt.** Given eine Übung `reps = 12`, einseitig, nicht pausiert, Schrittbeginn T, Then `stepKind == "reps"`, `stepReps == 12`, `stepStartDate == T`, `stepElapsed == nil`, `stepLabel == Name`. Test: `testRepsStepCarriesCountAndStart`.
- **AC-7 (Unit-B): Wiederholungs-Schritt mit Seite.** Given beidseitige Wiederholungs-Übung auf `.right` und `.left`, Then `stepKind == "reps"`, `stepReps == 12` und `stepLabel` mit Seitenzusatz. Test: `testBothSidesRepsStepKeepsCountAndSide`.
- **AC-8 (Unit-B): Wechsel-Fenster.** Given `.switching` (Zeit und Wiederholungen), Then `stepKind == "switch"`, `stepLabel == "⇄ Seite wechseln"` (DE) bzw. `"⇄ Switch sides"` (EN), `stepReps == nil`, `stepStartDate == nil`. Test: `testSwitchWindowHasSwitchKindAndLabel`.
- **AC-9 (Unit-B): Pause und Weiter bei Wiederholungen.** Given Wiederholungs-Schritt, 42 s seit Beginn, pausiert, Then `stepElapsed == 42` und `stepStartDate == nil`; Given dieselbe Übung nach Weiter bei Zeitpunkt N, Then `stepStartDate == N − 42 s` und `stepElapsed == nil`. Test: `testPausedRepsStepFreezesElapsedAndResumeRebasesStart`.
- **AC-10 (Unit-B): Erholung.** Given `rest(i)`, Then `stepKind == nil`, `stepLabel == nil` (heutige Darstellung). Test: `testRestStepHasNoStepLabel`.
- **AC-11 (Unit-B): `totalOpen`-Regel.** Given Programme: (a) nur Zeit-Übungen → `totalOpen` false/nil; (b) Reps-Übung ist die aktuelle → true; (c) Reps-Übung kommt später in derselben Runde → true; (d) Reps-Übung liegt nur davor in der letzten Runde → false; (e) Reps-Übung liegt davor, aber Runde < Gesamtrunden → true; (f) beidseitige Reps-Übung im Wechsel-Fenster oder auf `.left` → true; (g) Erholung nach der letzten Reps-Übung der letzten Runde → false. Test: `testTotalOpenFollowsRemainingRepsSteps` (Tabelle der sieben Fälle).
- **AC-12 (Unit-B): `staleDate`-Regel.** Given ein Aufruf mit `stepKind == "reps"` oder `isPaused == true`, Then ist das berechnete `staleDate` nil; Given `stepKind` `timed`/`switch`/nil und nicht pausiert, Then jetzt + 15 s. Der Entscheidungs-Helfer im Controller ist rein (`LiveActivityController.staleDate(step:isPaused:now:)`). Test: `testStaleDateIsNilForOpenOrPausedSteps`.
- **AC-13 (Unit-B): `LiveStep` löst bei Rundenwechsel aus.** Given zwei `LiveStep` mit gleicher Phase und gleichem Seitenanteil, aber `round` 1 und 2, Then sind sie ungleich. Test: `testLiveStepDiffersByRound`.
- **AC-14 (UI): Kette im Simulator.** Given Start mit `enable-testing`, ein Programm mit einer beidseitigen Wiederholungsübung (12×) und einer Zeitübung (Health-Blätter über `HealthSheetHelper`), When gestartet, App in den Hintergrund (Sperrbildschirm-Bild als Anhang), zurück, „Fertig“ rechts (nach > 1 s), Wechsel abwarten, „Fertig“ links, Then läuft die Kette ohne Absturz durch (`workout.training.repsCount` erscheint, `workout.training.switchLabel` erscheint, danach `repsCount` weg, Zeitübung läuft) und die App-Konsole enthält für jeden Schritt eine Zeile `[LiveActivity] UPDATE` mit `stepKind=reps` / `switch` / `timed`. Der Inhalt des Sperrbildschirms selbst ist im Simulator nicht per UI-Test auslesbar (Widget-Prozess); er wird beim Durchlauf (Test Plan) per Bildschirmfoto belegt. Test: `testWorkoutRepsAndSidesRunWithLiveActivityUpdates`.
- **AC-15 (UI): Kein Fehlverhalten bei einseitigem Zeitprogramm.** Given Programm nur mit einseitigen Zeitübungen (kurz, z. B. 4 s), When gestartet, Then läuft es bis zum Ende durch (Ende-Zustand sichtbar); in der Konsole steht `stepKind=timed` und nie `reps` oder `switch`. Test: `testTimedProgramKeepsTimedStepKindOnly`.
- **AC-16 (Build, Budget): Reinheit, Build, Budget.** iOS, Watch und Widget bauen; `Tabs/MeditationTab.swift`, `Tabs/AtemView.swift`, `Tabs/WorkoutTab.swift`, Watch unverändert (Diff leer); App-Diff höchstens 250 Zeilen (erwartet 170–200), keine Funktion über 50 Zeilen; neue Texte DE und EN vorhanden; Protokoll `Executed N tests` mit N ≥ 1; Bestand (`LiveActivityContentStateTests`, `WorkoutRepsUITests`, `WorkoutSidesUITests`, `testWorkoutLiveActivityDualTimerOnLockScreen`, `testWorkoutLiveActivityDynamicIslandExpanded`, `FlowSpecBridgeTests`) grün.

## Randfälle

- **Alte Aktivität im Umlauf (Update der App während einer laufenden Aktivität):** Die alte JSON dekodiert; neue Felder nil, Anzeige wie heute.
- **Programm mit einer einzigen Übung (reps), Pause 0 s, mehrere Runden:** neue Runde erzeugt neues `stepStartDate` über `LiveStep.round` (AC-13).
- **Beidseitige Wiederholungs-Übung:** zwei offene Schritte; im Wechsel-Fenster bleibt `totalOpen` true (links ist noch offen).
- **Letzte Übung ist eine Reps-Übung der letzten Runde:** `totalOpen` bis zum Ende true; nach „Fertig“ endet das Programm, die Aktivität wird beendet.
- **Sehr langer Name:** farbige Zeile einzeilig, verkleinert bis 0,7, danach gekürzt; kein Umbruch.
- **Reduce Motion, Dunkel/Hell:** keine Animation; Widget nutzt weiße Schrift auf dunklem Banner wie heute.
- **Fehlschlag von `Activity.request`:** wie heute (zwei Versuche, Log); die Felder ändern daran nichts.
- **Claude-Lieferung mit Wiederholungen oder Seiten:** nutzt denselben Abspieler und damit dieselbe Anzeige, ohne Sonderfall.

## Test Plan

- [ ] Unit (`LiveActivityContentStateTests`): AC-1 bis AC-3 (Decode alter JSON, Round-Trip, Feldgleichheit beider Attribut-Kopien)
- [ ] Unit (`LiveStepFieldsTests`, neu): AC-4 bis AC-13 (Builder für getimt, Wiederholungen, Seite rechts/links, Wechsel, „Fertig“ als Schrittwechsel, Pause/Weiter, `totalOpen`-Regel, `staleDate`, `LiveStep.round`)
- [ ] UI (`LeanHealthTimerUITests/LiveActivityStepUITests.swift`, neu): AC-14, AC-15; Aufruf `./Scripts/run-uitests.sh LiveActivityStepUITests/<Methode>` (immer mit Klasse); Startargument `enable-testing`; Health-Blätter über `HealthSheetHelper.swift`; Tab-Knöpfe positionsbasiert; Nachweis nur mit `Executed N tests`, N ≥ 1; Sperrbildschirm-Bild als Anhang wie in `testWorkoutLiveActivityDualTimerOnLockScreen`
- [ ] Bestand grün (AC-16), vollständige Unit-Suite
- [ ] RED-Beleg: neue Tests scheitern zuerst (Felder, `LiveStepFields`, `staleDate`-Helfer, `LiveStep.round` fehlen)
- [ ] Durchlauf als Nutzer im Simulator vor Übergabe: Programm mit „12×“ und beidseitiger Übung anlegen und starten, App in den Hintergrund, Sperrbildschirm und aufgeklappte Dynamic Island als Bild belegen (Aufnahme per `simctl recordVideo` und Einzelbild, Dunkel und Hell, siehe Memory „Simulator-Bilder per Video“); Wiederholungs-Zeile, Seite, Wechsel-Fenster und ausgeblendete Restzeit sichtbar; zusätzlich Konsolen-Diagnose der Updates (Memory „UI-Test: Meditation starten“). Kein Gerät von Henning.

## Risiken

- **Zwei Attribut-Kopien laufen auseinander:** Decode-Fehler, Aktivität verschwindet. Abgesichert durch AC-3 und identische Optional-Felder.
- **Widget-Extension ist ein eigener Prozess:** Inhalte nicht per UI-Test lesbar; deshalb Durchlauf mit Bildbeleg und Builder-Unit-Tests (Logik liegt in der App, das Widget zeigt nur an).
- **System fasst lokale Updates zusammen (Apple nennt keine feste Grenze):** nur ereignisgesteuerte Updates, kein Takt; Aufwärtszähler läuft ohne Updates.
- **`staleDate`:** Regel in AC-12 festgelegt; ändert Atem und Meditation nicht.
- **Funktionslänge:** `onChange(of: LiveStep…)` und `togglePause` sind schon lang; Builder und Hilfsfunktionen auslagern, damit keine Funktion über 50 Zeilen wächst.
- **Texte in Großbuchstaben im Debug-Build:** Schlüssel mit DE und EN eintragen (`extractionState: manual`, `state: translated`).
- **Subagent-Hintergrundläufe und Sperrdatei der UI-Tests:** vor jedem UI-Lauf `/tmp/meditationstimer-uitest.lock` prüfen.
- **Parallele Sitzung #168:** ändert `Tabs/MeditationTab.swift`; diese Spec fasst die Datei nicht an, kein Konflikt, aber nicht in dieselbe Zeile des Widgets (`ContentState`-Reihenfolge: neue Felder am Ende) eingreifen.

## Definition of Done

- [ ] Build grün für iOS, Watch und Widget
- [ ] AC-1 bis AC-16 nachgewiesen, im Protokoll `Executed N tests` mit N ≥ 1
- [ ] Vollständige Unit-Suite und die genannten UI-Tests grün
- [ ] App-Diff ≤ 250 Zeilen, Funktionen ≤ 50 Zeilen, `MeditationTab`, `AtemView`, `WorkoutTab`, Watch unverändert
- [ ] Adversary-Prüfung: Verdict VERIFIED
- [ ] `openspec/specs/platforms/widget.md` um die Schritt-Felder ergänzt; `CLAUDE.md` Abschnitt Ablauf-Modell um den Verweis auf `ContentState`-Felder und #202 (Atem folgt)
- [ ] Durchlauf als Nutzer im Simulator belegt (Bilder Sperrbildschirm und Dynamic Island)
- [ ] Änderungen am Gerät von Henning: keine, kein Start auf seinen Geräten

## Changelog

- 2026-12-05: Initial spec created (G9, PO-Freigabe des Entwurfs 2026-12-05; Atem abgespalten nach #202).
