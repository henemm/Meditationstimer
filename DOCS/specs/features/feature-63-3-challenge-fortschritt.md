---
entity_id: feature-63-3-challenge-fortschritt
type: feature
created: 2026-12-01
updated: 2026-12-01
status: draft
workflow: feat-63-3-challenge-fortschritt
issue: 63
epic: 44
round: 63-3
parent: openspec/specs/integrations/claude-challenge.md
risk: low-medium
affected_files:
  - Services/ChallengeProgress.swift
  - Meditationstimer.xcodeproj/project.pbxproj
  - Meditationstimer iOS/Tabs/TrackerTab.swift
  - Meditationstimer iOS/SmartRemindersView.swift
  - Services/HabitStrip.swift
---

# Fortschritt der Impuls-Challenge berechnen und Einträge schreiben (#63, Runde 63-3 von 7)

## Approval

- [ ] Approved

Freigabe dieser Spec durch den PO.

## Purpose

Die App rechnet aus dem angenommenen Rahmen einer Challenge (63-2) und Hennings Einträgen den Fortschritt aus (Tag X von N, Impuls des Tages, Status je Tag, letzter Tag) und kann den Impuls eines Tages abschließen: Das legt einen Eintrag mit optionaler Notiz in einem verknüpften Tracker an, der beim ersten Abschließen entsteht. Tracker von Challenges bleiben aus der Tracker-Liste, der Gewohnheiten-Leiste und der Tracker-Auswahl der Erinnerungen heraus.

Was Henning merkt: nichts. Diese Runde ist reine Grundlage; die Heute-Karte (63-4) benutzt sie. Seine eigenen Tracker bleiben unverändert sichtbar.

## Source

- Kontext und Analyse dieser Runde (Variante B entschieden): `DOCS/context/feat-63-3-challenge-fortschritt.md`
- Gesamtplan, Datenentscheidung B, Rundentabelle: `DOCS/context/feat-63-impuls-challenge.md`
- Fachliche Regeln (Tagesstatus, `extendedBy`, letzter Tag, `day` vor Start = 0): `openspec/specs/integrations/claude-challenge.md` Abschnitt 3 und 4
- Format-Vorbilder: `DOCS/specs/features/feature-63-1-tracker-datenbank-versionieren.md`, `DOCS/specs/features/feature-63-2-challenge-annahme.md`

## Abgrenzung

### Nicht im Scope

- **Heute-Karte und jede sichtbare Oberfläche:** 63-4.
- **Persistenz der Entscheidungen** (`extendedBy`, nachgeholte Tage): 63-5. In 63-3 ist `Decisions` Eingabe des Rechenkerns und wird von nichts gespeichert oder gelesen.
- **Kalender-Leiste mit Punktreihe, Antworten in der Tagesansicht:** 63-6.
- **Abschrift an Claude (`progress`):** 63-7.
- **Tracker deaktivieren bei Rücknahme:** bewusst nicht. Challenge-Tracker sind durch den Filter ohnehin unsichtbar; es wird nichts gelöscht und nichts umgeschaltet (der Hinweis „isActive = false bei Rücknahme“ aus der Spec 63-2 ist damit ersetzt, Tech-Lead-Festlegung).
- Stufenpläne und Ziel-Stufen: #65.

### Unverändert

Kein Schemawechsel (`Tracker.challengeItemId` besteht seit 63-1), keine neuen `@AppStorage`- oder UserDefaults-Schlüssel, keine Änderung an `Info.plist`, `Localizable.xcstrings` oder Audio, keine Permission. `TrackerModels.swift`, `TrackerSchema.swift`, `TrackerManager.swift` und alle Claude-Modelle bleiben ohne Diff.

## Architektur-Entscheidung (ADR)

**ADR-Nr.:** keine; Variante B (Rahmen in UserDefaults, Fortschritt aus Einträgen berechnet) steht in `DOCS/context/feat-63-impuls-challenge.md`.

Festgelegt (Tech Lead):

1. **Fortschritt wird berechnet, nicht gespeichert.** Einzige Wahrheit sind Rahmen und Einträge. (Verworfen: Status je Tag als JSON neben dem Rahmen, zweite Wahrheit, würde Entscheidung B kippen.)
2. **Rechenkern rein** (`ChallengeProgress`, nur Foundation, ohne SwiftData): Eingaben sind Startdatum (String `JJJJ-MM-TT`, als lokaler Kalendertag geparst), `days`, Impulse, `Decisions { extendedBy: Int, madeUp: Set<Date> }` (Kalendertage, 63-3 immer leer/0), Menge der Kalendertage mit Eintrag, heute, `Calendar`. Ausgaben:
   - `totalDays = days + extendedBy`; `lastDay = start + totalDays − 1`.
   - `day`: 0 vor Start, sonst `min(Tage seit Start + 1, totalDays)`.
   - `isFinished`: heute > `lastDay`.
   - `impulseToday`: nur wenn 1 ≤ `day` ≤ `days` und heute ≤ `lastDay`, mit Bounds-Check auf die Impulsliste; sonst nil (vor Start, nach Ende, Verlängerungstage).
   - Tagesliste von Start bis `min(heute, lastDay)` mit Status `done` (Eintrag), `made_up` (Eintrag und in `madeUp`), `skipped` (vergangen, ohne Eintrag), `open` (heute, ohne Eintrag).
   - Einträge außerhalb [Start, `lastDay`] zählen nicht (bleiben gespeichert); `madeUp`-Tage außerhalb des Bereichs werden ignoriert; ein `madeUp`-Tag ohne Eintrag bleibt `skipped`/`open`.
3. **Schreib-Brücke** (`ModelContext`): `TrackerLog` wird **direkt** angelegt, nicht über `TrackerManager.logEntry`. Gründe: `logEntry` ruft immer den Erinnerungs-Abbruch-Singleton auf, HealthKit ist unnötig, und „ein Eintrag je Tag“ braucht eine eigene Suche.
4. **Filter statt Ausblenden per `isActive`.** (Verworfen: `isActive = false` für Challenge-Tracker; die Einträge verschwänden aus allen Abfragen auf `isActive`, und die Rücknahme verlöre ihr Unterscheidungsmerkmal.)

Mittag-Zeitstempel (12:00 des Kalendertags) wegen `cutoffHour`-Doppelverschiebung (Bug 37): `dayAssignmentRaw == nil` des Trackers ergibt `.timestamp`, der Tag bleibt der Kalendertag.

## Dependencies

| Abhängigkeit | Art | Hinweis |
|---|---|---|
| `ClaudeStoredChallenge`, `ClaudeStore.loadChallenges` (63-2) | Bestand | nur lesen; `ChallengeProgress` nimmt Werte, keine Claude-Typen aus dem iOS-Ordner, damit die Datei in `Services/` bleibt |
| `Tracker.challengeItemId` (63-1, Schema V2) | Bestand | lesen und beim Anlegen setzen |
| `TrackerLog`, `Tracker` (`TrackerModels.swift`) | Bestand | Eintrag anlegen |
| `HabitStrip.filter` (#50) | Bestand | zusätzlicher Filter |
| 63-4, 63-5, 63-7 | Dependents | 63-4 nutzt Kern und Brücke; 63-5 liefert `Decisions`; 63-7 die Abschrift |

## Scope

App-Code, Grenze ±250 Zeilen, genau 5 Dateien (Grenze erreicht, keine sechste anfassen); Tests zählen nicht. Erwartet ca. 145 Zeilen, keine Funktion über 50 Zeilen.

| Datei | Änderung | Inhalt | ca. Zeilen |
|---|---|---|---|
| `Services/ChallengeProgress.swift` | neu | Rechenkern, `Decisions`, Notiz-Normalisierung, Schreib-Brücke (mit Speicher-Naht `save: (ModelContext) throws -> Void`, Standard `{ try $0.save() }`, wie `ClaudeTrackerGateway`), gemeinsames Predicate `ChallengeTrackerFilter.visible: Predicate<Tracker>` (`isActive && challengeItemId == nil`) | 135 |
| `Meditationstimer.xcodeproj/project.pbxproj` | ändern | neue Datei ins iOS-Target (explizite Dateiverweise) | 4 |
| `Meditationstimer iOS/Tabs/TrackerTab.swift` | ändern | `@Query(filter: ChallengeTrackerFilter.visible, sort: …)` statt Inline-Predicate | 2 |
| `Meditationstimer iOS/SmartRemindersView.swift` | ändern | `@Query(filter: ChallengeTrackerFilter.visible, sort: …)` in der Tracker-Auswahl (um Zeile 403) | 2 |
| `Services/HabitStrip.swift` | ändern | zusätzlicher Filter `challengeItemId == nil` | 3 |

Rückfall bei Überschreitung: Schreib-Brücke erst in 63-4.

Tests (nicht im Budget), neu in `LeanHealthTimerTests/`: `ChallengeProgressTests.swift` (Kern), `ChallengeProgressWriteTests.swift` (Brücke mit In-Memory-Container und ein Disk-Store-Test), `ChallengeTrackerFilterTests.swift` (Filter).

## Expected Behavior

- Input: Rahmen der Challenge, Einträge des verknüpften Trackers, heute; zum Schreiben zusätzlich `ModelContext`, `itemId`, Titel, Symbol, Tag, Notiz.
- Output: Fortschrittswerte wie oben (Kern); Schreiben liefert `true` bei Erfolg, sonst `false` ohne Änderung.
- Side effects: beim ersten Schreiben entsteht ein Tracker (Name = Titel, Symbol aus dem Rahmen, `.good`, Ja/Nein, `saveToHealthKit = false`, `showInCalendar = false`, `dayAssignmentRaw = nil`, `isActive = true`, `challengeItemId = itemId`); bei jedem Schreiben werden Name und Symbol aus dem Rahmen nachgezogen. Ein Eintrag je Tag: ein zweites Abschließen desselben Tags ersetzt nur die Notiz. Nichts wird gelöscht. Tracker-Liste, Leiste und Erinnerungs-Auswahl zeigen keine Challenge-Tracker.

## Acceptance Criteria

„Unit“ = `LeanHealthTimerTests`; Container sind In-Memory, außer wo AC-17 anderes sagt. Ein Testlauf zählt nur mit `Executed N tests` bzw. `Test case … passed` mit N ≥ 1. Beispielrahmen: Start 2026-11-14, `days` 7, `extendedBy` 0, Kalender `Europe/Berlin`, soweit nicht anders genannt.

**Rechenkern**

- **AC-1:** (Unit) **Vor Start.** Given heute = 2026-11-13, When berechnet, Then `day == 0`, `impulseToday == nil`, Tagesliste leer, `isFinished == false`, `lastDay == 2026-11-20`. Test: `testBeforeStartDayZeroNoImpulse`.
- **AC-2:** (Unit) **Erster Tag.** Given heute = 2026-11-14 ohne Eintrag, Then `day == 1`, `impulseToday` ist Impuls 1, Tagesliste = [14.11. `open`]. Test: `testFirstDayOpenWithImpulseOne`.
- **AC-3:** (Unit) **Mitten drin.** Given heute = 2026-11-17, Einträge am 14. und 16., Then `day == 4`, Liste 14. `done`, 15. `skipped`, 16. `done`, 17. `open`, `impulseToday` ist Impuls 4. Test: `testMiddleDayStatusList`.
- **AC-4:** (Unit) **Heute abgeschlossen.** Given heute = 2026-11-17 mit Eintrag am 17., Then 17. `done` (nicht `open`). Test: `testTodayWithEntryIsDone`.
- **AC-5:** (Unit) **Letzter Tag.** Given heute = 2026-11-20, Then `day == 7`, `impulseToday` ist Impuls 7, `isFinished == false`, Liste hat 7 Tage. Test: `testLastDayStillRunning`.
- **AC-6:** (Unit) **Nach Ende.** Given heute = 2026-11-21 (und später), Then `isFinished == true`, `impulseToday == nil`, `day == 7` (bei `extendedBy` 0), Liste endet am 20.11. (7 Tage, nie über `lastDay`). Test: `testAfterEndIsFinishedNoImpulse`.
- **AC-7:** (Unit) **Verlängerungstag ohne Impuls.** Given `extendedBy == 2` und heute = 2026-11-22, Then `totalDays == 9`, `lastDay == 2026-11-22`, `day == 9`, `impulseToday == nil`, `isFinished == false`; am 23.11. ist `isFinished == true`. Test: `testExtensionDayHasNoImpulse`.
- **AC-8:** (Unit) **Nachgeholter Tag.** Given Eintrag am 15. und `madeUp = {15.11.}`, heute = 2026-11-17, Then 15. `made_up`; ohne Eintrag bleibt ein `madeUp`-Tag `skipped`. Test: `testMadeUpDayNeedsEntry`.
- **AC-9:** (Unit) **`madeUp` außerhalb des Bereichs.** Given `madeUp` enthält 2026-11-10 (vor Start) und 2026-11-25 (nach `lastDay`), Then ändern sie weder Status noch Zählung. Test: `testMadeUpOutsideRangeIgnored`.
- **AC-10:** (Unit) **Einträge außerhalb zählen nicht.** Given Einträge am 12.11. (vor Start) und 22.11. (nach `lastDay`), Then erscheinen sie in keinem Tagesstatus und ändern `day`/`isFinished` nicht. Test: `testEntriesOutsideRangeDoNotCount`.
- **AC-11:** (Unit) **Kürzere Revision.** Given ein Rahmen, der von `days` 7 auf `days` 3 sinkt, mit Einträgen an den Tagen 1 bis 5, When berechnet mit heute = Tag 5, Then `lastDay` = Tag 3, `isFinished == true`, Einträge an Tag 4 und 5 zählen nicht, Einträge bleiben unverändert im Speicher. Test: `testShorterRevisionRecomputesFromCurrentFrame`.
- **AC-12:** (Unit) **Kalender, nicht UTC.** Given Start `2026-11-14` und der Kalender `Pacific/Auckland` sowie `America/Los_Angeles`, heute = jeweils 14.11. um 00:30 und 23:30 Ortszeit, Then `day == 1` und Liste = [14.11.]; ein ungültiges Startdatum (z. B. `2026-02-30`, `abc`, leerer Text `""`) liefert keinen Absturz, die Berechnung gibt `nil` zurück (Rückgabetyp optional). Test: `testStartDateIsLocalCalendarDay`.

**Schreib-Brücke**

- **AC-13:** (Unit) **Tracker wird beim ersten Schreiben angelegt.** Given kein Tracker mit `challengeItemId`, When Abschließen für heute (Notiz „Heute achtsam“), Then Ergebnis `true`, genau ein Tracker mit `challengeItemId == itemId`, Name = Titel, Symbol aus dem Rahmen, `.good`, Ja/Nein, `saveToHealthKit == false`, `showInCalendar == false`, `dayAssignmentRaw == nil`, `isActive == true`; genau ein `TrackerLog` mit der Notiz und Zeitstempel 12:00 des Tags. Test: `testFirstWriteCreatesTrackerAndLog`.
- **AC-14:** (Unit) **Tracker wird wiedergefunden, Name nachgezogen.** Given vorhandener Challenge-Tracker, When Abschließen für einen zweiten Tag mit geändertem Titel/Symbol im Rahmen, Then bleibt es bei einem Tracker, Name und Symbol sind aktualisiert, es gibt zwei Einträge. Ein eigener Tracker mit `challengeItemId == nil` und gleichem Namen wird nicht verwendet. Test: `testExistingTrackerReusedAndNameUpdated`.
- **AC-15:** (Unit) **Tagbereich.** Given Rahmen 14.–20.11. und `extendedBy` 0, Then wird Abschließen abgelehnt (Ergebnis `false`, kein Eintrag, kein neuer Tracker) für einen Zukunftstag, einen Tag vor Start und einen Tag nach `lastDay`; erlaubt sind heute und vergangene Tage im Bereich (nachträgliches Abschließen eines ausgelassenen Tags). Test: `testWriteRejectedOutsideRangeAndFuture`.
- **AC-16:** (Unit) **Zweites Abschließen am selben Tag.** Given ein Eintrag mit Notiz „A“ am Tag, When erneut mit Notiz „B“, Then bleibt es bei einem Eintrag, Notiz = „B“, Zeitstempel unverändert; mit leerer Notiz wird die Notiz zu nil. Test: `testSecondCompletionReplacesNoteOnly`.
- **AC-17:** (Unit) **Notiz-Normalisierung.** Given Notizen: `"  Text  "`, `"Zeile eins\nZeile zwei"`, `"a\r\nb"`, ein 350 Zeichen langer Text, `"   \n "`, `nil`, Then ergeben sich `"Text"`, `"Zeile eins Zeile zwei"`, `"a b"`, ein Text mit genau 300 Zeichen (gekürzt, Umlaute und Emoji nicht zerrissen), `nil`, `nil`. Test: `testNoteNormalization`.
- **AC-18:** (Unit) **Fehler beim Speichern.** Given die Brücke mit In-Memory-Container und der Speicher-Naht `save`, die einen Fehler wirft, When Abschließen, Then Ergebnis `false` und `rollback()` ist erfolgt: nach dem Fehler enthält der Kontext weder neuen Tracker noch neuen Eintrag. Test: `testSaveFailureRollsBackAndReturnsFalse`.
- **AC-19:** (Unit) **Brücke und Kern zusammen.** Given geschriebene Einträge über die Brücke (Tage 1, 3) und heute = Tag 3, When die Tage der Einträge des Challenge-Trackers an den Kern gehen, Then zeigt der Kern Tag 1 und 3 als `done`, Tag 2 als `skipped`. Test: `testBridgeEntriesFeedProgress`.
- **AC-20:** (Unit, echter Disk-Store) **Nachweis gegen den echten Speicher.** Given ein Container aus `TrackerStore.makeContainer` auf einer temporären Datei (Schema V2, mit Migrationsplan), When Abschließen, Container neu öffnen, Then sind Tracker mit `challengeItemId`, Eintrag und Notiz nach dem Neuöffnen vorhanden und die Predicates aus AC-21 liefern ihn nicht. Test: `testWriteSurvivesReopenOnDiskStore`.

**Filter**

- **AC-21:** (Unit) **Tracker-Liste und Erinnerungs-Auswahl.** Given ein Container mit einem eigenen aktiven Tracker, einem aktiven Challenge-Tracker und einem inaktiven eigenen Tracker, When `ChallengeTrackerFilter.visible` (dasselbe Predicate, das `TrackerTab` und `SmartRemindersView` in `@Query` verwenden) per `FetchDescriptor` läuft, Then enthalten beide nur den eigenen aktiven Tracker. Test: `testActiveNonChallengeTrackerPredicate`. Das Predicate liegt als gemeinsam nutzbarer Ausdruck vor, den die Tests und beide Views verwenden (kein abweichend nachgebauter Ausdruck im Test); die Views benutzen ihn wörtlich.
- **AC-22:** (Unit) **Gewohnheiten-Leiste.** Given Tracker mit `showInCalendar == true`, davon einer mit `challengeItemId != nil`, When `HabitStrip` filtert, Then fehlt der Challenge-Tracker, auch wenn `showInCalendar == true` gesetzt wäre; die übrigen bleiben in unveränderter Reihenfolge. Test: `testHabitStripExcludesChallengeTracker`.
- **AC-23:** (Unit) **Eigene Tracker bleiben sichtbar.** Given Standard-Tracker (`createDefaultTrackersIfNeeded`-Ergebnis) und eigene, von Claude gelieferte Tracker (#65, mit `claude`-Herkunft, `challengeItemId == nil`), Then bleibt jeder in Liste, Leiste (sofern `showInCalendar`) und Auswahl sichtbar; die Zahlen vor und nach dem Filter sind gleich. Test: `testOwnAndClaudeTrackersStayVisible`.

**Durchlauf, Umfang, Build**

- **AC-24:** (Durchlauf, „App benutzen“, durch Claude im Simulator) **Nachweis im echten Ablauf.** Given der Simulator `iPhone 17 Pro` (iOS 27.2) mit Stand dieser Runde, When (1) die App mit `enable-testing` und `uitest-claude-apply` und einer einstufigen Challenge (`Contracts/deliveries/valid/challenge-week.json`, mit `createdAt`/`startDate` auf den Tag des Durchlaufs umgeschrieben, damit kein `START_IN_PAST` greift; der JSON-Text wird über die Umgebungsvariable `UITEST_CLAUDE_DELIVERY` übergeben, wie in 63-2, eindeutige `itemId` und `deliveryId`, Lieferung wie in 63-2) startet und der Tracker-Tab geöffnet wird, Then läuft die App ohne Absturz, `claudeChallenges` enthält den Rahmen (Konsole oder `defaults read`), und die Tracker-Liste zeigt die eigenen Gewohnheiten unverändert (Screenshot, Tracker-Zahl wie ohne Lieferung); (2) zusätzlich die Tracker-Auswahl im Erinnerungs-Editor geöffnet wird, Then zeigt sie dieselben eigenen Tracker.
  **Begründung des Weges:** Ein DEBUG-Weg zum Schreiben bräuchte eine sechste Datei (Startargument in `Meditationstimer_iOSApp.swift` oder einer Helferdatei) und liegt damit über der Grenze von 5 Dateien. Das Schreiben ist stattdessen durch AC-13 bis AC-20 gegen einen echten Disk-Store im Test belegt (AC-20 öffnet den Container neu wie ein App-Start), und der Simulator beweist die täglich genutzte Seite: der Filter auf der Tracker-Liste mit angenommener Challenge im Bestand. Ein UI-Test für das Schreiben entfällt, weil es keine Bedienfläche gibt (erst 63-4).
- **AC-25:** (Unit, Bestandstests) **Gesamtsuite grün.** Given die vollständige Unit-Suite, Then ist sie grün (`Executed N tests`, N ≥ 1, 0 Fehler), insbesondere `TrackerSchemaMigrationTests`, `HabitStripTests`, die Claude-Annahme-Tests und die Tracker-Tests; die vorhandenen UI-Tests der Tracker-Liste (`Scripts/run-uitests.sh Klasse/Methode`) bleiben grün, soweit sie die Liste berühren.
- **AC-26:** (Umfang und Build) **Diff.** Given der Diff, Then sind es genau die 5 App-Dateien dieser Spec, neue Testdateien, diese Spec und Workflow-Dokumente; App-Code höchstens 250 Zeilen (erwartet ca. 145), keine Funktion über 50 Zeilen; der Kernteil von `ChallengeProgress.swift` nutzt nur `Foundation`-Typen (SwiftData steht in der Datei nur für Brücke und Predicate); kein neuer Eintrag in `Localizable.xcstrings`, `Info.plist`, `@AppStorage` oder UserDefaults-Schlüsseln; iOS, Watch und Widget bauen. Nachweis: Dateiliste, `git diff --numstat origin/main...HEAD`, Builds.

## Test Plan

- Unit (neu): `ChallengeProgressTests` (AC-1 bis AC-12), `ChallengeProgressWriteTests` (AC-13 bis AC-20), `ChallengeTrackerFilterTests` (AC-21 bis AC-23)
- Durchlauf: AC-24 im Simulator
- Gesamtsuite und Umfang: AC-25, AC-26
- RED-Beleg: Die neuen Tests scheitern zuerst (Typen, Funktionen und Predicate fehlen; die Filter-Tests zeigen den Challenge-Tracker in Liste und Leiste).
- **Kein neuer UI-Test, mit Begründung:** Die Runde ändert nichts Sichtbares und bietet nichts zum Bedienen. Die Wirkung liegt in Kern, Brücke und Filter und ist durch Unit-Tests und den Simulator-Durchlauf AC-24 belegt. Sichtbare Tests beginnen mit 63-4.

## Risiken

- **`#Predicate` mit `== nil` auf optionalem String:** in SwiftData unterstützt; abgesichert durch AC-20 und AC-21 gegen echte Container.
- **Zeitzone und Mitternacht:** Tage nur über `Calendar` des Geräts, Startdatum als lokaler Kalendertag (AC-12); Zeitstempel 12:00 (Bug 37).
- **Neue Revision mit anderer Länge:** immer aus dem aktuellen Rahmen berechnet, Einträge bleiben (AC-11).
- **Filter auf der täglich benutzten Liste:** AC-21 bis AC-24 sichern, dass eigene und von Claude gelieferte Tracker sichtbar bleiben.
- **Sichtbarer Nebeneffekt, gewollt:** Ein Eintrag macht den Tag im Kalender aktiv und erscheint in der Tagesansicht (`TrackerDayEntries`), wie für 63-6 vorgesehen; tritt erst ein, wenn 63-4 das Abschließen anbietet.
- **Datei-Grenze:** 5 von 5 Dateien; eine sechste ist nicht erlaubt (Rückfall: Brücke nach 63-4).
- **Budget:** erwartet ca. 145 Zeilen App-Code; bei Überschreitung von 250 STOP.

## Definition of Done

- [ ] AC-1 bis AC-23 nachgewiesen, im Protokoll `Executed N tests` mit N ≥ 1 (kein Nulllauf).
- [ ] Vollständige Unit-Suite grün (AC-25).
- [ ] Durchlauf AC-24 im Simulator, Belege im Validierungsbericht.
- [ ] Build grün für iOS (Simulator `iPhone 17 Pro`, iOS 27.2), Watch und Widget.
- [ ] AC-26 erfüllt: Umfang, keine neuen Texte, Schlüssel oder Berechtigungen.
- [ ] Adversary-Prüfung: Verdict VERIFIED.
- [ ] Issue #63 mit Stand der Runde 63-3 aktualisiert (nächste Runde: 63-4 Heute-Karte).
- [ ] Änderungen am Gerät von Henning: keine, kein Start auf seinen Geräten.

## Changelog

- 2026-12-01: Initial spec created (Runde 63-3: Fortschritt berechnen, Eintrag schreiben, Challenge-Tracker aus Liste, Leiste und Erinnerungs-Auswahl filtern)
