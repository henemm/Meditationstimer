# Adversary Dialog — feat-173-checkin
Spec: DOCS/specs/features/feature-173-checkin.md
Datum: 2026-12-06 09:40

Prüfgrundlage: nur Spec und geänderte Dateien (Arbeitsstand `git diff`, `git status`). Rohausgaben der eigenen Läufe liegen als `adv-*.txt` neben diesem Protokoll.

Testläufe (selbst ausgeführt, 2026-12-06):
- Unit `LeanHealthTimerTests`: `Executed 919 tests, with 1 test skipped and 0 failures` (`adv-unit.txt`, `** TEST SUCCEEDED **`).
- UI `KarteFrageSkalaUITests/`: 14 von 14 Testfällen `passed`, `TEST SUCCEEDED` (`adv-ui.txt`; das Skript filtert die Zeile `Executed N`, gezählt sind die 14 `Test Case ... passed`).
- UI-Bestand `ChallengeHeuteKarteUITests/` 19 von 19 passed (`adv-ui-heute.txt`), `DayDetailHabitsUITests/` 3 von 3 passed (`adv-ui-daydetail.txt`).
- Validator `npm --prefix Contracts/validator test`: 686 pass, 0 fail (`adv-validator.txt`).
- Server `server/scripts/test-local.sh`: 813 Tests, 812 pass, 1 fail: `migrate.test.ts` „AC-3: after a failed run the lock is free …“ (`adv-server.txt`, `adv-server2.txt`, bei zwei Läufen gleich). Die Datei und `server/src/migrate*` sind im Diff nicht berührt; Ursache nicht S6 (siehe F005).
- `Scripts/test-vertrag.sh`: AC-1 bis AC-5, AC-7, AC-8 ok; AC-6 und AC-10 FAIL, weil der Commit-Stand `server/test/vertrag.test.ts` ändert (RED-Commit); der Arbeitsstand hat sie auf main zurückgesetzt (`git diff origin/main --name-status -- server/test` zeigt nur `A karte-s6.test.ts`). Aussagekräftig erst nach Commit (`adv-vertrag.txt`).
- Builds: Watch (`Meditationstimer Watch App`) und Widget (`MeditationstimerWidgetExtension`) `BUILD SUCCEEDED` (`adv-build-watch.txt`, `adv-build-widget.txt`); iOS-Build ist Teil des Unit-Laufs.
- App-Code-Diff: +222 / -17 = 239 Zeilen (Grenze 250, Schätzung der Spec 168); Diff der zehn „muss leer sein“-Dateien: leer.

## Checkliste

| Punkt | Status | Beleg |
- [x] AC-1 Schlaf-Check erscheint als Karte, Skala 1 bis 5, Notiz, Frage genau einmal (PROVEN) — UI `testSchlafCheckErscheintAlsKarteUnterHeute` passed; Code reference: Meditationstimer iOS/Tabs/TrackerTab.swift:44
- [x] AC-2 Antwort, Ersetzen am selben Tag, Neustart, Abschließen gesperrt ohne Zahl (PROVEN) — UI `testAntwortVierOhneNotizUndNotizSpaeter`, `testAntwortUeberstehtNeustart`, `testCompleteDisabledWithoutScale` passed; Unit `CardAnswerWriterTests` (919 grün); Code reference: Meditationstimer iOS/Tracker/ChallengeTodayCard.swift:133
- [x] AC-3 Abendrückblick zeigt Frage des Tages mit Notiz (PROVEN) — UI `testAbendrueckblickZeigtFrageDesTages` passed; Code reference: Contracts/validator/src/challenge.ts:37
- [x] AC-4 Dankbarkeit mit Notiz, ohne Skala (PROVEN) — UI `testDankbarkeitMitNotizSchliesstAb` passed; Code reference: Meditationstimer iOS/Models/ClaudeTrackerGateway.swift:84 (nur Fall Skala erzeugt Stufen, Notiz bleibt `.yesNo`)
- [x] AC-5 Wortlaut DE/EN, Katalog, Tagesblatt „n von 5“ (PROVEN) — UI `testWortlautKarteSkala`, `testTagesblattZeigtNVonFuenfUndNotiz` passed; Katalog `"✓ %lld von 5"`, `"%lld von 5"`, `"täglich"` mit manual/translated (Diff `Localizable.xcstrings`); Code reference: Services/TrackerDayEntries.swift:109
- [x] AC-6 Dienst nimmt an / lehnt mit Feldpfad und Ausweg ab, nichts gespeichert, Fassung /2 nur für Apps mit 2 (PROVEN) — Server `karte-s6.test.ts` 10 Tests grün (Zeilen 49 bis 170); Code reference: server/src/write-tools.ts:112 und server/src/write-tools.ts:127
- [x] AC-7 Bestand: alte Lieferungen, Impuls ohne kind, Migration, Challenge-Karte, Liste ohne Doppelung, Kalender zeigt weiter (PROVEN) — Unit 919 grün (`testClaudeOriginWithoutCardStillDecodes` Z. 728, `TrackerSchemaMigrationTests`), `ChallengeHeuteKarteUITests` 19/19, `DayDetailHabitsUITests` 3/3; Code reference: Meditationstimer iOS/Models/ClaudeApply.swift:18
- [x] AC-8 keine Vorlage Check-in, Löschen mit Rückfrage, Cancel behält, Neulieferung legt neu an, Antwortart-Wechsel abgelehnt, Rückzug entfernt Karte (PROVEN) — UI `testKeineVorlageCheckInUndKeinBearbeitenBlatt`, `testKarteLoeschenEntferntKarteAusHeute`, `testKarteLoeschenAbbrechenBehaeltKarte`, `testChallengeKarteMenueBleibtUnveraendert`, `testGeloeschteKarteHatKeineAntwortImTagesblatt` passed; Unit Z. 745, 761, 779, 797 in `ClaudeTrackerAnnahmeTests`; Code reference: Meditationstimer iOS/Models/ClaudeTrackerGateway.swift:63
- [x] AC-9 Umfang und Builds (PROVEN) — 239 Zeilen App-Code, Funktionen kürzer als 50 Zeilen (längste neue: `cardBody` 20, `cardItems` 16); Unit 919/0 Fehler; Watch- und Widget-Build ok; zehn geschützte Dateien ohne Diff
- [x] Randfall Tageswechsel / kein cutoffHour (PROVEN) — `TrackerManager.logEntry` mit `timestamp: now`, kein `assignedDay`; `effectiveDayAssignment` liefert `.timestamp` bei `dayAssignmentRaw == nil` (Services/TrackerModels.swift:355 bis 356); Unit `testAnswersAcrossMidnightAreSeparateDays` grün; Code reference: Meditationstimer iOS/Tracker/ChallengeTodayCard.swift:64
- [x] Randfall Wert außerhalb 1 bis 5, Notiz leer / über 300 (PROVEN) — `answer` prüft `(1...5).contains(level)`, sonst `false`; Unit `testInvalidLevelIsRejected`, `testEmptyNoteIsStoredAsNil`, `testLongNoteIsCutTo300` grün; Code reference: Meditationstimer iOS/Tracker/ChallengeTodayCard.swift:113
- [x] Randfall Liste/Höhe/Sortieren mit und ohne Karte (PROVEN) — `listTrackers` wird in Liste, EditButton, Höhe und `moveTrackers` gleich verwendet; Code reference: Meditationstimer iOS/Tabs/TrackerTab.swift:149 (Höhe) und Meditationstimer iOS/Tabs/TrackerTab.swift:166 (Verschieben)
- [x] Randfall alte Herkunft ohne `card` (PROVEN) — `var card: ClaudeCard? = nil` (optional, Codable-Synthese); `testClaudeOriginWithoutCardStillDecodes` grün
- [x] Randfall Saboteur-Tracker mit `answer` (PROVEN, F001 behoben in Runde 3) — Prüfer lehnt saboteur+note mit VALUE_NOT_ALLOWED bei /items/0/answer/type ab; Code reference: Contracts/validator/src/tracker.ts:130

## Dialog

### Runde 1
**Adversary:** (1) Löst im Dienst nur `answer` und `fulfilled` die Fassung /2 aus, obwohl die Spec auch `text` und `kind` nennt? Dann bekäme eine Lieferung mit `kind: question` Fassung /1 und eine /1-App würde sie falsch lesen.
**Implementierer:** `usesV2` prüft Schlüssel `answer`/`fulfilled` überall und zusätzlich jedes Objekt, das `moment` und `kind` trägt (Impuls mit kind). `text` allein ist schon in /1 gültig (Impuls-Text) und am Tracker nur zusammen mit `answer` zulässig (Prüfer verbietet `text` ohne `answer`, Probe: `text` ohne `answer` ergibt Fehler `FIELD_UNKNOWN`). Damit trägt jede gültige S6-Lieferung /2. Test `testAbendrueckblickMitQuestionWirdAngenommenChallengeCreate` und `testSchlafCheckNurAnAppsMitFassung2` bestätigen /2 und das Ausbleiben für Apps mit /1. Die Spec-Formulierung „oder text oder kind“ ist damit für gültige Eingaben erfüllt, wörtlich nicht. Das ist kein Fehler, nur eine Abweichung im Wortlaut.
Code reference: server/src/write-tools.ts:112
Code reference: server/src/write-tools.ts:116
Code reference: Contracts/validator/src/tracker.ts:122

**Adversary:** (2) Drei Tests wurden in GREEN geändert. Ging Aussagekraft verloren?
**Implementierer:** (a) `withImpulse` in `karte-s6.test.ts`: `clean(...)` wirkt nun auf jede Überschreibung, entfernt nur `undefined`-Schlüssel; die Ablehnung mit gesetztem `question` bleibt erhalten (Test `question-Feld bei kind question wird abgelehnt` grün). Keine Abschwächung. (b) Zuordnungstabelle in `ClaudeChallengeAnnahmeTests`: eine Zeile für `challenge-question-with-question-field.json` erwartet `APP_CANNOT_READ`; der Test würde bei falscher Erwartung rot, also stärker als vorher (vorher fehlte die Datei in der Tabelle). (c) UI `testKeineVorlageCheckInUndKeinBearbeitenBlatt`: Suche jetzt per Label `Check-in` über alle Elemente in vier Wischschritten und Anker `Doomscrolling`; strenger als der Kennungsvergleich. (d) UI `testGeloeschteKarteHatKeineAntwortImTagesblatt`: der Wartepunkt „Tagesblatt offen“ entfiel, weil CalendarView ohne Einträge kein Tagesblatt öffnet. Dadurch beweist dieser UI-Test allein nichts mehr (die Abwesenheit ist ohne offenes Blatt trivial). Der Nachweis „Antwort ist weg“ liegt jetzt im Unit `testDeleteCardTrackerRemovesTrackerAndLogs`, das Gegenstück „Antwort steht vorher im Blatt“ in `testTagesblattZeigtNVonFuenfUndNotiz`. Leichte Abschwächung, siehe F003.
Code reference: Meditationstimer iOS/Models/ClaudeDelivery.swift:292
Code reference: Meditationstimer iOS/Tracker/ChallengeTodayCard.swift:256

### Runde 2
**Adversary:** (3) Server und App sollen dieselbe Menge an Lieferungen annehmen. Der Prüfer lässt `type: saboteur` mit `answer` zu. Liest die App das?
**Implementierer:** Probe mit dem Prüfer: `saboteur` mit `answer {type: note}` ergibt `valid true`, `saboteur` mit `scale` ebenfalls. In der App leitet `readTracker` den Modus aus der Antwort ab (`note` ergibt `.yesNo`) und prüft ihn gegen `trackerModes[type]`; für `.saboteur` stehen dort nur `.awareness`, `.avoidance`, `.levels`. Also wirft die App bei Saboteur plus Notiz `APP_CANNOT_READ` („Typ oder Modus der Gewohnheit ist nicht lesbar.“), obwohl der Dienst die Lieferung angenommen und abgelegt hat. Widerlegt, siehe F001.
Code reference: Meditationstimer iOS/Models/ClaudeDelivery.swift:262
Code reference: Contracts/validator/src/tracker.ts:131

**Adversary:** (4) Wechsel der Antwortart und Rückzug: stimmen Meldung und Folgezustand?
**Implementierer:** Gateway wirft `AnswerTypeChanged`, `perform` liefert `false`, `ClaudeStore` meldet `TRACKER_SAVE_FAILED` mit dem Text „bitte später neu liefern“. Nichts wird halb angenommen (Rollback, Test Z. 779 grün), aber der Text ist für diesen Fall falsch: ein späterer Versuch scheitert erneut (F002). Rückzug setzt `claudeOriginData = nil`: die Karte verschwindet (Test Z. 797), der Tracker bleibt aber als gewöhnlicher Stufen-Tracker mit Stufen 1 bis 5 in der Liste (F004).
Code reference: Meditationstimer iOS/Models/ClaudeTrackerGateway.swift:63
Code reference: Meditationstimer iOS/Models/ClaudeApply.swift:337
Code reference: Meditationstimer iOS/Models/ClaudeStore.swift:177

**Adversary:** (5) Tagesblatt, Mitternacht und `dayStartHour`.
**Implementierer:** Karte (`isDate(.., inSameDayAs:)`) und Tagesblatt (`.timestamp`) rechnen beide nach Kalendertag, solange `dayAssignmentRaw == nil`. Der Prüfer verbietet `dayStartHour` mit `answer` (MODE_KEYS), die App liest die Karte jedoch ohne diese Sperre und würde bei einer handgebauten Datei `cutoffHour:N` setzen (Karte und Tagesblatt wichen dann ab). Über den Dienst nicht erreichbar, nur über `uitest-claude-apply` oder eine Datei ohne Dienst (F006, gering). Tagesblatt-Zeile: `TrackerDayEntries` formatiert „n von 5“ und Notiz in Anführungszeichen nur für Skala-Karten, Stimmung/NoAlc unverändert (Unit `testMoodDisplayUnchanged` grün).
Code reference: Services/TrackerDayEntries.swift:101
Code reference: Meditationstimer iOS/Tabs/TrackerTab.swift:124
Code reference: server/src/forms.ts:84
Code reference: server/src/mcp.ts:178
Code reference: Meditationstimer iOS/Tracker/ChallengeTodayCard.swift:235
Code reference: Contracts/validator/src/messages.ts:145

### Runde 3
**Adversary:** (6) Nachprüfung F001: Gibt es weitere Typ/Antwort-Kombinationen, die der Prüfer annimmt und die App nicht liest? Probe mit `validateDelivery` über type (good, saboteur, fehlt, unbekannt) mal answer (scale, scale note false, scale min 1 max 5, note, check) mal fulfilled (ohne, entered).
**Implementierer:** Ergebnis: genau 14 Kombinationen sind gültig: good mit scale (3 Formen) und note, saboteur nur mit scale (3 Formen), je mit und ohne fulfilled. saboteur+note ergibt `VALUE_NOT_ALLOWED` bei `/items/0/answer/type`; fehlender oder unbekannter Typ und `check` sind abgelehnt. App: scale ergibt `.levels`, note ergibt `.yesNo`; `trackerModes` erlaubt good alle drei, saboteur `.levels`, also liest die App alle 14 gültigen Kombinationen. Gateway erzeugt für saboteur+scale fünf Stufen mit `.success`, kein Typ-Bezug. Über den Dienst: Serverlauf 813 von 813 grün (`adv-server3.txt`), Validator 688 von 688 grün (`adv-validator2.txt`). F001 ist behoben, keine weitere Lücke gefunden.
Code reference: Contracts/validator/src/tracker.ts:130
Code reference: Contracts/validator/src/messages.ts:145
Code reference: Meditationstimer iOS/Models/ClaudeDelivery.swift:262
Code reference: Meditationstimer iOS/Models/ClaudeTrackerGateway.swift:72
Code reference: server/src/write-tools.ts:127

### Runde 4 (Rebase auf main a821915, S2 Atem-Abschnitte)
**Adversary:** (7) Überschneiden sich S2- und S6-Logik nach der Konfliktauflösung (Leser, Formatfassung, Meldungen, Fehlercodes)?
**Implementierer:** Keine Konfliktmarker in den Quellen. `V2_FIELDS` ist die Vereinigung (parts, reps, bothSides, sections, display, answer, fulfilled); die Schlüssel von S2 (`sections`, `display`) kommen in Trackern und Impulsen nicht vor, die Regel für Impuls mit `kind` (`moment` und `kind`) trifft keine Atemübung. In `messages.ts` stehen S2-Meldungen (`sectionsCount`, `sectionsAndFlat`, `sectionsRolledOut`, `displayCircle`) neben `scaleBound` und `answerLater`, ohne doppelten Namen (Typprüfung im Validatorlauf grün). In `ClaudeDelivery.swift` liest S2 die Atemübung (`sections`, `display`), S6 nur den Tracker (`readCard`); die Leser sind getrennt, `ClaudeBreath` und `ClaudeTracker` teilen kein Feld. `ClaudeApply.swift`: S6 ändert nur `ClaudeOrigin.card` und `applyTracker`, S2 den Atempfad. Läufe nach dem Rebase: Unit 926 Tests, 0 Fehler (`adv-rebase-unit.txt`); `KarteFrageSkalaUITests` 14 von 14 passed (`adv-rebase-ui.txt`); Validator 747/0; Server 839 von 840, einziger roter Test wieder `migrate.test.ts` AC-3 (F005, im Lauf davor grün, also unbeständig und ohne S6-Bezug); `test-vertrag.sh` AC-1 bis AC-5, AC-7, AC-8 ok, AC-6/AC-10 rot nur wegen des noch nicht bereinigten RED-Commits (`server/test/vertrag.test.ts`, Arbeitsstand gleich main).
Code reference: server/src/write-tools.ts:112
Code reference: Contracts/validator/src/messages.ts:165
Code reference: Meditationstimer iOS/Models/ClaudeDelivery.swift:316
Code reference: Meditationstimer iOS/Models/ClaudeDelivery.swift:229
Code reference: Meditationstimer iOS/Models/ClaudeApply.swift:342

Befund Kind-Question-Regel (Probe mit `validateDelivery`): `kind question` mit Feld `question` ergibt `FIELD_UNKNOWN` bei `.../impulses/0/question`; `kind question` ohne `question` ist gültig; `kind impulse` mit `question` bleibt gültig (Bestand); `kind foo` ergibt `VALUE_NOT_ALLOWED` bei `.../kind`, `kind null` `FIELD_TYPE`; `text` mit 301 Zeichen `TEXT_TOO_LONG`. Die Regel ist korrekt und nach dem Rebase unverändert.
Code reference: Contracts/validator/src/challenge.ts:37
Code reference: Contracts/validator/src/challenge.ts:29

## Herkunft der Vorbedingungen

Automatische Sammlung (`precondition_origins.py --lang swift`) nicht möglich: `config.yaml` hat kein Profil `swift` („Verfügbare Profile: keines“). Manuell geprüft, woher die Zustände der Karten-Tests stammen:

| Vorbedingung | Herkunft im Test | Bedingung davor | Test für diesen Weg |
|---|---|---|---|
| `tracker.claudeOrigin.card` gesetzt | `CardTestSupport.applyExample` ruft den echten Weg `ClaudeStore.apply` mit `ClaudeTrackerGateway` (LeanHealthTimerTests/CardTestSupport.swift:42) | Beispieldatei gültig, Fassung gelesen | `testSchlafCheckBeispieldateiWirdZuKartenTracker`, alle Writer-Tests |
| `levels` 1 bis 5 beim Skala-Tracker | `makeTracker` im Gateway, nicht von Hand | `answer.type == scale` | dieselben Tests |
| Antwort des Tages (Log) | `CardAnswerWriter.answer` mit `now`, nicht von Hand eingefügt | Wert 1 bis 5 | `testAnswerWritesLevelAndNormalizedNote` |
| Tagesblatt-Zeile | echter Weg: Karte antworten, dann Kalender (UI `testTagesblattZeigtNVonFuenfUndNotiz`) | Log am Kalendertag | UI-Test |
| `dayAssignmentRaw == nil` | Standard von `Tracker`, nur ungleich nil bei `dayStartHour` in Lieferung | Prüfer verbietet `dayStartHour` mit `answer` | kein Test für die handgebaute Datei mit `dayStartHour` und `answer` (F006) |

Der Ausgangszustand der UI-Tests stammt aus `uitest-claude-apply` mit den Beispieldateien, nicht aus hand gesetzten Vermerken; die Kette „Lieferung, Annahme, Karte, Antwort, Kalender“ schließt in `testSchlafCheckErscheintAlsKarteUnterHeute`, `testAntwortUeberstehtNeustart` und `testTagesblattZeigtNVonFuenfUndNotiz`.

## Befunde (Structured Findings)

```json
[
  {
    "id": "F001",
    "status": "behoben (Runde 3)",
    "severity": "MEDIUM",
    "category": "edge_case",
    "description": "Der Prüfer (und damit der Dienst) nimmt einen Tracker vom Typ saboteur mit answer note an. Die App liest ihn nicht: readTracker bildet note auf yesNo ab, trackerModes[saboteur] kennt yesNo nicht, ergibt APP_CANNOT_READ. Die Lieferung ist beim Dienst abgelegt, in der App nie sichtbar.",
    "evidence": "Contracts/validator/src/tracker.ts:122-131 (kein Typ-Check bei answer); Meditationstimer iOS/Models/ClaudeDelivery.swift:253-262; Probe mit validateDelivery: saboteur+note valid=true",
    "remediation": "Im Prüfer bei answer den Typ saboteur ablehnen (oder nur good zulassen) mit Feldpfad /items/0/type und Ausweg, oder in der App bei Karten den Typ nicht gegen trackerModes prüfen. Dazu je ein Test."
  },
  {
    "id": "F002",
    "severity": "LOW",
    "category": "anti_pattern",
    "description": "Wechsel der Antwortart bei gleicher itemId meldet TRACKER_SAVE_FAILED mit 'bitte später neu liefern'. Ein erneuter Versuch scheitert immer; Claude bekommt einen irreführenden Ausweg.",
    "evidence": "Meditationstimer iOS/Models/ClaudeTrackerGateway.swift:63 wirft AnswerTypeChanged; Meditationstimer iOS/Models/ClaudeStore.swift:152-153,177",
    "remediation": "Eigenen Ablehnungscode mit Text 'Antwortart lässt sich nicht ändern; neue itemId verwenden' (Spec Entscheidung 12 verlangt nur Ablehnen)."
  },
  {
    "id": "F003",
    "severity": "LOW",
    "category": "anti_pattern",
    "description": "UI-Test testGeloeschteKarteHatKeineAntwortImTagesblatt wartet nicht mehr auf ein offenes Tagesblatt und beweist die Abwesenheit daher auch dann, wenn das Blatt nie öffnet. Der Nachweis ruht auf dem Unit-Test testDeleteCardTrackerRemovesTrackerAndLogs.",
    "evidence": "LeanHealthTimerUITests/KarteFrageSkalaUITests.swift:438-445 (Diff: Wartepunkt entfernt)",
    "remediation": "Im Test vor dem Löschen belegen, dass das Tagesblatt mit der Antwort öffnet (testTagesblattZeigtNVonFuenfUndNotiz tut das), oder nach dem Löschen eine zweite Antwort auf einem anderen Tracker geben, damit ein Blatt öffnet."
  },
  {
    "id": "F004",
    "severity": "LOW",
    "category": "spec_violation",
    "description": "Spec Risiken (Altfehler im Bearbeiten-Blatt) behauptet, nach dem Entfernen gebe es keinen Rest-Tracker. Beim Rückzug durch Claude (release) bleibt der Tracker als gewöhnlicher Stufen-Tracker (ids 1 bis 5) in der Liste; saveLevelsToTracker im Bearbeiten-Blatt nummeriert 0-basiert neu und könnte alte Antworten umdeuten.",
    "evidence": "Meditationstimer iOS/Models/ClaudeTrackerGateway.swift:57-58 (release setzt nur claudeOriginData = nil); Meditationstimer iOS/Tracker/TrackerEditorSheet.swift:539-551",
    "remediation": "Spec-Satz korrigieren; Altfehler als eigenes Ticket, nicht in S6 beheben."
  },
  {
    "id": "F005",
    "severity": "LOW",
    "category": "regression",
    "description": "server/test/migrate.test.ts 'AC-3: after a failed run the lock is free ...' schlägt in beiden Läufen fehl (812 von 813 grün). Datei und Migrationscode sind im Diff nicht berührt; wahrscheinlich Umgebung (lockIsFree verbindet mit eigenem Client). Auf main nicht gegengeprüft.",
    "evidence": "DOCS/artifacts/feat-173-checkin/adv-server.txt Zeile 710, adv-server2.txt Zeile 710; server/test/migrate.test.ts:217",
    "remediation": "Auf main gegenprüfen; falls dort grün, S6-Bezug suchen, sonst als Umfeldfehler getrennt beheben."
  },
  {
    "id": "F006",
    "severity": "LOW",
    "category": "edge_case",
    "description": "Die App liest bei answer die Felder mode, levels, dailyGoal, joker als verboten, dayStartHour aber nicht (Prüfer verbietet es). Eine Datei ohne Dienst mit answer plus dayStartHour setzt cutoffHour, dann weichen Karte (Kalendertag) und Tagesblatt (cutoffHour) ab.",
    "evidence": "Meditationstimer iOS/Models/ClaudeDelivery.swift:299-301 (Liste ohne dayStartHour); Meditationstimer iOS/Models/ClaudeTrackerGateway.swift:84; Contracts/validator/src/tracker.ts:14",
    "remediation": "dayStartHour in die App-Sperrliste von readCard aufnehmen (eine Zeichenfolge)."
  }
]
```

Hinweis zum Umfang: Der Arbeitsstand ist nicht committet; `server/test/vertrag-s6.test.ts` ist unversioniert und muss mit in den Commit, sonst fehlt der Beleg `deliverableToday` für die drei Beispiele. `Scripts/test-vertrag.sh` AC-6 und AC-10 sind erst nach dem Commit grün zu erwarten.

## Verdict

**VERIFIED**

Nachtrag Runde 4: Nach dem Rebase auf main a821915 (S2) sind die Konfliktauflösungen in `messages.ts` und `write-tools.ts` und die selbsttätige Zusammenführung in `ClaudeApply`/`ClaudeDelivery` ohne Überschneidung; Unit 926/0, UI 14/14, Validator 747/0 bestätigen. Nachtrag Runde 3: F001 behoben und nachgeprüft (Validator 688/0, Server 813/0, alle 14 gültigen Typ/Antwort-Kombinationen von der App lesbar). Begründung: AC-1 bis AC-9 sind mit eigenen Läufen belegt (Unit 919 grün, `KarteFrageSkalaUITests` 14 von 14, Bestands-UI 22 von 22, Validator 686 grün, Server-Karte-Tests grün, Watch- und Widget-Build ok, App-Code 239 von 250 Zeilen, geschützte Dateien ohne Diff). Kein Befund verletzt ein Acceptance Criterion. F001 (MEDIUM, Saboteur mit Notiz: Dienst nimmt an, App liest nicht) ist ein echter Randfall und sollte vor der Übergabe mit einer Prüferregel samt Test geschlossen werden; F002 bis F006 sind gering. Vorbehalte: der Serverlauf hat einen unabhängigen roten Test (F005), `Scripts/test-vertrag.sh` AC-6/AC-10 hängt am noch fehlenden Commit, ein Screenshot der Karte wurde nicht erstellt (Beleg über UI-Tests).

## Geprüfte Dateien

- sha256:2c3dc749312571828445728675499f3de394edb531589669a4c6f66ff021a54b  Contracts/validator/src/challenge.ts
- sha256:4a7ff0b4d89973e4c90ba3dc8c6724f88f52e84e4be57fc926e23cf151d8d079  Contracts/validator/src/messages.ts
- sha256:3ad633dace011bd0341894b7c4d25ad365b5270ec6848bc4aadf157a5c3a296e  Contracts/validator/src/tracker.ts
- sha256:d4eee00bfe187461098b435d1619c719395f0f870e125cb958b5beacdc8e9282  Meditationstimer iOS/Models/ClaudeApply.swift
- sha256:90f7eb6c750615a14cd739f8ca81beca06e76a117f5e5fbc12c16d797dd969da  Meditationstimer iOS/Models/ClaudeDelivery.swift
- sha256:5c67610f20bdfb999a299ef047b23d37b9dc0acd1403abf29ae481b08e69a608  Meditationstimer iOS/Models/ClaudeStore.swift
- sha256:b6e1131cb2aa470be21a76161e0a62bd2d5280f35d3c20d253b44e0c820c50bd  Meditationstimer iOS/Models/ClaudeTrackerGateway.swift
- sha256:92c2b533456bedeea5815c929a121e8463d70e91c036a37838a8456347dfd5e2  Meditationstimer iOS/Tabs/TrackerTab.swift
- sha256:115e10ae607c4669da81ccf8cb1666fe0a7df3565376d4536d922df5cd92a178  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
- sha256:5ff2505d410ff097f4514723db3c47765d5aa9322abb1ddaaffa243c1640c58c  Services/TrackerDayEntries.swift
- sha256:d709bfd866023d6b3a28d707de97ff5557d84730f89ca4031ae95c5a2eb41c4f  server/src/forms.ts
- sha256:18d4c99d36d863d4df1f42733f5745f1b4f9290b19af4d1b70ce20f73214c167  server/src/mcp.ts
- sha256:be3ae88feff83cff0c527e6cf243d335d18204200bd0f1a471585e98f7b385cd  server/src/write-tools.ts

## Prüfbasis

- base: a82191512e8f49311971925eae3d9656c9580169
- blob:caaafe9fd215e1cb13230480cf786fe00069e6e9  Contracts/validator/src/challenge.ts
- blob:d1ab24d3a78694bb3ffeb4b052797195e3c009c6  Contracts/validator/src/messages.ts
- blob:526dc262760a786405a018e0cfdc02c07f68d824  Contracts/validator/src/tracker.ts
- blob:52a4e27db608105b821c20ceec4dce1e77199db9  Meditationstimer iOS/Models/ClaudeApply.swift
- blob:931e736a52106c1c941ec3bf2dd5557236b8d560  Meditationstimer iOS/Models/ClaudeDelivery.swift
- blob:640547c302a0e626936c7cf5b67280c6d64d5989  Meditationstimer iOS/Models/ClaudeStore.swift
- blob:6c1010aed6cb500f139fbf24d6af4ab6e0feab39  Meditationstimer iOS/Models/ClaudeTrackerGateway.swift
- blob:e065490301c87c6b859b4db9b42bec117ad42172  Meditationstimer iOS/Tabs/TrackerTab.swift
- blob:6af706ab7a649f8af6b4ff1c471425ba1e431177  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
- blob:ed06696e5ffbdb837273e49d188997d920dd56ff  Services/TrackerDayEntries.swift
- blob:8c129111f1df6546b50ab0f4d5167901008945fc  server/src/forms.ts
- blob:84faa30dca36456d3815629bc505dffacfab9867  server/src/mcp.ts
- blob:9a0afdb8b8bf0838ac168e61d0ab4eb2f824ac77  server/src/write-tools.ts
- fp:08496cc79aafa4d5c2e70b02ff51eda24e4fc3c6c85e8c90012133e67d62220a  Contracts/validator/src/challenge.ts
- fp:c07a01b3c9b577ffb78493aaf742126ee12fbedb18ca8970ddefb837dd879425  Contracts/validator/src/messages.ts
- fp:b0bebee6b4822291cef2ead46b28d8568ec0b040ab961143c7e9b90459675dc0  Contracts/validator/src/tracker.ts
- fp:1284df843eb62da53c97636dcc50480c7d88487c7ea1a14358f8e382d5b8a1ca  Meditationstimer iOS/Models/ClaudeApply.swift
- fp:b7d49274c0a0b33b72eec457f4a49b79b7ce8e74d516bc437e95fdb35812214b  Meditationstimer iOS/Models/ClaudeDelivery.swift
- fp:e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855  Meditationstimer iOS/Models/ClaudeStore.swift
- fp:15797596333cb273f00c708bcee16acc661933f4f91220e9ebbec566e33e8ce7  Meditationstimer iOS/Models/ClaudeTrackerGateway.swift
- fp:2589f22f2fb63e42f838ade11daf91481849afc164b224083a26c6985735cc75  Meditationstimer iOS/Tabs/TrackerTab.swift
- fp:8cc6c93ec51560f8e655f233f2c6e4834dd86a4f952e2926cfa0ea8e429388fc  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
- fp:26f1cdbf1a2528a624f9e4e7df7f580074061685b9527c92f57e7c57fce98486  Services/TrackerDayEntries.swift
- fp:6bdc73f8a3fbe3ae5fee218d0867d8247a1471a42bbc64a4ab922e7089ebd3a8  server/src/forms.ts
- fp:3b274caa54c69bac756af504b39e9d29009e187bd3acc205297e89348e4ef98d  server/src/mcp.ts
- fp:a968000266950003f6b2658a1aa1c9d87d7f9fd21eb7c3a85543169b8a7cebf1  server/src/write-tools.ts
