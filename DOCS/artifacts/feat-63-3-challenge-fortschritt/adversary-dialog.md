# Adversary Dialog — feat-63-3-challenge-fortschritt
Spec: DOCS/specs/features/feature-63-3-challenge-fortschritt.md
Datum: 2026-12-01 10:01

## Checkliste
- [x] Input: Rahmen der Challenge, Einträge des verknüpften Trackers, heute; zum Schreiben zusätzlich `ModelContext`, `itemId`, Titel, Symbol, Tag, Notiz.
- [x] Output: Fortschrittswerte wie oben (Kern); Schreiben liefert `true` bei Erfolg, sonst `false` ohne Änderung.
- [x] Side effects: beim ersten Schreiben entsteht ein Tracker (Name = Titel, Symbol aus dem Rahmen, `.good`, Ja/Nein, `saveToHealthKit = false`, `showInCalendar = false`, `dayAssignmentRaw = nil`, `isActive = true`, `challengeItemId = itemId`); bei jedem Schreiben werden Name und Symbol aus dem Rahmen nachgezogen. Ein Eintrag je Tag: ein zweites Abschließen desselben Tags ersetzt nur die Notiz. Nichts wird gelöscht. Tracker-Liste, Leiste und Erinnerungs-Auswahl zeigen keine Challenge-Tracker.
- [x] **AC-1:** (Unit) **Vor Start.** Given heute = 2026-11-13, When berechnet, Then `day == 0`, `impulseToday == nil`, Tagesliste leer, `isFinished == false`, `lastDay == 2026-11-20`. Test: `testBeforeStartDayZeroNoImpulse`.
- [x] **AC-2:** (Unit) **Erster Tag.** Given heute = 2026-11-14 ohne Eintrag, Then `day == 1`, `impulseToday` ist Impuls 1, Tagesliste = [14.11. `open`]. Test: `testFirstDayOpenWithImpulseOne`.
- [x] **AC-3:** (Unit) **Mitten drin.** Given heute = 2026-11-17, Einträge am 14. und 16., Then `day == 4`, Liste 14. `done`, 15. `skipped`, 16. `done`, 17. `open`, `impulseToday` ist Impuls 4. Test: `testMiddleDayStatusList`.
- [x] **AC-4:** (Unit) **Heute abgeschlossen.** Given heute = 2026-11-17 mit Eintrag am 17., Then 17. `done` (nicht `open`). Test: `testTodayWithEntryIsDone`.
- [x] **AC-5:** (Unit) **Letzter Tag.** Given heute = 2026-11-20, Then `day == 7`, `impulseToday` ist Impuls 7, `isFinished == false`, Liste hat 7 Tage. Test: `testLastDayStillRunning`.
- [x] **AC-6:** (Unit) **Nach Ende.** Given heute = 2026-11-21 (und später), Then `isFinished == true`, `impulseToday == nil`, `day == 7` (bei `extendedBy` 0), Liste endet am 20.11. (7 Tage, nie über `lastDay`). Test: `testAfterEndIsFinishedNoImpulse`.
- [x] **AC-7:** (Unit) **Verlängerungstag ohne Impuls.** Given `extendedBy == 2` und heute = 2026-11-22, Then `totalDays == 9`, `lastDay == 2026-11-22`, `day == 9`, `impulseToday == nil`, `isFinished == false`; am 23.11. ist `isFinished == true`. Test: `testExtensionDayHasNoImpulse`.
- [x] **AC-8:** (Unit) **Nachgeholter Tag.** Given Eintrag am 15. und `madeUp = {15.11.}`, heute = 2026-11-17, Then 15. `made_up`; ohne Eintrag bleibt ein `madeUp`-Tag `skipped`. Test: `testMadeUpDayNeedsEntry`.
- [x] **AC-9:** (Unit) **`madeUp` außerhalb des Bereichs.** Given `madeUp` enthält 2026-11-10 (vor Start) und 2026-11-25 (nach `lastDay`), Then ändern sie weder Status noch Zählung. Test: `testMadeUpOutsideRangeIgnored`.
- [x] **AC-10:** (Unit) **Einträge außerhalb zählen nicht.** Given Einträge am 12.11. (vor Start) und 22.11. (nach `lastDay`), Then erscheinen sie in keinem Tagesstatus und ändern `day`/`isFinished` nicht. Test: `testEntriesOutsideRangeDoNotCount`.
- [x] **AC-11:** (Unit) **Kürzere Revision.** Given ein Rahmen, der von `days` 7 auf `days` 3 sinkt, mit Einträgen an den Tagen 1 bis 5, When berechnet mit heute = Tag 5, Then `lastDay` = Tag 3, `isFinished == true`, Einträge an Tag 4 und 5 zählen nicht, Einträge bleiben unverändert im Speicher. Test: `testShorterRevisionRecomputesFromCurrentFrame`.
- [x] **AC-12:** (Unit) **Kalender, nicht UTC.** Given Start `2026-11-14` und der Kalender `Pacific/Auckland` sowie `America/Los_Angeles`, heute = jeweils 14.11. um 00:30 und 23:30 Ortszeit, Then `day == 1` und Liste = [14.11.]; ein ungültiges Startdatum (z. B. `2026-02-30`, `abc`, leerer Text `""`) liefert keinen Absturz, die Berechnung gibt `nil` zurück (Rückgabetyp optional). Test: `testStartDateIsLocalCalendarDay`.
- [x] **AC-13:** (Unit) **Tracker wird beim ersten Schreiben angelegt.** Given kein Tracker mit `challengeItemId`, When Abschließen für heute (Notiz „Heute achtsam“), Then Ergebnis `true`, genau ein Tracker mit `challengeItemId == itemId`, Name = Titel, Symbol aus dem Rahmen, `.good`, Ja/Nein, `saveToHealthKit == false`, `showInCalendar == false`, `dayAssignmentRaw == nil`, `isActive == true`; genau ein `TrackerLog` mit der Notiz und Zeitstempel 12:00 des Tags. Test: `testFirstWriteCreatesTrackerAndLog`.
- [x] **AC-14:** (Unit) **Tracker wird wiedergefunden, Name nachgezogen.** Given vorhandener Challenge-Tracker, When Abschließen für einen zweiten Tag mit geändertem Titel/Symbol im Rahmen, Then bleibt es bei einem Tracker, Name und Symbol sind aktualisiert, es gibt zwei Einträge. Ein eigener Tracker mit `challengeItemId == nil` und gleichem Namen wird nicht verwendet. Test: `testExistingTrackerReusedAndNameUpdated`.
- [x] **AC-15:** (Unit) **Tagbereich.** Given Rahmen 14.–20.11. und `extendedBy` 0, Then wird Abschließen abgelehnt (Ergebnis `false`, kein Eintrag, kein neuer Tracker) für einen Zukunftstag, einen Tag vor Start und einen Tag nach `lastDay`; erlaubt sind heute und vergangene Tage im Bereich (nachträgliches Abschließen eines ausgelassenen Tags). Test: `testWriteRejectedOutsideRangeAndFuture`.
- [x] **AC-16:** (Unit) **Zweites Abschließen am selben Tag.** Given ein Eintrag mit Notiz „A“ am Tag, When erneut mit Notiz „B“, Then bleibt es bei einem Eintrag, Notiz = „B“, Zeitstempel unverändert; mit leerer Notiz wird die Notiz zu nil. Test: `testSecondCompletionReplacesNoteOnly`.
- [x] **AC-17:** (Unit) **Notiz-Normalisierung.** Given Notizen: `"  Text  "`, `"Zeile eins\nZeile zwei"`, `"a\r\nb"`, ein 350 Zeichen langer Text, `"   \n "`, `nil`, Then ergeben sich `"Text"`, `"Zeile eins Zeile zwei"`, `"a b"`, ein Text mit genau 300 Zeichen (gekürzt, Umlaute und Emoji nicht zerrissen), `nil`, `nil`. Test: `testNoteNormalization`.
- [x] **AC-18:** (Unit) **Fehler beim Speichern.** Given die Brücke mit In-Memory-Container und der Speicher-Naht `save`, die einen Fehler wirft, When Abschließen, Then Ergebnis `false` und `rollback()` ist erfolgt: nach dem Fehler enthält der Kontext weder neuen Tracker noch neuen Eintrag. Test: `testSaveFailureRollsBackAndReturnsFalse`.
- [x] **AC-19:** (Unit) **Brücke und Kern zusammen.** Given geschriebene Einträge über die Brücke (Tage 1, 3) und heute = Tag 3, When die Tage der Einträge des Challenge-Trackers an den Kern gehen, Then zeigt der Kern Tag 1 und 3 als `done`, Tag 2 als `skipped`. Test: `testBridgeEntriesFeedProgress`.
- [x] **AC-20:** (Unit, echter Disk-Store) **Nachweis gegen den echten Speicher.** Given ein Container aus `TrackerStore.makeContainer` auf einer temporären Datei (Schema V2, mit Migrationsplan), When Abschließen, Container neu öffnen, Then sind Tracker mit `challengeItemId`, Eintrag und Notiz nach dem Neuöffnen vorhanden und die Predicates aus AC-21 liefern ihn nicht. Test: `testWriteSurvivesReopenOnDiskStore`.
- [x] **AC-21:** (Unit) **Tracker-Liste und Erinnerungs-Auswahl.** Given ein Container mit einem eigenen aktiven Tracker, einem aktiven Challenge-Tracker und einem inaktiven eigenen Tracker, When `ChallengeTrackerFilter.visible` (dasselbe Predicate, das `TrackerTab` und `SmartRemindersView` in `@Query` verwenden) per `FetchDescriptor` läuft, Then enthalten beide nur den eigenen aktiven Tracker. Test: `testActiveNonChallengeTrackerPredicate`. Das Predicate liegt als gemeinsam nutzbarer Ausdruck vor, den die Tests und beide Views verwenden (kein abweichend nachgebauter Ausdruck im Test); die Views benutzen ihn wörtlich.
- [x] **AC-22:** (Unit) **Gewohnheiten-Leiste.** Given Tracker mit `showInCalendar == true`, davon einer mit `challengeItemId != nil`, When `HabitStrip` filtert, Then fehlt der Challenge-Tracker, auch wenn `showInCalendar == true` gesetzt wäre; die übrigen bleiben in unveränderter Reihenfolge. Test: `testHabitStripExcludesChallengeTracker`.
- [x] **AC-23:** (Unit) **Eigene Tracker bleiben sichtbar.** Given Standard-Tracker (`createDefaultTrackersIfNeeded`-Ergebnis) und eigene, von Claude gelieferte Tracker (#65, mit `claude`-Herkunft, `challengeItemId == nil`), Then bleibt jeder in Liste, Leiste (sofern `showInCalendar`) und Auswahl sichtbar; die Zahlen vor und nach dem Filter sind gleich. Test: `testOwnAndClaudeTrackersStayVisible`.
- [x] **AC-24:** (Durchlauf, „App benutzen“, durch Claude im Simulator) **Nachweis im echten Ablauf.** Given der Simulator `iPhone 17 Pro` (iOS 27.2) mit Stand dieser Runde, When (1) die App mit `enable-testing` und `uitest-claude-apply` und einer einstufigen Challenge (`Contracts/deliveries/valid/challenge-week.json`, mit `createdAt`/`startDate` auf den Tag des Durchlaufs umgeschrieben, damit kein `START_IN_PAST` greift; der JSON-Text wird über die Umgebungsvariable `UITEST_CLAUDE_DELIVERY` übergeben, wie in 63-2, eindeutige `itemId` und `deliveryId`, Lieferung wie in 63-2) startet und der Tracker-Tab geöffnet wird, Then läuft die App ohne Absturz, `claudeChallenges` enthält den Rahmen (Konsole oder `defaults read`), und die Tracker-Liste zeigt die eigenen Gewohnheiten unverändert (Screenshot, Tracker-Zahl wie ohne Lieferung); (2) zusätzlich die Tracker-Auswahl im Erinnerungs-Editor geöffnet wird, Then zeigt sie dieselben eigenen Tracker. **Begründung des Weges:** Ein DEBUG-Weg zum Schreiben bräuchte eine sechste Datei (Startargument in `Meditationstimer_iOSApp.swift` oder einer Helferdatei) und liegt damit über der Grenze von 5 Dateien. Das Schreiben ist stattdessen durch AC-13 bis AC-20 gegen einen echten Disk-Store im Test belegt (AC-20 öffnet den Container neu wie ein App-Start), und der Simulator beweist die täglich genutzte Seite: der Filter auf der Tracker-Liste mit angenommener Challenge im Bestand. Ein UI-Test für das Schreiben entfällt, weil es keine Bedienfläche gibt (erst 63-4).
- [x] **AC-25:** (Unit, Bestandstests) **Gesamtsuite grün.** Given die vollständige Unit-Suite, Then ist sie grün (`Executed N tests`, N ≥ 1, 0 Fehler), insbesondere `TrackerSchemaMigrationTests`, `HabitStripTests`, die Claude-Annahme-Tests und die Tracker-Tests; die vorhandenen UI-Tests der Tracker-Liste (`Scripts/run-uitests.sh Klasse/Methode`) bleiben grün, soweit sie die Liste berühren.
- [x] **AC-26:** (Umfang und Build) **Diff.** Given der Diff, Then sind es genau die 5 App-Dateien dieser Spec, neue Testdateien, diese Spec und Workflow-Dokumente; App-Code höchstens 250 Zeilen (erwartet ca. 145), keine Funktion über 50 Zeilen; der Kernteil von `ChallengeProgress.swift` nutzt nur `Foundation`-Typen (SwiftData steht in der Datei nur für Brücke und Predicate); kein neuer Eintrag in `Localizable.xcstrings`, `Info.plist`, `@AppStorage` oder UserDefaults-Schlüsseln; iOS, Watch und Widget bauen. Nachweis: Dateiliste, `git diff --numstat origin/main...HEAD`, Builds.

## Dialog

### Runde 1
**Adversary:** Gezielte Rechen- und Randfall-Proben (eigenes Wegwerf-Skript im Scratchpad mit dem Kern aus ChallengeProgress.swift, Zone Europe/Berlin) und Testlauf der drei Klassen.
- Testlauf: `Executed 23 tests, with 0 failures` (12 + 8 + 3), `TEST SUCCEEDED`; Gesamtsuite laut test-run-output.txt 686/0.
- Sommerzeitwechsel: Start 2026-10-24, heute 2026-10-27 00:00: `day == 4`, Liste 24./25./26./27.10. je Ortsmitternacht, `lastDay` korrekt (Tag 25.10 hat 25 h, kein Versatz). OK.
- Schaltjahr: Start 2028-02-27, 4 Tage, heute 1.3.: `day == 4`, `lastDay == 29.2.` (Berlin-Mitternacht). OK.
- `impulseCount` (2) < `days` (5), Tag 4: `impulseIndex == nil`, kein Absturz. OK.
- `days = Int.max/2`: kein Absturz, `date(byAdding:)` liefert Ergebnis, `day == 4`. OK (nur `days == Int.max` mit `extendedBy > 0` wuerde beim Addieren ueberlaufen; Vertrag begrenzt days, praktisch unerreichbar).
- Startdatum: `2026-1-5` -> nil, `" 026-11-14"` -> nil, `""`/`abc`/`2026-02-30` -> nil (Test). Aber `+026-11-14` und `2026-+1-+5` werden akzeptiert (Int("+1") == 1), siehe F002.
- Schreib-Brücke: Eintrag mit anderem Zeitstempel als 12:00 am selben Tag wird per `isDate(inSameDayAs:)` gefunden, Zeitstempel bleibt (AC-16). Abgelehnte Faelle liegen vor Tracker-Anlage (kein Seiteneffekt). Mehrere Tracker: Suche per `challengeItemId == itemId`, getrennt je itemId.
- Rollback bei bestehendem Tracker: `context.rollback()` verwirft ungespeicherte Namens-/Symboländerung; kein Test dafuer (nur Neuanlage, AC-18), siehe F003 (Testluecke, kein Fehlverhalten).
- Predicate `== nil` gegen echten Disk-Store: AC-20 Test oeffnet Container neu und fetcht `ChallengeTrackerFilter.visible`; gruen.
**Implementierer:** (nicht beteiligt, Kontextisolation)

### Runde 2
**Adversary:** Umfang, Oberflaechen und Regressionssuche.
- AC-26: `git diff --numstat a01b7d2`: App-Code 1+1+4+1 = 7 Zeilen in vier getrackten Dateien plus neue `ChallengeProgress.swift` (145 Zeilen, untracked) = 152 <= 250; genau 5 App-Dateien; keine Aenderung an Info.plist/xcstrings (leerer Diff); keine UserDefaults/AppStorage in der Datei; laengste Funktion `compute` ca. 29 Zeilen, `complete` ca. 33; Kern nutzt nur Foundation-Typen (SwiftData fuer Bruecke/Predicate).
- Views benutzen `ChallengeTrackerFilter.visible` wörtlich (TrackerTab:22, SmartRemindersView:403); Sortierung `displayOrder` bzw. `name` unveraendert.
- HabitStrip-Filter ergaenzt `challengeItemId == nil`, Reihenfolge unveraendert (Sortierung nach dem Filter).
- Regressionssuche aller `@Query` auf Tracker: `Meditationstimer iOS/CalendarView.swift:30` fragt weiterhin alle aktiven Tracker ab und gibt sie in Zeile 115 an `TrackerDayEntries.group` (filtert nur `isActive && !isNoAlc`, Services/TrackerDayEntries.swift:39). Ein Challenge-Tracker erscheint damit als Zeile in der Tagesansicht, sobald ein Tag Logs hat. Siehe F001.
- AC-24 gehoert in /60-validate, nicht Teil dieses Urteils.

**Implementierer:** (nicht beteiligt, Kontextisolation)

### Confirmations
Confirmation:
  AC: AC-1, AC-2, AC-3, AC-4, AC-5, AC-6, AC-7, AC-8, AC-9, AC-10, AC-11
Code reference: Services/ChallengeProgress.swift:51
  Evidence: compute() rechnet day/lastDay/Status per Kalenderrechnung; 12 Kern-Tests gruen, Randfaelle DST/Schaltjahr geprueft.
  Status: CONFIRMED

Confirmation:
  AC: AC-12
Code reference: Services/ChallengeProgress.swift:38
  Evidence: startDay parst strikt auf lokalen Kalendertag, validiert Roundtrip (2026-02-30 -> nil); testStartDateIsLocalCalendarDay gruen.
  Status: CONFIRMED

Confirmation:
  AC: AC-13, AC-14, AC-15, AC-16, AC-17, AC-18, AC-19, AC-20
Code reference: Services/ChallengeProgress.swift:108
  Evidence: complete() prueft Bereich vor jedem Seiteneffekt, findet Tracker per challengeItemId, ersetzt nur Notiz am selben Tag, rollback bei Fehler; 8 Schreib-Tests gruen inkl. Disk-Store-Neuoeffnung.
  Status: CONFIRMED

Confirmation:
  AC: AC-21, AC-23
Code reference: Services/ChallengeProgress.swift:85
  Evidence: gemeinsames Predicate isActive && challengeItemId == nil; Tests gruen.
  Status: CONFIRMED

Confirmation:
  AC: AC-21
Code reference: Meditationstimer iOS/Tabs/TrackerTab.swift:22
  Evidence: @Query nutzt ChallengeTrackerFilter.visible wörtlich, Sortierung displayOrder unveraendert.
  Status: CONFIRMED

Confirmation:
  AC: AC-21
Code reference: Meditationstimer iOS/SmartRemindersView.swift:403
  Evidence: @Query nutzt ChallengeTrackerFilter.visible wörtlich, Sortierung name unveraendert.
  Status: CONFIRMED

Confirmation:
  AC: AC-22
Code reference: Services/HabitStrip.swift:21
  Evidence: Filter enthaelt $0.challengeItemId == nil vor dem Sortieren.
  Status: CONFIRMED

Confirmation:
  AC: AC-25, AC-26
Code reference: Services/ChallengeProgress.swift:10
  Evidence: Gesamtsuite 686 executed, 0 failures; Diff 152 App-Zeilen, 5 Dateien, nur Foundation/SwiftData-Imports. AC-24: in /60-validate.
  Status: CONFIRMED

### Findings
Finding:
  ID: F001
  Severity: LOW
  Category: edge_case
  Code reference: Meditationstimer iOS/CalendarView.swift:30
  Description: NEUBEWERTUNG: spezifiziert, kein Defekt. Spec Zeile 165 (Risiken): "Sichtbarer Nebeneffekt, gewollt: Ein Eintrag macht den Tag im Kalender aktiv und erscheint in der Tagesansicht (TrackerDayEntries), wie fuer 63-6 vorgesehen"; Zeile 48: Antworten in der Tagesansicht = 63-6. Die Spec begrenzt "unsichtbar" auf Liste, Leiste, Auswahl. Urspruengliche Beobachtung: Die Tagesansicht-Abfrage `@Query(filter: #Predicate<Tracker> { $0.isActive } ...)` ist ungefiltert und wird in Zeile 115 an TrackerDayEntries.group gegeben (Services/TrackerDayEntries.swift:39 filtert nur isActive und NoAlc).
  Spec requirement: Zusammenfassung/Side effects — Challenge-Tracker bleiben aus Tracker-Liste, Leiste und Erinnerungs-Auswahl heraus (Kalender-Tagesansicht nicht genannt)
  Conflict: Sobald 63-4 Eintraege schreibt, erscheint der Challenge-Tracker als Zeile in der Tagesansicht jedes Tages mit Logs (Name/Symbol der Challenge). Nicht von den ACs erfasst, daher keine Spec-Verletzung, aber gegen die Absicht „unsichtbar“.
  Remediation: In CalendarView `ChallengeTrackerFilter.visible` verwenden (6. Datei, ueber Dateigrenze) oder in TrackerDayEntries.group `challengeItemId == nil` filtern; spaetestens in 63-4. Reproduktion: Challenge-Tracker per ChallengeEntryWriter anlegen, plus ein Log eines eigenen Trackers am selben Tag; `TrackerDayEntries.group(trackers: alle aktiven)` liefert fuer den Tag eine Zeile des Challenge-Trackers.

Finding:
  ID: F002
  Severity: LOW
  Category: edge_case
  Code reference: Services/ChallengeProgress.swift:40
  Description: startDay nimmt `Int(parts[n])`; Vorzeichen `+` wird akzeptiert („2026-+1-+5“ = 5.1.2026, „+026-11-14“ = Jahr 26).
  Spec requirement: AC-12 — Format JJJJ-MM-TT, ungueltig -> nil
  Conflict: Strikt waere nur Ziffern; Vertrag der Lieferung (63-2) validiert das Datum vorab, daher praktisch unerreichbar.
  Remediation: `parts.allSatisfy { $0.allSatisfy(\.isASCII ...isNumber) }` vor Int().

Finding:
  ID: F003
  Severity: LOW
  Category: anti_pattern
  Code reference: Services/ChallengeProgress.swift:122
  Description: Namens-/Symbol-Nachziehen vor dem Speichern; Rollback bei bestehendem Tracker ist nur durch Code-Lektuere (rollback verwirft Aenderungen), nicht durch Test belegt (AC-18 prueft nur Neuanlage).
  Spec requirement: AC-18 — bei Fehler false und Rollback
  Conflict: Testluecke, kein nachgewiesenes Fehlverhalten.
  Remediation: Test „bestehender Tracker, Speichern scheitert, Name bleibt alt“ ergaenzen.

## Herkunft der Vorbedingungen

kein Sprachprofil konfiguriert (`precondition_origins.default_lang`)

## Verdict

**VERIFIED**

Alle 26 ACs ausser AC-24 (in /60-validate) bewiesen; 23/23 Tests der drei Klassen gruen, Gesamtsuite 686/0. F001 ist laut Spec (Risiken, Zeile 165) gewolltes Verhalten, kein Defekt; F002/F003 LOW.

## Geprüfte Dateien

- sha256:f02f0bcee4544feb4e4338a1b64fa9828759982d30ab927fddc459dbea0ec35b  Meditationstimer iOS/CalendarView.swift
- sha256:24895436471306bd3b7f0a60159d03938d685eaab845f4e5ba6cd96c7052bd18  Meditationstimer iOS/SmartRemindersView.swift
- sha256:21b1ee915e9aaab47646d5c9da68350e08327fc8026a06096e2b10e3d743cdb8  Meditationstimer iOS/Tabs/TrackerTab.swift
- sha256:1454e2e7751e3080c46eaff42c7ef43e0b1ce0f0b091181e351fae284e13c90c  Services/ChallengeProgress.swift
- sha256:a2197d47ddf516dc734a4faaa59b43857bff25d140e78acb035239a84aabd216  Services/HabitStrip.swift

## Prüfbasis

- base: a01b7d226ebda1a5feb399efd3ced892ede05e1e
- blob:f95d597f863e826c71fd1440da7191b22cc96fed  Meditationstimer iOS/CalendarView.swift
- blob:e8c17e3c3faabae5340a0dccb0f27995669902fe  Meditationstimer iOS/SmartRemindersView.swift
- blob:6bcdfbcca28bc0345d00dce8fba8529376d06522  Meditationstimer iOS/Tabs/TrackerTab.swift
- blob:400bdd77eb1c598933078d1dca09346882481832  Services/ChallengeProgress.swift
- blob:ea4dc5877965ab9e42e503d6b4e8be7015790ff4  Services/HabitStrip.swift
