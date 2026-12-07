---
entity_id: feature-238-s10b-erinnerung
type: feature
created: 2026-12-07
updated: 2026-12-07
status: draft
workflow: feat-238-s10b-erinnerung
issue: 238
epic: 160
step: S10b/11
parent: epic-160-inhaltsmodell-umbau
---

# S10b Erinnerung: Folgewoche nach "erledigt", Ändern wirkt in der App, Kette und Abschluss nachholen (#238, Epic #160)

Von Claude lieferbar: ja. Die Fähigkeit "Erinnerung an einem Inhalt" ist seit S10 (#178) lieferbar; dieser Schritt ändert das Format nicht, er schreibt nur das Verhalten "Folgewoche" in den Vertrag fort und liefert die in S10 fehlenden Nachweise. Beleg für "ja" ist der erste rote Test (Lieferprobe zuerst): ein Erinnerungs-Paar aus `Contracts/deliveries/vertrag/` (`delivery`, vom Dienst aus `input` erzeugt) wird per `uitest-claude-apply` eingespeist; ist der Wochentag heute erledigt, zeigt die Diagnose (`uitest-notifications-diag`) für ihn eine Einmal-Anfrage mit `next=` am selben Wochentag in sieben Tagen statt keiner Anfrage.

## Approval

- [ ] Approved

## Quelle der Akzeptanzkriterien

ACs = Issue #238 (AC-1 bis AC-8) in der Fassung der freigegebenen Analyse (`DOCS/context/feat-238-s10b-erinnerung.md`, Abschnitt "Analysis"), dazu Nebenbefund F008 aus #178. Der Abschluss (AC-7) richtet sich nach "Definition of Done für jeden Schritt" (D1 bis D14) in Epic #160.

## Ziel vor Ticket

- **Bereich:** quer über Meditation, Workout und Gewohnheiten. **Baustein des Rahmens:** "Erinnerung als Angabe an einem Inhalt" (ADR 0002, Vertrag `DOCS/vertrag/lieferformat.md` Abschnitt Erinnerung).
- **Was die App schon kann (S10, #178):** Erinnerung liefern (`reminder_create` mit `target {type, itemId}`), planen (je Wochentag eine wiederholende Anfrage), Tipp öffnet den Inhalt, "heute erledigt" lässt die Mitteilung des Tages entfallen, Diagnose `uitest-notifications-diag`.
- **Echter Unterschied (kein "abgedeckt"):** (1) Die Regel "heute erledigt" lässt in `scheduleNotifications()` den ganzen Wochentag aus (`where !request.cancelledToday`, Z. 391); die wiederholende Anfrage fehlt dann, und die Folgewoche bekommt keine Mitteilung, bis die App neu plant. Das widerspricht Spec #178 Entscheidung 5 ("die wiederholende Erinnerung bleibt und gilt morgen wieder"). (2) Die App plant nicht neu bei Vordergrund und Tageswechsel. (3) Die Nachweise D2/D3/D8/D9/D11/D12/D13 für S10 fehlen am echten Speicher bzw. an der Kette. Das sind Fehler und Nachweislücken des Bausteins, keine Einzelfälle; wird gebaut.

## Purpose

Eine erledigte Erinnerung entfällt nur heute; der gleiche Wochentag der Folgewoche bleibt zuverlässig geplant. Änderungen und Lieferungen wirken am echten Speicher der angemeldeten Mitteilungen, und die Beispiele, Tests und Doku von S10 stehen in der Kette Beschreibung, Dienst, App.

## Source

- Issue #238, Epic #160 (D1 bis D14), ADR 0002
- Kontext und Analyse (bindend, Variante A): `DOCS/context/feat-238-s10b-erinnerung.md`
- Vorgänger-Spec: `DOCS/specs/features/feature-178-erinnerung.md` (Entscheidung 5 wird präzisiert, siehe unten)
- Vertrag: `DOCS/vertrag/lieferformat.md` Abschnitt Erinnerung (Prüfung `Scripts/test-vertrag.sh`)
- Code (gelesen laut Analyse): `Meditationstimer iOS/SmartReminderEngine.swift` (`scheduleNotifications` :365-397, `schedule(_:for:)` :400-415, `plannedRequests` :452-466, `isDoneToday` :470-480, `cancelMatchingTrackerReminders` :179, `cancelMatchingReminders` :245), `Meditationstimer iOS/SmartRemindersView.swift` (`saveReminder` :535-570, `ReminderDiagnosis` :575-610), `Meditationstimer iOS/Models/ClaudeApply.swift` (`applyReminder` :315-338), `server/src/write-tools.ts` :108

## Architektur-Entscheidung (ADR)

- **ADR-Nr.:** keine (keine neue ADR); stützt sich auf ADR 0002 und Spec #178. Keine ADR wird gekippt.
- **Rationale:** Die Regel steckt rein in `plannedRequests` (Funktion ohne Seiteneffekte, `now` und `calendar` injiziert) und ist damit ohne Gerät und ohne Wartezeit testbar.

| Variante | App-Zeilen | Anfragen bei 5x täglich | Restlücke | Spec #178 |
|---|---|---|---|---|
| **A: Einmal-Anfrage am selben Wochentag +7 Tage, sonst wiederholend** | ca. +60 | 35 | ein Wochentag ab Tag +14, wenn die App zwischen Tag +7 und Tag +14 nie geöffnet wird | Wiederholung bleibt, nur der heutige Wochentag wird ersetzt |
| B: rollendes Fenster nur aus Einmal-Anfragen (N Tage) | ca. +50 | 5xN (N=12: 60 von 64) | alle Tage nach N Tagen | widerspricht Entscheidung 5 |
| C: wiederholende Anfrage nie entfernen, heute unterdrücken | – | 35 | – | technisch nicht möglich (`willPresent` nur im Vordergrund, keine Service-Extension für lokale Mitteilungen) |

**Gewählt: A.** **Alternative und Kipp:** Variante B würde nur gelten, wenn Spec #178 Entscheidung 5 ("wiederholende Trigger bleiben") fällt; sie bringt keinen Gewinn und braucht mehr Anfragen (iOS-Grenze 64). Variante C scheidet technisch aus. Verworfener Zusatz: zwei Einmal-Anfragen (+7 und +14 Tage); die Lücke betrifft nur einen Wochentag ab Tag +14, wenn die App zwischen Tag +7 und Tag +14 nie geöffnet wird, und der Tipp auf eine Mitteilung öffnet die App.

## Entscheidungen (verbindlich)

1. **Regel (Präzisierung von #178 Entscheidung 5):** Die Wiederholung bleibt. Nur der heute erledigte (oder heute stornierte) Wochentag wird durch eine Einmal-Anfrage auf denselben Wochentag plus 7 Tage ersetzt, solange die Auslösung heute noch bevorsteht. `plannedRequests` bestimmt je Wochentag `occ` = nächste Auslösung ab `now`. Liegt `occ` heute und ist die Erinnerung erledigt oder storniert, entsteht eine Anfrage mit neuem Feld `oneShotDate` = `occ + 7 Tage` (`calendar.date(byAdding: .day, value: 7, to:)`, kein Rechnen mit 86400 Sekunden). Sonst entsteht die wiederholende Anfrage, auch wenn heute erledigt wurde, die Auslösung aber schon vorbei ist (heute erledigt nach 20:00: nichts mehr zu unterdrücken).
2. **Einmal-Anfrage:** `UNCalendarNotificationTrigger` mit `DateComponents` Jahr, Monat, Tag, Stunde, Minute, `repeats: false`, gleiche Kennung `activity-reminder-<uuid>-<weekday>` wie die wiederholende Anfrage. Damit ersetzt ein späteres Neuplanen sie durch die wiederholende Anfrage (`add` mit gleicher Kennung ersetzt), sobald der Wochentag nicht mehr erledigt ist.
3. **Neuplanen idempotent:** `scheduleNotifications()` entfernt nur Kennungen (`activity-reminder-*`), die nicht neu geplant werden; alles andere wird per `add` mit gleicher Kennung ersetzt. Zwei überlappende Läufe lassen keinen Wochentag leer zurück (Race `getPending, remove alle, add` entfällt).
4. **Neue Auslöser in der Engine (AC-2):** Bestehend: Start (Init), Tagebuch (`SessionDiary.didChange`), Ablage (`.claudeStoreDidChange`). Neu: `UIApplication.didBecomeActiveNotification`, `UIApplication.significantTimeChangeNotification`, `.NSCalendarDayChanged`, ergänzt in der bestehenden Observer-Liste (Z. 35-41). Der DEBUG-Zweig der App bleibt unverändert.
5. **Alt-Pfad:** `cancelMatchingTrackerReminders` und `cancelMatchingReminders` entfernen die wiederholende Anfrage nicht mehr direkt, sondern markieren den Tag als erledigt und rufen `scheduleNotifications()`; Folge: Einmal-Anfrage +7 Tage statt Lücke.
6. **Diagnose:** `uitest-notifications-diag` (nur DEBUG) bekommt je Zeile das Feld `next=<ISO-Datum>` aus `nextTriggerDate()` des Triggers; ist es `nil` (vergangene Einmal-Anfrage), steht `next=-`. Format der Zeile danach: `<itemId> | <wochentag> | <HH:mm> | <Text> | target=<type>:<id>[ | cancelledToday] | next=<ISO>`. Bestehende Tests, die die Zeile auswerten, bleiben gültig (Feld am Ende).
7. **Editor (AC-5):** `saveReminder` in `SmartRemindersView` setzt `target` zurück (Ziel der alten Art entfernen, nicht still behalten), wenn die Aktivitätsart im Picker wechselt; bleibt die Art gleich, bleibt das Ziel. Keine neue Oberfläche, kein neuer Text.
8. **F008 (aus #178, LOW):** `server/src/write-tools.ts:108` (`cardIds`) wertet je Kennung nur die höchste Revision. Eine spätere Revision ohne Karte lässt das Kartenziel dann nicht mehr zu. Test im Dienst. Verbleib steht im Abschlusskommentar.
9. **Kette (AC-4):** 13 neue Paare `input`/`delivery` unter `Contracts/deliveries/vertrag/`, Namensliste fest: (a) 3 neue Inhalte `s10b-zazen-25-2000` (Lieferprobe AC-1; ersetzt in allen UI-Tests `valid/reminder-zazen-25-2000.json`), `s10b-kraft-zu-hause-folgewoche`, `s10b-schlaf-check-taeglich`; (b) 10 Angabe-Paare `reminder-wirkung-uhrzeit-a`, `-uhrzeit-b`, `-wochentage-a`, `-wochentage-b`, `-text-a`, `-text-b`, `-ziel-meditation`, `-ziel-atem`, `-ziel-workout`, `-ziel-karte` (bisher nur Kopien unter `valid/` ohne `input`; jetzt Paar, `valid/` behält die Kopie). `ReminderListUITests` und `ReminderTapUITests` ersetzen ihr handgeschriebenes JSON durch Paare dieser Liste (Liste: `s10b-zazen-25-2000`, `s10b-schlaf-check-taeglich`; Tipp: `reminder-wirkung-ziel-meditation`, `-ziel-workout`, `-ziel-karte`). `server/test/vertrag.test.ts` und `reminder-s10.test.ts` erzeugen `delivery` über `reminder_create` aus `input`. `ReminderLieferungUITests`, `ReminderListUITests` und `ReminderTapUITests` speisen nur diese `delivery`-Dateien ein; handgeschriebenes JSON in diesen Tests entfällt.
10. **Uhrzeitunabhängige UI-Tests (AC-6):** Der `XCTSkip` "Zu nah an Mitternacht" (`ReminderLieferungUITests` :466) entfällt. Festgelegt: Uhrzeit relativ zur Testzeit. Liegt jetzt+30 min nach 23:29, wählt der Test eine Uhrzeit am frühen Morgen und erwartet den Wochentag von morgen (Erwartung aus derselben Kalenderrechnung wie die Uhrzeit); kein Sprung, kein Überspringen, keine Uhr-Manipulation.
11. **Sprache und Suche (AC-8):** UI-Tests erzwingen keine Sprache (`-AppleLanguages` entfällt, auch Z. 147 und `ReminderTapUITests` :110) und suchen über Kennungen (`reminder.highlight.*`, `reminder.diag.pending`, Zeilenkennung), nie über deutschen oder englischen Text. CI läuft englisch.
12. **Vertrag:** `DOCS/vertrag/lieferformat.md`, Abschnitt Erinnerung, im selben Änderungssatz: "Ist der Wochentag heute erledigt, entfällt nur die Mitteilung von heute; derselbe Wochentag der Folgewoche bleibt geplant. Die App plant bei Vordergrund und Tageswechsel neu." Das Format ändert sich nicht (Fassung unverändert, `felder.json` unverändert). `Scripts/test-vertrag.sh` bleibt grün.
13. **Umfang:** eine Runde, ca. +60/-10 Zeilen App-Code in 2 Dateien (Grenze 250 gilt nur für App-Code; Tests, `Contracts/`, `server/` und `DOCS/` zählen nicht).

## Neue sichtbare Texte

Keine. Kein sichtbarer Umbau, keine neue Oberfläche; das Artwechsel-Verhalten (AC-5) ändert nur, welches Ziel gespeichert wird. Keine Entwurfsvorschau nötig. `Localizable.xcstrings` bleibt ohne Diff.

## Dependencies

| Abhängigkeit | Art | Stand |
|---|---|---|
| S10 #178 (Erinnerung an jedem Inhalt) | Voraussetzung | ausgeliefert (PR #237, main 6b8106c) |
| `uitest-claude-apply`, `uitest-reminder-tap`, `uitest-reminders-list`, `uitest-disk-store`, `uitest-seed-session`, `uitest-notifications-diag` | Wiederverwendung (Diagnose um `next=` erweitert) | vorhanden |
| `Contracts/deliveries/vertrag/`, `Scripts/test-vertrag.sh` | Erweiterung | vorhanden |
| #235 (parallele Sitzung) | teilt den Simulator | Sperrdateien `/tmp/meditationstimer-uitest.lock` und `/tmp/heavy-build.lock` einhalten |
| #230 Kettenprobe | nachgelagert, nicht Teil | offen |

## Beispielinhalte (Lieferprobe, K4)

Als Vertragspaare unter `Contracts/deliveries/vertrag/` (je `input` und `delivery`, Umschlag `hhhaven.delivery/2`, `source: claude`), der erste rote Test speist ein Paar ein, das es vorher nicht gab:

1. **Zazen 25 um 20:00** (`s10b-zazen-25-2000.json`): Auslösung heute noch bevorstehend; für Folgewoche und Erledigt-Probe.
2. **Kraft zu Hause** (`s10b-kraft-zu-hause-folgewoche.json`): Programm, Mo/Mi/Fr, für Sonntag/Wochenwechsel-Fall in Unit-Tests über festes `now`.
3. **Schlaf-Check** (`s10b-schlaf-check-taeglich.json`): Karte, täglich 21:30, für Jahreswechsel-Fall.
4. Weiter: die zehn Angabe-Paare (`reminder-wirkung-uhrzeit-a/b`, `-wochentage-a/b`, `-text-a/b`, `-ziel-meditation/-atem/-workout/-karte`) als Paare unter `vertrag/`; `valid/` behält die Kopien, `reminder-s10.test.ts` prüft Gleichheit.

Die genaue Namensliste (13 Paare: 3 Beispiele plus 10 Angabe-Paare) wird beim RED-Bau gegen die Dateien festgehalten und im Changelog genannt.

## Scope

### Affected Files

App-Code ca. **55 Zeilen** in 2 Dateien (Grenze 250; Tests, `Contracts/`, `server/`, `DOCS/` zählen nicht).

| Datei | Änderung | App-LoC ca. |
|---|---|---|
| `Meditationstimer iOS/SmartReminderEngine.swift` | MODIFY: `plannedRequests` Regel mit `oneShotDate`, `schedule(_:for:)` Einmal-Trigger, idempotentes Neuplanen, drei Auslöser, `cancelMatching*` über `scheduleNotifications()` | 40 |
| `Meditationstimer iOS/SmartRemindersView.swift` | MODIFY: Diagnose `next=<ISO>` (nil abgefangen), `saveReminder` setzt Ziel bei Artwechsel zurück | 15 |
| `Meditationstimer iOS/Meditationstimer_iOSApp.swift` | MODIFY (nur DEBUG): `seedUITestSession` beachtet `UITEST_SEED_DAYS_AGO` auch für `UITEST_SEED_ITEM` (Testaufbau für AC-1, Tech-Lead-Entscheidung beim RED-Bau) | 3 |
| `server/src/write-tools.ts` | MODIFY: `cardIds` höchste Revision je Kennung (F008) | zählt nicht |
| `Contracts/deliveries/vertrag/*.json` (13 Paare) | CREATE (zählt nicht) | – |
| `DOCS/vertrag/lieferformat.md`, `DOCS/specs/features/feature-178-erinnerung.md` (Entscheidung 5, Changelog) | MODIFY (zählt nicht) | – |
| `server/test/vertrag.test.ts`, `server/test/reminder-s10.test.ts` | MODIFY | zählt nicht |
| `LeanHealthTimerTests/SmartReminderEngineTests.swift` (oder neue `ReminderFolgewocheTests.swift`), `ClaudeReminderApplyTests.swift`, `ReminderEditorTests.swift` | CREATE/MODIFY | zählt nicht |
| `LeanHealthTimerUITests/ReminderLieferungUITests.swift`, `ReminderListUITests.swift`, `ReminderTapUITests.swift` | MODIFY | zählt nicht |
| `Tests/release/test-238-umfang.sh` | CREATE (Muster `test-178-umfang.sh`) | zählt nicht |
| `CLAUDE.md` (Startargumente: Diagnose-Zeile mit `next=`), `Meditationstimer iOS/CLAUDE.md` (Abschnitt Erinnerung: Folgewoche, Auslöser) | MODIFY | zählt nicht |

### Estimated Changes

- Dateien: 2 App (Swift), 1 Dienst, Beispiele, Tests, Doku
- LoC App-Code: ca. +60/-10 (inkl. `nowProvider` und `lastPlannedRequests`)

Unverändert (Diff muss leer sein): `Services/TrackerSchema.swift`, `Services/TrackerModels.swift`, `Localizable.xcstrings`, `Info.plist`, Validator `Contracts/validator/src/*`, Schema, `felder.json`.

## Implementation Details

**Reihenfolge (Lieferprobe zuerst):** (1) Vertrag und Paare fortschreiben, (2) erster roter Test: Lieferprobe AC-1 (Paar per `uitest-claude-apply`, erledigt heute, Diagnose zeigt `next=` Folgewoche; rot, weil die Anfrage fehlt), (3) Unit-Tests an `plannedRequests`, (4) Dienst F008, (5) App: Regel, Einmal-Trigger, idempotentes Neuplanen, Auslöser, `cancelMatching*`, (6) Diagnose `next=`, (7) Editor AC-5, (8) UI-Tests auf Paare und Kennungen umstellen (AC-4, AC-6, AC-8), (9) Doku und Abschlusskommentar.

**Regel (rein):** `plannedRequests(now:calendar:)` liefert je Wochentag eine Anfrage mit `weekday`, `hour`, `minute`, `oneShotDate: Date?`. `oneShotDate != nil` heißt Einmal-Anfrage. Berechnung von `occ` mit `calendar.nextDate(after:matching:matchingPolicy: .nextTime)`; Folgewoche mit Calendar-Arithmetik (Sommerzeit, Jahreswechsel kein Sonderfall im Code).

**64-Anfragen-Grenze:** Je Erinnerung höchstens eine Anfrage je Wochentag (wiederholend oder einmalig); Limit 6 Erinnerungen von Claude ergibt höchstens 42 plus Bestand, unter 64.

**Restlücke (offen genannt):** Die Einmal-Anfrage feuert am selben Wochentag der Folgewoche (Tag +7) und ist danach verbraucht. Wird die App zwischen Tag +7 und Tag +14 nie geöffnet, fehlt dieser Wochentag ab Tag +14, bis die App wieder aktiv wird. Der Tipp auf jede andere Mitteilung öffnet die App und plant neu.

## Test Plan

"Unit" = `LeanHealthTimerTests`, "UI" = `LeanHealthTimerUITests`, "Server" = `server/test/`. UI-Aufrufe immer `./Scripts/run-uitests.sh Klasse/Methode` oder `Klasse/`; Nachweis nur mit `Executed N tests`, N >= 1; vorher Sperrdatei `/tmp/meditationstimer-uitest.lock` und `/tmp/heavy-build.lock` per `mkdir` nehmen. Tests laufen im Simulator, nie auf Geräten von Henning. UI-Tests prüfen nie auf festen Text, nur Kennungen und Zustand.

### Automated Tests (TDD RED)

- [ ] **AC-1 (Lieferprobe, ERSTER roter Test):** UI `ReminderLieferungUITests/testDoneTodayKeepsSameWeekdayNextWeek` (`delivery` aus `vertrag/s10b-zazen-25-2000.json` per `uitest-claude-apply`, `uitest-disk-store`, `uitest-seed-session` mit `UITEST_SEED_ITEM`, `uitest-notifications-diag`): vorher enthält `reminder.diag.pending` die Anfrage für heute; nach der Sitzung steht für den heutigen Wochentag weiter genau eine Zeile mit `next=` am selben Wochentag in sieben Tagen (Einmal-Anfrage), die Zeilen der anderen Wochentage bleiben wiederholend. Unit an `plannedRequests` mit festem `now`: `ReminderFolgewocheTests/testTodayBeforeTriggerNotDoneIsRepeating`, `testTodayBeforeTriggerDoneIsOneShotPlusSevenDays`, `testTodayAfterTriggerDoneStaysRepeating`, `testTodayCancelledSameAsDone`, `testOtherWeekdaysUnaffectedByDone`, `testSundayDoneYieldsNextSunday`, `testYearEndDoneYieldsFirstWeekOfJanuary` (z. B. now 2026-12-27 18:00, Auslösung 20:00, Ergebnis 2027-01-03), `testDstChangeKeepsLocalTime` (Sommerzeitwechsel 2027-03-28, Folgewoche behält 20:00 Ortszeit), `testOneShotUsesSameIdentifierAsRepeating`, `testNoDuplicateWeekdaysForOneReminder`.
- [ ] **AC-2 (Auslöser):** Unit `SmartReminderEngineTests/testDidBecomeActiveTriggersReplan`, `testSignificantTimeChangeTriggersReplan`, `testCalendarDayChangedTriggersReplan` (Notification posten, Neuplanung gezählt); `testReplanIsIdempotentKeepsIdentifiers` (kein `remove` für Kennungen, die neu geplant werden; zwei Läufe hinter­einander ergeben denselben Satz). UI `ReminderLieferungUITests/testReactivationReplansAfterDayChange`: Wochentag erledigt (Einmal-Anfrage), App in den Hintergrund und wieder aktiv; Diagnose zeigt weiter genau eine Anfrage je Wochentag. `testCancelMatchingKeepsNextWeek`: `cancelMatchingTrackerReminders` und `cancelMatchingReminders` lassen die Folgewoche geplant (Unit mit Engine-Seam, UI mit Tracker-Eintrag und `next=`).
- [ ] **AC-2 (Tageswechsel am Ergebnis):** Engine bekommt `nowProvider: () -> Date` (Standard `Date.init`); `scheduleNotifications`, `isDoneToday`, `cancelledToday` und `cancelMatching*` lesen die Zeit nur noch daraus. Sie hält den zuletzt geplanten Satz lesbar (`lastPlannedRequests`, intern). Unit `SmartReminderEngineTests/testDayChangeWithoutRestartPlansNewDay`: Uhr Tag 1 18:00, Wochentag von Tag 1 erledigt (Einmal-Anfrage +7); Uhr auf Tag 2 08:00 stellen, `.NSCalendarDayChanged` posten → `lastPlannedRequests`: der Wochentag von Tag 2 ist wiederholend mit nächster Auslösung Tag 2 20:00 (Mitteilung des neuen Tages geplant), der Wochentag von Tag 1 ist wieder wiederholend (seine nächste Auslösung liegt nicht mehr heute, sie fällt auf Tag 1+7 20:00; geprüft als Datum), je Wochentag genau eine Anfrage. `testDiaryChangeTriggersReplan`: `SessionDiary.didChange` posten → Neuplanung mit aktuellem `nowProvider`. `testStartPlans`: Init plant einmal. UI `ReminderLieferungUITests/testYesterdayDoneDoesNotSuppressToday` (`UITEST_SEED_DAYS_AGO=1`): Diagnose zeigt für heute eine Anfrage mit `next=` heute bzw. kommender Auslösung. Der Tagebuch-Auslöser ist durch den Unit-Test belegt; am echten Speicher zeigt AC-1 das Ergebnis nach dem Schreiben der Sitzung (Seed beim Start, Neuplanung über `SessionDiary.didChange`).
- [ ] **AC-3 (item_update am echten Speicher):** UI `ReminderLieferungUITests/testItemUpdateChangesRealPendingRequest`: `delivery` einspeisen, danach `item_update` mit höherer Revision und anderer Uhrzeit (zweites Paar, gleiche `itemId`); die Diagnose (liest echte `pendingNotificationRequests()`) zeigt die neue `HH:mm` und nicht mehr die alte. Bestand Unit `ClaudeReminderApplyTests/testItemUpdateTimeChangesPlannedRequest` bleibt grün.
- [ ] **AC-4 (Kette, D2):** Server `vertrag.test.ts/s10b pairs` und `reminder-s10.test.ts/delivery is built from input`: je Paar erzeugt `reminder_create` aus `input` genau `delivery` (bis auf `deliveryId`/`createdAt`). UI `ReminderLieferungUITests`, `ReminderListUITests`, `ReminderTapUITests` laden nur `Contracts/deliveries/vertrag/<datei>.json` (`delivery`); `ReminderItemIdTests/testVertragDeliveriesAreReadable` liest alle in der App. Statische Prüfung `Tests/release/test-238-umfang.sh`: kein handgeschriebenes `hhhaven.delivery` in diesen drei UI-Dateien.
- [ ] **AC-5 (Editor Artwechsel):** Unit `ReminderEditorTests/testChangingActivityKindResetsTarget` (Art Meditation mit Ziel `claude.zazen-25`, Wechsel auf Workout, Speichern: `target == nil`), `testSameKindKeepsTarget`, `testSaveWithoutKindChangeKeepsTargetFromDelivery`. UI `ReminderListUITests/testChangeKindInEditorDropsOldTarget` (`uitest-reminders-list`, Art wechseln, speichern; Tipp-Ziel zeigt nicht mehr auf den alten Inhalt, geprüft über die Diagnose `target=`).
- [ ] **AC-6 (Mitternacht):** UI `ReminderLieferungUITests`: kein `XCTSkip` mehr (statische Prüfung in `test-238-umfang.sh`: `grep XCTSkip` in der Datei leer); Test mit relativer Uhrzeit (Entscheidung 10) läuft zu jeder Tageszeit, Beleg ein Lauf mit `Executed N tests`.
- [ ] **AC-8 (Sprache und Suche):** `test-238-umfang.sh` prüft, dass `-AppleLanguages` und feste Texte (`label ==`, `staticTexts["..."]`) in `ReminderLieferungUITests`, `ReminderListUITests`, `ReminderTapUITests` nicht mehr vorkommen; die drei Klassen laufen grün in englischer Simulatorsprache (CI) und im deutschen Simulator.
- [ ] **F008 (Dienst):** Server `reminder-s10.test.ts/card target uses only highest revision` (Karte in Revision 1, Revision 2 ohne Karte: Kartenziel wird abgelehnt, `TARGET_UNKNOWN` mit Pfad `target.itemId`, nichts gespeichert); `reminder with card in highest revision still accepted`.
- [ ] **Vertrag:** `Scripts/test-vertrag.sh` grün mit dem Folgewoche-Absatz.
- [ ] **AC-7 (Abschluss):** `Tests/release/test-238-umfang.sh` (zählt per `git diff --numstat origin/main` nur die zwei App-Dateien, scheitert über 250 Zeilen; `Info.plist`, `Localizable.xcstrings`, `TrackerSchema.swift` ohne Diff); Komplett-Unit-Suite, `ReminderLieferungUITests/`, `ReminderListUITests/`, `ReminderTapUITests/`, `LoeschenRueckfrageUITests/` grün mit `Executed N tests`, N >= 1; Server-Tests und `Scripts/test-vertrag.sh` grün; iOS-, Watch- und Widget-Build ohne Fehler.
- [ ] RED-Beleg: Die neuen Tests scheitern zuerst (Wochentag fehlt bei erledigt, kein `next=`, keine Auslöser, Ziel bleibt beim Artwechsel, `cardIds` wertet alte Revisionen); Beleg der Lieferprobe ist der erste rote Lauf von AC-1.

### Angabe zu Wirkungstest (D3, Nachholung für S10)

| Angabe | Zwei Lieferungen (nur diese Angabe verschieden) | Wirkungstest |
|---|---|---|
| Uhrzeit | `reminder-wirkung-uhrzeit-a/b` (Paare unter `vertrag/`) | Unit `ReminderDoneTests/testTimeDifferenceChangesPlannedTrigger`; UI `testTimeDifferenceShowsInDiagnosis` |
| Wochentage | `reminder-wirkung-wochentage-a/b` | Unit `testWeekdaysDifferenceChangesPlannedRequests`; UI `testWeekdaysDifferenceShowsInDiagnosis` |
| Text | `reminder-wirkung-text-a/b` | Unit `testTextDifferenceChangesRequestBody`; UI `testTextDifferenceShowsInDiagnosis` |
| Ziel (Meditation, Atem, Workout, Karte) | `reminder-wirkung-ziel-*` | UI `testTapTargetMeditationOpensThatMeditation`, `...Breath...`, `...Workout...`, `...Card...` |
| Erledigt | – | AC-1 (Folgewoche), `ReminderDoneTests/testOtherMeditationDoesNotCancelItemReminder` |
| Änderung (`item_update`) | – | AC-3 |

Diese Tests bestehen aus S10; sie laufen unverändert, nur mit Eingabe aus den Paaren (AC-4).

## Acceptance Criteria

AC-1 bis AC-8 wie im Issue #238 (Nummer und Inhalt); Tests je AC siehe Test Plan.

- **AC-1 (Folgewoche, Lieferprobe):** Ist die Erinnerung an einem Wochentag erledigt oder storniert und die Auslösung heute noch bevorstehend, ist derselbe Wochentag der Folgewoche geplant (Einmal-Anfrage, gleiche Kennung, `next=` plus 7 Tage); ist die Auslösung heute schon vorbei, bleibt die wiederholende Anfrage. Nachweis am echten Speicher über die Diagnose.
- **AC-2 (Auslöser):** Die App plant bei Vordergrund, Zeitänderung und Tageswechsel neu, idempotent; `cancelMatching*` lässt die Folgewoche geplant.
- **AC-3 (Ändern wirkt):** `item_update` ändert die angemeldete Mitteilung am echten Speicher (Diagnose).
- **AC-4 (Kette, D2):** Je Beispiel ein Paar `input`/`delivery`; Dienst erzeugt `delivery` aus `input`; die UI-Tests speisen nur diese `delivery` ein, kein handgeschriebenes JSON.
- **AC-5 (Editor):** Beim Artwechsel wird das Ziel zurückgesetzt, nicht still behalten.
- **AC-6 (Mitternacht):** Kein `XCTSkip` nahe Mitternacht; die Tests laufen zu jeder Tageszeit.
- **AC-7 (nachgelagert) (Abschluss, D1 bis D14):** Abschlusskommentar im Issue mit D1 bis D14 einzeln und Beleg, Tabelle Angabe zu Wirkungstest, Bilder des Durchlaufs (Walk-Test im Simulator, hell und dunkel), Prüfgrenze und Verbleib von F008.
- **AC-8 (Sprache und Suche):** UI-Tests erzwingen keine Sprache; Suche über Kennungen, nicht über Text.
- **F008:** `cardIds` wertet je Kennung nur die höchste Revision (Test im Dienst).

## Definition of Done des Epics (D1 bis D14, Wortlaut Epic #160)

Der Abschlusskommentar (AC-7) führt jeden Punkt einzeln mit Beleg (Testname, Protokollzeile, Bild) oder einem Satz "trifft nicht zu, weil …":
D1 Lieferprobe · D2 Kette geschlossen · D3 Wirkung je Angabe (Tabelle Angabe → Wirkungstest) · D4 Wirkung auf dem echten Weg (Neustart, Tageswechsel; Grenze benannt) · D5 Ältere App · D6 Ablehnung · D7 Bestand · D8 Ändern und Zurücknehmen (`item_update`, `item_withdraw`) · D9 Oberfläche (keine neue Oberfläche, Tests ohne Sprache) · D10 Vertrag · D11 Tests (`Executed N tests`) · D12 Durchlauf mit Bildern · D13 Nebenbefunde mit Verbleib (F008) · D14 Gegenprüfung durch den Tech Lead.

## Prüfgrenze

- **Nicht prüfbar im Simulator ohne Wartezeit:** das Erscheinen der Mitteilung zur Uhrzeit und ihre Banner-Darstellung. Belegt wird die geplante Anfrage (Zeitpunkt, Text, Ziel, nächste Auslösung `next=`) über `plannedRequests` und die DEBUG-Diagnose am echten Speicher.
- **Nicht geprüft:** Verhalten auf Hennings Geräten (nichts dort ohne sein Wort).
- **Restlücke:** Nach einem erledigten Tag fehlt der Wochentag ab Tag +14, wenn die App zwischen Tag +7 und Tag +14 nie geöffnet wird (siehe Implementation Details).
- **Tageswechsel ohne Neustart:** Die Uhr des Simulators lässt sich im UI-Test nicht vorstellen. Beleg für "nach Tageswechsel ohne Neustart" ist der Engine-Test mit eingespeister Uhr (`nowProvider`) und gepostetem `.NSCalendarDayChanged`; der UI-Test belegt den Übergang über eine gestern erledigte Sitzung (`UITEST_SEED_DAYS_AGO=1`).
- Die Grenze steht im Abschlusskommentar des Issues.

## Nicht-Ziele

- Variante B (rollendes Fenster) und Zusatz-Einmal-Anfragen (+14 Tage).
- Neue Oberfläche, neue sichtbare Texte, neue Anlege- oder Bearbeiten-Funktionen (K7, "Claude konfiguriert, die App spielt ab").
- Änderung des Lieferformats, der Fassung (`/1`, `/2`) oder des Validators.
- Kein Kennzeichen "von Claude" (PO 2026-11-30); kein Vorschlag von Knäuel oder Perle als Ziel.
- Keine Änderung an #230 (Kettenprobe) und an Dateien von #235.

## Seiteneffekte

- Keine neuen Berechtigungen (`Info.plist` unverändert), keine AppStorage-Änderung, keine Audio-Dateien, keine Datenbankänderung, keine neuen Abhängigkeiten. `smartReminders` (UserDefaults) unverändert dekodierbar (`oneShotDate` ist Planungsergebnis, nicht gespeichert).
- Mitteilungskennungen bleiben `activity-reminder-<uuid>-<weekday>`; bestehende angemeldete Anfragen werden beim ersten Neuplanen ersetzt, nicht vervielfacht.
- Diagnose-Zeile (nur DEBUG) bekommt am Ende `| next=<ISO>`; `CLAUDE.md` unter "Startargumente für UI-Tests" ergänzen.
- Dienst: nur `cardIds` (F008), keine Formatänderung.

## Risiken

- **Kalenderrechnung (Sommerzeit, Jahreswechsel):** nur `Calendar`-Arithmetik, Unit-Tests mit festen Daten (AC-1).
- **`nextTriggerDate()` nil bei vergangener Einmal-Anfrage:** Diagnose fängt ab (`next=-`).
- **64-Anfragen-Grenze von iOS:** höchstens eine Anfrage je Wochentag und Erinnerung, höchstens 42 für Claude-Erinnerungen plus Bestand.
- **Race beim Neuplanen:** durch idempotentes Neuplanen (Entscheidung 3) entschärft, Test `testReplanIsIdempotentKeepsIdentifiers`.
- **Mitteilungsplanung ist unsichtbar:** Fehler fallen erst Tage später auf; deshalb Beleg am echten Speicher über die Diagnose statt nur Unit.
- **Viele Testdateien (AC-4, AC-6, AC-8):** App-Code bleibt klein; Tests werden voll geprüft. Überschreitet die Messung 250 App-Zeilen, anhalten und nachfragen.
- **Geteilter Simulator mit #235:** Sperrdateien einhalten, nie zwei Simulatorläufe.
- **Risiko gesamt:** Mittel.

## Offene Punkte

- Keine Entscheidung an den PO nötig: alle Punkte sind Tech-Lead-Entscheidungen (Variante A laut freigegebener Analyse).
- Namen der 13 Paare unter `vertrag/` werden beim RED-Bau gegen die Dateien festgehalten.

## Definition of Done

- [ ] AC-1 bis AC-8 und F008 erfüllt, alle neuen Unit-, UI- und Server-Tests grün (`Executed N tests`, N >= 1)
- [ ] Bestandstests (`ClaudeReminderApplyTests`, `SmartReminderEngineTests`, `ReminderTapUITests`, `LoeschenRueckfrageUITests`) grün
- [ ] iOS-, Watch- und Widget-Build ohne Fehler
- [ ] App-Code höchstens 250 Zeilen (erwartet ca. +60/-10), keine Funktion über 50 Zeilen; `Info.plist`, `Localizable.xcstrings`, `TrackerSchema.swift` ohne Diff
- [ ] Vertrag und Paare im selben Änderungssatz, `Scripts/test-vertrag.sh` grün; Spec #178 Entscheidung 5 präzisiert
- [ ] Ablauf im Simulator durchgespielt (Walk-Test mit Stand, den Henning bekommt), Bilder hell und dunkel
- [ ] `Meditationstimer iOS/CLAUDE.md` (Abschnitt Erinnerung) und `CLAUDE.md` (Diagnose-Zeile `next=`) ergänzt
- [ ] Abschlusskommentar im Issue mit D1 bis D14 einzeln und Beleg, Tabelle Angabe zu Wirkungstest, Bildern, Prüfgrenze, Verbleib F008

## Changelog

- 2026-12-07: AC-7 als „(nachgelagert)“ gekennzeichnet: Abschlusskommentar entsteht erst in der Validierung (Phase 7), Inhalt unverändert

- 2026-12-07: Formkorrektur ohne Inhaltsänderung: AC-Zeilen ohne Kästchen `[ ]`, damit die Prüfung sie erkennt; dritte App-Datei (`Meditationstimer_iOSApp.swift`, 3 DEBUG-Zeilen, Testaufbau AC-1) in Affected Files nachgetragen

- 2026-12-07: Zweite Validierung: Paarliste fest, Datumsprüfung Tageswechsel, Uhr für isDoneToday/cancelledToday, Restlücke und Umfang vereinheitlicht
- 2026-12-07: Validator-Befunde eingearbeitet (AC-2 Tageswechsel-Test mit `nowProvider`, D1–D14-Liste, 13 Paare, AC-5/AC-6 eindeutig, Restlücke präzisiert)
- 2026-12-07: Initial spec created (Issue #238, Epic #160, S10b/11, Variante A laut freigegebener Analyse)
