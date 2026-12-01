---
entity_id: feature-63-4a-tagesaufgabe
type: feature
created: 2026-12-01
updated: 2026-12-01
status: draft
workflow: feat-63-4-heute-karte
issue: 63
epic: 44
round: 63-4a
parent: openspec/specs/integrations/claude-challenge.md
risk: medium
affected_files:
  - Services/ChallengeProgress.swift
  - Meditationstimer iOS/Models/ClaudeApply.swift
  - Meditationstimer iOS/Models/ClaudeStore.swift
  - Meditationstimer iOS/Models/DailyTask.swift
---

# Tagesaufgabe: Prinzip und Ablage als Stufen (#63, Runde 63-4a)

## Approval

- [ ] Approved

Freigabe dieser Spec durch den PO.

## Purpose

Heute soll nicht eine einzelne Impuls-Challenge anzeigen, sondern beliebige Tagesaufgaben. Dafür legt diese Runde das Prinzip fest (ADR unten) und schafft die Grundlage: Der Rahmen einer Challenge wird als Liste von Stufen abgelegt (altes Format bleibt lesbar), der Rechenkern arbeitet über Stufen, und ein Modell „Tagesaufgabe“ mit fester Form übersetzt die Impuls-Stufe in das, was die Karte (63-4b) später zeigt.

Was Henning merkt: nichts. Keine sichtbare Änderung, kein neuer Text. Bereits angenommene Challenges bleiben vollständig erhalten.

## Source

- PO-Entscheidung 2026-12-01 („Denke generisch“), Abschnitt „PO-Entscheidung 2026-12-01 (nach Entwurf) — Kurswechsel“: `DOCS/context/feat-63-4-heute-karte.md`
- Lieferformat mit `stages`: `openspec/specs/integrations/claude-challenge.md` §2, §4a; Stufen und Ziele: `openspec/specs/integrations/claude-gewohnheit-stufenplan.md` §2
- Konzept: `DOCS/konzept-claude-verbindung.md` §5 (Baukasten) und §6.5 (Challenge = Rahmen aus Stufen, Erledigtes als Tracker-Eintrag)
- Vorrunde: `DOCS/specs/features/feature-63-3-challenge-fortschritt.md`

## Abgrenzung

### Nicht im Scope

- **Heute-Karte, Notiz-Blatt, jeder sichtbare Text:** 63-4b.
- **Annahme mehrerer Stufen oder von Ziel-Stufen:** #65 (B6a/B6b). `ClaudeDelivery.swift` bleibt ohne Diff; Lieferungen mit mehr als einer Stufe oder Ziel-Stufe werden weiter mit `KIND_NOT_SUPPORTED` abgelehnt.
- **Übersetzung „Ziel → Tagesaufgabe“ und Erledigungsart „von selbst“:** im Typ vorgesehen, aber ohne Übersetzung; folgt mit den Ziel-Stufen.
- Persistenz von Entscheidungen (`extendedBy`, nachgeholt): 63-5.

### Unverändert

Kein Schemawechsel der Tracker-Datenbank, kein neuer UserDefaults- oder `@AppStorage`-Schlüssel (`claudeChallenges` bleibt), keine Änderung an `Localizable.xcstrings`, `Info.plist`, Audio, Berechtigungen. Verhalten aus 63-3 (Tagesrechnung, Ende, Verlängerung, Einträge als Tracker-Log um 12:00, Notiz einzeilig und höchstens 300 Zeichen, Challenge-Tracker-Filter) bleibt unverändert.

## Architektur-Entscheidung (ADR)

**Titel:** „Heute zeigt Tagesaufgaben“

**ADR-Nr.:** keine; das Repo führt keine nummerierten ADRs, die Entscheidung ist hier und im Issue #63 (PO-Kommentar 2026-12-01) festgeschrieben.

**Entscheidung (PO, 2026-12-01, wörtlich bestätigt):** Jede Tagesaufgabe stammt aus einem **Zeitraum** (eine Challenge aus Stufen) und hat eine **feste Form**:

1. **Name + Symbol**
2. **Stelle im Zeitraum:** Tag X von N; bei mehreren Stufen zusätzlich Stufe k von m
3. **Inhalt von heute:** Impulstext, gegebenenfalls Moment (`day` / `evening`) und Nachfrage (`question`); oder Ziel
4. **Erledigungsart:** selbst abhaken mit optionaler Notiz | von selbst, wenn das Ziel erreicht ist
5. **Zustand:** startet am / offen / erledigt / vorbei

Die Karte (63-4b) kennt nur diese Form. Je Inhaltsart gibt es eine kleine Übersetzung in die Form: **Impuls ist die erste Art** (diese Runde), **Tagesziel (#65 / B6a) die zweite**. **Erledigtes ist immer ein Tracker-Eintrag** (Konzept §6.5): der Zustand „erledigt“ leitet sich aus dem Eintrag ab, nie aus einem zweiten Speicher.

**Verworfene Alternative:** Die Karte liest die Impuls-Challenge direkt (`ClaudeStoredChallenge` mit `days` + `impulses`, Fortschritt über `impulseIndex`), wie in der Analyse 63-4 zuerst geplant. Sie wäre schneller fertig, würde aber mit jeder neuen Inhaltsart (Ziel, mehrere Stufen) die Karte selbst umbauen.

**Aufgehobene Verengung aus 63-2/63-3:** (a) Der Rahmen ist nicht mehr flach „eine Stufe mit Impulsen“, sondern eine Liste von Stufen; (b) der Rechenkern liefert nicht mehr nur `impulseIndex`, sondern die aktuelle Stufe samt Tag in der Stufe; (c) die Challenge-Ablage ist nicht mehr an genau eine Inhaltsart gebunden. Unverändert eng bleibt bewusst nur die **Annahme** (`ClaudeDelivery.readChallenge`), bis #65 sie öffnet.

Weitere Festlegungen (Tech Lead):

- **Ablage:** `ClaudeStoredChallenge` bekommt `stages: [ClaudeStoredStage]` (je Stufe `days` + Inhalt, Inhalt als Enum, heute nur `impulses([ClaudeChallenge.Impulse])`, JSON `{"type":"impulses","impulses":[…]}` wie im Lieferformat). Eigener `Decodable`-Init: fehlt `stages`, wird das Altformat (`days` + `impulses`) als **eine Impuls-Stufe** gelesen; geschrieben wird nur noch das Stufenformat. Der Init liegt in einer `extension`, damit der Memberwise-Init bleibt.
- **Verlustfreies Lesen:** `ClaudeStore.readChallenges` dekodiert bisher mit `try?` die ganze Liste; scheitert ein Element, wäre jede gespeicherte Challenge weg und jede Lieferung bekäme `unreadableResult`. Neu: Element für Element (`try?` je Element), ein unlesbares Element fällt allein weg. Ist die Ablage insgesamt keine JSON-Liste, bleibt das Verhalten wie bisher (nicht lesbar).
- **Kern über Stufenlängen:** `ChallengeProgress.compute(startDate:, stageDays: [Int], …)` statt `days` + `impulseCount`. Gesamttage = Summe der Stufentage + Verlängerung. Neu `stage: StagePosition?` (`index`, `count`, `dayInStage`, alle 1-basiert für `dayInStage`, 0-basiert für `index`) statt `impulseIndex`; nil vor Start, nach Ende und an Verlängerungstagen. Der Kern bleibt reines Foundation und kennt keine Inhalte; die Auswahl des Impulses (`dayInStage − 1`) und die Grenzprüfung liegen in der Übersetzung.
- **`ClaudeChallenge` (Lesemodell der Lieferung) bleibt flach** (`days`, `impulses`). Begründung: Der Leser lehnt mehr als eine Stufe und Ziele ab; eine Stufenliste im Lesemodell wäre in dieser Runde immer einelementig, würde `ClaudeDelivery.swift`, dessen Tests und die Vertragsbeispiele anfassen und brächte nichts. `applyChallenge` verpackt die Lieferung in eine Impuls-Stufe. Mit #65 wird das Lesemodell erweitert.
- **`DailyTask`** liegt in `Meditationstimer iOS/Models/DailyTask.swift` (nicht in `Services/`, weil es `ClaudeChallenge.Impulse` nutzt; neue Datei dort braucht keinen Eintrag im Projekt, der Ordner ist synchronisiert).
- **Kein sichtbarer Text:** `DailyTask` enthält nur Werte aus der Lieferung und das Datum, keine fertigen Sätze. Texte („Tag 4 von 7“ usw.) formuliert 63-4b.

## Dependencies

| Abhängigkeit | Art | Hinweis |
|---|---|---|
| `ChallengeProgress`, `ChallengeEntryWriter` (63-3) | Bestand | Signaturen ändern sich (`stageDays`); einzige Aufrufer sind die Tests, die Karte kommt erst in 63-4b |
| `ClaudeStoredChallenge`, `applyChallenge`, `ClaudeStore` (63-2) | Bestand | Ablage wird Stufenformat |
| `ClaudeDelivery.readChallenge` | Bestand | unverändert, Ablehnung >1 Stufe / Ziel bleibt |
| 63-4b, #65 | Dependents | 63-4b nutzt `DailyTask`; #65 ergänzt Ziel-Inhalt, Ziel-Übersetzung und `readChallenge` |

## Scope

App-Code ±250 Zeilen, 4 Dateien (Grenze 4–5 eingehalten); Tests zählen nicht. Keine Funktion über 50 Zeilen. `project.pbxproj` bleibt unverändert (neue App-Datei liegt im synchronisierten Ordner); zeigt der Build das Gegenteil, wäre es die fünfte Datei (+4 Zeilen).

| Datei | Änderung | Inhalt | ca. Zeilen |
|---|---|---|---|
| `Services/ChallengeProgress.swift` | ändern | `stageDays` statt `days`/`impulseCount`, `StagePosition`, `stage` statt `impulseIndex`, `complete` mit `stageDays` | +25 / −10 (netto ~35 Änderungszeilen) |
| `Meditationstimer iOS/Models/ClaudeApply.swift` | ändern | `ClaudeStoredStage` (+ `Content`-Enum mit Codable), `ClaudeStoredChallenge.stages`, `Decodable`-Init mit Altformat, `applyChallenge` verpackt in Stufe | ~55 |
| `Meditationstimer iOS/Models/ClaudeStore.swift` | ändern | `readChallenges` Element für Element lesen | ~12 |
| `Meditationstimer iOS/Models/DailyTask.swift` | neu | Modell `DailyTask` (Form aus dem ADR) und Übersetzung `DailyTask.impulseTask(from:…)` | ~95 |
| **Summe** | | | **~195** (Limit 250) |

Tests (nicht im Budget): neu `LeanHealthTimerTests/ClaudeChallengeStagesStoreTests.swift` (Ablage, Altdaten-Fixture, verlustfreies Lesen), `LeanHealthTimerTests/DailyTaskTests.swift` (Übersetzung); angepasst `ChallengeProgressTests.swift`, `ChallengeProgressWriteTests.swift`, `ClaudeChallengeAnnahmeTests.swift`. `ChallengeTrackerFilterTests.swift` bleibt unverändert (Prüfung: nutzt weder `compute` noch die Challenge-Felder).

Rückfall bei Überschreitung: Übersetzung `.upcoming`/`.over` mit `content` immer `nil` belassen und Details der Karte 63-4b überlassen.

## Expected Behavior

- Input: gespeicherte Challenge (Stufenformat oder Altformat), Einträge des Challenge-Trackers (Tage, Notiz von heute), heute, `Calendar`.
- Output: Fortschritt mit Stufe und Tag in der Stufe; `DailyTask?` in der Form des ADR.
- Side effects: Neue Ablage schreibt `claudeChallenges` im Stufenformat, sobald eine Lieferung die Liste ändert (wie bisher); eine reine Lesung schreibt nichts. Keine sichtbare Änderung.

### Form der Tagesaufgabe

```
DailyTask
  id: String                      // itemId der Challenge
  name, symbol, description?      // Name + Symbol (description nur für „startet am“)
  position: Position              // day (0 vor Start), totalDays, stageIndex (0-basiert), stageCount
  content: Content?               // nil vor Start / vorbei
    .impulse(text, moment, question?)
    .goal(…)                      // vorgesehen, in 63-4a nie erzeugt
  completion: Completion          // .manual (Notiz erlaubt) | .automatic (von selbst bei Ziel)
  state: State                    // .upcoming(startsOn: Date) | .open | .done(note: String?) | .over
```

Übersetzung Impuls-Stufe → Tagesaufgabe (`impulseTask`):

| Lage | state | content | completion |
|---|---|---|---|
| vor Start | `.upcoming(startsOn)` | nil | `.manual` |
| Tag läuft, kein Eintrag heute | `.open` | `.impulse` des Tages | `.manual` |
| Tag läuft, Eintrag heute | `.done(note)` | `.impulse` des Tages | `.manual` |
| nach Ende (`isFinished`) | `.over` | nil | `.manual` |
| Verlängerungstag (keine Stufe) | keine Tagesaufgabe (nil) | – | – |
| Impuls fehlt (Daten von Hand verkürzt) | keine Tagesaufgabe (nil), kein Absturz | – | – |

## Acceptance Criteria

„Unit“ = `LeanHealthTimerTests`. Ein Testlauf zählt nur mit `Executed N tests` bzw. `Test case … passed` mit N ≥ 1 (kein Nulllauf). Beispielrahmen: Start 2026-11-14, Kalender `Europe/Berlin`, soweit nicht anders genannt.

**Ablage als Stufen**

- **AC-1:** (Unit) **Altformat wird als eine Impuls-Stufe gelesen.** Given JSON einer Challenge im 63-2-Format (`days: 3`, `impulses` mit Moment `day`/`evening` und einer `question`), When dekodiert, Then `stages.count == 1`, `stages[0].days == 3`, Inhalt `.impulses` mit denselben drei Impulsen in derselben Reihenfolge; Titel, Symbol, Beschreibung, `startDate` und `claude` (itemId, revision, why, packageId, packageName, deliveredAt) unverändert. Test: `testLegacyChallengeReadAsOneImpulseStage`.
- **AC-2:** (Unit, Pflicht, echte Altdaten) **Keine gespeicherte Challenge geht verloren.** Given ein realer 63-2-Bestand als JSON-Fixture (Liste mit drei Challenges: eine mit `description` und `question`, eine ohne beides, eine mit `packageId`), abgelegt in einer `UserDefaults`-Suite unter `claudeChallenges`, When `ClaudeStore.loadChallenges(from:)`, Then genau drei Einträge in derselben Reihenfolge mit allen Feldern. Test: `testLegacyFixtureKeepsAllChallenges`.
- **AC-3:** (Unit) **Fixture ist echt.** Given eine testeigene, wörtliche Kopie der alten Struktur (`LegacyStoredChallenge`, Felder wie vor dieser Runde) und derselbe Bestand daraus mit `JSONEncoder` erzeugt, When mit dem neuen Typ dekodiert, Then gleiches Ergebnis wie aus dem Fixture von AC-2 (der Altbestand ist kein von Hand erfundenes JSON). Test: `testFixtureMatchesOldEncoderOutput`.
- **AC-4:** (Unit) **Neue Ablage im Stufenformat.** Given eine Challenge mit einer Impuls-Stufe, When kodiert, Then enthält das JSON `stages` mit `{"days":…,"content":{"type":"impulses","impulses":[…]}}` und keine Felder `days` und `impulses` auf oberster Ebene; erneutes Dekodieren ergibt einen gleichen Wert. Test: `testNewStorageWritesStagesAndRoundTrips`.
- **AC-5:** (Unit) **Gemischte Liste.** Given eine Liste mit einer Alt- und einer Stufen-Challenge, When gelesen, Then sind beide da. Test: `testMixedLegacyAndStageListReadable`.
- **AC-6:** (Unit) **Ein kaputtes Element reißt die anderen nicht mit.** Given drei Elemente, das mittlere mit unbekanntem Inhaltsart `"type":"unknown"`, When `loadChallenges`, Then liefert es die zwei lesbaren in Reihenfolge. Given die Ablage ist keine JSON-Liste (`{"a":1}`), Then wie bisher `[]` bei `loadChallenges` und eine Lieferung bekommt weiterhin das Ergebnis „nicht lesbar“ (`unreadableResult`), ohne Schreiben. Test: `testBrokenElementDropsOnlyItself`.
- **AC-7:** (Unit) **Lieferung über den bestehenden Weg mit Altbestand.** Given der Fixture-Bestand aus AC-2 in `claudeChallenges` und eine neue Challenge-Lieferung, When `ClaudeStore` sie anwendet, Then enthält `claudeChallenges` danach vier Challenges im Stufenformat, die drei alten inhaltlich gleich, keine fehlt. Test: `testDeliveryWithLegacyStoreKeepsAndMigratesAll`.
- **AC-8:** (Unit) **Annahme legt eine Impuls-Stufe an.** Given eine einstufige Impuls-Lieferung, When `applyChallenge`, Then `stages.count == 1`, Tage und Impulse gleich der Lieferung; neue `itemId` wird angehängt, höhere Revision ersetzt an derselben Stelle, gleiche oder ältere Revision ohne Wirkung (bestehende Tests angepasst auf `stages[0]`). Test: `testApplyChallengeStoresOneImpulseStage` sowie die angepassten Bestandstests in `ClaudeChallengeAnnahmeTests`.
- **AC-9:** (Unit, Regression) **Annahme bleibt eng.** Given eine Lieferung mit zwei Stufen und eine mit Ziel-Stufe, Then `KIND_NOT_SUPPORTED` wie bisher; alle bestehenden Annahme-Tests in `ClaudeChallengeAnnahmeTests` grün (nur Zugriffe `stored.days`/`stored.impulses` auf `stages` angepasst, Zeilen 298–299, 329–330). Test: bestehend, ohne neuen Namen.
- **AC-10:** (Unit) **Kein neuer Schlüssel.** Given Annahme und Lesen, Then liegt die Challenge-Ablage ausschließlich unter `ClaudeStore.challengesKey == "claudeChallenges"`; eine zuvor leere `UserDefaults`-Suite enthält danach genau die bisherigen Schlüssel. Test: `testChallengeStorageKeyUnchanged`.

**Kern über Stufen**

- **AC-11:** (Unit, Regression) **Verhalten aus 63-3 bleibt.** Given `stageDays: [7]` statt `days: 7`, Then bestehen alle Tests von 63-3 (`testBeforeStartDayZeroNoImpulse` bis `testStartDateIsLocalCalendarDay`, Tagesliste, Ende, Verlängerung, `madeUp`, Einträge außerhalb, kürzere Revision, Kalender) mit unveränderten Erwartungen; nur `impulseIndex` wird durch `stage` ersetzt (`impulseIndex == n−1` entspricht `stage?.dayInStage == n`, Stufe 0 von 1). Die Testhelfer in `ChallengeProgressTests` und `ChallengeProgressWriteTests` rufen `compute`/`complete` mit `stageDays: [days]`.
- **AC-12:** (Unit) **Mehrere Stufen.** Given `stageDays: [3, 4, 2]`, Then `totalDays == 9`, `lastDay == 2026-11-22`, und je Tag (Stufe als `index`/`count`, Tag in der Stufe): Tag 1 → (0, 3, 1), Tag 3 → (0, 3, 3), Tag 4 → (1, 3, 1), Tag 7 → (1, 3, 4), Tag 8 → (2, 3, 1), Tag 9 → (2, 3, 2). Test: `testStagePositionAcrossThreeStages`.
- **AC-13:** (Unit) **Verlängerung ohne Stufe.** Given `stageDays: [3, 4]` und `extendedBy == 2`, Then `totalDays == 9`; Tag 8 und 9 haben `stage == nil`, `isFinished == false`; am Tag danach `isFinished == true`. Test: `testExtensionDaysHaveNoStage`.
- **AC-14:** (Unit) **Vor Start und nach Ende.** Given `stageDays: [3, 4]`, Then vor Start `day == 0` und `stage == nil`; nach `lastDay` `isFinished == true` und `stage == nil`. Test: `testNoStageBeforeStartAndAfterEnd`.
- **AC-15:** (Unit) **Ungültige Stufenlängen.** Given `stageDays: []` oder eine Stufe mit 0 oder negativen Tagen, Then `compute` liefert `nil` ohne Absturz. Test: `testInvalidStageDaysReturnNil`.
- **AC-16:** (Unit) **Schreiben mit Stufenrahmen.** Given `stageDays: [3, 4]` (Rahmen 14.–20.11.), When `ChallengeEntryWriter.complete` für heute, einen vergangenen Tag im Rahmen, Then `true` und ein Eintrag um 12:00; für einen Tag vor Start, nach 20.11. und einen Zukunftstag `false` ohne Eintrag und ohne neuen Tracker; mit `extendedBy == 2` ist der 22.11. erlaubt. Test: `testCompleteUsesSumOfStageDays`.
- **AC-17:** (Unit, Regression) **Schreib-Brücke aus 63-3 unverändert.** `testFirstWriteCreatesTrackerAndLog`, `testExistingTrackerReusedAndNameUpdated`, `testSecondCompletionReplacesNoteOnly`, `testNoteNormalization`, `testSaveFailureRollsBackAndReturnsFalse`, `testBridgeEntriesFeedProgress`, `testWriteSurvivesReopenOnDiskStore` und `ChallengeTrackerFilterTests` bleiben grün, Erwartungen unverändert.

**Tagesaufgabe**

- **AC-18:** (Unit) **Offen, Form vollständig.** Given gespeicherte Impuls-Challenge (Titel, Symbol, Beschreibung, 7 Tage), heute = Tag 4, kein Eintrag, Then `DailyTask`: `id == itemId`, Name, Symbol, `position == (day 4, totalDays 7, stageIndex 0, stageCount 1)`, `content == .impulse` mit Text, Moment und Nachfrage des vierten Impulses, `completion == .manual`, `state == .open`. Test: `testOpenImpulseTaskHasFullForm`.
- **AC-19:** (Unit) **Abend und Nachfrage.** Given Impuls mit Moment `evening` und `question`, Then bleiben beide unverändert in `content`; Impuls ohne Nachfrage hat `question == nil`. Test: `testEveningMomentAndQuestionCarriedOver`.
- **AC-20:** (Unit) **Vor Start.** Given heute = 13.11., Then `state == .upcoming(startsOn: 14.11.)`, `position.day == 0`, `content == nil`; die Beschreibung der Challenge steht in `description`. Test: `testUpcomingTaskHasStartDateNoContent`.
- **AC-21:** (Unit) **Erledigt.** Given Eintrag heute mit Notiz „Heute achtsam“, Then `state == .done(note: "Heute achtsam")` und `content` bleibt der Impuls des Tages; ohne Notiz `.done(note: nil)`. Test: `testDoneTaskCarriesNoteOrNil`.
- **AC-22:** (Unit) **Vorbei und Verlängerungstag.** Given heute nach `lastDay`, Then `state == .over`, `content == nil`, `position.day == totalDays`; Given Verlängerungstag (`extendedBy` 2, innerhalb), Then keine Tagesaufgabe (`nil`). Test: `testFinishedTaskIsOverAndExtensionDayHasNoTask`.
- **AC-23:** (Unit) **Verkürzte Daten ohne Absturz.** Given eine Challenge mit `days: 7` aber nur 3 Impulsen (von Hand verkürzt), heute = Tag 5, Then keine Tagesaufgabe (`nil`), kein Absturz. Test: `testMissingImpulseYieldsNoTask`.
- **AC-24:** (Unit) **Mehrere Stufen sind generisch gerechnet.** Given eine direkt konstruierte Challenge mit zwei Impuls-Stufen (3 und 2 Tage, verschiedene Texte), heute = Tag 4, Then `position == (day 4, totalDays 5, stageIndex 1, stageCount 2)` und der Impulstext ist der erste Text der zweiten Stufe; am Tag 3 der dritte Text der ersten Stufe. (Beweist die generische Rechnung, obwohl die Annahme noch einstufig ist.) Test: `testTwoImpulseStagesPickImpulseOfCurrentStage`.
- **AC-25:** (Unit) **Typ trägt die zweite Art.** Given `DailyTask.Content.goal(…)` und `DailyTask.Completion.automatic` als Werte, Then lassen sie sich bilden und vergleichen; `impulseTask` erzeugt sie nie (Prüfung über alle Zustände aus AC-18 bis AC-22: `completion == .manual`, `content` nie `.goal`). Test: `testGoalAndAutomaticAreDeclaredButNeverProduced`.
- **AC-26:** (Unit, Regression) **Kein sichtbarer Text.** `DailyTask` und Übersetzung erzeugen keine Strings außer den Werten der Lieferung; `Localizable.xcstrings` ohne Diff (geprüft über Diff, siehe AC-28). Test: `testDailyTaskCarriesOnlyDeliveryStrings` (alle String-Felder einer übersetzten Tagesaufgabe stammen wörtlich aus der gespeicherten Challenge).

**Durchlauf, Umfang, Build**

- **AC-27:** (Durchlauf, „App benutzen“, durch Claude im Simulator `iPhone 17 Pro`, iOS 27.2, nicht auf Hennings Geräten) **Altbestand übersteht den echten App-Start.** Given die App-Einstellungen im Simulator enthalten unter `claudeChallenges` den Fixture-Bestand aus AC-2, When die App mit `enable-testing` und `uitest-claude-apply` und einer einstufigen Challenge (`Contracts/deliveries/valid/challenge-week.json`, Start auf den Tag des Durchlaufs, neue `itemId`/`deliveryId`) startet und der Tracker-Tab geöffnet wird, Then läuft die App ohne Absturz, und `claudeChallenges` enthält danach vier Challenges im Stufenformat (die drei alten mit unveränderten Titeln und Impulsen), die Tracker-Liste zeigt die eigenen Gewohnheiten unverändert (Screenshot). Beleg im Validierungsbericht.
- **AC-28:** (Umfang und Build) **Diff.** Given der Diff, Then sind es die 4 App-Dateien dieser Spec, neue und angepasste Testdateien, diese Spec und Workflow-Dokumente; App-Code höchstens 250 Zeilen (erwartet ca. 195), keine Funktion über 50 Zeilen; `ClaudeDelivery.swift`, `Localizable.xcstrings`, `Info.plist` und die Tracker-Schemadateien ohne Diff; kein neuer UserDefaults- oder `@AppStorage`-Schlüssel; der Kern in `ChallengeProgress.swift` nutzt weiter nur `Foundation`; iOS, Watch und Widget bauen. Nachweis: Dateiliste, `git diff --numstat origin/main...HEAD`, Builds.
- **AC-29:** (Unit, Gesamtsuite) **Alles grün.** Given die vollständige Unit-Suite, Then ist sie grün (`Executed N tests`, N ≥ 1, 0 Fehler), insbesondere `TrackerSchemaMigrationTests`, `HabitStripTests`, `ClaudeChallengeAnnahmeTests`, `ChallengeProgress*Tests`, `ChallengeTrackerFilterTests`.

## Test Plan

- Unit (neu): `ClaudeChallengeStagesStoreTests` (AC-1 bis AC-7, AC-10), `DailyTaskTests` (AC-18 bis AC-25); Unit (neu in angepassten Dateien): `ChallengeProgressTests` (AC-12 bis AC-15), `ChallengeProgressWriteTests` (AC-16), `ClaudeChallengeAnnahmeTests` (AC-8)
- Unit (angepasst, Erwartungen unverändert): Helfer und Aufrufe von `compute`/`complete` (`days:`/`impulseCount:` → `stageDays:`), `impulseIndex` → `stage` (`ChallengeProgressTests` Zeilen 112–173; Aufrufe bei Zeile 250; `ChallengeProgressWriteTests` Helfer Zeile 60 und Aufruf Zeile 213), `stored.days`/`stored.impulses` → `stored.stages` (`ClaudeChallengeAnnahmeTests` Zeilen 298–299, 329–330). AC-11, AC-17, AC-9
- Durchlauf: AC-27 im Simulator
- Umfang, Gesamtsuite: AC-28, AC-29
- RED-Beleg: Die neuen Tests scheitern zuerst (Typen `ClaudeStoredStage`, `DailyTask`, `stageDays`, `stage` fehlen; Fixture-Test scheitert an `stages`).
- **Kein UI-Test, mit Begründung:** Die Runde ändert nichts Sichtbares und bietet nichts zum Bedienen; Wirkung liegt in Ablage, Kern und Modell und ist durch Unit-Tests gegen echte Altdaten und den Simulator-Durchlauf AC-27 belegt. UI-Tests beginnen mit 63-4b (Karte).

## Risiken

- **Verlust gespeicherter Challenges durch Formatwechsel (hoch, wirkt still):** `readChallenges` meldet bei einem Dekodierfehler die ganze Ablage als unlesbar. Abgesichert durch Altformat-Lesung (AC-1, AC-2, AC-3), Lesen Element für Element (AC-6), Bestandsweg (AC-7) und echten Start (AC-27).
- **Rückwärtskompatibilität nur in eine Richtung:** Ein älterer Programmstand kann das neue Stufenformat nicht lesen. Hennings Geräte bekommen immer den neuesten Stand, kein Zurück vorgesehen.
- **Ein unlesbares Element fällt beim nächsten Schreiben endgültig weg:** akzeptiert; mit den heute möglichen Daten (Altformat, eine Impuls-Stufe) tritt es nicht auf.
- **Signaturwechsel `compute`/`complete`:** keine App-Aufrufer außer Tests (Karte folgt in 63-4b); Compiler findet jede Stelle.
- **Budget:** erwartet ca. 195 Zeilen; bei Überschreitung 250 STOP und Rückfall wie oben.

## Definition of Done

- [ ] AC-1 bis AC-26 nachgewiesen, im Protokoll `Executed N tests` mit N ≥ 1.
- [ ] Vollständige Unit-Suite grün (AC-29).
- [ ] Durchlauf AC-27 im Simulator, Belege im Validierungsbericht.
- [ ] Build grün für iOS (Simulator `iPhone 17 Pro`, iOS 27.2), Watch und Widget.
- [ ] AC-28 erfüllt: Umfang, keine neuen Texte, Schlüssel oder Berechtigungen.
- [ ] Adversary-Prüfung: Verdict VERIFIED.
- [ ] Issue #63 mit Stand 63-4a aktualisiert (nächste Runde: 63-4b Heute-Karte auf `DailyTask`).
- [ ] Keine Änderung und kein Start auf Hennings Geräten.

## Changelog

- 2026-12-01: Initial spec created (Runde 63-4a: ADR „Heute zeigt Tagesaufgaben“, Ablage als Stufen mit Altformat, Kern über Stufen, Modell Tagesaufgabe mit Übersetzung Impuls)
