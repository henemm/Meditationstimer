# Kontext: feat-247-nachweis-meditation-workout (#247, S12 Schnitt 5)

Teil von #229 und Epic #160. Nachbesserung zu #235 (Meditation) und #234 (Workout) nach den Gegenprüfungen des Tech Lead
(2026-12-07 und 2026-12-08). Keine Verhaltensfehler gefunden; es fehlen Nachweise, Verbleibe und ein Test an ActivityKit.

## Ziel vor Ticket (Projektregel)
- **Bereiche:** Meditation (S2, S4, S5, S11) und Workout (S1).
- **Baustein:** Wirkungsnachweis der Lieferkette (D1 bis D14), kein neuer Baustein, keine neue Oberfläche.
- **Was die App schon kann:** alles Lieferbare läuft (#234, #235 ausgeliefert).
- **Echter Unterschied:** Nachweis vollständig (Kette statt handgeschriebenem JSON, Wirkung von `why`, Reihenfolge, Programmname,
  Übergabe an ActivityKit, Sprache) und jeder Befund mit Verbleib.

## Grenzen des Auftrags
- Gewohnheiten (Karten, Tracker, Challenges, App und Tests) gehören #233 (iMac): tabu. Erinnerung gehört #246: tabu
  (`LoeschenRueckfrageUITests`, `ReminderListUITests`, `Reminder*`, `s10-*.json`, `server/test/vertrag.test.ts`, `Scripts/test-vertrag.sh`).
- Vor jedem xcodebuild/UI-Lauf `/tmp/heavy-build.lock` und `/tmp/loose-ends-testlauf.lock` per `mkdir`, nach jedem Lauf frei;
  nie fremde Läufe beenden; Bilder per `recordVideo`.
- Keine weitere Sitzung; Kontext klein halten (`workflow.py chain` übergibt sonst selbst, siehe Memory chain-handoff).

## Bestandsaufnahme (2026-12-08, Explore-Teilagent, gelesen am Stand c5148fb)

### Live Activity (AC-3)
- `Meditationstimer iOS/LiveActivityController.swift` (242 Zeilen): `start` ruft `Activity.request(attributes:content:)` (:89),
  `update` ruft `activity?.update(ActivityContent(state:staleDate:))` (:170); beide bauen den Zustand über
  `nonisolated static contentState(...)` (:219). Keine austauschbare Übergabestelle; `activity` ist konkret.
- Aufrufer: Workout `WorkoutProgramsView.swift:828/850`, frei `WorkoutTab.swift:616/738`, Atem `AtemView.swift:611/670/1133`,
  Meditation `MeditationTab.swift:477/503`. DEBUG-Prüfelement `atem.session.liveStep` (`AtemView.swift:720`) zeigt nur, was die App
  selbst schreibt.
- Unit: `LiveActivityContentStateTests` (13), `LiveStepFieldsTests` (11), `LiveStepFieldsBreathTests` (9). UI: `LiveActivityStepUITests` (2).
- Simulator: `Activity.request` gelingt (Memory #15: „vorgefunden: 1“); Dynamic Island im Bildschirmfoto nicht sichtbar.
  Recherche: kein von Apple dokumentiertes Testmuster für `Activity.request` in XCTest (Apple-Forum).

### Ältere Workout-UI-Tests (AC-7)
| Datei | Tests | Lieferung |
|---|---|---|
| WorkoutTeileUITests | 6 | `Contracts/deliveries/valid/` + Tabata von Hand verpackt (:76, :85-94) |
| WorkoutHint/Reps/Sides | 6/5/5 | keine (Vorgabe „Core Circuit“, eingefrorener Editor) |
| WorkoutCountdown, ProgrammFreigabe | 1/5 | keine („Tabata Classic“) |
| WorkoutSound | 2 | keine (freies Workout) |
| ClaudeKennzeichenUITests | 6 | JSON von Hand (:82-127), Atem-Methoden :278/:303 mit `-AppleLanguages` |
| ClaudeUebungsauswahlUITests | 6 | JSON von Hand (`delivery(...)` :86) |

Meditations-UI-Tests mit Lieferung außerhalb der Paare: AtemLieferung, MeditationLieferung, MeditationSatz (`valid/`),
MeditationSperrbildschirm (`valid/` + s11-input von Hand verpackt), ClaudeSpeichern (von Hand), LoeschenRueckfrage (#246-Datei).

### Kettenhilfe
`LeanHealthTimerUITests/ChainDelivery.swift`: `init(_ fileName:)`, `base()`, `variant(_:)`, `update()`, `withdraw()`.
Varianten je Paar in `variants[{name, change{path,value}, delivery}]`, erzeugt und verglichen in `server/test/kette-workout.test.ts`
(`variantsChain`, feste Namensliste je Paar :90-97). Kraft-Paar `s1-kraft-zu-hause.json` hat Teile (Varianten teil-name, teil-runden-2).

### `why`, Reihenfolge, Programmname (AC-8)
`why` steht in `delivery.why`; App zeigt es im Info-Blatt des Programms (`WorkoutProgramsView.swift:1665`, Kennung
`workout.programInfo.recommendedText`, `ClaudeStore.infoText`). Schrittliste im Info-Blatt `workout.programInfo.exerciseName.<i>`
(:1698). Kein Zwei-Lieferungen-Test für `why`, Reihenfolge oder Programmname.

### Sprache (AC-6)
`-AppleLanguages` in UI-Tests: Meditation AtemKreis:24, AtemLieferung:89, AtemSections:27, MeditationLieferung:97,
ClaudeKennzeichen:280/:303, ClaudeSpeichern:252/:294/:540, SessionFeedback:35; Workout LiveActivityStep:23;
Einstellungen ClaudeEinstellungen:27, ClaudeFelder:30; Erinnerung LoeschenRueckfrage:135; Gewohnheiten ChallengeQuelle,
ChallengeBeenden, ChallengeHeuteKarte, ChallengeStufen, ClaudeGewohnheit, KarteFrageSkala, DayDetailHabits, HabitStrip;
`LeanHealthTimerUITests.swift` rund 85 Stellen (de/en gemischt). Prüfskript `Tests/release/test-234-sprache.sh` mit fester
Dateiliste (:19-31) und Methodenausnahmen (:34-40).

### Sechs offene Punkte aus #234 (AC-5)
1. `testWorkoutStartsWithAuftakt` (`WorkoutSoundUITests.swift:71`): `sleep`, kein Assert, grün auch ohne Startknopf.
2. `DeleteConfirmHelper.swift`: deutscher Text (:21, :26, :30, :59, :69); genutzt u. a. von KarteWoche, LoeschenRueckfrage (tabu).
3. `dismissHealthSheetIfAny()` ohne `until:`: 52 Zeilen in 24 Dateien (darunter Gewohnheiten und Erinnerung).
4. `XCTSkip("Bug 36 …")` in `LeanHealthTimerUITests.swift:143, 248, 571` (dazu :616, :801, :852, :1303), toter Code danach;
   betrifft Tab-Wechsel, NoAlc, Gefühle-Tracker.
5. `HealthSheetHelper.swift`: Textsuche, teils Systemblatt (fremder Prozess, keine Kennungen), teils eigene Hinweisblätter.
6. F003 `displayName` (`Services/ExerciseDatabase.swift:757-770`): je Aufruf `ClaudeStore.readState(from:)`; Katalog ruft 67-mal je Aufbau.

### Prüfernotizen #235 (AC-1)
F001 `accessibilityLabel(preset.emoji)` im Release (`AtemView.swift:383`); F002 Zeilenangabe 1067 statt 1085 in der Spec;
F003 `endGongPlays` nur als reine Funktion (Grenze); F004 veraltete Zeilenangabe in `Meditationstimer iOS/CLAUDE.md`
(heute nicht mehr vorhanden). Offene Checkbox Spec `feature-229-3-wirkungsnachweis-meditation.md:229` (AC-2).

### Prüfernotizen #234 (AC-4/AC-5)
F001 bleibt so, F002 bleibt so, F003 offen (= Punkt 6), F004 keine Maßnahme; Nebenbefunde = sechs Punkte oben.

## Risiken
- Kontextgröße (Übergabe-Mechanik), geteilter Simulator (Sperren), Tabu-Dateien in gemeinsamen Helfern (`DeleteConfirmHelper`,
  `HealthSheetHelper`, `LeanHealthTimerUITests.swift`).
- Varianten-`delivery` muss der Dienst erzeugen; Dienst-Tests brauchen lokales Postgres (Memory server-tests-lokal).

## Analysis

Art: Feature (Nachweis-Nachbesserung, keine Verhaltensänderung). Hauptstand 2026-12-08 geprüft: aktuell (0 Commits voraus).
Strategische Bewertung: Plan/Sonnet am 2026-12-08, Bestandsaufnahme oben nicht neu erhoben.

### Entscheidung je AC
- **AC-3 → Variante A:** DEBUG-Modifier `.liveHeldProbe()` (in `LiveActivityController.swift`, nur mit `enable-testing`),
  liest `Activity<MeditationAttributes>.activities.first?.content.state` (was ActivityKit wirklich hält) und legt ihn als
  `accessibilityValue` des Elements `liveactivity.held` ab; angehängt an die drei Sitzungsansichten (AtemView, Training in
  WorkoutProgramsView, MeditationTab), weil Elemente unter Vollbild/Blatt nicht im Baum stehen. Unabhängig davon, welche der zwei
  Controller-Instanzen (`Meditationstimer_iOSApp.swift:21`, `ContentView.swift:51`) schreibt. UI-Test: nach Start und nach
  Schrittwechsel stimmt der gehaltene Zustand mit `contentState(...)` der erwarteten Felder überein.
  - Alternative B (Protokoll als austauschbare Übergabestelle + Unit-Test): ~40 Zeilen, nur 1 Datei, beweist aber nur „Controller
    ruft Host“, nicht ActivityKit, und ist wegen zweier Instanzen und Besitzerlogik (:64-110) fragil. Kippt, wenn `Activity.request`
    im Simulator nicht mehr gelingt (Memory #15) → dann B plus Grenze im Abschlusskommentar.
- **AC-8:** neue Varianten im Paar `s1-kraft-zu-hause.json`: `reihenfolge-teile` (zuerst, Lieferprobe D1), `programm-name`, `why`,
  `reihenfolge-schritte`; `applyChange` (server/test/kette.ts:37-45) trägt ganze Arrays als `value`. Neue itemIds je Variante,
  Namensliste in `kette-workout.test.ts:~95` erweitern. UI-Test in `KetteWorkoutUITests` (nutzt das Paar schon):
  `workout.programInfo.recommendedText` (why), `workout.programInfo.exerciseName.<i>` (Reihenfolge; Teile sind ausgerollt, erster
  Schritt von Teil 0 vs. Teil 1), Programmzeile `workout.programRow.<name>` (Name). Vergleich nur Basis ≠ Variante bzw. Wert aus dem
  Paar, nie fester Text (D9).
- **AC-7:** Umstellen auf `ChainDelivery`: WorkoutTeile (Paare s1-kraft-zu-hause, zusatz-s1-huefte-oeffnen, zusatz-s1-physio-ruecken,
  zusatz-s1-tabata-klassisch statt Handverpackung), ClaudeKennzeichen und ClaudeUebungsauswahl in den Programm- und Übungsfällen
  (s1-kraft-zu-hause, zusatz-s1-uebung-wandengel, zusatz-s1-programm-eigene-uebung). **Paket-Fälle** (`mixedDelivery`,
  `exerciseDelivery`, Paket in `delivery()`) haben kein Paar (kein S1-Paar trägt `package`) → bleiben namentlich begründet, neues
  Issue „Paar für Paket-Lieferung“. Hint/Reps/Sides/Countdown/Sound/ProgrammFreigabe speisen keine Lieferung ein (eingefrorener
  Editor, Bestand D7) → begründet. Meditation: AtemLieferung, MeditationLieferung, MeditationSatz, MeditationSperrbildschirm,
  ClaudeSpeichern nur prüfen und Ergebnis nennen; umstellen, wo ein Paar gleichen Inhalts existiert (s4-zazen-25, zusatz-s4-*,
  s11-wim-hof-sperrbildschirm), sonst begründet/Issue.
- **AC-5:** behoben im eigenen Bereich: F003 (`ExerciseDatabase.swift:757-770`, Zwischenspeicher, ungültig bei jedem Schreiben von
  `ClaudeStore`), `testWorkoutStartsWithAuftakt` mit echtem Assert. Je ein Issue: XCTSkip „Bug 36“ (LeanHealthTimerUITests.swift,
  Gewohnheiten/NoAlc), `dismissHealthSheetIfAny` ohne `until` (24 Dateien, teils tabu), `DeleteConfirmHelper` deutscher Text (von
  tabu-Tests genutzt), `HealthSheetHelper` Textsuche (Systemblatt fremder Prozess; eigene Hinweisblätter brauchen Kennungen).
- **AC-6:** `-AppleLanguages` aus ClaudeFelderUITests:30 und LiveActivityStepUITests:23 entfernen; LiveActivityStep sucht
  `picker.buttons["Wiederholungen"]` → sprachunabhängig über Kennung/Position (nur Testcode). `Tests/release/test-234-sprache.sh`
  sucht über alle `LeanHealthTimerUITests/*.swift`; Ausnahmen namentlich mit Grund (Gewohnheiten → #233, Erinnerung → #246,
  Meditation/Einstellungen mit eigenem Issue, falls nicht hier behoben).
- **AC-1/2/4:** reine Schreibarbeit im Abschluss: Tabellen Angabe → Wirkungstest (Meditation aus Spec 229-3, Workout neu),
  D1–D14 einzeln, Verbleib F001–F004 (#235) und F001–F004 (#234); Spec-Checkbox `feature-229-3-…:229` schließen.

### Umfang (Schätzung)
App-Code ca. 45 Zeilen in 5 Dateien (LiveActivityController, AtemView, WorkoutProgramsView, MeditationTab, ExerciseDatabase) –
innerhalb ≤250. Tests ca. 9 Dateien, 1 Paar, 1 Dienst-Test, 1 Prüfskript. Ein Lauf, kein Schnitt.

### Reihenfolge (D1 zuerst)
1. RED: Variante `reihenfolge-teile` (Dienst-Test + UI-Test) → 2. übrige Varianten → 3. AC-3 Prüfelement + UI-Test →
4. AC-7 Umstellungen → 5. AC-5/AC-6 → 6. Issues anlegen, Abschlusskommentar D1–D14.

### Risiken
Mittel: Simulator geteilt (Sperren je Lauf), `Activity.request` im Simulator (Rückfall B), Dienst-Tests brauchen lokales Postgres,
Tabu-Grenzen in gemeinsamen Helfern (nur Issues, keine Edits).
