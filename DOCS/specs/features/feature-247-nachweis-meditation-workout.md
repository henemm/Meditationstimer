---
entity_id: feature-247-nachweis-meditation-workout
type: feature
created: 2026-12-08
updated: 2026-12-08
status: draft
workflow: feat-247-nachweis-meditation-workout
issue: 247
epic: 160
step: S12, Schnitt 5 (Teil von #229)
parent: wirkungsnachweis
---

# S12 Schnitt 5: Nachweis Meditation und Workout vervollständigen (#247, Teil von #229, Epic #160)

Von Claude lieferbar: ja. Die neuen Varianten in `s1-kraft-zu-hause.json` erzeugt der Dienst aus dem `input` (Kette). Es gibt keine neue Inhaltsart, kein neues Feld, keinen neuen sichtbaren Text und keine neue Oberfläche. Nachbesserung zu #235 (Meditation) und #234 (Workout) nach den Gegenprüfungen vom 2026-12-07 und 2026-12-08: keine Verhaltensfehler, es fehlen Nachweise, Verbleibe und ein Test an ActivityKit.

Verbindliche Grundlage: `DOCS/context/feat-247-nachweis-meditation-workout.md`, Abschnitt „Analysis“. Maßstab: D1 bis D14 im Epic #160.

## Approval

- [ ] Approved

Keine Produktfrage offen: Entscheidungen sind technisch und vom Tech Lead getroffen.

## Ziel vor Ticket

- **Bereiche:** Meditation (S2, S4, S5, S11) und Workout (S1).
- **Baustein:** Wirkungsnachweis der Lieferkette (D1 bis D14). Kein neuer Baustein.
- **Was die App schon kann:** Alles Lieferbare läuft (#234, #235 ausgeliefert).
- **Echter Unterschied, der bleibt:** Nachweis vollständig (Kette statt handgeschriebenem JSON, Wirkung von `why`, Reihenfolge und Programmname, Übergabe an ActivityKit, Sprache) und jeder Befund mit Verbleib. Kein „abgedeckt“, weil die genannten Nachweise fehlen.

## Purpose

Die Nachweise zu Meditation und Workout werden lückenlos: Was ActivityKit tatsächlich hält, ist im UI-Test lesbar; fehlende Wirkungstests des Workout-Paars (Reihenfolge, Programmname, `why`) kommen dazu; ältere Workout-Tests speisen Lieferungen über die Kette ein; Sprachabhängigkeit und Altbefunde sind behoben oder mit Issue belegt.

## Source

- Issue #247, #229, Epic #160; ADR 0002 (keine neue ADR, keine Schemaänderung)
- Code: `Meditationstimer iOS/LiveActivityController.swift` (`start` :89, `update` :170, `contentState` :219), `Meditationstimer iOS/Tabs/WorkoutProgramsView.swift` (Info-Blatt :1665, :1698), `Meditationstimer iOS/Services/ExerciseDatabase.swift` (`displayName` :757-770)
- Kette: `LeanHealthTimerUITests/ChainDelivery.swift`, `server/test/kette.ts`, `server/test/kette-workout.test.ts`

## Architektur-Entscheidung (ADR)

- **ADR-Nr.:** keine (stützt sich auf ADR-0002)
- **Rationale:** Nur Nachweise und DEBUG-Prüfcode; keine frühere Entscheidung wird gekippt. Alternative B bei AC-3 (Protokoll als Übergabestelle) wäre ebenfalls ohne ADR möglich.

## Dependencies

| Entity | Type | Purpose |
|--------|------|---------|
| `ChainDelivery` (UI-Testhilfe) | module | Lieferung aus Paar einspeisen, Varianten, Ändern, Zurücknehmen |
| `server/test/kette.ts`, `kette-workout.test.ts` | module | Dienst erzeugt und vergleicht Varianten (`applyChange`) |
| `ClaudeStore` | module | `displayName`-Zwischenspeicher wird bei jedem Schreiben ungültig |
| ActivityKit `Activity<MeditationAttributes>` | system | Quelle des gehaltenen Zustands (AC-3) |
| lokales Postgres | tool | Dienst-Tests (Wegwerf-`initdb` im Scratchpad, nur TCP) |
| `Scripts/run-uitests.sh` | tool | UI-Läufe, nur als `Klasse/Methode` |

## Grenzen (Tabu)

- Gewohnheiten (Karten, Tracker, Challenges, App und Tests) gehören #233 (iMac): tabu.
- Erinnerung gehört #246: tabu (`LoeschenRueckfrageUITests`, `ReminderListUITests`, `Reminder*`, `s10-*.json`, `server/test/vertrag.test.ts`, `Scripts/test-vertrag.sh`).
- Gemeinsame Helfer (`DeleteConfirmHelper`, `HealthSheetHelper`, `LeanHealthTimerUITests.swift`) werden nur per Issue behandelt, nicht editiert.
- Keine weitere Sitzung; Kontext klein halten.

## Acceptance Criteria

Wortgleich aus Issue #247 (dort aus #229 AC-20 bis AC-22 und AC-26 bis AC-30). Verbleib F001–F004 aus #234 gehört zu AC-4/AC-5 (F003 = Punkt 6 von AC-5).

**Meditation**
- [ ] **AC-1:** Der Abschlusskommentar führt für Meditation (#235) D1 bis D14 einzeln mit Beleg und enthält die Tabelle Angabe → Wirkungstest (heute nur in `DOCS/specs/features/feature-229-3-wirkungsnachweis-meditation.md`); jede Prüfernotiz aus #235, auch LOW, hat einen Verbleib.
- [ ] **AC-2:** Die Begründungen aus #229 AC-12 (Satz auf dem Sperrbildschirm, „Stille bis Tippen“) stehen als Vermerk im Abschlusskommentar; die offene Checkbox in der Spec von #235 (Zeile 229) ist geschlossen.
- [ ] **AC-3:** Ein Test zeigt, dass Start und Aktualisierung der Live Activity den Zustand aus `LiveActivityController.contentState` an ActivityKit übergeben (z. B. über eine austauschbare Übergabestelle), nicht nur, dass die Funktion richtig rechnet. Ist das nicht prüfbar, steht die Grenze ausdrücklich mit dem nächstbesten Beleg im Abschlusskommentar.

**Workout**
- [ ] **AC-4:** Der Abschlusskommentar enthält für Workout die Tabelle Angabe → Wirkungstest und D1 bis D14 einzeln mit Beleg.
- [ ] **AC-5:** Jeder der sechs offenen Punkte aus #234 ist behoben oder hat ein Issue mit Nummer: `testWorkoutStartsWithAuftakt` prüft nichts; `DeleteConfirmHelper` an deutschen Text gebunden; `dismissHealthSheetIfAny` ohne `until`; unbedingte `XCTSkip` in `LeanHealthTimerUITests.swift` (143, 248, 571); `HealthSheetHelper` sucht nach Text; `displayName` liest je Aufruf UserDefaults (F003).
- [ ] **AC-6:** `ClaudeFelderUITests` und `LiveActivityStepUITests` erzwingen keine Sprache mehr. Das Prüfskript für D9 sucht über **alle** UI-Testdateien, nicht über eine feste Liste; jede verbleibende Ausnahme ist namentlich mit Grund geführt. Dateien der Gewohnheiten, die noch Sprache erzwingen, werden hier nur gelistet (sie gehören #233 bzw. #229).
- [ ] **AC-7:** Die älteren Workout-UI-Tests (`WorkoutTeile`, `WorkoutHint`, `WorkoutReps`, `WorkoutSides`, `WorkoutCountdown`, `WorkoutSound`, `ClaudeKennzeichen`, `ClaudeUebungsauswahl`, `ProgrammFreigabe`) speisen Lieferungen aus den Paaren unter `Contracts/deliveries/vertrag/` ein, oder sie sind begründet durch die Kettentests ersetzt und entfernt. Dasselbe wird für die Meditations-UI-Tests geprüft und das Ergebnis genannt.
- [ ] **AC-8:** Je ein Test mit zwei Lieferungen aus einem Paar für `why` des Programms, die Reihenfolge der Schritte und Teile und den Programmnamen.

## Scope

### Affected Files (App-Code, Grenze ≤250 Zeilen, geschätzt ca. 45)

| File | Change Type | Description |
|------|-------------|-------------|
| `Meditationstimer iOS/LiveActivityController.swift` | MODIFY | DEBUG-Modifier `.liveHeldProbe()` |
| `Meditationstimer iOS/Tabs/AtemView.swift` | MODIFY | `.liveHeldProbe()` anhängen (DEBUG) |
| `Meditationstimer iOS/Tabs/WorkoutProgramsView.swift` | MODIFY | `.liveHeldProbe()` am Training (DEBUG) |
| `Meditationstimer iOS/Tabs/MeditationTab.swift` | MODIFY | `.liveHeldProbe()` anhängen (DEBUG) |
| `Meditationstimer iOS/Services/ExerciseDatabase.swift` | MODIFY | Zwischenspeicher für `displayName` (F003) |

### Affected Files (Tests, Contracts, Server, Skripte; zählen nicht zur App-Grenze)

| File | Change Type | Description |
|------|-------------|-------------|
| `Contracts/deliveries/vertrag/s1-kraft-zu-hause.json` | MODIFY | Varianten `reihenfolge-teile`, `programm-name`, `why`, `reihenfolge-schritte` |
| `server/test/kette-workout.test.ts` | MODIFY | Namensliste (:~95) und Vergleich der neuen Varianten |
| `LeanHealthTimerUITests/KetteWorkoutUITests.swift` | MODIFY | Wirkungstests AC-8 |
| `LeanHealthTimerUITests/LiveActivityHeldUITests.swift` | CREATE | Held-Test AC-3 |
| `LeanHealthTimerUITests/WorkoutTeileUITests.swift` | MODIFY | Umstellung auf `ChainDelivery` |
| `LeanHealthTimerUITests/ClaudeKennzeichenUITests.swift` | MODIFY | Umstellung, `-AppleLanguages` Atem-Fälle prüfen |
| `LeanHealthTimerUITests/ClaudeUebungsauswahlUITests.swift` | MODIFY | Umstellung |
| `LeanHealthTimerUITests/WorkoutSoundUITests.swift` | MODIFY | echter Assert in `testWorkoutStartsWithAuftakt` |
| `LeanHealthTimerUITests/ClaudeFelderUITests.swift` | MODIFY | `-AppleLanguages` entfernen |
| `LeanHealthTimerUITests/LiveActivityStepUITests.swift` | MODIFY | `-AppleLanguages` entfernen, Picker per Kennung/Position |
| `LeanHealthTimerUITests/` Meditation (AtemLieferung, MeditationLieferung, MeditationSatz, MeditationSperrbildschirm, ClaudeSpeichern) | PRÜFEN/MODIFY | Umstellen, wo ein Paar gleichen Inhalts existiert (`s4-zazen-25`, `zusatz-s4-*`, `s11-wim-hof-sperrbildschirm`) |
| `Tests/release/test-234-sprache.sh` | MODIFY | alle UI-Testdateien, Ausnahmeliste |
| `DOCS/vertrag/lieferformat.md` | MODIFY (nur falls nötig) | falls Varianten beschrieben werden müssen |
| `DOCS/specs/features/feature-229-3-wirkungsnachweis-meditation.md` | MODIFY | Checkbox Zeile 229 |

### Estimated Changes

- Dateien App-Code: 5; LoC App-Code: ca. +45/-0
- Tests/Contracts/Server: ca. 10 Dateien

## Implementation Details

**AC-3, Variante A.** DEBUG-Modifier `.liveHeldProbe()` in `LiveActivityController.swift`, nur mit Startargument `enable-testing`. Er liest `Activity<MeditationAttributes>.activities.first?.content.state` (was ActivityKit wirklich hält) und legt ihn als `accessibilityValue` des Elements `liveactivity.held` ab. Angehängt an die drei Sitzungsansichten (AtemView, Training in WorkoutProgramsView, MeditationTab), weil Elemente unter Vollbild/Blatt sonst nicht im Baum stehen. Unabhängig davon, welche der zwei Controller-Instanzen (`Meditationstimer_iOSApp.swift:21`, `ContentView.swift:51`) schreibt. Test: nach Start und Schrittwechsel entspricht der gehaltene Zustand den erwarteten Feldern aus `contentState(...)`.
**Rückfall B** (nur wenn `Activity.request` im Simulator nicht mehr gelingt, vgl. Memory #15): Protokoll als austauschbare Übergabestelle plus Unit-Test (ca. 40 Zeilen); beweist nur „Controller ruft Host“, nicht ActivityKit; Grenze im Abschlusskommentar nennen.

**AC-8.** Neue Varianten im Paar `s1-kraft-zu-hause.json`, vom Dienst erzeugt; `applyChange` (`server/test/kette.ts:37-45`) trägt ganze Arrays als `value`. Neue `itemId` je Variante, Namensliste in `kette-workout.test.ts` erweitern.
- `reihenfolge-teile` (zuerst, Lieferprobe D1): Teile vertauscht; erster Schritt von Teil 0 gegen Teil 1 über `workout.programInfo.exerciseName.<i>`.
- `reihenfolge-schritte`: Schritte innerhalb eines Teils vertauscht, gleiche Kennung.
- `programm-name`: `workout.programRow.<name>`.
- `why`: `workout.programInfo.recommendedText`.
Vergleich nur Basis ≠ Variante bzw. Wert aus dem Paar, nie fester Text (D9).

**AC-7.** Umstellen auf `ChainDelivery`: WorkoutTeile (Paare `s1-kraft-zu-hause`, `zusatz-s1-huefte-oeffnen`, `zusatz-s1-physio-ruecken`, `zusatz-s1-tabata-klassisch` statt Handverpackung), ClaudeKennzeichen und ClaudeUebungsauswahl in den Programm- und Übungsfällen (`s1-kraft-zu-hause`, `zusatz-s1-uebung-wandengel`, `zusatz-s1-programm-eigene-uebung`). Begründete Ausnahmen:
- Paket-Fälle (`mixedDelivery`, `exerciseDelivery`, Paket in `delivery()`): kein S1-Paar trägt `package`; neues Issue „Paar für Paket-Lieferung“.
- WorkoutHint, WorkoutReps, WorkoutSides, WorkoutCountdown, WorkoutSound, ProgrammFreigabe speisen keine Lieferung ein (eingefrorener Editor, D7).
- Meditation (AtemLieferung, MeditationLieferung, MeditationSatz, MeditationSperrbildschirm, ClaudeSpeichern): Ergebnis der Prüfung nennen; umstellen, wo Paar gleichen Inhalts existiert, sonst begründen oder Issue.

**AC-5.** F003: Zwischenspeicher in `ExerciseDatabase.swift:757-770`, ungültig bei jedem Schreiben von `ClaudeStore` (heute 67 Lesevorgänge je Katalogaufbau). `testWorkoutStartsWithAuftakt` (`WorkoutSoundUITests.swift:71`) erhält einen echten Assert statt `sleep`. Je ein Issue für: XCTSkip „Bug 36“ (`LeanHealthTimerUITests.swift`, Gewohnheiten/NoAlc), `dismissHealthSheetIfAny()` ohne `until:` (52 Zeilen in 24 Dateien, teils tabu), `DeleteConfirmHelper` deutscher Text, `HealthSheetHelper` Textsuche.

**AC-6.** `-AppleLanguages` raus aus `ClaudeFelderUITests` (:30) und `LiveActivityStepUITests` (:23); dort `picker.buttons["Wiederholungen"]` durch Kennung oder Position ersetzen. Prüfskript sucht über alle `LeanHealthTimerUITests/*.swift`; Ausnahmen namentlich mit Grund (Gewohnheiten → #233, Erinnerung → #246, übrige Meditation/Einstellungen mit eigenem Issue, falls nicht hier behoben).

**AC-1/2/4.** Schreibarbeit im Abschlusskommentar (Tabellen, D1 bis D14, Verbleib F001 bis F004 je Schnitt).

## Test Plan

Reihenfolge (TDD, D1 zuerst): 1. RED `reihenfolge-teile` (Dienst-Test, dann UI-Test) → 2. übrige Varianten → 3. AC-3 Held-Element und UI-Test → 4. AC-7 Umstellungen → 5. AC-5/AC-6 → 6. Issues anlegen, Abschlusskommentar. Jeder Test arbeitet mit Kennung statt festem Text (D9); kein `-AppleLanguages`.

### Automated Tests (TDD RED)

- [ ] Dienst `kette-workout.test.ts`: GIVEN `s1-kraft-zu-hause` WHEN `reihenfolge-teile` angewandt THEN erzeugt der Dienst die erwartete `delivery` mit vertauschten Teilen (rot vor Paar-Erweiterung).
- [ ] UI `KetteWorkoutUITests`: GIVEN Basis und Variante `reihenfolge-teile` WHEN Info-Blatt geöffnet THEN `workout.programInfo.exerciseName.0` verschieden.
- [ ] UI `KetteWorkoutUITests`: GIVEN Variante `reihenfolge-schritte` WHEN Info-Blatt geöffnet THEN Schrittreihenfolge verschieden von der Basis.
- [ ] UI `KetteWorkoutUITests`: GIVEN Variante `programm-name` WHEN Programmliste geöffnet THEN `workout.programRow.<name>` verschieden.
- [ ] UI `KetteWorkoutUITests`: GIVEN Variante `why` WHEN Info-Blatt geöffnet THEN `workout.programInfo.recommendedText` verschieden.
- [ ] UI `LiveActivityHeldUITests`: GIVEN laufende Sitzung mit `enable-testing` WHEN Start und danach Schrittwechsel THEN `liveactivity.held` stimmt mit den erwarteten Feldern aus `contentState(...)` überein.
- [ ] Unit (`LeanHealthTimerTests`): GIVEN `displayName` zweimal ohne Schreiben WHEN aufgerufen THEN ein Lesevorgang; GIVEN `ClaudeStore` schreibt WHEN erneut aufgerufen THEN neuer Zustand (F003).
- [ ] UI `WorkoutSoundUITests/testWorkoutStartsWithAuftakt`: GIVEN kein Startknopf WHEN Test läuft THEN rot (echter Assert).
- [ ] Skript `Tests/release/test-234-sprache.sh`: GIVEN `-AppleLanguages` in einer nicht gelisteten UI-Testdatei WHEN Skript läuft THEN Fehler; ohne Treffer außerhalb der Ausnahmeliste grün.
- [ ] UI WorkoutTeile, ClaudeKennzeichen, ClaudeUebungsauswahl: GIVEN Lieferung aus `ChainDelivery` WHEN eingespeist THEN bisherige Aussagen unverändert grün.

### Laufregeln

- Vor jedem xcodebuild-/UI-Lauf `/tmp/heavy-build.lock` und `/tmp/loose-ends-testlauf.lock` per `mkdir` nehmen, danach freigeben; nie fremde Läufe beenden.
- Nur `Executed N tests` mit N ≥ 1 zählt; Einzeltests immer als `Klasse/Methode`.
- Dienst-Tests mit lokalem Wegwerf-Postgres; Bilder per `recordVideo`.

## Nebenwirkungen

- Keine neuen Berechtigungen (Info.plist), keine geänderten AppStorage-Schlüssel, keine neuen Abhängigkeiten, keine Audio-Dateien.
- `.liveHeldProbe()` ist DEBUG-only und wirkt nur mit `enable-testing`; im Release nicht vorhanden.
- Zwischenspeicher `displayName` ändert kein sichtbares Verhalten.

## Abnahme je AC

- AC-1/2/4: Abschlusskommentar im Issue enthält je Bereich die Tabelle Angabe → Wirkungstest, D1 bis D14 einzeln mit Beleg, je F-Nummer (#235, #234) den Verbleib und den Vermerk zu #229 AC-12; Spec-229-3-Checkbox geschlossen.
- AC-3: `LiveActivityHeldUITests` grün mit `Executed N tests`, N ≥ 1; zuvor rot belegt.
- AC-5: Unit-Test F003 und Auftakt-Test grün (Auftakt zuvor rot ohne Startknopf); vier Issues angelegt und im Abschlusskommentar verlinkt.
- AC-6: `grep -rn AppleLanguages` über `LeanHealthTimerUITests` trifft in ClaudeFelder und LiveActivityStep nichts; Prüfskript grün.
- AC-7: umgestellte Klassen grün; Ausnahmen und Issue „Paar für Paket-Lieferung“ im Abschlusskommentar.
- AC-8: vier Wirkungstests grün, Dienst-Test grün; `reihenfolge-teile` als erster roter Test belegt (Lieferprobe).
- Gesamt: Build grün, Unit- und UI-Tests der berührten Klassen grün, `Scripts/test-vertrag.sh` unverändert grün, Durchlauf im Simulator belegt.

## Definition of Done

- [ ] Build grün; jeder Commit übersetzt.
- [ ] Unit- und UI-Tests grün, je Lauf `Executed N tests` mit N ≥ 1; neue Tests zuvor rot belegt (`reihenfolge-teile` zuerst).
- [ ] Dienst-Test `kette-workout.test.ts` grün (lokales Postgres); Prüfskript `Tests/release/test-234-sprache.sh` grün.
- [ ] Durchlauf im Simulator mit dem ausgelieferten Stand belegt (Bilder hell und dunkel per `recordVideo`).
- [ ] Neue Issues angelegt (vier aus AC-5, „Paar für Paket-Lieferung“ aus AC-7) und im Abschlusskommentar verlinkt.
- [ ] Abschlusskommentar in #247 mit AC-1 bis AC-8, D1 bis D14 je Bereich einzeln mit Beleg, Tabellen Angabe → Wirkungstest.
- [ ] Hauptstand eingearbeitet, Tabu-Dateien unverändert, Sperren nach jedem Lauf freigegeben.

## Risiken

Mittel: geteilter Simulator (Sperren je Lauf); `Activity.request` im Simulator (Rückfall B); Dienst-Tests brauchen lokales Postgres; Tabu-Grenzen in gemeinsamen Helfern (nur Issues); Kontextgröße (kein `workflow.py chain`-Handoff auslösen).

## Changelog

- 2026-12-08: Initial spec created
