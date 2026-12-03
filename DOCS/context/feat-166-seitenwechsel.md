# Context: feat-166-seitenwechsel (#166, Epic #160 G6)

## Request Summary

Einseitige Workout-Übungen (Seitstütz, Ausfallschritt, Dehnungen) laufen künftig als **ein** Schritt mit Merkmal
„Seite“: erst rechts, dann links. Die Ansage sagt „Seite wechseln“, die Anzeige nennt die aktuelle Seite
(„rechte Seite“ / „linke Seite“). Heute muss man dafür zwei getrennte Übungen („… links“, „… rechts“) anlegen.

Gewählter Entwurf: Formenkatalog A2 (voll, PO-Auswahl an #159 vom 2026-12-02): „Ausfallschritt · rechte Seite“,
„danach: linke Seite · 30 s Pause“, Ansage „Seite wechseln“. **Achtung:** In #165 (G5) hat der PO die Karten-Darstellung
von A2 verworfen — die Ringe bleiben, nur die Ringmitte ändert sich. G6 muss sich daran ausrichten (Seite in/unter der
Ringmitte, nicht als Karte). Neuer Entwurf mit Heute/Entwurf/Alternative in `/20-analyse` nötig.

## Abhängigkeit (blockierend)

- **#165 (G5, Wiederholungen + „Fertig“)** ändert dieselben Stellen: `WorkoutPhase` (neues Feld `reps`), Helper
  `stepSeconds(isWork:)`, `checkProgress`, `advancePhase`, Ringmitte, Ansage, `PhaseEditorView`, `FlowStep.reps`.
  Stand 2026-12-03 12:05 MEZ: andere Sitzung (Arbeitsbereich wC), Phase 6/8, Branch `feat/165-wiederholungen`, noch nicht gemergt.
  Spec: `DOCS/specs/features/feature-165-wiederholungen.md` (auf dem #165-Branch). **G6 setzt auf dem gemergten
  #165-Stand auf**; Analyse/Spec/RED erst danach, sonst doppelte Konflikte in einer ~1900-Zeilen-Datei.
- Kombination Seite × Wiederholungen muss bedacht werden („12× rechts, Fertig, 12× links“).

## Related Files

| Datei | Relevanz |
|---|---|
| `Meditationstimer iOS/Tabs/WorkoutProgramsView.swift` | `WorkoutSet` 177–216 (synth. Codable), `WorkoutPhase` 219–267 (eigenes `init(from:)` 243–256 mit `decodeIfPresent`, `encode(to:)` 258–266, CodingKeys 238–240); Abspieler `SessionPhase` 436 (`.work(i)`, `.rest(i)`), State 471–477, `checkProgress` 1166–1189, `advancePhase` 1241–1281, `goToNextPhase` 1283–1307; Name `exerciseNameWithInfoButton` 1071, `nextExerciseNameWithInfoButton` 1094; „Übung n / m“, „Runde n / m“ 1043/1046; `getNextExerciseInfo` 1129–1149 (engl. Literale), `getNextAnnouncementText` 1207–1224, `nextAnnouncement` 1227–1239; `WorkoutAnnouncement.spokenText` 409–425; `SoundPlayer` (AVSpeechSynthesizer) 54/137; `@AppStorage("speakExerciseNames")` 464; Editor `PhaseEditorView` 1726–1870 (`workout.phaseEditor.exercisePicker`), `WorkoutSetEditorView` 1555–1725 |
| `Meditationstimer iOS/Models/FlowSpec.swift` | `FlowStep` (cue, seconds, text, say, untilTap; mit #165 `reps`), Brücke `init(_ set: WorkoutSet)` 67–76 |
| `Meditationstimer iOS/Services/ExerciseDatabase.swift` | `info(for:)` 13–30 entfernt Suffixe „ links/ rechts/ Left/ Right“; Katalog-Paare -links/-rechts: seitliche-planke, einbeiniges-kreuzheben, bulgarische-split-kniebeugen, quadrizeps-, hamstring-, hueftbeuger-, waden-, schulter-dehnung |
| `Meditationstimer iOS/Tabs/WorkoutTab.swift` | Speichern 437, Laden 425–435, Standardprogramme 875–935 (Core Circuit 893 mit „Seitliche Planke links/rechts“ 899–900) |
| `Meditationstimer iOS/Claude/ClaudeDelivery.swift`, `Models/ClaudeApply.swift` 164–183 | Claude-Programme: `ClaudeProgramStep` ohne Seite; Lieferformat-Erweiterung analog #193 wäre eigenes Issue |
| `Meditationstimer iOS/Localizable.xcstrings` | Ansage-Formate „Exercise %d of %d: %@“, „Last exercise: %@“, „Round %d of %d: %@“, „Last round: %@“ |

## Existing Patterns

- Optionales Feld an `WorkoutPhase` mit `decodeIfPresent`/`encodeIfPresent`, Altdaten ohne Migration gültig (hint, exerciseId; #165 `reps`).
- Optionales Feld an `FlowStep` mit Default `nil` + Golden-Test in `FlowSpecBridgeTests` (Pflicht laut CLAUDE.md).
- UI-Tests: `./Scripts/run-uitests.sh Klasse/Methode`, `enable-testing`, `HealthSheetHelper.handleProgramStartHealthPrompts`; Vorbild `WorkoutRepsUITests` (#165), `AtemSectionsUITests`.

## Dependencies / Dependents

- Upstream: #161 (FlowSpec, erledigt), #165 (G5, offen, blockierend).
- Downstream: Health-Dauer über `WorkoutSessionClock` (Wanduhr) — zusätzliche Seite verlängert nur die gemessene Zeit;
  Live Activity (`phaseEndDate`); `WorkoutSet.totalSeconds` muss beide Seiten zählen; Übungsliste/Gesamtdauer-Texte.

## Offene Fragen für die Analyse

- Ablauf je Seite: rechts Arbeit → (Pause?) → links Arbeit → Pause? Entwurf: „danach: linke Seite · 30 s Pause“.
- Darstellung der Seite in der Ringmitte (nach #165-Muster) und im Editor (Schalter „Beide Seiten“).
- Bestehende Paare („… links“/„… rechts“) im Standardprogramm umstellen oder lassen (Altdaten nicht anfassen?).
- Ansagetext genau: „Seite wechseln“ (DE) / EN-Übersetzung.

## Risks

- Konflikt mit #165 in derselben großen Datei → erst nach Merge von #165 weiter.
- Zustandsmaschine `SessionPhase` bekommt eine dritte Dimension (Seite) → Fortschritt, Gesamtring, Live Activity, „als Nächstes“-Text.
- Budget 250 App-Zeilen: Modell + Abspieler + Editor + Texte, knapp, wenn Standardprogramme umgebaut werden.
