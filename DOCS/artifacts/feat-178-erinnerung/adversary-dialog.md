# Adversary Dialog — feat-178-erinnerung
Spec: DOCS/specs/features/feature-178-erinnerung.md
Datum: 2026-12-07 (zweite und letzte Runde, Vorrunde: adversary-dialog-runde1-broken.md)

## Checkliste

- [x] AC-1 Lieferprobe Zazen 25 + Tipp: PROVEN (UI testTapZazen25ReminderOpensZazen25 passed, adv2-ui-ReminderLieferungUITests.txt)
- [x] AC-2 Kraft zu Hause und Karte Schlaf-Check: PROVEN (UI testTapKraftZuHauseReminderOpensProgram, testTapSchlafCheckReminderOpensCard passed)
- [x] AC-3 Wenn-dann-Text, Uhrzeit, Wochentage: PROVEN (Diagnose liest jetzt den echten Mitteilungsspeicher; UI testWennDannAnkerPlannedRequestInDiagnosis, testTimeDifference..., testWeekdaysDifference..., testTextDifference... passed)
- [x] AC-4 erledigt entfällt: PROVEN (Unit ReminderDoneTests; UI testPlayedZazenSession..., testRealSessionOfZazen...AndSurvivesRestart passed)
- [x] AC-5 Dienst: PROVEN, Restgrenze F005 (LOW)
- [x] AC-6 Bestand, Limit 6: PROVEN (Unit-Suite 1048 grün)
- [x] AC-7 Liste ohne Auswahl, keine neuen Texte: PROVEN (test-178-umfang.sh mit merge-base: Picker weg, Localizable.xcstrings ohne Diff)
- [x] AC-8 Löschen: PROVEN (ReminderListUITests 4/4, LoeschenRueckfrageUITests 9/9)
- [x] AC-9 Abschluss, höchstens 250 Zeilen: PROVEN (248 hinzugefügte App-Zeilen, Funktionen unter 50 Zeilen; Server 937/937, Validator 913/913)
- [x] AC-10 Wirkung je Angabe: PROVEN (UI testTimeDifference/WeekdaysDifference/TextDifference passed)
- [x] AC-11 Kette input/delivery: PROVEN (Server 937 grün)
- [x] AC-12 echter Weg und Neustart: PROVEN (testRealSessionOfZazen...AndSurvivesRestart, testPlayedZazenSession... passed)
- [x] AC-13 ältere App: PROVEN (Server reminder-s10.test.ts)
- [x] AC-14 Ändern, Zurücknehmen, gelöschter Inhalt: PROVEN (F001 behoben: testDeletingZazenInAppRemovesPlannedRequestWithoutRestart und testDeletedZazenLeavesNoPlannedRequest passed)
- [x] AC-15 Prüfgrenze: PROVEN (F003 behoben: Diagnose liest pendingNotificationRequests; testDiagShowsPlannedZazenRequest passed)
- [x] Entscheidungen 1-12: PROVEN (8 jetzt auch über den App-Weg; 11 mit cancelledToday-Zeilen aus der Berechnung, siehe Runde 2 b)

## Dialog

### Runde 1
**Adversary:** Sind F001 bis F003 der Vorrunde wirklich behoben, ohne dass die Korrekturen Neues zerbrechen? Läufe selbst erzeugt: Unit-Suite über qa_gate (1048 bestanden, 0 fehlgeschlagen, 1 übersprungen = bestehender Fixtur-Altfall), UI ReminderLieferungUITests 16/16, ReminderListUITests 4/4, LoeschenRueckfrageUITests 9/9, ReminderTapUITests 8/8 (je `Test Case ... passed`, keine failed, jeder Fall Iteration 1), Server 937/937 (npm run test:local), Validator 913/913, test-178-umfang.sh mit BASE=merge-base alle ok. Zuerst die Löschwege (F001), dann die Diagnose (F003), dann der Snapshot (F002).
**Implementierer:** Belege im Code:
Code reference: Meditationstimer iOS/Tabs/MeditationTab.swift:214 — nach `savePresets()` im `onDelete` ruft die Zeile `SmartReminderEngine.shared.scheduleNotifications()`; die Neuplanung entfernt alle `activity-reminder-*` und plant nur Anfragen, deren Ziel in `knownItemIds` steht (SmartReminderEngine.plannedRequests), das gelöschte Preset ist dort weg.
Code reference: Meditationstimer iOS/Tabs/WorkoutTab.swift:180 — gleiches Muster beim Löschen eines Programms nach `saveSets()`.
Code reference: Meditationstimer iOS/Tracker/ChallengeTodayCard.swift:292 — Karte löschen: `deleteTracker`, `modelContext.save()`, danach Neuplanung; die Neuplanung liest über einen eigenen `ModelContext` aus dem gemeinsamen Container, darum steht das Speichern davor (Reihenfolge stimmt). Zeile 150 (Antwort schreiben): Neuplanung nach `save`, Karte heute erledigt.
Code reference: Meditationstimer iOS/Tracker/TrackerEditorSheet.swift:498 — Editor-Löschen: zusätzlich `try? modelContext.save()` vor der Neuplanung. Nebenwirkung des zusätzlichen save: nur früheres Festschreiben derselben Löschung, `dismiss()` folgt danach; kein zweiter Schreibweg (andere `delete`-Aufrufer: nur TrackerRow.swift:505 für einen Log, kein Karten-Tracker).
Code reference: Meditationstimer iOS/SmartRemindersView.swift:578 — `ReminderDiagnosis.text()` liest `UNUserNotificationCenter.pendingNotificationRequests()` (Präfix `activity-reminder-`), nicht die Berechnung. Das 1-s-Polling hängt in `.task` des Overlays, das nur unter `#if DEBUG` und nur mit `ProcessInfo.arguments.contains("uitest-notifications-diag")` eingebaut wird (SmartRemindersView.swift Zeile 161 bis 165); im Release-Build existiert die Struktur nicht.
Code reference: Meditationstimer iOS/Meditationstimer_iOSApp.swift:119 — `requestUITestNotifications()` steht in `#if DEBUG`, `guard` auf das Argument `uitest-notifications-diag`; ohne es keine Rechteanfrage. Der Aufruf (`.task`, Zeile 103) liegt ebenfalls im DEBUG-Block.
Code reference: Meditationstimer iOS/Models/ClaudeApply.swift:291 — Karte wird nur angenommen, wenn der Bestand-Snapshot `hasCard == true` hat oder die Lieferung einen Tracker mit `card != nil` trägt; Unit ReminderItemIdTests/testCardTargetOnTrackerWithoutCardIsTargetUnknown deckt Bestand (a) und gleiche Lieferung (b).
Code reference: Meditationstimer iOS/Models/ClaudeTrackerGateway.swift:38 — `snapshots()` setzt `hasCard: $0.card != nil` aus SwiftData.

### Runde 2
**Adversary:** Ränder der Korrekturen. (a) Altbestand: Tracker, die vor diesem Stand gespeichert wurden, haben im Snapshot kein Feld `hasCard`. Werden sie zu Unrecht abgelehnt? (b) Ist die Diagnose mit cancelledToday-Zeilen aus der Berechnung mit Entscheidung 11 / AC-15 vereinbar und begrenzt? (c) Gleichzeitige Neuplanungen (Löschen plus Tagebuch-Ereignis)? (d) Umfang und Funktionslängen. (e) Was bleibt auf der Dienstseite von F002?
**Implementierer:**
Code reference: Meditationstimer iOS/Models/ClaudeApply.swift:61 — (a) `hasCard: Bool? = nil` ist optional und dekodiert ohne das Feld. Snapshots werden aber nie gespeichert: `ClaudeStore.apply` baut `trackers` bei jeder Lieferung neu über `gateway.snapshots()` (ClaudeStore.swift:156 bis 173), `ClaudeApplyState.trackers` steht nicht in `claudeState`. Altbestand-Karten-Tracker bekommen deshalb das Feld aus `claudeOrigin.card` und werden nicht abgelehnt. Produktionsaufrufe übergeben immer den Gateway (Meditationstimer_iOSApp.swift:56, 139, 147; ClaudeSync.swift:78). Kein Fehler.
Code reference: Meditationstimer iOS/SmartReminderEngine.swift:452 — (b) `plannedRequests` markiert `cancelledToday`; die Diagnose hängt diese Anfragen als Zeilen mit Vermerk `cancelledToday` an, weil sie bewusst nicht angemeldet sind. Entscheidung 11 nennt genau diesen Vermerk; die angemeldeten Zeilen kommen aus dem System, nur der Vermerk aus der Regel. Begrenzt auf DEBUG plus Argument. Ein fehlendes Neuplanen zeigt sich, weil angemeldete Zeilen zusätzlich aus dem System stammen (Beleg: UI testDeletingZazenInAppRemovesPlannedRequestWithoutRestart). Vereinbar.
Code reference: Meditationstimer iOS/Models/ReminderRoute.swift:51 — Karte routet auf Tab Tracker, Rahmen `card-<itemId>` nur bei bekannter Karte; ContentView übergibt `cardEntries().keys`. Unit ReminderRouteTests grün.
Code reference: Meditationstimer iOS/Models/ClaudeDelivery.swift:367 — `readReminderTarget` (Zeilen 367 bis 380, unter 50 Zeilen), lehnt Doppelangabe ab, bildet `meditation` auf `breath` ab.
Code reference: Meditationstimer iOS/Models/SessionDiary.swift:64 — `hasSession`, `contains`, `recordSeed` (DEBUG-Seed ruft denselben `record`-Schreibweg).
Code reference: Meditationstimer iOS/Models/SmartReminder.swift:44 — neuer Fall `card` im synthetisch codierbaren Enum; Altbestand unverändert dekodierbar (testLegacyTargetsStillDecode grün).
Code reference: Meditationstimer iOS/ContentView.swift:169 — Routing mit Karten-Kennungen.
Code reference: Contracts/validator/src/index.ts:19 — `knownCards` im Prüfkontext.
Code reference: Contracts/validator/src/messages.ts:86 — Meldung `TARGET_UNKNOWN` mit Pfad und Ausweg.
Code reference: Contracts/validator/src/reminder.ts:18 — `collectTargetIds` zählt Tracker mit Karte (`text`) der Lieferung.
Code reference: server/src/write-tools.ts:105 — (e) `cardIds` zählt in der Abschrift weiterhin jeden Claude-Tracker, der Dienst kann Karte/keine Karte dort nicht unterscheiden (F005, LOW); die App lehnt dann mit TARGET_UNKNOWN ab, nichts wird still geplant.
Code reference: server/src/forms.ts:69 — Hinweistext nennt `itemId`, `card`, Wenn-dann-Satz.
Code reference: server/src/mcp.ts:101 — Werkzeugtext nennt `itemId`, `card`, Wenn-dann-Satz.
(c) Zwei nahe Aufrufe von `scheduleNotifications` rechnen aus demselben Zustand und räumen je zuerst ab; bestehendes Muster, Ergebnis gleich. (d) Umfang laut numstat 248 hinzugefügte App-Zeilen (ohne CLAUDE.md), Grenze 250; längste geänderte Funktionen (`plannedRequests` etwa 17, `ReminderDiagnosis.text` etwa 17, `scheduleNotifications` etwa 25 Zeilen) unter 50.

## Herkunft der Vorbedingungen

kein Sprachprofil konfiguriert (`precondition_origins.default_lang`).
Von Hand geprüft, Felder mit höchstens einer Produktions-Schreibstelle:
- `cancelledToday` (PlannedReminderRequest): Schreibstelle nur `SmartReminderEngine.plannedRequests`. Bedingung davor: Ziel hat eine Kennung (`targetItemId`) und `isDoneToday` (Tagebuch-Sitzung im Lookback-Fenster, bei Karten Eintrag am heutigen Kalendertag) und der Wochentag ist heute. Test für diesen Weg: Unit `ReminderDoneTests/testSessionBefore2000CancelsTodaysReminder`, `testCardEntryTodayCancelsCardReminder`; echter Weg UI `testRealSessionOfZazenCancelsTodaysNotificationAndSurvivesRestart`, `testPlayedZazenSessionCancelsTodaysNotification`.
- `ClaudeTrackerSnapshot.hasCard`: Schreibstellen `ClaudeApply.applyTracker` (aus `t.card != nil`) und `ClaudeTrackerGateway.snapshots` (aus `claudeOrigin.card`). Bedingung davor: Tracker kommt von Claude (`claudeOrigin` gesetzt). Test: Unit `ReminderItemIdTests/testCardTargetOnTrackerWithoutCardIsTargetUnknown`. Weg über Gateway im Bestand: Test über die Lieferung (b) in derselben Klasse; ein eigener Test für `snapshots()` mit echter SwiftData-Ablage: keiner (F007, LOW).
- Neuplanung nach Löschen eines Presets/Programms: Bedingung davor: Löschen im Editor bestätigt. Test: UI `testDeletingZazenInAppRemovesPlannedRequestWithoutRestart`. Neuplanung nach Löschen einer Karte/eines Trackers: Test: keiner (F007, LOW).

## Befunde

Finding:
  ID: F005
  Severity: LOW
  Category: edge_case
  Code reference: server/src/write-tools.ts:105
  Description: `cardIds` zählt in der Abschrift jeden Claude-Tracker als Karte (die Abschrift kennt die Karte nicht); der Dienst nimmt ein `card`-Ziel auf einen Tracker ohne Karte an.
  Spec requirement: Entscheidung 3 — `card` prüft gegen Tracker mit Karte.
  Conflict: Die Ablehnung kommt erst in der App (`ClaudeApply.swift:291`, TARGET_UNKNOWN) statt beim Einreichen; nichts wird still geplant (F002 der Vorrunde ist damit auf der App-Seite behoben). Im Code als Grenze kommentiert.
  Remediation: Kartenangabe in die Abschrift aufnehmen und serverseitig prüfen.

Finding:
  ID: F006
  Severity: LOW
  Category: anti_pattern
  Code reference: Tests/release/test-178-umfang.sh:9
  Description: Das Prüfskript vergleicht standardmäßig gegen `origin/main`. Ist `origin/main` weitergezogen, meldet es 259 Zeilen und einen Diff in Localizable.xcstrings (Fremdänderungen), mit BASE=merge-base 83d13d8 alle ok (248 Zeilen). Der Abstand zur Grenze beträgt nur 2 Zeilen.
  Spec requirement: AC-9 — höchstens 250 Zeilen, Localizable unverändert.
  Conflict: Falsch-Rot gegen einen fremden Stand; kein Fehler im Produkt.
  Remediation: Standard-BASE auf `git merge-base origin/main HEAD` setzen.

Finding:
  ID: F007
  Severity: LOW
  Category: edge_case
  Code reference: Meditationstimer iOS/Tracker/ChallengeTodayCard.swift:292
  Description: Die Neuplanung beim Löschen einer Karte (auch TrackerEditorSheet.swift:498) und `ClaudeTrackerGateway.snapshots()` mit echter Ablage haben keinen eigenen automatischen Test; der Code folgt dem durch UI-Test belegten Preset-Muster.
  Spec requirement: AC-14 / Entscheidung 8 — gelöschter Zielinhalt: nichts mehr geplant.
  Conflict: Belegt ist der Preset-Weg, nicht der Karten-Weg.
  Remediation: UI-Test mit Karten-Tracker löschen und Diagnose prüfen (Folgeticket).

Code reference: Meditationstimer iOS/Models/ClaudeApply.swift:291
Code reference: Contracts/validator/src/reminder.ts:18

## Nachprüfung nach Abgleich mit main

Geprüft gegen 6635a19 (#177). Eigene Läufe: `cd server && npm run -s test:local` = 967 Tests, 966 pass, 0 fail, 1 skipped; `./Scripts/test-vertrag.sh` = Checks: 8 passed.

Confirmation:
  AC: AC-3 / #177-Verträglichkeit applyTracker
  Evidence: Die #177-Prüfung „Quelle Tracker muss bekannt sein“ steht unverändert vor dem Snapshot; der Snapshot trägt zusätzlich `hasCard: t.card != nil` (#178). Beide Änderungen beeinflussen sich nicht (Ablehnung kommt vor dem Schreiben).
  Status: CONFIRMED
Code reference: Meditationstimer iOS/Models/ClaudeApply.swift:354

Confirmation:
  AC: #178 Kartenziel
  Evidence: `resolveReminderTarget` Fall "card" und `.card` in applyReminder sind erhalten; Snapshot-Feld `hasCard` optional, alte Bestände (nil) gelten als ohne Karte, wie dokumentiert.
  Status: CONFIRMED
Code reference: Meditationstimer iOS/Models/ClaudeApply.swift:293

Confirmation:
  AC: Seed-Pfade
  Evidence: seedUITestSession enthält beide Pfade: UITEST_SEED_ITEM (früher Rückkehr, kein Health) und UITEST_SEED_RESET ab Wochenbeginn (`WeekRhythm.weekDays(...).first`, #177). Doc-Kommentar nennt beide; requestUITestNotifications (#178) ist als Task eingehängt.
  Status: CONFIRMED
Code reference: Meditationstimer iOS/Meditationstimer_iOSApp.swift:161

Confirmation:
  AC: usesV2
  Evidence: `isStagePlan` (#177) und `itemTarget` (#178) stehen beide in der Rückgabe-Disjunktion; Kommentar nennt beide; Snapshot.cards und knownCards in check() sind erhalten.
  Status: CONFIRMED
Code reference: server/src/write-tools.ts:131

Confirmation:
  AC: CLAUDE.md Startargumente
  Evidence: Die uitest-seed-session-Zeile trägt #177-Wochenbeginn und #178 UITEST_SEED_ITEM; uitest-notifications-diag ist ergänzt; nichts aus main verloren (Diff gegen 6635a19 nur additiv).
  Status: CONFIRMED
Code reference: CLAUDE.md:143

Confirmation:
  AC: AC-11 Vertrag / Paare
  Evidence: vertrag.test.ts übernimmt PAIR_KEYS aus main (delivery, variants, update, withdraw) und deckt damit S10-Paare mit `delivery` ab; Test „s10 pairs“ prüft die vier Paare inkl. valid/-Kopie. test-vertrag.sh zählt S10-Paare mit delivery gemeinsam als eine Lieferprobe (Ausnahme nur für S10).
  Status: CONFIRMED
Code reference: server/test/vertrag.test.ts:30
Code reference: Scripts/test-vertrag.sh:217

Finding:
  ID: F-N1
  Severity: LOW
  Category: edge_case
  Code reference: server/test/vertrag.test.ts:268
  Description: Der Test „Ablehnung: nur bekannte neue Felder…“ überspringt (t.skip), wenn keine Beispieldatei deliverableToday false trägt. Aktuell trägt keine eine solche Markierung (0 Dateien), also läuft der Test nie.
  Spec requirement: AC-11 — Beispiele sind lieferbar
  Conflict: Kein Verstoß; Endzustand des Vertrags (alle Schritte lieferbar). Der Skip ist angemessen, aber die Ablehnungsprüfung ist damit inaktiv, bis wieder ein nicht lieferbares Beispiel entsteht. Das Ablehnungsverhalten selbst bleibt durch die Fehlerfall-Tests (reps 0 usw.) abgedeckt.
  Remediation: Keine nötig; der Skip nennt seinen Grund.

Ergebnis: Zusammenführung korrekt, nichts aus #177 oder #178 verloren, keine gegenseitige Störung.

## Nachprüfung nach zweitem Abgleich (791244b)

Änderung seit der letzten Prüfung: erneuter Abgleich mit main (#229 Schnitt 0). Einziger Textkonflikt war CLAUDE.md; alles andere wurde automatisch zusammengeführt und hier gegen `git diff 791244b` gelesen.

Code reference: CLAUDE.md:143 — Zeile `uitest-seed-session` enthält beide Ergänzungen: `UITEST_SEED_DAYS_AGO` (#229, inkl. 12:00-Regel und Reset ab Wochenbeginn) und `UITEST_SEED_ITEM` (#178, Tagebuch-Sitzung, Neuplanung). Keine Konfliktmarker. Zeile 144 `uitest-notifications-diag` (#178) vorhanden. CONFIRMED.

Code reference: Meditationstimer iOS/Meditationstimer_iOSApp.swift:161 — `UITEST_SEED_ITEM` kehrt vor dem Health-Zweig zurück; der Health-Zweig (Zeile 168 bis 190) liest `UITEST_SEED_MINUTES` und `UITEST_SEED_DAYS_AGO` parallel (fehlt = 0), Reset ab Wochenbeginn, Folge je Tag. Die Wege schließen sich aus, keine gemeinsame Variable, keine gegenseitige Störung. CONFIRMED.

Code reference: Meditationstimer iOS/Tracker/ChallengeTodayCard.swift:162 — Neuplanung nach erfolgreichem `save` (Karte heute erledigt); Zeile 247 `reminderHighlight`; Zeile 309 Neuplanung nach `deleteTracker` und `save` (Reihenfolge stimmt, Planung liest aus dem gespeicherten Stand). #229 hat hier nichts verdrängt. CONFIRMED.

Code reference: server/src/write-tools.ts:133 — `usesV2` erkennt Erinnerungsziel (`type` und `itemId` ohne `kind`) als Fassung 2; Zeile 51 `cards` im Snapshot, Zeile 105 `cardIds`, Zeile 152 `knownCards` an den Prüfer übergeben. Passt zu `knownCards` in Contracts/validator/src/index.ts:19 und :381. CONFIRMED.

Code reference: Meditationstimer iOS/Models/ClaudeTrackerGateway.swift:38 — `snapshots()` setzt `hasCard: $0.card != nil`; Feld optional in ClaudeApply.swift:67, Verbraucher ClaudeApply.swift:295. CONFIRMED.

Code reference: Contracts/validator/src/messages.ts:1 — automatisch zusammengeführt, `git diff 791244b` ohne Auffälligkeit; Validator 976 bestanden, 0 fehlgeschlagen, 1 übersprungen (Vorlauf post-rebase2).

Code reference: DOCS/vertrag/lieferformat.md:1 — automatisch zusammengeführt; Vertragsprüfung ok (Vorlauf post-rebase2).

Eigener Lauf: `cd server && npm run -s test:local` ergibt tests 977, pass 976, fail 0, skipped 1 (Zahl weicht von der gemeldeten 969 ab, weil Tests aus #229 und #178 beide enthalten sind; kein Fehlschlag). Unit 1087/0 laut qa-gate-final.txt (nicht neu ausgeführt).

Neue Befunde: keine. Offene LOW-Befunde der Vorrunden (F004 bis F007) unverändert.

## Verdict

**VERIFIED**

F001 bis F003 der Vorrunde sind behoben und belegt (UI-Tests im echten Weg ohne Neustart, Diagnose aus dem Mitteilungsspeicher, Karten-Snapshot mit `hasCard`). F004 bleibt als bestehendes Muster. Neu nur LOW-Befunde (F005 bis F007).
Tests: Unit 1048 bestanden, 0 fehlgeschlagen, 1 übersprungen (bestehender Fixtur-Altfall); UI 37 bestanden (16 + 4 + 9 + 8), 0 fehlgeschlagen; Server 937/937; Validator 913/913; Umfang 248 Zeilen.

## Geprüfte Dateien

- sha256:a4cce5212dcac78f05a3d691b968109c3d3f1140fc7f994e2224854c2f117cfd  Contracts/validator/src/index.ts
- sha256:45e4bbc702e836ec3231faf87c4a2c106b1288384464afab77487ba1f39e31f1  Contracts/validator/src/messages.ts
- sha256:17c618a671657c0ca675fddda935d1fd5c43e1fe999407c25d283c2b30813d41  Contracts/validator/src/reminder.ts
- sha256:f54ee7482dc8e1909f13ec51a31bc577e87da7f35e2452423aba9e54c614fe2b  Meditationstimer iOS/ContentView.swift
- sha256:aaa02b6c4708e3a9f3378a53b566717f63ae8bca94add0cb82efed2642bad1e5  Meditationstimer iOS/Meditationstimer_iOSApp.swift
- sha256:5eb28dafb24f38cd7084b36a8e350a0bc831c08f3a46fb1d4e64febedf6ab31b  Meditationstimer iOS/Models/ClaudeApply.swift
- sha256:8ab2476b5deef04634bbf84a52d799db469c7d5abd2f10834ce81f14a03c1069  Meditationstimer iOS/Models/ClaudeDelivery.swift
- sha256:c19d2901611dbcc3a35ac316e765d1fcd6d19a9f25effdcd8254ba16eccc5256  Meditationstimer iOS/Models/ClaudeTrackerGateway.swift
- sha256:54473535b646589245055851e898061d645d3c587a00254be42f7a078a584281  Meditationstimer iOS/Models/ReminderRoute.swift
- sha256:106c2e8e1a996307655757fac8040e2d38bb9150736f98acb65e7ba0e02d89ee  Meditationstimer iOS/Models/SessionDiary.swift
- sha256:5e469ec8eadb55d989a88f01f9cf81f4888db8f59f870abda265a693b96913cc  Meditationstimer iOS/Models/SmartReminder.swift
- sha256:847c7f98244752b6a32870bf4c5e32a9377e02e3ee3baa68fd573cfc67f343ab  Meditationstimer iOS/SmartReminderEngine.swift
- sha256:23dfdc4844365129362c88897cb5a7758501feafc796dd0362bf0cca563b33f4  Meditationstimer iOS/SmartRemindersView.swift
- sha256:a27fe5813c156744bccfdb114364032ef929b49a43281a8ca7e3f1fa56d067b4  Meditationstimer iOS/Tabs/MeditationTab.swift
- sha256:b1f847d474facbcd672b182609a6c48fa49dc9e4594895ba51002d6aa40c2b9d  Meditationstimer iOS/Tabs/WorkoutTab.swift
- sha256:d567927aa1a71c6e7194afc5b3397032247544fc59a2c3c8c0f0b092ab124c58  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
- sha256:ea6e0a0396a3eeb05489794b48c3363a5f918666225a36be12c356519ff4e202  Meditationstimer iOS/Tracker/TrackerEditorSheet.swift
- sha256:f468e4cd6ca0632b95e3dd82fa946b4ef606039294a0b9e351d1b68c53dfef57  Tests/release/test-178-umfang.sh
- sha256:e15cc0130b2ca7447d952aca48139bfb68b45f8acb287644d56240c7e936da08  server/src/forms.ts
- sha256:9a51974d3c929398ca67fe964a66e1e2d64c1073ad0ad71181c009876d0e8353  server/src/mcp.ts
- sha256:0225b132778d50adbcf781699abd96f2022aa4ccce3d7ca578463c8a7a200fcc  server/src/write-tools.ts

## Prüfbasis

- base: 83d13d8e2d97b1e130e9a2179b34d1b85bb1a291
- blob:9cc1ef598a9c6f6cd06454b08b7cd4b5161f7874  Contracts/validator/src/index.ts
- blob:38ff90fa546cd556b7a6dd59b8273398c38706cf  Contracts/validator/src/messages.ts
- blob:bb1a60015ad143ca62b5ab7bb115ba670b765642  Contracts/validator/src/reminder.ts
- blob:b880ffd5ed24f5a65e5719d41bb3498fc4b4e826  Meditationstimer iOS/ContentView.swift
- blob:dd0f96ed491f3806ff5d540eb6a8814ac4195b61  Meditationstimer iOS/Meditationstimer_iOSApp.swift
- blob:5ecc5c222cb4d6978f7a173c68e7f90d73cdfd09  Meditationstimer iOS/Models/ClaudeApply.swift
- blob:632f582ccd5eed80777e952818b102147172b1a6  Meditationstimer iOS/Models/ClaudeDelivery.swift
- blob:468a6da9cb6814ecea8ddb8af55d61aa2f590f42  Meditationstimer iOS/Models/ClaudeTrackerGateway.swift
- blob:e80b94c339829abbd1ea67094e74dcfc93d260e2  Meditationstimer iOS/Models/ReminderRoute.swift
- blob:56fb2fe13cfeede00cd843a135dbf2eddd07f5c6  Meditationstimer iOS/Models/SessionDiary.swift
- blob:511ae1fb2663886a6d3732a9c7267ab5df97e0a7  Meditationstimer iOS/Models/SmartReminder.swift
- blob:f5681b18a9eaa6fe069803bea7fc5bd399acfa40  Meditationstimer iOS/SmartReminderEngine.swift
- blob:13bae798cef7f25fd4a1774ced7f94852ca13c5b  Meditationstimer iOS/SmartRemindersView.swift
- blob:a71378a7856f976a33325e0b820a8933b3a030f6  Meditationstimer iOS/Tabs/MeditationTab.swift
- blob:9a02ebceba6efa552231f907a6c36fbd068d15a3  Meditationstimer iOS/Tabs/WorkoutTab.swift
- blob:4a92e6852d2252cab3f109d53362c89480928cdf  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
- blob:759697bbe282d67c57a1d1ca44637b6d8d6f2f8a  Meditationstimer iOS/Tracker/TrackerEditorSheet.swift
- blob:31cd0bb9e4a0fe277675bd7a1124712edc396924  Tests/release/test-178-umfang.sh
- blob:ce689a266d92c389bf67b024854124916120c1cf  server/src/forms.ts
- blob:c7db5730d0abd24fe728efefe7da1e056c4f282f  server/src/mcp.ts
- blob:ec96c569d04c7322b931f67f7502e6e95520a321  server/src/write-tools.ts
- fp:2a0432fe9a37f382fc1d6c7860d6d6bf46cb22be913ee4e44c51a95467c98dbd  Contracts/validator/src/index.ts
- fp:4245fa16489bbf5215d8e5076919389b91bb4b7fe1d9b0dca31f1e9a37abc16c  Contracts/validator/src/messages.ts
- fp:0e31c86427d2a4b7ee8b4c56af8fe3b2fb77ee068068cbd9ee9dd800aae2192b  Contracts/validator/src/reminder.ts
- fp:ac9093473f13b61277c7e92da91178f7a0131f9e49c2f8fbdfc81432c7a5a9f0  Meditationstimer iOS/ContentView.swift
- fp:dbdce824bab158d25fdf14610e062e4d0970595195e38cb9425f7435cc98e610  Meditationstimer iOS/Meditationstimer_iOSApp.swift
- fp:1b84401a7fdc9995b6c811c87bd586e97e9df7d65ecc2c8cfe0592e46fe23622  Meditationstimer iOS/Models/ClaudeApply.swift
- fp:3a3135ef9af3cbe1d5acf03e8a5880ee95626338f9effcf5116a1a52a89374b6  Meditationstimer iOS/Models/ClaudeDelivery.swift
- fp:438d0bdd655f118d5d3f9bf2f7570f85d81846ede5a8f4c96daf28c221df8e43  Meditationstimer iOS/Models/ClaudeTrackerGateway.swift
- fp:9026c52267abd98dfa7ba5141a6e0e38c2017681f886105a4853dfb88893f640  Meditationstimer iOS/Models/ReminderRoute.swift
- fp:7cde38b6d16884b30df2f3c83b76624c24b23641d07c13ede509d13c81a18ceb  Meditationstimer iOS/Models/SessionDiary.swift
- fp:558c13228e32faf0a31cc1e034e63a05ddbfc1127fd15210ceb469ef5f96c34b  Meditationstimer iOS/Models/SmartReminder.swift
- fp:267a357d637c974b27ea0dcc3fcf47fce3b40d8c9a848fde4412ed867cecd125  Meditationstimer iOS/SmartReminderEngine.swift
- fp:f211e856835bb288de948004cad7f508fdf07f98abeb77cbda1c2023f0731b55  Meditationstimer iOS/SmartRemindersView.swift
- fp:f54d78e77e7ab551b6b30b0f31d5e942fe523f1233716f4f589cbd15a25fef80  Meditationstimer iOS/Tabs/MeditationTab.swift
- fp:f54d78e77e7ab551b6b30b0f31d5e942fe523f1233716f4f589cbd15a25fef80  Meditationstimer iOS/Tabs/WorkoutTab.swift
- fp:356e1dd780c50e4b24c7e3e6edb96f5b740a85eaf258500324e40c51c5aeafd6  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
- fp:c8704a3061fa91ffac9d7a06cc863f5a3bace2f2113a18150e7d09dcf667f886  Meditationstimer iOS/Tracker/TrackerEditorSheet.swift
- fp:fd5bad682fc38055bdf84db8c0504d214a918682de6bd8a715c1de37cdfaa595  Tests/release/test-178-umfang.sh
- fp:c7b9ee7d4384c69bd92e7bc4834d420a24171fbc08281021c3dc5524bda26d19  server/src/forms.ts
- fp:5d1bcfdaaa5e03480971fa66f3033d3410ec5b34aeb84e1d255db30d1e0ff967  server/src/mcp.ts
- fp:23e7798cb7036ae94cabf915c639415fc9880854b2c2cf12d93b8b7ec469682b  server/src/write-tools.ts

## Geprüfte Dateien

- sha256:a4cce5212dcac78f05a3d691b968109c3d3f1140fc7f994e2224854c2f117cfd  Contracts/validator/src/index.ts
- sha256:45e4bbc702e836ec3231faf87c4a2c106b1288384464afab77487ba1f39e31f1  Contracts/validator/src/messages.ts
- sha256:17c618a671657c0ca675fddda935d1fd5c43e1fe999407c25d283c2b30813d41  Contracts/validator/src/reminder.ts
- sha256:f54ee7482dc8e1909f13ec51a31bc577e87da7f35e2452423aba9e54c614fe2b  Meditationstimer iOS/ContentView.swift
- sha256:aaa02b6c4708e3a9f3378a53b566717f63ae8bca94add0cb82efed2642bad1e5  Meditationstimer iOS/Meditationstimer_iOSApp.swift
- sha256:5eb28dafb24f38cd7084b36a8e350a0bc831c08f3a46fb1d4e64febedf6ab31b  Meditationstimer iOS/Models/ClaudeApply.swift
- sha256:8ab2476b5deef04634bbf84a52d799db469c7d5abd2f10834ce81f14a03c1069  Meditationstimer iOS/Models/ClaudeDelivery.swift
- sha256:c19d2901611dbcc3a35ac316e765d1fcd6d19a9f25effdcd8254ba16eccc5256  Meditationstimer iOS/Models/ClaudeTrackerGateway.swift
- sha256:54473535b646589245055851e898061d645d3c587a00254be42f7a078a584281  Meditationstimer iOS/Models/ReminderRoute.swift
- sha256:106c2e8e1a996307655757fac8040e2d38bb9150736f98acb65e7ba0e02d89ee  Meditationstimer iOS/Models/SessionDiary.swift
- sha256:5e469ec8eadb55d989a88f01f9cf81f4888db8f59f870abda265a693b96913cc  Meditationstimer iOS/Models/SmartReminder.swift
- sha256:847c7f98244752b6a32870bf4c5e32a9377e02e3ee3baa68fd573cfc67f343ab  Meditationstimer iOS/SmartReminderEngine.swift
- sha256:23dfdc4844365129362c88897cb5a7758501feafc796dd0362bf0cca563b33f4  Meditationstimer iOS/SmartRemindersView.swift
- sha256:a27fe5813c156744bccfdb114364032ef929b49a43281a8ca7e3f1fa56d067b4  Meditationstimer iOS/Tabs/MeditationTab.swift
- sha256:b1f847d474facbcd672b182609a6c48fa49dc9e4594895ba51002d6aa40c2b9d  Meditationstimer iOS/Tabs/WorkoutTab.swift
- sha256:d567927aa1a71c6e7194afc5b3397032247544fc59a2c3c8c0f0b092ab124c58  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
- sha256:ea6e0a0396a3eeb05489794b48c3363a5f918666225a36be12c356519ff4e202  Meditationstimer iOS/Tracker/TrackerEditorSheet.swift
- sha256:f468e4cd6ca0632b95e3dd82fa946b4ef606039294a0b9e351d1b68c53dfef57  Tests/release/test-178-umfang.sh
- sha256:e15cc0130b2ca7447d952aca48139bfb68b45f8acb287644d56240c7e936da08  server/src/forms.ts
- sha256:9a51974d3c929398ca67fe964a66e1e2d64c1073ad0ad71181c009876d0e8353  server/src/mcp.ts
- sha256:0225b132778d50adbcf781699abd96f2022aa4ccce3d7ca578463c8a7a200fcc  server/src/write-tools.ts

## Prüfbasis

- base: 83d13d8e2d97b1e130e9a2179b34d1b85bb1a291
- blob:9cc1ef598a9c6f6cd06454b08b7cd4b5161f7874  Contracts/validator/src/index.ts
- blob:38ff90fa546cd556b7a6dd59b8273398c38706cf  Contracts/validator/src/messages.ts
- blob:bb1a60015ad143ca62b5ab7bb115ba670b765642  Contracts/validator/src/reminder.ts
- blob:b880ffd5ed24f5a65e5719d41bb3498fc4b4e826  Meditationstimer iOS/ContentView.swift
- blob:dd0f96ed491f3806ff5d540eb6a8814ac4195b61  Meditationstimer iOS/Meditationstimer_iOSApp.swift
- blob:5ecc5c222cb4d6978f7a173c68e7f90d73cdfd09  Meditationstimer iOS/Models/ClaudeApply.swift
- blob:632f582ccd5eed80777e952818b102147172b1a6  Meditationstimer iOS/Models/ClaudeDelivery.swift
- blob:468a6da9cb6814ecea8ddb8af55d61aa2f590f42  Meditationstimer iOS/Models/ClaudeTrackerGateway.swift
- blob:e80b94c339829abbd1ea67094e74dcfc93d260e2  Meditationstimer iOS/Models/ReminderRoute.swift
- blob:56fb2fe13cfeede00cd843a135dbf2eddd07f5c6  Meditationstimer iOS/Models/SessionDiary.swift
- blob:511ae1fb2663886a6d3732a9c7267ab5df97e0a7  Meditationstimer iOS/Models/SmartReminder.swift
- blob:f5681b18a9eaa6fe069803bea7fc5bd399acfa40  Meditationstimer iOS/SmartReminderEngine.swift
- blob:13bae798cef7f25fd4a1774ced7f94852ca13c5b  Meditationstimer iOS/SmartRemindersView.swift
- blob:a71378a7856f976a33325e0b820a8933b3a030f6  Meditationstimer iOS/Tabs/MeditationTab.swift
- blob:9a02ebceba6efa552231f907a6c36fbd068d15a3  Meditationstimer iOS/Tabs/WorkoutTab.swift
- blob:4a92e6852d2252cab3f109d53362c89480928cdf  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
- blob:759697bbe282d67c57a1d1ca44637b6d8d6f2f8a  Meditationstimer iOS/Tracker/TrackerEditorSheet.swift
- blob:31cd0bb9e4a0fe277675bd7a1124712edc396924  Tests/release/test-178-umfang.sh
- blob:ce689a266d92c389bf67b024854124916120c1cf  server/src/forms.ts
- blob:c7db5730d0abd24fe728efefe7da1e056c4f282f  server/src/mcp.ts
- blob:ec96c569d04c7322b931f67f7502e6e95520a321  server/src/write-tools.ts
- fp:2a0432fe9a37f382fc1d6c7860d6d6bf46cb22be913ee4e44c51a95467c98dbd  Contracts/validator/src/index.ts
- fp:4245fa16489bbf5215d8e5076919389b91bb4b7fe1d9b0dca31f1e9a37abc16c  Contracts/validator/src/messages.ts
- fp:0e31c86427d2a4b7ee8b4c56af8fe3b2fb77ee068068cbd9ee9dd800aae2192b  Contracts/validator/src/reminder.ts
- fp:ac9093473f13b61277c7e92da91178f7a0131f9e49c2f8fbdfc81432c7a5a9f0  Meditationstimer iOS/ContentView.swift
- fp:dbdce824bab158d25fdf14610e062e4d0970595195e38cb9425f7435cc98e610  Meditationstimer iOS/Meditationstimer_iOSApp.swift
- fp:1b84401a7fdc9995b6c811c87bd586e97e9df7d65ecc2c8cfe0592e46fe23622  Meditationstimer iOS/Models/ClaudeApply.swift
- fp:3a3135ef9af3cbe1d5acf03e8a5880ee95626338f9effcf5116a1a52a89374b6  Meditationstimer iOS/Models/ClaudeDelivery.swift
- fp:438d0bdd655f118d5d3f9bf2f7570f85d81846ede5a8f4c96daf28c221df8e43  Meditationstimer iOS/Models/ClaudeTrackerGateway.swift
- fp:9026c52267abd98dfa7ba5141a6e0e38c2017681f886105a4853dfb88893f640  Meditationstimer iOS/Models/ReminderRoute.swift
- fp:7cde38b6d16884b30df2f3c83b76624c24b23641d07c13ede509d13c81a18ceb  Meditationstimer iOS/Models/SessionDiary.swift
- fp:558c13228e32faf0a31cc1e034e63a05ddbfc1127fd15210ceb469ef5f96c34b  Meditationstimer iOS/Models/SmartReminder.swift
- fp:267a357d637c974b27ea0dcc3fcf47fce3b40d8c9a848fde4412ed867cecd125  Meditationstimer iOS/SmartReminderEngine.swift
- fp:f211e856835bb288de948004cad7f508fdf07f98abeb77cbda1c2023f0731b55  Meditationstimer iOS/SmartRemindersView.swift
- fp:f54d78e77e7ab551b6b30b0f31d5e942fe523f1233716f4f589cbd15a25fef80  Meditationstimer iOS/Tabs/MeditationTab.swift
- fp:f54d78e77e7ab551b6b30b0f31d5e942fe523f1233716f4f589cbd15a25fef80  Meditationstimer iOS/Tabs/WorkoutTab.swift
- fp:356e1dd780c50e4b24c7e3e6edb96f5b740a85eaf258500324e40c51c5aeafd6  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
- fp:c8704a3061fa91ffac9d7a06cc863f5a3bace2f2113a18150e7d09dcf667f886  Meditationstimer iOS/Tracker/TrackerEditorSheet.swift
- fp:fd5bad682fc38055bdf84db8c0504d214a918682de6bd8a715c1de37cdfaa595  Tests/release/test-178-umfang.sh
- fp:c7b9ee7d4384c69bd92e7bc4834d420a24171fbc08281021c3dc5524bda26d19  server/src/forms.ts
- fp:5d1bcfdaaa5e03480971fa66f3033d3410ec5b34aeb84e1d255db30d1e0ff967  server/src/mcp.ts
- fp:23e7798cb7036ae94cabf915c639415fc9880854b2c2cf12d93b8b7ec469682b  server/src/write-tools.ts

## Geprüfte Dateien

- sha256:d91f5d79617c0943fad6ea73505fbefa5bdab105479a5f9549daa4e493661a0c  CLAUDE.md
- sha256:a4cce5212dcac78f05a3d691b968109c3d3f1140fc7f994e2224854c2f117cfd  Contracts/validator/src/index.ts
- sha256:83da7aa9e2c3a8f4be8afa6d591980be0b04fe2fe78cafcea6675fab405be0f4  Contracts/validator/src/messages.ts
- sha256:17c618a671657c0ca675fddda935d1fd5c43e1fe999407c25d283c2b30813d41  Contracts/validator/src/reminder.ts
- sha256:f54ee7482dc8e1909f13ec51a31bc577e87da7f35e2452423aba9e54c614fe2b  Meditationstimer iOS/ContentView.swift
- sha256:239c9bb6420a94c0ee38165f98fdf3c0dce20119f9ee767e884f174ffe2bb9a1  Meditationstimer iOS/Meditationstimer_iOSApp.swift
- sha256:016a7f9dd1b86ceac2197906477efbc11b5010bafc94684d3149c2df01d1b535  Meditationstimer iOS/Models/ClaudeApply.swift
- sha256:93bb47186f12f3c6c4e1432716364cd951b6a07ee8a1cb568d1368de7ecb72cb  Meditationstimer iOS/Models/ClaudeDelivery.swift
- sha256:c19d2901611dbcc3a35ac316e765d1fcd6d19a9f25effdcd8254ba16eccc5256  Meditationstimer iOS/Models/ClaudeTrackerGateway.swift
- sha256:54473535b646589245055851e898061d645d3c587a00254be42f7a078a584281  Meditationstimer iOS/Models/ReminderRoute.swift
- sha256:106c2e8e1a996307655757fac8040e2d38bb9150736f98acb65e7ba0e02d89ee  Meditationstimer iOS/Models/SessionDiary.swift
- sha256:5e469ec8eadb55d989a88f01f9cf81f4888db8f59f870abda265a693b96913cc  Meditationstimer iOS/Models/SmartReminder.swift
- sha256:847c7f98244752b6a32870bf4c5e32a9377e02e3ee3baa68fd573cfc67f343ab  Meditationstimer iOS/SmartReminderEngine.swift
- sha256:23dfdc4844365129362c88897cb5a7758501feafc796dd0362bf0cca563b33f4  Meditationstimer iOS/SmartRemindersView.swift
- sha256:a27fe5813c156744bccfdb114364032ef929b49a43281a8ca7e3f1fa56d067b4  Meditationstimer iOS/Tabs/MeditationTab.swift
- sha256:b1f847d474facbcd672b182609a6c48fa49dc9e4594895ba51002d6aa40c2b9d  Meditationstimer iOS/Tabs/WorkoutTab.swift
- sha256:1688cb0c045471a37938496b82d9c554a48f0c6cef868d802c511b4847c91256  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
- sha256:ea6e0a0396a3eeb05489794b48c3363a5f918666225a36be12c356519ff4e202  Meditationstimer iOS/Tracker/TrackerEditorSheet.swift
- sha256:4c36dd1a2f301b56a71dfbb470f791ad010d13a85c4c0ff0cff8e92739d88455  Scripts/test-vertrag.sh
- sha256:f468e4cd6ca0632b95e3dd82fa946b4ef606039294a0b9e351d1b68c53dfef57  Tests/release/test-178-umfang.sh
- sha256:485c42c465196a0bf9b7dac3fa1547189260afaa013fce7aa5fa808e900e0030  server/src/forms.ts
- sha256:e325ec012d78e5b89a14906613b09d1ff0d9b969e766f69daaf0ca3e65429fe3  server/src/mcp.ts
- sha256:f89c661822ddca18e1f27079cd2f554fd8f02f314d2244b6cce135f1f961bc9c  server/src/write-tools.ts
- sha256:97f0a980489e5c8c440d7697741c4437b97f516dd6dd843a9e7e6f6e3feaaa71  server/test/vertrag.test.ts

## Prüfbasis

- base: 6635a1995c0f7aa8c71ded6459552f8c20b1dca8
- blob:505e697444f847f2a2e1b514fc5ee9988e7638be  CLAUDE.md
- blob:9cc1ef598a9c6f6cd06454b08b7cd4b5161f7874  Contracts/validator/src/index.ts
- blob:3ddef9dd668f13bda0f568c7c73a67ade59238ae  Contracts/validator/src/messages.ts
- blob:bb1a60015ad143ca62b5ab7bb115ba670b765642  Contracts/validator/src/reminder.ts
- blob:b880ffd5ed24f5a65e5719d41bb3498fc4b4e826  Meditationstimer iOS/ContentView.swift
- blob:1810d4d272ee4ff76999194554b8fe1bfbd0a48e  Meditationstimer iOS/Meditationstimer_iOSApp.swift
- blob:b0c8083f482ea28fdd694ec38d03eac3ad52790e  Meditationstimer iOS/Models/ClaudeApply.swift
- blob:3eabf070d98ff31cae4d55d5456f0759d1f56078  Meditationstimer iOS/Models/ClaudeDelivery.swift
- blob:468a6da9cb6814ecea8ddb8af55d61aa2f590f42  Meditationstimer iOS/Models/ClaudeTrackerGateway.swift
- blob:e80b94c339829abbd1ea67094e74dcfc93d260e2  Meditationstimer iOS/Models/ReminderRoute.swift
- blob:56fb2fe13cfeede00cd843a135dbf2eddd07f5c6  Meditationstimer iOS/Models/SessionDiary.swift
- blob:511ae1fb2663886a6d3732a9c7267ab5df97e0a7  Meditationstimer iOS/Models/SmartReminder.swift
- blob:f5681b18a9eaa6fe069803bea7fc5bd399acfa40  Meditationstimer iOS/SmartReminderEngine.swift
- blob:13bae798cef7f25fd4a1774ced7f94852ca13c5b  Meditationstimer iOS/SmartRemindersView.swift
- blob:a71378a7856f976a33325e0b820a8933b3a030f6  Meditationstimer iOS/Tabs/MeditationTab.swift
- blob:9a02ebceba6efa552231f907a6c36fbd068d15a3  Meditationstimer iOS/Tabs/WorkoutTab.swift
- blob:6c5dc3bfc753b0cb72fc1503369836959818a80e  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
- blob:759697bbe282d67c57a1d1ca44637b6d8d6f2f8a  Meditationstimer iOS/Tracker/TrackerEditorSheet.swift
- blob:6a00eabe46b5b00194e2bd1506a756367f02d128  Scripts/test-vertrag.sh
- blob:31cd0bb9e4a0fe277675bd7a1124712edc396924  Tests/release/test-178-umfang.sh
- blob:711e3bc1d765ce9303ac7c31c4356ed4104ebc49  server/src/forms.ts
- blob:fdba97fc53552b169cab3b36725f64e4b7acec6d  server/src/mcp.ts
- blob:d8184f245674ee0147e86104c631f2cb1b9b0f18  server/src/write-tools.ts
- blob:8fe2c4f7127f16be4de57ff2ad9bec697653234e  server/test/vertrag.test.ts
- fp:dcd333bb6752ea480a3faabf07ea8438042399f6bfe170d02e29d3bca4bac3cf  CLAUDE.md
- fp:2a0432fe9a37f382fc1d6c7860d6d6bf46cb22be913ee4e44c51a95467c98dbd  Contracts/validator/src/index.ts
- fp:4245fa16489bbf5215d8e5076919389b91bb4b7fe1d9b0dca31f1e9a37abc16c  Contracts/validator/src/messages.ts
- fp:0e31c86427d2a4b7ee8b4c56af8fe3b2fb77ee068068cbd9ee9dd800aae2192b  Contracts/validator/src/reminder.ts
- fp:ac9093473f13b61277c7e92da91178f7a0131f9e49c2f8fbdfc81432c7a5a9f0  Meditationstimer iOS/ContentView.swift
- fp:dbdce824bab158d25fdf14610e062e4d0970595195e38cb9425f7435cc98e610  Meditationstimer iOS/Meditationstimer_iOSApp.swift
- fp:1b84401a7fdc9995b6c811c87bd586e97e9df7d65ecc2c8cfe0592e46fe23622  Meditationstimer iOS/Models/ClaudeApply.swift
- fp:3a3135ef9af3cbe1d5acf03e8a5880ee95626338f9effcf5116a1a52a89374b6  Meditationstimer iOS/Models/ClaudeDelivery.swift
- fp:438d0bdd655f118d5d3f9bf2f7570f85d81846ede5a8f4c96daf28c221df8e43  Meditationstimer iOS/Models/ClaudeTrackerGateway.swift
- fp:9026c52267abd98dfa7ba5141a6e0e38c2017681f886105a4853dfb88893f640  Meditationstimer iOS/Models/ReminderRoute.swift
- fp:7cde38b6d16884b30df2f3c83b76624c24b23641d07c13ede509d13c81a18ceb  Meditationstimer iOS/Models/SessionDiary.swift
- fp:558c13228e32faf0a31cc1e034e63a05ddbfc1127fd15210ceb469ef5f96c34b  Meditationstimer iOS/Models/SmartReminder.swift
- fp:267a357d637c974b27ea0dcc3fcf47fce3b40d8c9a848fde4412ed867cecd125  Meditationstimer iOS/SmartReminderEngine.swift
- fp:f211e856835bb288de948004cad7f508fdf07f98abeb77cbda1c2023f0731b55  Meditationstimer iOS/SmartRemindersView.swift
- fp:f54d78e77e7ab551b6b30b0f31d5e942fe523f1233716f4f589cbd15a25fef80  Meditationstimer iOS/Tabs/MeditationTab.swift
- fp:f54d78e77e7ab551b6b30b0f31d5e942fe523f1233716f4f589cbd15a25fef80  Meditationstimer iOS/Tabs/WorkoutTab.swift
- fp:356e1dd780c50e4b24c7e3e6edb96f5b740a85eaf258500324e40c51c5aeafd6  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
- fp:c8704a3061fa91ffac9d7a06cc863f5a3bace2f2113a18150e7d09dcf667f886  Meditationstimer iOS/Tracker/TrackerEditorSheet.swift
- fp:d116272a8c155fefb6e5fff7eb05bc904b6cd8b19d618b2ee1c74c2a0e2bd8a4  Scripts/test-vertrag.sh
- fp:fd5bad682fc38055bdf84db8c0504d214a918682de6bd8a715c1de37cdfaa595  Tests/release/test-178-umfang.sh
- fp:c7b9ee7d4384c69bd92e7bc4834d420a24171fbc08281021c3dc5524bda26d19  server/src/forms.ts
- fp:5d1bcfdaaa5e03480971fa66f3033d3410ec5b34aeb84e1d255db30d1e0ff967  server/src/mcp.ts
- fp:c2ab86066ff26b134d97064c5f6a2dd3ac888e754eeb4b176f962846b94160e0  server/src/write-tools.ts
- fp:0ededb74cf2ba9e622dca3e3ed5418cabd479962ae0b0aaa2b72618850df6273  server/test/vertrag.test.ts

## Geprüfte Dateien

- sha256:882b91a8d9a10f1fb6436f9fa529b008efa18452ed0233b711f5a0d6c79c2ac9  CLAUDE.md
- sha256:ce4ef12f23e124ed2da47673471e3303ba6b598a0943e55a55d881950beb12cf  Contracts/validator/src/index.ts
- sha256:a0e75585735f545695ec543bb0c27d5a2a619cfb9848dc847bed821ef358d2c7  Contracts/validator/src/messages.ts
- sha256:17c618a671657c0ca675fddda935d1fd5c43e1fe999407c25d283c2b30813d41  Contracts/validator/src/reminder.ts
- sha256:33361e8e4b6615d20cfd57d157a1be31e2c7037fd2f86008c5e523caf99b12f6  DOCS/vertrag/lieferformat.md
- sha256:f54ee7482dc8e1909f13ec51a31bc577e87da7f35e2452423aba9e54c614fe2b  Meditationstimer iOS/ContentView.swift
- sha256:0c95d40d11997f8cd2b200ffc14de971f6bc36dcfcca84bd79ede0a2d2b55a1f  Meditationstimer iOS/Meditationstimer_iOSApp.swift
- sha256:016a7f9dd1b86ceac2197906477efbc11b5010bafc94684d3149c2df01d1b535  Meditationstimer iOS/Models/ClaudeApply.swift
- sha256:93bb47186f12f3c6c4e1432716364cd951b6a07ee8a1cb568d1368de7ecb72cb  Meditationstimer iOS/Models/ClaudeDelivery.swift
- sha256:c9b6bb86bdcf3f2d8cf152062723b572adff1b2fbc7b842b4ee87fc0d41d7e91  Meditationstimer iOS/Models/ClaudeTrackerGateway.swift
- sha256:54473535b646589245055851e898061d645d3c587a00254be42f7a078a584281  Meditationstimer iOS/Models/ReminderRoute.swift
- sha256:106c2e8e1a996307655757fac8040e2d38bb9150736f98acb65e7ba0e02d89ee  Meditationstimer iOS/Models/SessionDiary.swift
- sha256:5e469ec8eadb55d989a88f01f9cf81f4888db8f59f870abda265a693b96913cc  Meditationstimer iOS/Models/SmartReminder.swift
- sha256:847c7f98244752b6a32870bf4c5e32a9377e02e3ee3baa68fd573cfc67f343ab  Meditationstimer iOS/SmartReminderEngine.swift
- sha256:23dfdc4844365129362c88897cb5a7758501feafc796dd0362bf0cca563b33f4  Meditationstimer iOS/SmartRemindersView.swift
- sha256:a27fe5813c156744bccfdb114364032ef929b49a43281a8ca7e3f1fa56d067b4  Meditationstimer iOS/Tabs/MeditationTab.swift
- sha256:b1f847d474facbcd672b182609a6c48fa49dc9e4594895ba51002d6aa40c2b9d  Meditationstimer iOS/Tabs/WorkoutTab.swift
- sha256:a47039cb0cebcb523e95a5a0b7355292d1392308197b33623b62e17dfb333543  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
- sha256:ea6e0a0396a3eeb05489794b48c3363a5f918666225a36be12c356519ff4e202  Meditationstimer iOS/Tracker/TrackerEditorSheet.swift
- sha256:4c36dd1a2f301b56a71dfbb470f791ad010d13a85c4c0ff0cff8e92739d88455  Scripts/test-vertrag.sh
- sha256:f468e4cd6ca0632b95e3dd82fa946b4ef606039294a0b9e351d1b68c53dfef57  Tests/release/test-178-umfang.sh
- sha256:485c42c465196a0bf9b7dac3fa1547189260afaa013fce7aa5fa808e900e0030  server/src/forms.ts
- sha256:e325ec012d78e5b89a14906613b09d1ff0d9b969e766f69daaf0ca3e65429fe3  server/src/mcp.ts
- sha256:cc7763495aa9bba33ea80a10160be65b46aa28c2658d03261b075d014dc87b1b  server/src/write-tools.ts
- sha256:97f0a980489e5c8c440d7697741c4437b97f516dd6dd843a9e7e6f6e3feaaa71  server/test/vertrag.test.ts

## Prüfbasis

- base: 791244b4b3b72a406fda5eeb06e3ff16704f8247
- blob:7659f8406e3399e064f14fa1ac66f4ee98eceb39  CLAUDE.md
- blob:236c4e0b92435608efad1bdba6dee9cc67205a66  Contracts/validator/src/index.ts
- blob:0af5eb6fed3189a63e7585470075274cccaf8772  Contracts/validator/src/messages.ts
- blob:bb1a60015ad143ca62b5ab7bb115ba670b765642  Contracts/validator/src/reminder.ts
- blob:00014003b89fdaea775c8d33e746dbe65fc14d89  DOCS/vertrag/lieferformat.md
- blob:b880ffd5ed24f5a65e5719d41bb3498fc4b4e826  Meditationstimer iOS/ContentView.swift
- blob:708b395df9b53bf7de9883cf39c0ebcd83f3abdb  Meditationstimer iOS/Meditationstimer_iOSApp.swift
- blob:b0c8083f482ea28fdd694ec38d03eac3ad52790e  Meditationstimer iOS/Models/ClaudeApply.swift
- blob:3eabf070d98ff31cae4d55d5456f0759d1f56078  Meditationstimer iOS/Models/ClaudeDelivery.swift
- blob:f50e00ea5aadca461b00a990806d520d9aa6fefb  Meditationstimer iOS/Models/ClaudeTrackerGateway.swift
- blob:e80b94c339829abbd1ea67094e74dcfc93d260e2  Meditationstimer iOS/Models/ReminderRoute.swift
- blob:56fb2fe13cfeede00cd843a135dbf2eddd07f5c6  Meditationstimer iOS/Models/SessionDiary.swift
- blob:511ae1fb2663886a6d3732a9c7267ab5df97e0a7  Meditationstimer iOS/Models/SmartReminder.swift
- blob:f5681b18a9eaa6fe069803bea7fc5bd399acfa40  Meditationstimer iOS/SmartReminderEngine.swift
- blob:13bae798cef7f25fd4a1774ced7f94852ca13c5b  Meditationstimer iOS/SmartRemindersView.swift
- blob:a71378a7856f976a33325e0b820a8933b3a030f6  Meditationstimer iOS/Tabs/MeditationTab.swift
- blob:9a02ebceba6efa552231f907a6c36fbd068d15a3  Meditationstimer iOS/Tabs/WorkoutTab.swift
- blob:5fb1250ec144db1222a50770de13f6089abef2d1  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
- blob:759697bbe282d67c57a1d1ca44637b6d8d6f2f8a  Meditationstimer iOS/Tracker/TrackerEditorSheet.swift
- blob:6a00eabe46b5b00194e2bd1506a756367f02d128  Scripts/test-vertrag.sh
- blob:31cd0bb9e4a0fe277675bd7a1124712edc396924  Tests/release/test-178-umfang.sh
- blob:711e3bc1d765ce9303ac7c31c4356ed4104ebc49  server/src/forms.ts
- blob:fdba97fc53552b169cab3b36725f64e4b7acec6d  server/src/mcp.ts
- blob:a9563bf467615ab7058056a48876a75a3adc506f  server/src/write-tools.ts
- blob:8fe2c4f7127f16be4de57ff2ad9bec697653234e  server/test/vertrag.test.ts
- fp:4e5a12bae261367813511ad73f04dd31e4a8926b086d93704d375863f3613aa6  CLAUDE.md
- fp:2a0432fe9a37f382fc1d6c7860d6d6bf46cb22be913ee4e44c51a95467c98dbd  Contracts/validator/src/index.ts
- fp:4245fa16489bbf5215d8e5076919389b91bb4b7fe1d9b0dca31f1e9a37abc16c  Contracts/validator/src/messages.ts
- fp:0e31c86427d2a4b7ee8b4c56af8fe3b2fb77ee068068cbd9ee9dd800aae2192b  Contracts/validator/src/reminder.ts
- fp:ba35a711866ef1368745dfa397faac053e315f8ebc4d06ed2eebc9f0969535c2  DOCS/vertrag/lieferformat.md
- fp:ac9093473f13b61277c7e92da91178f7a0131f9e49c2f8fbdfc81432c7a5a9f0  Meditationstimer iOS/ContentView.swift
- fp:dbdce824bab158d25fdf14610e062e4d0970595195e38cb9425f7435cc98e610  Meditationstimer iOS/Meditationstimer_iOSApp.swift
- fp:1b84401a7fdc9995b6c811c87bd586e97e9df7d65ecc2c8cfe0592e46fe23622  Meditationstimer iOS/Models/ClaudeApply.swift
- fp:3a3135ef9af3cbe1d5acf03e8a5880ee95626338f9effcf5116a1a52a89374b6  Meditationstimer iOS/Models/ClaudeDelivery.swift
- fp:438d0bdd655f118d5d3f9bf2f7570f85d81846ede5a8f4c96daf28c221df8e43  Meditationstimer iOS/Models/ClaudeTrackerGateway.swift
- fp:9026c52267abd98dfa7ba5141a6e0e38c2017681f886105a4853dfb88893f640  Meditationstimer iOS/Models/ReminderRoute.swift
- fp:7cde38b6d16884b30df2f3c83b76624c24b23641d07c13ede509d13c81a18ceb  Meditationstimer iOS/Models/SessionDiary.swift
- fp:558c13228e32faf0a31cc1e034e63a05ddbfc1127fd15210ceb469ef5f96c34b  Meditationstimer iOS/Models/SmartReminder.swift
- fp:267a357d637c974b27ea0dcc3fcf47fce3b40d8c9a848fde4412ed867cecd125  Meditationstimer iOS/SmartReminderEngine.swift
- fp:f211e856835bb288de948004cad7f508fdf07f98abeb77cbda1c2023f0731b55  Meditationstimer iOS/SmartRemindersView.swift
- fp:f54d78e77e7ab551b6b30b0f31d5e942fe523f1233716f4f589cbd15a25fef80  Meditationstimer iOS/Tabs/MeditationTab.swift
- fp:f54d78e77e7ab551b6b30b0f31d5e942fe523f1233716f4f589cbd15a25fef80  Meditationstimer iOS/Tabs/WorkoutTab.swift
- fp:356e1dd780c50e4b24c7e3e6edb96f5b740a85eaf258500324e40c51c5aeafd6  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
- fp:c8704a3061fa91ffac9d7a06cc863f5a3bace2f2113a18150e7d09dcf667f886  Meditationstimer iOS/Tracker/TrackerEditorSheet.swift
- fp:d116272a8c155fefb6e5fff7eb05bc904b6cd8b19d618b2ee1c74c2a0e2bd8a4  Scripts/test-vertrag.sh
- fp:fd5bad682fc38055bdf84db8c0504d214a918682de6bd8a715c1de37cdfaa595  Tests/release/test-178-umfang.sh
- fp:c7b9ee7d4384c69bd92e7bc4834d420a24171fbc08281021c3dc5524bda26d19  server/src/forms.ts
- fp:5d1bcfdaaa5e03480971fa66f3033d3410ec5b34aeb84e1d255db30d1e0ff967  server/src/mcp.ts
- fp:c2ab86066ff26b134d97064c5f6a2dd3ac888e754eeb4b176f962846b94160e0  server/src/write-tools.ts
- fp:0ededb74cf2ba9e622dca3e3ed5418cabd479962ae0b0aaa2b72618850df6273  server/test/vertrag.test.ts
