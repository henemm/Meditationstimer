# Adversary Dialog — feat-178-erinnerung
Spec: DOCS/specs/features/feature-178-erinnerung.md
Datum: 2026-12-07

## Checkliste

Geprüft (Beleg je Punkt in Runde 1 und 2):
- [x] AC-1 Lieferprobe Zazen 25 + Tipp: PROVEN (UI testTapZazen25ReminderOpensZazen25 passed)
- [x] AC-2 Kraft zu Hause und Karte Schlaf-Check: PROVEN (UI testTapKraftZuHause..., testTapSchlafCheck... passed; Unit ReminderRouteTests)
- [x] AC-3 Wenn-dann-Text, Uhrzeit, Wochentage: PROVEN (Unit testPlannedRequestBodyIsExactWennDannText, testPlannedTriggerMatchesDeliveredTimeAndWeekdays)
- [x] AC-4 erledigt entfällt: PROVEN für die Planungsfunktion (Unit-Tests ReminderDoneTests alle grün)
- [x] AC-5 Dienst: PROVEN, mit Einschränkung F002 (Karte für Tracker ohne Karte)
- [x] AC-6 Bestand, Limit 6: PROVEN (ClaudeReminderApplyTests, ReminderItemIdTests grün; Unit-Suite 1047 grün)
- [x] AC-7 Liste ohne Auswahl, keine neuen Texte: PROVEN (test-178-umfang.sh: Picker weg, Localizable.xcstrings ohne Diff)
- [x] AC-8 Löschen: PROVEN (UI testDeleteDeliveredZazenReminderRemovesItAndNotification passed; LoeschenRueckfrageUITests 9/9)
- [x] AC-9 Abschluss, ≤ 250 Zeilen: PROVEN (214 hinzugefügte App-Zeilen laut numstat; Funktionen < 50 Zeilen; Server 937/937, Validator 913/913, test-vertrag 8 Checks)
- [x] AC-10 Wirkung je Angabe: PROVEN (Unit und UI-Tests vorhanden und grün)
- [x] AC-11 Kette input/delivery: PROVEN (server vertrag.test.ts, reminder-s10.test.ts grün)
- [x] AC-12 echter Weg und Neustart: PROVEN für Seed und gespielte Sitzung (UI beide passed); Einschränkung F001/F003
- [x] AC-13 ältere App: PROVEN (server reminder-s10.test.ts „old app does not get new targets“)
- [ ] AC-14 Ändern, Zurücknehmen, gelöschter Inhalt: TEILWEISE (F001: Löschen in der App stößt keine Neuplanung an)
- [x] AC-15 Prüfgrenze: PROVEN (testDiagShowsPlannedZazenRequest), mit Einschränkung F003 (Diagnose rechnet, liest nicht den echten Mitteilungsspeicher)
- [x] Entscheidungen 1-12: 1,2,3,4,5,6,7,9,10,11,12 PROVEN; 8 mit F001 teilweise.

## Dialog

### Runde 1
**Adversary:** Beweis für „Erledigt je Inhalt“, Bestand, Limit, Auswahlliste weg, keine neuen Texte, Umfang, Diagnose nur DEBUG. Test-Läufe selbst erzeugt: Unit-Suite über qa_gate (1047 bestanden, 0 fehlgeschlagen, 1 übersprungen = bestehender Fixture-Generator `testGeneratorSchreibtFixture`), Server 937/937, Validator 913/913, `Scripts/test-vertrag.sh` 8/8, `Tests/release/test-178-umfang.sh` alles ok, UI `ReminderLieferungUITests/` 15, `ReminderListUITests/` 4, `LoeschenRueckfrageUITests/` 9, `ReminderTapUITests/` 8 Zeilen `Test Case ... passed`, je Skript „ALLE TESTS BESTANDEN“ (Protokolle `adv-ui-*.txt` in diesem Ordner).
**Implementierer:** Beleg im Code und in Tests:
Code reference: Meditationstimer iOS/SmartReminderEngine.swift:470 — `isDoneToday` vergleicht die Kennung des Ziels (`targetItemId`) mit `SessionDiary.contains(..., programId: id, ...)`; eine andere Meditation löscht nicht (Unit `testOtherMeditationDoesNotCancelItemReminder` grün). Der Typ-Abgleich in `cancelMatchingReminders` überspringt Erinnerungen mit Kennung.
Code reference: Meditationstimer iOS/Models/ClaudeDelivery.swift:367 — `readReminderTarget` bildet `itemId` auf Bestand ab und lehnt Doppelangabe mit `breathId`/`programId` ab.
Code reference: Meditationstimer iOS/Models/ClaudeApply.swift:288 — `card` wird aufgelöst und liefert `.card(itemId:)`, `TARGET_UNKNOWN` bei unbekannter Kennung.
Code reference: Meditationstimer iOS/Models/SmartReminder.swift:44 — neuer Fall `card`; Synthese des Codable, Bestand (`testLegacyTargetsStillDecode`) grün.
Code reference: Meditationstimer iOS/Models/ReminderRoute.swift:51 — Karte: Tab Tracker, Rahmen `card-<itemId>`; Unit ReminderRouteTests grün.
Code reference: Meditationstimer iOS/Tracker/ChallengeTodayCard.swift:235 — Rahmen-Haken an der Karte (`item.itemId` ist `card-<origin.itemId>`, Zeile 81 derselben Datei); Karten-Antwort stößt die Neuplanung an (Zeile 150).
Code reference: Meditationstimer iOS/Models/SessionDiary.swift:64 — `hasSession`/`contains` und `recordSeed` (derselbe Schreibweg `record` wie AtemView, Zeile 1051 dort).
Code reference: Meditationstimer iOS/Meditationstimer_iOSApp.swift:150 — Seed `UITEST_SEED_ITEM` nur innerhalb `#if DEBUG` (Zeilen 116 bis 198).
Code reference: Meditationstimer iOS/SmartRemindersView.swift:162 — Knopf „Add New Reminder“ und Zielwahl entfernt, Diagnose `reminder.diag.pending` nur in `#if DEBUG`.
Code reference: Meditationstimer iOS/ContentView.swift:169 — Routing erhält Karten-Kennungen.
Code reference: Contracts/validator/src/reminder.ts:84 — `itemId` bei meditation, breath, workout, card; Doppelangabe → `doubleTarget`; `card` ohne Treffer → `TARGET_UNKNOWN` mit Pfad `target.itemId`.
Code reference: Contracts/validator/src/index.ts:19 — `knownCards` im Prüfkontext, Zeile 381 füllt `targets.cards`.
Code reference: Contracts/validator/src/messages.ts:108 — Meldung mit Pfad und Ausweg.
Code reference: server/src/write-tools.ts:105 — `cardIds`: jeder Claude-Tracker der Abschrift zählt als Karte (siehe F002); Fassung `/2` bei `type`+`itemId` ohne `kind` (Zeile 129).
Code reference: server/src/forms.ts:75 — Hinweistext nennt `itemId`, `card`, Wenn-dann-Satz.
Code reference: server/src/mcp.ts:100 — Werkzeugtext nennt `itemId`, `card`, Wenn-dann-Satz.

### Runde 2
**Adversary:** Gegenprobe an den Rändern: (a) Löschen in der App, (b) Tracker ohne Karte als `card`-Ziel, (c) Diagnose ohne Bezug zum echten Mitteilungsspeicher, (d) Wiederholung am gleichen Wochentag nach erledigtem Tag, (e) falsches Entfallen.
**Implementierer:**
Code reference: Meditationstimer iOS/Tabs/MeditationTab.swift:209 — (a) `onDelete` entfernt das Preset und ruft nur `savePresets()` (Zeile 621), das schreibt UserDefaults ohne `claudeStoreDidChange` oder `scheduleNotifications()`. Die bereits geplanten wiederholenden Mitteilungen bleiben bis zum nächsten App-Start bestehen; „nichts geplant“ gilt nur nach Neuplanung (Befund F001).
Code reference: server/src/write-tools.ts:105 — (b) Karten-Kennungen der Abschrift = alle Claude-Tracker, ohne Prüfung auf Karte; die App nimmt `card` für jeden Claude-Tracker an (`Meditationstimer iOS/Models/ClaudeApply.swift:290`, Snapshot ohne Kartenangabe), geplant wird dann nie, weil `liveContext` nur Karten-Tracker kennt (Befund F002).
Code reference: Meditationstimer iOS/SmartRemindersView.swift:588 — (c) `ReminderDiagnosis.text()` ruft `plannedRequests` neu aus dem Zustand auf, nicht `getPendingNotificationRequests`; er beweist die Planungsregel, nicht dass im System die alte Anfrage entfernt wurde (Befund F003).
Code reference: Meditationstimer iOS/SmartReminderEngine.swift:391 — (d) Eine Anfrage mit `cancelledToday` wird gar nicht geplant (Zeile 391 in `scheduleNotifications`); der wiederholende Auslöser für diesen Wochentag fehlt bis zur nächsten Neuplanung (App-Start, Änderung). Spec Entscheidung 5 sagt „die wiederholende Erinnerung bleibt und gilt morgen wieder“; für „morgen“ stimmt es, nächste Woche am selben Wochentag nur nach Neuplanung (Befund F004, gleiches Muster wie die bestehende Liste `cancelled`).
Code reference: Meditationstimer iOS/SmartReminderEngine.swift:257 — (e) Typ-Abgleich nur noch ohne Kennung; falsches Entfallen durch eine andere Meditation ist belegt ausgeschlossen (Unit-Test oben).

## Herkunft der Vorbedingungen

Kein Sprachprofil konfiguriert (`precondition_origins.default_lang`), keine Tabelle angehängt. Von Hand geprüft: Feld `cancelledToday` schreibt nur `SmartReminderEngine.plannedRequests` (Bedingung davor: Ziel hat Kennung und `isDoneToday`). Test für diesen Weg: `ReminderDoneTests/testSessionBefore2000CancelsTodaysReminder`, `testSameProgramCancels`, `testCardEntryTodayCancelsCardReminder`; echter Weg über Tagebuch-Schreibstelle: UI `testRealSessionOfZazenCancelsTodaysNotificationAndSurvivesRestart` und `testPlayedZazenSessionCancelsTodaysNotification`. Feld `Preset-Löschung → Neuplanung`: keiner (siehe F001).

## Befunde

Finding:
  ID: F001
  Severity: MEDIUM
  Category: edge_case
  Code reference: Meditationstimer iOS/Tabs/MeditationTab.swift:209
  Description: Löschen eines Presets in der App (`onDelete`, `savePresets()`) löst keine Neuplanung aus; bereits geplante wiederholende Mitteilungen der Erinnerung an diesen Inhalt bleiben bis zum nächsten Start bestehen.
  Spec requirement: AC-14 / Entscheidung 8 — gelöschter Zielinhalt (in der App gelöscht oder per item_withdraw): nichts mehr geplant.
  Conflict: Nur der Weg über Claude (`claudeStoreDidChange`) stößt die Neuplanung an; der Weg über die App nicht. Die UI-Gegenprobe (`testDeletedZazenLeavesNoPlannedRequest`) prüft nur die Diagnose (rechnet neu, F003).
  Remediation: Nach `savePresets()` und beim Löschen von Programmen/Trackern `claudeStoreDidChange` posten oder `scheduleNotifications()` rufen.

Finding:
  ID: F002
  Severity: MEDIUM
  Category: spec_violation
  Code reference: server/src/write-tools.ts:105
  Description: `cardIds` zählt jeden Claude-Tracker der Abschrift als Karte; die App (`ClaudeApply.swift:290`) prüft für Bestand ebenfalls nur `itemId`, nicht die Karte.
  Spec requirement: Entscheidung 1 und 3 — `card` braucht einen Tracker mit Karte; sonst `TARGET_UNKNOWN`.
  Conflict: Eine Erinnerung mit `card` auf einen Claude-Tracker ohne Karte wird angenommen, aber nie geplant (`liveContext` kennt nur Karten-Tracker) und rahmt nichts. Stille Nicht-Wirkung statt Fehler. Im Code als bekannte Grenze kommentiert.
  Remediation: Kartenangabe in den Snapshot der Abschrift aufnehmen oder in der App beim Annehmen auf `card != nil` prüfen.

Finding:
  ID: F003
  Severity: LOW
  Category: anti_pattern
  Code reference: Meditationstimer iOS/SmartRemindersView.swift:588
  Description: Die Diagnose `reminder.diag.pending` rechnet `plannedRequests` neu (jede Sekunde) und liest nicht `UNUserNotificationCenter.getPendingNotificationRequests`.
  Spec requirement: Entscheidung 11 / AC-15 — Beleg dessen, was geplant ist.
  Conflict: UI-Tests können ein fehlendes Neuplanen (F001) nicht entdecken; der Beleg gilt für die Regel, nicht für die geplanten Anfragen im System (Lehre #136).
  Remediation: Diagnose zusätzlich aus dem echten Mitteilungsspeicher speisen.

Finding:
  ID: F004
  Severity: LOW
  Category: edge_case
  Code reference: Meditationstimer iOS/SmartReminderEngine.swift:391
  Description: Anfragen mit `cancelledToday` werden nicht geplant; der wiederholende Auslöser dieses Wochentags fehlt bis zur nächsten Neuplanung (Start, Lieferung, Sitzung).
  Spec requirement: Entscheidung 5 — wiederholende Erinnerung bleibt und gilt morgen wieder.
  Conflict: Wer nach einer erledigten Sitzung die App eine Woche nicht neu startet, bekommt an diesem Wochentag keine Mitteilung. Vorbestehendes Muster der Liste `cancelled`.
  Remediation: Heutigen Tag über eine einmalige Auslösung ersetzen oder Neuplanung bei Tageswechsel.

## Verdict

**BROKEN**

Keine Blocker bei den Tests (alle grün: Unit 1047/0 Fehler/1 übersprungen Altfall, UI 36/36, Server 937, Validator 913, Vertrag 8/8, Umfang 214 Zeilen). BROKEN wegen F001 (Löschen in der App stößt keine Neuplanung an, AC-14/Entscheidung 8) und F002 (card auf Tracker ohne Karte angenommen, Entscheidung 3); beide MEDIUM mit kleiner Korrektur. F003 und F004 LOW.

## Geprüfte Dateien

- sha256:a4cce5212dcac78f05a3d691b968109c3d3f1140fc7f994e2224854c2f117cfd  Contracts/validator/src/index.ts
- sha256:45e4bbc702e836ec3231faf87c4a2c106b1288384464afab77487ba1f39e31f1  Contracts/validator/src/messages.ts
- sha256:17c618a671657c0ca675fddda935d1fd5c43e1fe999407c25d283c2b30813d41  Contracts/validator/src/reminder.ts
- sha256:f54ee7482dc8e1909f13ec51a31bc577e87da7f35e2452423aba9e54c614fe2b  Meditationstimer iOS/ContentView.swift
- sha256:f8203cc6cc6cb1ec6f6ecd78b69436ea49faecf6ffc79d79ed1e9ccf28b9be10  Meditationstimer iOS/Meditationstimer_iOSApp.swift
- sha256:764f9cbc4efe52db27335dd21c75200744148a6255abe53656f6d98acc0862f2  Meditationstimer iOS/Models/ClaudeApply.swift
- sha256:8ab2476b5deef04634bbf84a52d799db469c7d5abd2f10834ce81f14a03c1069  Meditationstimer iOS/Models/ClaudeDelivery.swift
- sha256:54473535b646589245055851e898061d645d3c587a00254be42f7a078a584281  Meditationstimer iOS/Models/ReminderRoute.swift
- sha256:106c2e8e1a996307655757fac8040e2d38bb9150736f98acb65e7ba0e02d89ee  Meditationstimer iOS/Models/SessionDiary.swift
- sha256:5e469ec8eadb55d989a88f01f9cf81f4888db8f59f870abda265a693b96913cc  Meditationstimer iOS/Models/SmartReminder.swift
- sha256:847c7f98244752b6a32870bf4c5e32a9377e02e3ee3baa68fd573cfc67f343ab  Meditationstimer iOS/SmartReminderEngine.swift
- sha256:dd8cefa036e15fda58c2b7db47b273351c90dd85f3fa6838988f54913176efac  Meditationstimer iOS/SmartRemindersView.swift
- sha256:7e27f84b02158482f500af8fd0ed8c0b432bfb6922e6ed811d1e4dd7c4fdfaa5  Meditationstimer iOS/Tabs/MeditationTab.swift
- sha256:94fefb12a07ab410c36540603c30d7747b90c9569dbe7c7c085f0a5a4afa71e9  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
- sha256:e15cc0130b2ca7447d952aca48139bfb68b45f8acb287644d56240c7e936da08  server/src/forms.ts
- sha256:9a51974d3c929398ca67fe964a66e1e2d64c1073ad0ad71181c009876d0e8353  server/src/mcp.ts
- sha256:0225b132778d50adbcf781699abd96f2022aa4ccce3d7ca578463c8a7a200fcc  server/src/write-tools.ts

## Prüfbasis

- base: 83d13d8e2d97b1e130e9a2179b34d1b85bb1a291
- blob:9cc1ef598a9c6f6cd06454b08b7cd4b5161f7874  Contracts/validator/src/index.ts
- blob:38ff90fa546cd556b7a6dd59b8273398c38706cf  Contracts/validator/src/messages.ts
- blob:bb1a60015ad143ca62b5ab7bb115ba670b765642  Contracts/validator/src/reminder.ts
- blob:b880ffd5ed24f5a65e5719d41bb3498fc4b4e826  Meditationstimer iOS/ContentView.swift
- blob:135c2994c9d68b14bcf66ba98a5b5fa8c4209a54  Meditationstimer iOS/Meditationstimer_iOSApp.swift
- blob:512339a7ac17514f92e9f973b2fb6ddbedbe201c  Meditationstimer iOS/Models/ClaudeApply.swift
- blob:632f582ccd5eed80777e952818b102147172b1a6  Meditationstimer iOS/Models/ClaudeDelivery.swift
- blob:e80b94c339829abbd1ea67094e74dcfc93d260e2  Meditationstimer iOS/Models/ReminderRoute.swift
- blob:56fb2fe13cfeede00cd843a135dbf2eddd07f5c6  Meditationstimer iOS/Models/SessionDiary.swift
- blob:511ae1fb2663886a6d3732a9c7267ab5df97e0a7  Meditationstimer iOS/Models/SmartReminder.swift
- blob:f5681b18a9eaa6fe069803bea7fc5bd399acfa40  Meditationstimer iOS/SmartReminderEngine.swift
- blob:22b587a6d25052d43b6eae2a482c32a16534a16a  Meditationstimer iOS/SmartRemindersView.swift
- blob:b3be53ac46d2b6847522f9350e4202852d72861a  Meditationstimer iOS/Tabs/MeditationTab.swift
- blob:c5bd41c53c122a095311c30aa194dbc213b9c94e  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
- blob:ce689a266d92c389bf67b024854124916120c1cf  server/src/forms.ts
- blob:c7db5730d0abd24fe728efefe7da1e056c4f282f  server/src/mcp.ts
- blob:ec96c569d04c7322b931f67f7502e6e95520a321  server/src/write-tools.ts
- fp:2a0432fe9a37f382fc1d6c7860d6d6bf46cb22be913ee4e44c51a95467c98dbd  Contracts/validator/src/index.ts
- fp:4245fa16489bbf5215d8e5076919389b91bb4b7fe1d9b0dca31f1e9a37abc16c  Contracts/validator/src/messages.ts
- fp:0e31c86427d2a4b7ee8b4c56af8fe3b2fb77ee068068cbd9ee9dd800aae2192b  Contracts/validator/src/reminder.ts
- fp:ac9093473f13b61277c7e92da91178f7a0131f9e49c2f8fbdfc81432c7a5a9f0  Meditationstimer iOS/ContentView.swift
- fp:0062ada768fcb42837615e3682ff8b0f3161a57802da411bbc41f9dee975b468  Meditationstimer iOS/Meditationstimer_iOSApp.swift
- fp:fa8316d1922d75ebee979037ea19ed5aa739a45bd8267aad52489114f52ce473  Meditationstimer iOS/Models/ClaudeApply.swift
- fp:3a3135ef9af3cbe1d5acf03e8a5880ee95626338f9effcf5116a1a52a89374b6  Meditationstimer iOS/Models/ClaudeDelivery.swift
- fp:9026c52267abd98dfa7ba5141a6e0e38c2017681f886105a4853dfb88893f640  Meditationstimer iOS/Models/ReminderRoute.swift
- fp:7cde38b6d16884b30df2f3c83b76624c24b23641d07c13ede509d13c81a18ceb  Meditationstimer iOS/Models/SessionDiary.swift
- fp:558c13228e32faf0a31cc1e034e63a05ddbfc1127fd15210ceb469ef5f96c34b  Meditationstimer iOS/Models/SmartReminder.swift
- fp:267a357d637c974b27ea0dcc3fcf47fce3b40d8c9a848fde4412ed867cecd125  Meditationstimer iOS/SmartReminderEngine.swift
- fp:893600e0ea6ce4f9e880f341b4b468702d849f95d79cccd8e8380b4e96368c16  Meditationstimer iOS/SmartRemindersView.swift
- fp:e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855  Meditationstimer iOS/Tabs/MeditationTab.swift
- fp:d8b43d2170c9a7a5b84bd4c27cd53227322e352deae805378d9eb8703ce236d7  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
- fp:c7b9ee7d4384c69bd92e7bc4834d420a24171fbc08281021c3dc5524bda26d19  server/src/forms.ts
- fp:5d1bcfdaaa5e03480971fa66f3033d3410ec5b34aeb84e1d255db30d1e0ff967  server/src/mcp.ts
- fp:23e7798cb7036ae94cabf915c639415fc9880854b2c2cf12d93b8b7ec469682b  server/src/write-tools.ts
