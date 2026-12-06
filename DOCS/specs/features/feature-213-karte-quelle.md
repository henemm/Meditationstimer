---
entity_id: feature-213-karte-quelle
type: feature
created: 2026-12-06
updated: 2026-12-06
status: draft
workflow: feat-213-karte-quelle
issue: 213
epic: 160
step: S8/11
parent: tageskarte
---

# S8 Karte: füllt sich selbst aus Meditation, Workout oder Tracker (#213, Epic #160)

Von Claude lieferbar: ja. Der Dienst nimmt Ziel-Stufen (`type: goal`, Minuten 1 bis 180 oder Tracker) schon an (`challenge_create`, `Contracts/validator/src/challenge.ts`). Nach S8 nimmt auch die App sie an (heute `KIND_NOT_SUPPORTED`), die Karte unter „Heute“ zeigt an Ziel-Tagen die Ziel-Zeile und „füllt sich von selbst“ ohne Knopf, und der Tag gilt als erfüllt, sobald die Quelle das Ziel erreicht. Beleg für „ja“ ist der erste rote Test: eine Lieferung „Meditation einüben“ (10 Minuten Meditation täglich, Datei `Contracts/deliveries/valid/challenge-goal-meditation-einueben.json`, die es in der App vorher nie gab) läuft per `uitest-claude-apply` ohne Zutun im festen Rahmen der Karte (AC-1).

Quelle der Akzeptanzkriterien: AC-1 bis AC-9 stehen wörtlich im Issue #213 und sind hier nur präzisiert (Given/When/Then, Kennungen, Zahlen). Die drei im Issue offenen Fragen sind beantwortet (Abschnitt Entscheidungen).

## Approval

- [ ] Approved

Freigabe dieser Spec durch den PO. Der Entwurf E1 und der Umfang (ein Schritt, 7 App-Dateien) sind am 2026-12-06 bereits vom PO freigegeben; kein Schritt braucht eine Gate-Ausnahme (override).

## Ziel vor Ticket

- **Bereich:** Gewohnheiten (Karte unter „Heute“); einzige Brücke zwischen den Bereichen. **Baustein des Rahmens:** „Antwort: füllt sich selbst“ (Vertrag Zeile `auto`), geliefert über den Verlauf mit Ziel-Stufe (`challenge_create` mit `goal`). ADR 0002 K1 bis K7.
- **Was schon geht:** Streaks und Kalender-Ringe zeigen Minuten Meditation und Workout, aber global und passiv, ohne Ziel, Stufe oder Karte. Der Dienst prüft und transkribiert Ziel-Stufen (`server/src/forms.ts`: „Ein Tag gilt als erreicht, wenn die Minuten erreicht sind bzw. der Tag beim Tracker nach dessen Regeln gelungen ist“). Karte, Fortschritt, Punkte, Beenden und Stufen kennt die App (S3, S6, S7), aber nur für Impuls-Tage.
- **Echter Unterschied (kein „abgedeckt“):** Brücke Karte plus Ziel plus Quelle. Rechenarbeit (Tagesminuten, Tagesregel des Trackers) existiert; S8 ist Annahme, Verdrahtung und Anzeige.
- **Nicht enthalten:** Zwischenstand oder Balken (E2 verworfen), Rhythmus (S9), Stufenanzeige in der Leiste, neue Anlege- oder Bearbeiten-Oberflächen (K7).

## Purpose

Claude liefert eine Challenge, deren Tage ein Ziel statt eines Impulses tragen: X Minuten Meditation, X Minuten Workout oder „Tag gelungen“ bei einem Tracker. Die App nimmt sie an, zeigt das Ziel auf der Karte und markiert den Tag von selbst als erfüllt, sobald die Quelle es hergibt. Henning trägt nichts ein.

## Source

- Issue #213 (AC-1 bis AC-9), Epic #160, ADR 0002: `DOCS/adr/0002-inhaltsmodell-drei-bereiche.md`
- Analyse und PO-Entscheidung: `DOCS/context/feat-213-karte-quelle.md`; Entwurf E1: `DOCS/artifacts/feat-213-karte-quelle/index.html` (freigegeben, Kommentar im Issue)
- Vorgänger: `DOCS/specs/features/feature-175-karte-stufen.md` (S7), `feature-173-checkin.md` (S6)
- Vertrag: `DOCS/vertrag/lieferformat.md` (Zeilen Antwort `auto`, Verlauf, „Namen und Begründung“)
- Code (gelesen): `Meditationstimer iOS/Models/ClaudeDelivery.swift` (`readChallenge`, `ClaudeChallenge.Impulse`), `Meditationstimer iOS/Models/ClaudeApply.swift` (`ClaudeStoredChallenge`, `applyChallenge`), `Services/ChallengeProgress.swift` (`compute`), `Meditationstimer iOS/Tracker/ChallengeTodayCard.swift` (`ChallengeTodayState.items`), `Services/HealthKitManager.swift` (`fetchDailyMinutesFiltered`), `Services/TrackerModels.swift` (`evaluateDayOutcome`, `DayAssignment`)

## Architektur-Entscheidung (ADR)

- **ADR-Nr.:** keine neue; stützt sich auf ADR 0002 (Baustein Antwort „füllt sich selbst“ und Verlauf, nur Ergänzen).
- **Rationale:** Das Ziel ist ein optionales Feld im gespeicherten Challenge-Rahmen (`ClaudeStoredChallenge.impulses[].goal`), kein `TrackerSchemaVn`, keine Datenbankänderung, keine ADR gekippt.

| Variante | App-LoC | Urteil |
|---|---|---|
| **a2: je Tag ein Eintrag, `Impulse.Kind.goal` mit optionalem Ziel** | ca. 35 | **gewählt:** passt zum flachen S7-Modell, `stageDays` und Fortschritt bleiben, Mischung Impuls-Stufe und Ziel-Stufe geht von selbst |
| a1: `stageGoals` je Stufe | ca. 45 | verworfen: Abbildung Tag zu Stufe nötig |
| a3: eigene Stufenliste | ca. 90 | verworfen: zweites Modell neben S7 |

Alternative zum Ganzen: Minuten global aus Streaks wiederverwenden und die Karte nur als Anzeige „heute schon meditiert“ führen, ohne Ziel je Tag. Verworfen: Es gäbe keinen Tagesstatus und keine Punkte; Claude könnte das Ziel nicht liefern (K1). Gekippt würde dadurch keine ADR.

## Entscheidungen (verbindlich)

1. **Modell (a2):** `ClaudeChallenge.Impulse.Kind` bekommt `goal` (unbekannte gespeicherte Werte gelten weiter als Impuls). `Impulse` bekommt `goal: Goal?` (`Goal`: `source` = `meditation | workout | tracker`, `minutes: Int?`, `trackerId: String?`, `trackerName: String?`), Codable optional, fehlendes Feld = nil. Altdaten ohne `kind` und ohne `goal` dekodieren unverändert zu Impulsen. Je Tag der Ziel-Stufe ein Eintrag mit `kind == .goal`, `text` leer (die Karte baut den Text aus dem Ziel). `days` = Summe, `stageDays` wie S7; Impuls-Stufen und Ziel-Stufen dürfen in einer Lieferung gemischt sein.
2. **Annahme:** `ClaudeDelivery.readChallenge` liest `content.type == "goal"` (`goal.type` `minutes` mit `source` meditation oder workout und `minutes`, oder `tracker` mit `trackerId`) statt `.unsupported`. Je Stufe `days` Einträge. Andere Inhaltstypen bleiben `APP_CANNOT_READ`. Bereichsprüfung (1 bis 180) bleibt beim Dienst; die App prüft nur, dass Minuten eine ganze Zahl größer 0 sind.
3. **Tracker auflösen (`applyChallenge`):** `builtin.noalc` = NoAlc-Tracker, `own.<uuid>` = eigener Tracker, `claude.<id>` = Tracker mit `claudeOrigin.itemId`. Nicht auflösbar: Ablehnung `TARGET_UNKNOWN` (Muster der bestehenden Prüfung in `ClaudeApply.swift`), nichts wird gespeichert. Der Trackername wird beim Annehmen in `goal.trackerName` abgelegt (Anzeige-Zeile „<Tracker>: Tag gelungen“).
4. **Quelle Minuten:** Erfüllt ist ein Kalendertag, wenn die Summe aller app-eigenen Sitzungen des Kalendertags (`HealthKitManager.fetchDailyMinutesFiltered`, dieselbe Quelle wie Kalender-Ringe und Streaks) die Zielminuten erreicht oder übersteigt (>=). Meditation zählt nur `mindfulnessMinutes`, Workout nur `workoutMinutes`; die andere Art zählt nicht. Mehrere Sitzungen eines Tages zählen zusammen (beantwortet die erste offene Frage des Issues). Kalendertag ohne `cutoffHour` (wie die Ringe).
5. **Quelle Tracker:** Erfüllt ist der Tag, wenn die eigene Tagesregel des Trackers ihn als gelungen bewertet (`evaluateDayOutcome` ergibt `.success`; intern freigegeben, nicht mehr `private`, Verhalten unverändert). Der Tag wird über `DayAssignment` (mit `cutoffHour` des Trackers) zugeordnet; ein Eintrag vor dem Stichtag zählt damit für den Vortag, nicht für den Kalendertag der Challenge-Karte. Das ist gewollt (der Tracker gilt, wie er sich selbst führt); Risiko siehe unten. Die Karte hat keinen eigenen Eintrag (Zahl- oder Ja/Nein-Antwort entfällt).
6. **Fortschritt:** `ChallengeProgress.compute` bekommt `sourceDays: Set<Date> = []` (Default leer; Bestand unverändert, byte-gleiches Ergebnis ohne Argument). Ein Tag in `sourceDays` gilt wie ein Eintragstag als erledigt (`.done`). Der Aufrufer reicht nur erfüllte Tage von Ziel-Tagen. Die reine Funktion `ChallengeSource.fulfilledDays(...)` (in `ChallengeProgress.swift`) berechnet die Menge aus Rahmen, Minutentabelle und Tracker-Ergebnis.
7. **Laden:** `TrackerTab` lädt Minutentabelle und Tracker-Ergebnisse async als `@State` (`sourceDays` je `itemId`), beim Öffnen des Reiters und bei Rückkehr in den Vordergrund (`scenePhase == .active`). Bis zur Antwort gilt der Tag als offen (kein Flackern „Erledigt“ ohne Beleg). Schlägt das Lesen fehl (Health nicht erlaubt), bleibt der Tag offen; kein Fehlerdialog, keine neue Berechtigung (Lesen der Achtsamkeits- und Workout-Daten ist schon für Kalender und Streaks angefordert).
8. **Anzeige (E1, PO-freigegeben):** Ein Ziel-Tag zeigt statt des Impulses die Ziel-Zeile, darunter „füllt sich von selbst“, keinen „Abschließen“-Knopf, kein Notizfeld, keinen Zwischenstand. Erreicht: der Tagespunkt wird grün und „Erledigt“ erscheint (wie bei erledigten Impuls-Tagen heute). Kopfzeile (Tag, bei Stufen mit Stufe) und Punkte wie S7. `ChallengeTodayItem.AnswerKind` bekommt den Fall `auto`; `ChallengeTodayItem` trägt `goal: ChallengeTodayItem.Goal?`.
9. **Test-Einspeisung (c1):** DEBUG-Startargument `uitest-seed-session` legt nach Health-Freigabe eine echte Sitzung an (Schreibfunktionen `logMindfulness` und `logWorkout`); `UITEST_SEED_MINUTES` = Minuten, optional kommagetrennt für mehrere Sitzungen, `UITEST_SEED_KIND` = `meditation` oder `workout`. Der Lesepfad ist der echte. Erlauben-Pfad über `LeanHealthTimerUITests/HealthSheetHelper.swift`. **Rückfall c2** (Minuten in der App vortäuschen) nur, wenn Schreiben im Simulator nicht trägt, und dann offen gemeldet, nicht still.
10. **Unverändert:** Kalender und seine Einträge, `HabitStrip` (Challenges bleiben dort herausgefiltert), `ChallengeCompleteSheet`, `ChallengeEntryWriter`, `TrackerSchema.swift`, Beenden (S3). `ChallengeTrackerFilter.visible` bleibt.
11. **Umfang:** ein Schritt, ca. 190 Zeilen App-Code in 7 Dateien (Grenze 4 bis 5 Dateien überschritten); vom PO am 2026-12-06 ausdrücklich akzeptiert, kein Schnitt in S8a und S8b. Grenze 250 Zeilen bleibt, bei Überschreitung STOP und Rückfrage.

## Neue sichtbare Texte (wörtlich, DE / EN)

„füllt sich von selbst“ steht im Issue fest; die Ziel-Zeilen hat der PO mit Entwurf E1 freigegeben. Zahl und Trackername kommen aus der Lieferung. Platzhalter im Katalog (`%lld`, `%@`).

| Schlüssel | Deutsch | Englisch | Wann |
|---|---|---|---|
| `füllt sich von selbst` | „füllt sich von selbst“ | „fills in by itself“ | Unterzeile an jedem Ziel-Tag der laufenden Karte |
| `%lld Minuten Meditation` | „10 Minuten Meditation“ | „10 minutes meditation“ | Ziel-Zeile, Quelle Meditation |
| `%lld Minuten Workout` | „20 Minuten Workout“ | „20 minutes workout“ | Ziel-Zeile, Quelle Workout |
| `%@: Tag gelungen` | „NoAlc: Tag gelungen“ | „NoAlc: day succeeded“ | Ziel-Zeile, Quelle Tracker |

„Erledigt“ ist der bestehende Text. Sonst kein neuer sichtbarer Text. Alle vier Schlüssel in `Localizable.xcstrings` mit `"extractionState": "manual"` und `"state": "translated"` (Memory Bug 38).

## Dependencies

| Abhängigkeit | Art | Stand |
|---|---|---|
| S7 #175 Stufen (`stageDays`, `ChallengeStages`) | Voraussetzung | ausgeliefert (PR #225) |
| S6 #173 Karte (`AnswerKind`, `ChallengeTodayItem`) | Voraussetzung | ausgeliefert |
| S3 #210 Beenden | Voraussetzung für AC-8 | ausgeliefert |
| `HealthKitManager.fetchDailyMinutesFiltered` | Wiederverwendung | vorhanden |
| `TrackerModels` (`evaluateDayOutcome`, `DayAssignment`) | Wiederverwendung, Sichtbarkeit ändern | vorhanden |
| `Contracts/validator`, Dienst `challenge_create` | von App-Tests und Dienst genutzt | vorhanden |
| `LeanHealthTimerUITests/HealthSheetHelper.swift` | Health-Fenster im UI-Test | vorhanden |
| S4 #211 (Meditation, PR #226) hat den Vertrag geändert | Konflikt-Risiko | auf main; diese Spec und der Vertragsabschnitt beziehen sich auf den Stand mit #211 |
| S9 Rhythmus | nachgelagert | offen |

## Beispielinhalte (K4: drei benannte, verschiedene Ziel-Lieferungen)

Alle als Umschlag `{description, context, delivery, expected}` wie `challenge-goal-noalc.json` (Format `hhhaven.delivery/1`, `source: claude`, eigene `deliveryId` und `itemId` im Muster `claude.<name>-s8xxxx`, `revision: 1`, `createdAt` 2026-12-06T18:00:00Z, `startDate` fester Tag, den Tests vor dem Einspeisen anpassen). Beschreibungen einladend, ohne Leistungsdruck.

1. **Meditation einüben (Lieferprobe):** `challenge-goal-meditation-einueben.json`, Symbol 🧘, eine Stufe mit 7 Tagen, `goal` `minutes`, Quelle `meditation`, 10 Minuten täglich. Eigener Dateiname und eigener Titel/`itemId` (nicht die S7-Datei `challenge-meditation-einueben.json` überschreiben; dort sind es Impuls-Stufen).
2. **Bewegung am Tag:** `challenge-goal-bewegung-am-tag.json`, Symbol 🏃, eine Stufe mit 14 Tagen, Quelle `workout`, 20 Minuten täglich (Zielminuten sind Inhalt der Lieferung, keine App-Regel).
3. **Mehr trinken (Tracker als Quelle):** bestehende `challenge-goal-noalc.json` (`builtin.noalc`, 30 Tage); dazu `challenge-six-stages.json` und `challenge-stages-plan.json`, die die App heute mit `KIND_NOT_SUPPORTED` ablehnt und nach S8 annimmt (gemischte Stufen). Geprüft (2026-12-06): `challenge-six-stages.json` hat nur Workout-Ziele; `challenge-stages-plan.json` verweist auf `claude.wasser-n5r7t2` ohne `context.knownTrackers`. Der Lese-Test (`readChallenge`) nimmt beide an; ein Anwende-Test mit `challenge-stages-plan.json` legt diesen Claude-Tracker vorher an, sonst ist `TARGET_UNKNOWN` das richtige Ergebnis.

Ablehnungsbeispiele bleiben unverändert in `Contracts/deliveries/invalid/` (`challenge-goal-minutes-181.json`, `challenge-goal-tracker-unknown.json`).

## Scope

### Affected Files

App-Code, geschätzt **ca. 190 Zeilen** (Grenze 250; Tests, `Contracts/`, `server/` und `DOCS/` zählen nicht). Sieben App-Dateien, vom PO akzeptiert (Entscheidung 11).

| Datei | Änderung | App-LoC ca. |
|---|---|---|
| `Meditationstimer iOS/Models/ClaudeDelivery.swift` | MODIFY: `Impulse.Kind.goal`, `Impulse.goal`, `readChallenge` liest Ziel-Stufen statt `.unsupported`, Hilfsfunktion `readGoal` | 40 |
| `Meditationstimer iOS/Models/ClaudeApply.swift` | MODIFY: Tracker-Kennung auflösen (`TARGET_UNKNOWN`), `trackerName` ablegen | 15 |
| `Services/ChallengeProgress.swift` | MODIFY: `compute(... sourceDays: Set<Date> = [])`, `ChallengeSource.fulfilledDays` | 30 |
| `Meditationstimer iOS/Tracker/ChallengeTodayCard.swift` | MODIFY: `AnswerKind.auto`, `goal` im Item, Ziel-Zeile und „füllt sich von selbst“, Knopf und Notiz an Ziel-Tagen weg | 45 |
| `Meditationstimer iOS/Tabs/TrackerTab.swift` | MODIFY: async Laden (Minuten und Tracker-Ergebnis), `@State`, Neuladen bei Reiter und Vordergrund, `sourceDays` an `items` | 35 |
| `Services/TrackerModels.swift` | MODIFY: `evaluateDayOutcome` intern freigeben, Tagesergebnis je Tracker für einen Tag | 10 |
| `Meditationstimer iOS/Meditationstimer_iOSApp.swift` | MODIFY: DEBUG-Startargument `uitest-seed-session` | 15 |
| `Meditationstimer iOS/Localizable.xcstrings` | MODIFY: 4 neue Schlüssel DE/EN (Daten) | Daten |
| `Contracts/deliveries/valid/challenge-goal-meditation-einueben.json`, `challenge-goal-bewegung-am-tag.json` | CREATE | zählt nicht |
| `DOCS/vertrag/lieferformat.md` | MODIFY: siehe Vertrag-Fortschreibung | zählt nicht |
| `server/test/karte-s8.test.ts` | CREATE | zählt nicht |
| `LeanHealthTimerTests/ClaudeChallengeAnnahmeTests.swift` und weitere Unit-Dateien, `LeanHealthTimerUITests/*` | MODIFY/CREATE | zählt nicht |
| `Meditationstimer iOS/CLAUDE.md`, `CLAUDE.md` (Startargument) | MODIFY | zählt nicht |

Neue Dateien keine in `Services/` nötig (die reine Quelle liegt in `ChallengeProgress.swift`).

### Estimated Changes

- Dateien: 7 App (Swift), Katalog, 2 Beispieldateien, Vertrag, Server-Test, Tests
- LoC App-Code: +190/-8 (die Ablehnung `.unsupported` für Ziel-Stufen entfällt)

Unverändert (Diff muss leer sein): `Services/TrackerSchema.swift`, `Meditationstimer iOS/Tracker/ChallengeCompleteSheet.swift`, `Services/TrackerDayEntries.swift`, `Meditationstimer iOS/Models/ClaudeTrackerGateway.swift`, `Services/ChallengeStages.swift`, HabitStrip und Kalender-Dateien.

## Implementation Details

**Reihenfolge (Lieferprobe zuerst):** (1) Vertrag und Beispieldateien, (2) erster roter Test AC-1: „Meditation einüben“ per `uitest-claude-apply`, Karte zeigt „füllt sich von selbst“ ohne Knopf, (3) App nimmt an und zeigt, (4) Quelle Minuten und Tracker, (5) Seed-Startargument und AC-2 bis AC-4 grün, (6) Dienst-Test (der Dienst kann es schon; der Test belegt es mit denselben Dateien), (7) Vertrag und Doku fortschreiben. Alles im selben Änderungssatz, kein „Lieferung folgt später“.

**Ablauf (Laufzeit):** Reiter „Heute“ erscheint oder App kehrt in den Vordergrund, dann sammelt `TrackerTab` aus den gespeicherten Rahmen alle Ziel-Tage bis heute, liest einmal `fetchDailyMinutesFiltered(from: früheste Startdate, to: heute)` und wertet je Tracker-Quelle den Tag aus, bildet `sourceDays` je `itemId`, setzt es als `@State`, und `ChallengeTodayState.items` rechnet über `compute` den Tagesstatus. Keine Schreibzugriffe auf Einträge, keine Mitteilung beim Erreichen.

**Lieferformat Ziel (maßgeblich ist der Vertrag, `Contracts/validator/src/challenge.ts`):** `goal.type` ist `meditation`, `workout` oder `tracker`; bei `meditation`/`workout` mit `minutes`, bei `tracker` mit `trackerId`. Die Kurzform „`goal.type` `minutes` mit `source`“ in Entscheidung 2 meint dasselbe; gelesen wird das Vertragsformat.

**readChallenge:** Je Stufe `content.type`: `impulses` wie S7; `goal` erzeugt `days` Einträge mit `kind .goal`, `text` leer und `goal` aus der Stufe. Funktion bleibt unter 50 Zeilen (Ziel-Lesen als eigene Funktion `readGoal`). Eine Stufe mit Impulsen liefert dasselbe Ergebnis wie vorher.

**Anzeige:** `ChallengeTodayState.items` setzt `answer = .auto` und `goal` bei `impulse?.kind == .goal`; die Ansicht wählt die Ziel-Zeile aus `goal.source`. Kein neuer Kartentyp.

**Vertrag-Fortschreibung (`DOCS/vertrag/lieferformat.md`, im selben Änderungssatz):** (a) Zeile „Antwort“: `auto` seit S8 „ja“ für Ziel-Stufen der Challenge, Schritt-Spalte S8; (b) Zeile „Verlauf“: „Impuls-Stufen seit S7, Ziel-Stufen (`goal`) seit S8, gemischt erlaubt“; (c) Abschnitt „Namen und Begründung“: der offene Satz zu S8 („ob S8 (#213) für Ziel-Stufen einen eigenen App-Schritt braucht, bleibt offen“) wird ersetzt: S8 war ein App-Schritt (Annahme, Quelle, Anzeige); (d) Erfüllt-Regel der Quelle festhalten: Minuten = Summe des Kalendertags aus app-eigenen Sitzungen, mindestens Zielminuten; Tracker = Tag gelungen nach dessen Regeln; (e) Beispielverweise auf die zwei neuen Dateien. Der Vertrag enthält bereits die Änderungen aus S4 (#211); sie bleiben unberührt. `Scripts/test-vertrag.sh` bleibt grün.

## Test Plan

„Unit“ = `LeanHealthTimerTests`, „UI“ = `LeanHealthTimerUITests`, „Server“ = `server/test/`. UI-Tests prüfen nicht fest auf deutschen Text (CI läuft englisch): Sie suchen über Kennungen und prüfen Zustand (`accessibilityValue`, Existenz des Eintragen-Knopfs, Anzahl grüner Punkte), nie ein deutsches Wort. Neue Kennungen (im Test als Konstanten): `challengeAutoLabel_<itemId>` (Unterzeile), `challengeGoalLine_<itemId>` (Ziel-Zeile). Startargumente: `enable-testing`, `uitest-claude-apply` (`UITEST_CLAUDE_DELIVERY`), `uitest-seed-session`. Ergänzung RED (2026-12-06): Seed-Läufe setzen zusätzlich `UITEST_SEED_RESET=1`; die App löscht dann vor dem Schreiben ihre eigenen heutigen Achtsamkeits- und Workout-Proben (Simulator-Health übersteht Starts, sonst hinge „9 Minuten erfüllen nicht“ von der Testreihenfolge ab; gehört zum DEBUG-Seed aus Entscheidung 9). „Tagespunkt grün“ wird über die bestehende Kennung `challengeDoneState` geprüft, die Tagespunkte haben keine Kennung. AC-4 im UI-Test hängt vom NoAlc-Stichtag 18 Uhr ab: ab 18 Uhr ist der heutige Tag erledigt, davor zählt der Eintrag für gestern (Karte heute offen); die Stichtagsregel selbst sichert `testTrackerGoalUsesDayAssignmentCutoff`. AC-5 „Code `TARGET_UNKNOWN`“: Der Dienst schreibt bei keiner Ablehnung den Code in den Antworttext (`server/src/write-tools.ts` `errorLine`: Feldpfad, Meldung, Ausweg). Den Code vergibt der Prüfer; belegt durch `Contracts/validator/test/examples.test.ts` (erwartete Codes je `invalid/`-Datei, `challenge-goal-tracker-unknown.json` erwartet `TARGET_UNKNOWN`). `karte-s8.test.ts` prüft Feldpfad, „kein bekannter Tracker“ und Ausweg; der Dienst bleibt unverändert (Nicht-Ziel).

Festgelegte Test-API (RED, für den Entwickler verbindlich): `ChallengeSource.fulfilledDays(startDate: String, impulses: [ClaudeChallenge.Impulse], minutes: [Date: ChallengeSource.DayMinutes], trackerSuccessDays: Set<Date>, today: Date, calendar: Calendar) -> Set<Date>` (Tracker-Tage rechnet der Aufrufer über `DayAssignment` vor); `ClaudeChallenge.Impulse.Goal(source:minutes:trackerId:trackerName:)`, `Goal.Source` = `.meditation | .workout | .tracker`; `Impulse.init(text:moment:question:kind:goal:)` mit `goal` zuletzt, Vorgabe nil; `ChallengeProgress.compute(..., entryDays:, sourceDays: = [], today:, calendar:)`; `ClaudeApplyState.knownTrackers: [String: String] = [:]` (Kennung zu Name, für `own.<uuid>`), `builtin.noalc` immer bekannt, `claude.<id>` bekannt bei angenommener Tracker-Lieferung. UI-Aufrufe immer als `./Scripts/run-uitests.sh Klasse/Methode` oder `Klasse/`; Nachweis nur mit `Executed N tests`, N >= 1. Vor dem UI-Lauf die Sperrdatei `/tmp/meditationstimer-uitest.lock` prüfen. Tests laufen im Simulator, nie auf Geräten von Henning.

### Automated Tests (TDD RED)

- [ ] **AC-1 (Lieferprobe, ERSTER roter Test):** UI `ChallengeQuelleUITests/testMeditationEinuebenFuelltSichVonSelbst`: `valid/challenge-goal-meditation-einueben.json` mit Startdatum heute per `uitest-claude-apply`; unter „Heute“ existiert `challengeCard_<itemId>`, `challengeAutoLabel_<itemId>` ist sichtbar, `challengeGoalLine_<itemId>` enthält „10“, der Abschließen-Knopf der Karte existiert nicht. Unit (`ClaudeChallengeAnnahmeTests`): `testReadChallengeGoalMeditationIsAccepted` (eine Stufe, `days == 7`, sieben Einträge mit `kind == .goal`, Quelle meditation, 10 Minuten).
- [ ] **AC-2 (füllt sich, K2):** UI `ChallengeQuelleUITests/testMeditationSitzungErfuelltTag` (`uitest-seed-session`, Art meditation, 10 Minuten, echter Lesepfad): Tagespunkt grün (`accessibilityValue`), „Erledigt“-Marke sichtbar. UI `testNeunMinutenErfuellenNichtUndZusammenZehnSchon` (zwei Sitzungen 4+5 Minuten bleibt offen; 4+6 erfüllt, belegt Summe). Unit (`ChallengeSourceTests`): `testMinutesExactlyGoalFulfills`, `testNineMinutesDoNotFulfill`, `testSumOfSessionsOfOneDayCounts`, `testYesterdayMinutesDoNotFulfillToday`, `testMeditationGoalIgnoresWorkoutMinutes`.
- [ ] **AC-3 (Raster, Workout, K3/K4):** UI `ChallengeQuelleUITests/testBewegungAmTagNurWorkoutZaehlt` (Datei „Bewegung am Tag“, Workout 20 Minuten erfüllt; in einem zweiten Lauf Meditation 20 Minuten erfüllt nicht). Unit (`ChallengeSourceTests`): `testWorkoutGoalIgnoresMeditationMinutes`, `testWorkoutTwentyMinutesFulfills`. Unit (`ClaudeChallengeAnnahmeTests`): `testReadChallengeGoalWorkoutIsAccepted`.
- [ ] **AC-4 (Raster, Tracker, K3/K4):** Unit (`ClaudeChallengeAnnahmeTests`): `testReadChallengeGoalNoalcIsAccepted` (aus `.unsupported` umgestellt, `challenge-goal-noalc.json`), `testReadChallengeSixStagesAndStagesPlanAreAccepted` (umgestellt aus `testReadChallengeGoalStagesStillNotSupported`; `challenge-six-stages.json` und `challenge-stages-plan.json`), `testGoalStageAfterImpulseStageIsAccepted` (umgestellt aus `testGoalStageAfterImpulseStageIsNotSupported`; gemischte Stufen), `testApplyChallengeUnknownTrackerIsTargetUnknown` (`challenge-goal-tracker-unknown.json` im Unit-Weg: `TARGET_UNKNOWN`, nichts gespeichert), `testApplyChallengeResolvesBuiltinOwnAndClaudeTracker`. Unit (`ChallengeSourceTests`): `testTrackerGoalFulfilledWhenDayOutcomeSuccess`, `testTrackerGoalOpenWhenDayOutcomeNotSuccess`, `testTrackerGoalUsesDayAssignmentCutoff`. UI `ChallengeQuelleUITests/testTrackerQuelleFuelltKarteAusNoAlcEintrag`: „Mehr trinken“ (NoAlc) eingespeist, NoAlc-Eintrag für den Tag im Tracker-Reiter gesetzt (vorhandene UI-Wege der Tracker-Tests, keine neue Oberfläche), Karte unter „Heute“ zeigt den Tag erledigt, ohne dass auf der Karte etwas eingetragen wurde.
- [ ] **AC-5 (Dienst, K1):** Server `server/test/karte-s8.test.ts` (Muster `karte-s7.test.ts`): „Meditation einüben“ (neu) und „Bewegung am Tag“ werden von `challenge_create` angenommen (`isError` falsch, Stufenzahl und Tage wie Datei); `invalid/challenge-goal-minutes-181.json` und `invalid/challenge-goal-tracker-unknown.json` ergeben `isError`, Text nennt Feldpfad und Ausweg, nichts gespeichert. Dieselbe Datei „Meditation einüben“ ist Eingabe von `testReadChallengeGoalMeditationIsAccepted`. `Scripts/test-vertrag.sh` und `server/test/vertrag.test.ts` (valid-Dateien durch `validateDelivery`) grün.
- [ ] **AC-6 (Bestand, K6):** Unit: `ChallengeProgressTests` unverändert grün plus neu `testComputeWithoutSourceDaysUnchanged` (Default leer = bisheriges Ergebnis für Beispielwerte) und `testComputeSourceDayCountsAsDone`; `ChallengeTodayStateTests/testSingleStageItemHasNoStagePosition` und bestehende Fälle (Impuls, Frage, Skala, Stufen) unverändert; `ClaudeChallengeAnnahmeTests/testStoredChallengeWithoutGoalStillDecodes` (Altdaten ohne `goal`/`kind`). UI-Klassen `ChallengeHeuteKarteUITests/`, `HabitStripUITests/`, `ChallengeStufenUITests/` bleiben grün; `ClaudeChallengeAnnahmeTests` bleibt grün bis auf die drei umgestellten Fälle.
- [ ] **AC-7 (K7):** UI `ChallengeQuelleUITests/testKarteHatKeineQuellenwahl`: bei geliefertem „Meditation einüben“ enthält `challengeMenu_<itemId>` nur „Challenge beenden“; kein Auswahlfeld für Quelle oder Ziel, kein Eintragen-Knopf; Prüfliste: auf der Karte existieren weder `challengeComplete_<itemId>` (bzw. der Abschließen-Knopf aus dem Bestand) noch `checkinScale_*` noch ein Textfeld; das Menü hat genau einen Eintrag.
- [ ] **AC-8 (Löschen, K2):** UI `ChallengeQuelleUITests/testBeendenLaesstSitzungenStehen`: Sitzung gespeichert (Seed), „Meditation einüben“ über den Weg aus S3 beenden und bestätigen; `challengeCard_<itemId>` weg, kein `calendar.habit.card` mit dem Titel; die gespeicherte Sitzung bleibt (Prüfung: dieselbe Lieferung wird danach erneut per `uitest-claude-apply` eingespeist, ohne neue Sitzung; die neue Karte zeigt den heutigen Tag sofort als „Erledigt“, weil die Minutenquelle die alte Sitzung weiter liest).
- [ ] **AC-9 (Abschluss):** Prüfskript `Tests/release/test-213-umfang.sh` (Muster `test-175-umfang.sh`: zählt per `git diff --numstat origin/main` nur App-Dateien laut Scope, scheitert über 250 Zeilen); Komplett-Unit-Suite, `ChallengeQuelleUITests/`, `ChallengeHeuteKarteUITests/`, `ChallengeStufenUITests/`, `ChallengeBeendenUITests/` und `HabitStripUITests/` grün, je Protokoll `Executed N tests`, N >= 1; Server-Tests und `Scripts/test-vertrag.sh` grün.
- [ ] **Wortlaut:** Unit `KarteQuelleWortlautTests/testKatalogEnthaeltQuellenTexteDeutschUndEnglisch` (vier Schlüssel DE/EN, `extractionState` manual, `state` translated).
- [ ] RED-Beleg: neue Tests scheitern zuerst (heute `KIND_NOT_SUPPORTED`, `Kind.goal`, `sourceDays`, `uitest-seed-session` und Beispieldateien fehlen); der Beleg der Lieferprobe ist der erste rote Lauf.
- [ ] Walk-Test als Nutzer im Simulator vor Übergabe (iPhone 17 Pro, iOS 27.2; kein Gerät von Henning): „Meditation einüben“ einspeisen, Karte mit „füllt sich von selbst“ sehen, Sitzung anlegen (Seed oder echter kurzer Lauf), App in den Hintergrund und zurück, Tag grün; „Bewegung am Tag“; Tracker-Quelle mit NoAlc; Beenden. Screenshots Hell und Dunkel.

## Acceptance Criteria

AC-1 bis AC-9 wörtlich aus Issue #213; Präzisierungen in eckigen Klammern.

- [ ] **AC-1 (Lieferprobe, K1/K3):** GIVEN die App startet mit `uitest-claude-apply` und `UITEST_CLAUDE_DELIVERY` = Beispieldatei „Meditation einüben“ aus `Contracts/deliveries/valid/` (eine Stufe, 10 Minuten Meditation täglich) [`challenge-goal-meditation-einueben.json`] WHEN der UI-Test „Heute“ öffnet THEN zeigt die Karte „füllt sich von selbst“ und keinen Knopf zum Eintragen.
  - Test: `ChallengeQuelleUITests::testMeditationEinuebenFuelltSichVonSelbst`, `ClaudeChallengeAnnahmeTests::testReadChallengeGoalMeditationIsAccepted`
- [ ] **AC-2 (füllt sich, K2):** GIVEN „Meditation einüben“ ist geliefert WHEN an diesem Tag eine Meditationssitzung von 10 Minuten gespeichert wird THEN gilt der Tag ohne Zutun als erfüllt; WHEN die Sitzungen des Tages zusammen nur 9 Minuten ergeben THEN gilt er nicht als erfüllt. [Summe der Kalendertag-Minuten aller app-eigenen Sitzungen, Grenze >= Ziel; Neuladen beim Öffnen des Reiters und bei Rückkehr in den Vordergrund.]
  - Test: `ChallengeSourceTests::testMinutesExactlyGoalFulfills`, `testNineMinutesDoNotFulfill`, `testSumOfSessionsOfOneDayCounts`; `ChallengeQuelleUITests::testMeditationSitzungErfuelltTag`, `testNeunMinutenErfuellenNichtUndZusammenZehnSchon`
- [ ] **AC-3 (Raster, Workout, K3/K4):** GIVEN dieselbe App-Fassung ohne Codeänderung WHEN die Beispieldatei „Bewegung am Tag“ (Ziel aus Workout-Minuten, 20) eingespeist und ein Workout ab der Zielminutenzahl gespeichert wird THEN gilt der Tag als erfüllt; eine Meditation zählt dafür nicht.
  - Test: `ChallengeQuelleUITests::testBewegungAmTagNurWorkoutZaehlt`, `ChallengeSourceTests::testWorkoutGoalIgnoresMeditationMinutes`
- [ ] **AC-4 (Raster, Tracker, K3/K4):** GIVEN die Beispieldatei einer Gewohnheit mit Tracker als Quelle (Grundlage `challenge-goal-noalc.json`, `trackerId` `builtin.noalc`) WHEN sie eingespeist und der Tracker für den Tag eingetragen wird THEN füllt sich die Karte aus dem Stand des Trackers ohne eigenes Eintragen auf der Karte. Die App nimmt danach `challenge-goal-noalc.json`, `challenge-six-stages.json` und `challenge-stages-plan.json` an, die sie heute mit `KIND_NOT_SUPPORTED` ablehnt. [Tag gelungen = `evaluateDayOutcome == .success` des Trackers; unbekannter Tracker beim Annehmen: `TARGET_UNKNOWN`.]
  - Test: `ChallengeQuelleUITests::testTrackerQuelleFuelltKarteAusNoAlcEintrag`, `ClaudeChallengeAnnahmeTests::testReadChallengeGoalNoalcIsAccepted`, `testReadChallengeSixStagesAndStagesPlanAreAccepted`, `ChallengeSourceTests::testTrackerGoalFulfilledWhenDayOutcomeSuccess`
- [ ] **AC-5 (Dienst, K1):** GIVEN die Beispieldatei „Meditation einüben“ WHEN ein Test in `server/test/` sie an `challenge_create` gibt THEN nimmt das Werkzeug sie an; dieselbe Datei ist Eingabe eines Unit-Tests der App. GIVEN Ziel 181 Minuten (`challenge-goal-minutes-181.json`) oder ein unbekannter Tracker (`challenge-goal-tracker-unknown.json`) WHEN sie geliefert werden THEN antwortet der Dienst mit `isError`, der Fehlertext enthält den Feldpfad als Teilstring (`goal.minutes` bzw. `goal.trackerId`) und für den Tracker den Code `TARGET_UNKNOWN`, und nichts wird gespeichert.
  - Test: `server/test/karte-s8.test.ts`, `ClaudeChallengeAnnahmeTests::testReadChallengeGoalMeditationIsAccepted`
- [ ] **AC-6 (Bestand, K6):** GIVEN Karten ohne Quelle (Impulse, Fragen, Skala aus S6, Stufen aus S7) WHEN sie wie vorher genutzt werden THEN verhalten sie sich unverändert; der Kalender und seine Einträge bleiben unverändert (Querregel), und `ChallengeHeuteKarteUITests`, `HabitStripUITests` und `ClaudeChallengeAnnahmeTests` (ohne die drei in S8 umgestellten Fälle) bleiben grün.
  - Test: `ChallengeProgressTests::testComputeWithoutSourceDaysUnchanged`, `ClaudeChallengeAnnahmeTests::testStoredChallengeWithoutGoalStillDecodes`, `ChallengeHeuteKarteUITests/`, `HabitStripUITests/`
- [ ] **AC-7 (K7):** GIVEN „Meditation einüben“ ist geliefert WHEN der Test die App durchgeht THEN gibt es keine Oberfläche, um eine Quelle zu wählen oder ein Ziel zu ändern.
  - Test: `ChallengeQuelleUITests::testKarteHatKeineQuellenwahl`
- [ ] **AC-8 (Löschen, K2):** GIVEN „Meditation einüben“ ist geliefert WHEN der Test sie über den Weg aus S3 (#210) beendet THEN ist sie aus „Heute“ und der Leiste verschwunden, und die gespeicherten Meditationssitzungen bleiben erhalten.
  - Test: `ChallengeQuelleUITests::testBeendenLaesstSitzungenStehen`
- [ ] **AC-9 (Abschluss):** Unit-Suite und die UI-Tests dieses Schritts sind grün, jedes Protokoll enthält `Executed N tests` mit N >= 1; der Umfang beträgt höchstens 250 Zeilen App-Code (Tests zählen nicht).
  - Test: `Tests/release/test-213-umfang.sh` sowie `xcodebuild test -only-testing:LeanHealthTimerTests` und `./Scripts/run-uitests.sh` mit den oben genannten Klassen

## Nicht-Ziele

- Kein Balken, kein Zwischenstand („6 von 10 Min.“, Entwurf E2 verworfen), keine Mitteilung beim Erreichen des Ziels.
- Keine neuen Anlege- oder Bearbeiten-Oberflächen, keine Auswahl von Quelle oder Ziel in der App (K7, „Claude konfiguriert, die App spielt ab“).
- Kein Kennzeichen oder Abschnitt „von Claude“ in der App (PO 2026-11-30).
- `HabitStrip` und Kalender bleiben unberührt; Challenges bleiben aus der Leiste gefiltert, Kalendereinträge entstehen nicht aus Quellen.
- Kein neuer Rhythmus (S9), keine neue Health-Berechtigung, kein Schreiben ins Health außer der DEBUG-Einspeisung im UI-Test.
- Keine Änderung am Dienst oder Prüfer (nur ein Test); zeigt der Test eine Lücke, STOP und Rückfrage.

## Seiteneffekte

- Keine neuen Berechtigungen (Info.plist unverändert), keine AppStorage-Änderung, keine Datenbankänderung (kein `TrackerSchemaVn`), keine Audio-Dateien.
- `ClaudeStoredChallenge.impulses[]` (Ablage `claudeChallenges`) bekommt das optionale Feld `goal` und den Wert `goal` bei `kind`; gespeicherte Altdaten bleiben lesbar. Eine ältere App-Version würde die neuen Daten mit unbekanntem `kind` als Impuls lesen (leerer Text), daher nur vorwärts.
- Neue DEBUG-Startargumente `uitest-seed-session`, `UITEST_SEED_KIND`, `UITEST_SEED_MINUTES` (nur Debug); in `CLAUDE.md` unter „Startargumente für UI-Tests“ ergänzen. Die UI-Tests schreiben Sitzungen in Health des Simulators.
- Die drei bisher abgelehnten Beispieldateien werden angenommen; ihre Annahmetests werden umgestellt (`testReadChallengeGoalStagesStillNotSupported`, `testGoalStageAfterImpulseStageIsNotSupported`).

## Risiken

- **cutoffHour gegen Kalendertag:** Tracker-Tage folgen `DayAssignment` (Stichtag des Trackers, z. B. 18 Uhr bei NoAlc), Minuten folgen dem Kalendertag. Ein Eintrag am frühen Morgen füllt den Vortag. Gewollt (Tracker gilt, wie er sich selbst führt), aber abgesichert durch `testTrackerGoalUsesDayAssignmentCutoff`; bei Abweichung zum Erwarteten STOP.
- **Neuladen nach Sitzung:** Laden ist async; Neuladen nur beim Öffnen des Reiters und bei Rückkehr in den Vordergrund. Eine Sitzung, die Health erst später schreibt, erscheint beim nächsten Öffnen. Test mit Hintergrund und Rückkehr im Walk-Test.
- **Altdaten-Dekodierung:** `kind` unbekannt gilt als Impuls, `goal` fehlt als nil; `testStoredChallengeWithoutGoalStillDecodes` und die Fixture-Tests aus S7 sichern ab.
- **Lokalisierung:** vier neue Schlüssel DE/EN mit `manual` und `translated` (Memory Bug 38, sonst GROSSBUCHSTABEN im Debug); Test `KarteQuelleWortlautTests`.
- **CI englisch:** UI-Tests und Unit-Tests nie fest auf deutschen Text; Kennungen und Zustände prüfen.
- **HealthKit im Simulator (c1):** Schreiben und Lesen einer echten Sitzung muss im Simulator tragen. Trägt es nicht, wird c2 als offen gemeldeter Rückfall gewählt (Lehre #136: prüft nur den halben Weg) und im Walk-Test ein echter kurzer Lauf ergänzt.
- **Umfang:** 7 App-Dateien, ca. 190 von 250 Zeilen; Dateigrenze vom PO akzeptiert. Bei Überschreitung 250 Zeilen STOP und Rückfrage mit Schätzung.
- **Doppelter Titel:** „Meditation einüben“ gibt es als S7-Impuls-Datei und als S8-Ziel-Datei; verschiedene Dateinamen und `itemId`.
- **Vertrag parallel:** S4 #211 steht schon auf main; vor der Auslieferung den Hauptstand erneut einarbeiten.
- **Annahme Tracker bei Lieferung vor Tracker-Anlage:** Eine Challenge mit `claude.<id>`-Tracker, der noch nicht angenommen ist, wird als `TARGET_UNKNOWN` abgelehnt (Reihenfolge der Lieferung liegt bei Claude).

## Offene Punkte

- Keine Entscheidung an den PO nötig: Entwurf, Wortlaut und Umfang sind freigegeben, alles Übrige sind Tech-Lead-Entscheidungen.

## Definition of Done

- [ ] AC-1 bis AC-9 erfüllt, alle neuen Unit-, UI- und Server-Tests grün (`Executed N tests`, N >= 1)
- [ ] Bestandstests aus AC-6 grün, drei umgestellte Annahmetests dokumentiert
- [ ] iOS-, Watch- und Widget-Build ohne Fehler
- [ ] App-Code höchstens 250 Zeilen, keine Funktion über 50 Zeilen, `TrackerSchema.swift` ohne Diff
- [ ] DE/EN-Texte in `Localizable.xcstrings` mit `extractionState` manual und `state` translated
- [ ] Vertrag (`lieferformat.md`) und Beispieldateien im selben Änderungssatz, `Scripts/test-vertrag.sh` grün
- [ ] Ablauf im Simulator durchgespielt (Walk-Test), Screenshots Hell und Dunkel
- [ ] `Meditationstimer iOS/CLAUDE.md` (Abschnitt Tageskarte: Ziel-Tage, `sourceDays`, Quelle) und `CLAUDE.md` (Startargument `uitest-seed-session`) ergänzt

## Changelog

- 2026-12-06: Initial spec created (Issue #213, Epic #160, S8/11, Variante a2, Entwurf E1, UI-Test-Weg c1)
- 2026-12-06 (GREEN): Abweichung vom freigegebenen Umfang. `own.<uuid>` (Entscheidung 3) braucht zusätzlich `Meditationstimer iOS/Models/ClaudeStore.swift` (3 Zeilen, übergibt `knownTrackers`) und `Meditationstimer iOS/Models/ClaudeTrackerGateway.swift` (6 Zeilen, `ownTrackerNames()`), sonst lehnt die App im Betrieb jedes Ziel an einem eigenen Tracker mit `TARGET_UNKNOWN` ab. Gemessen: 9 statt 7 App-Dateien, 244 von 250 Zeilen (`Tests/release/test-213-umfang.sh`). Der Gateway steht damit nicht mehr in der Unverändert-Liste. Dem PO in der GREEN-Zusammenfassung gemeldet.
- 2026-12-06 (GREEN): Testfehler aus RED korrigiert: `firstChallenge` nimmt die erste Challenge der Lieferung; Alttests `ClaudeDeliveryDecodingTests` und `ClaudeTrackerAnnahmeTests` auf Annahme von Ziel-Stufen umgestellt; Seed-UI-Tests setzen die Health-Freigabe selbst zurück und erlauben sie in zwei Starts (`allowAllHealthSheets`).
- 2026-12-06 (Adversary): F001 Abrunden mit 1 s Toleranz, F002 Obergrenze days wie Dienst, F003 Unit-Test successDays
