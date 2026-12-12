---
entity_id: feature-246-s12d-erinnerung-systemgrenze
type: feature
created: 2026-12-08
updated: 2026-12-08
status: draft
workflow: s12d-erinnerung-systemgrenze
issue: 246
epic: 160
step: S12 Schnitt 4
parent: epic-160-inhaltsmodell-umbau
---

# S12 Schnitt 4: Erinnerung hält die Systemgrenze von 64 Mitteilungen ein (#246, Epic #160)

Von Claude lieferbar: ja. Es kommt kein neues Lieferfeld hinzu; jede von Claude gelieferte Erinnerung (Beschreibung unverändert, Vertrag `DOCS/vertrag/lieferformat.md`) bleibt unabhängig von der Zahl eigener Erinnerungen innerhalb der Systemgrenze, ohne Zutun. Beleg ist der erste rote Test (Lieferprobe zuerst): das vorhandene Paar `Contracts/deliveries/vertrag/s10c-sechs-taeglich.json` (sechs tägliche Erinnerungen, Inhalt, den es vorher so nie in Kombination mit eigenen Erinnerungen gab) wird per `uitest-claude-apply` eingespeist, vier eigene tägliche Erinnerungen liegen im Bestand (eigene Erinnerungen aus älteren App-Ständen, seit #178 ohne Anlege-Knopf); die echte Planung (`reminder.diag.pending`) zeigt heute 70 Zeilen und muss höchstens 60 zeigen.

## Approval

- [ ] Approved

## Quelle der Akzeptanzkriterien

ACs = Issue #246 (AC-1 bis AC-4, dort wortgleich aus #229 AC-23 bis AC-25) und "Verbindlicher Maßstab" D1-D14 aus Epic #160. Wortlaut des Issues (abgeglichen 2026-12-08):

- **AC-1 (Systemgrenze hart eingehalten):** Die Zahl der an iOS übergebenen Mitteilungen überschreitet nie 64, gleich wie viele eigene Erinnerungen der Nutzer hat. Eine feste Vorrangregel entscheidet, was bei Platzmangel entfällt (wiederholende Anfragen vor Leiter-Stufen, nähere Termine vor ferneren; die Analyse legt sie fest). Zuerst rot: sechs Erinnerungen von Claude plus vier bzw. zehn eigene, alle täglich und heute erledigt. Der Test zählt die tatsächlich übergebenen Anfragen (echte Planung über die Diagnose, nicht nur die Rechenfunktion).
  Anmerkung: Abweichung vom Wortlaut (#229 Runde 5, Spec `feature-229-7-kappung-poster.md`, Entscheidung 2): Die Regel „wiederholende vor Leiter-Stufen“ gilt nicht streng. Es bleibt „nächste Auslösung zuerst, bei Gleichstand wiederholend vor einmalig“; eine Einmal-Anfrage der Woche 1 (heute erledigt, gleicher Wochentag der Folgewoche, frühere Uhrzeit) kann deshalb vor einer wiederholenden desselben Wochentags mit späterer Uhrzeit liegen. Begründung: Die nähere Mitteilung ist für den Nutzer mehr wert; kein Verhaltenswechsel. Alternative: echte Stufung „alle wiederholenden zuerst“, falls der PO die Wortlaut-Regel ausdrücklich will.
- **AC-2 (Aussagen stimmen):** Spec von #243 und `DOCS/vertrag/lieferformat.md` nennen die Grenzen so, wie der Code sie hat, und sagen ausdrücklich: Ohne Öffnen der App endet die Planung für einen heute erledigten Wochentag nach der letzten Stufe (höchstens 52 Wochen; bei vielen Erinnerungen entsprechend früher).
- **AC-3 (Abschluss Erinnerung):** Der Abschlusskommentar führt für #243 und diesen Schritt D1 bis D14 einzeln mit Beleg; F001 und F002 aus `DOCS/artifacts/s10c-erinnerung-dauerhaft/adversary-dialog.md` haben einen Verbleib mit Nummer oder eine begründete Erledigung.
- **AC-4 (nichts verschlechtert):** Die Tests aus #238 und #243 bleiben grün; keine Doppelten, kein verwaister Rest.

Die Given/When/Then-Fassung unten konkretisiert diese Sätze; bei Widerspruch gilt der Issue-Wortlaut.

### D1-D14 für diesen Schritt (Belegplan)

| Punkt | Gilt | Beleg im Abschlusskommentar |
|---|---|---|
| D1 Lieferprobe | ja | UI-Test `testSixClaudePlusOwnDailyStayWithinSystemLimit` (erster roter Test): Paar `s10c-sechs-taeglich.json` per `uitest-claude-apply` plus eigene Erinnerungen; weitere Beispiele: Unit-Fälle vier/zehn eigene ohne Codeänderung |
| D2 Kette | ja | bestehendes Paar `Contracts/deliveries/vertrag/s10c-sechs-taeglich.json` (input/delivery), Dienst-Test `server/test/reminder-s10.test.ts`; UI-Test speist genau dieses `delivery` ein |
| D3 Wirkung je Angabe | trifft nicht zu, mit Satz: keine neue Angabe im Lieferformat; Wirkungstabelle nennt die bestehenden Erinnerungsangaben mit ihren Tests aus #238/#243 und die neue Verhaltenswirkung (Kappung) | Begründung im Abschlusskommentar |
| D4 echter Weg | ja | Planung über `scheduleNotifications`, gezählt über `reminder.diag.pending`; eigene Erinnerungen als Altbestand im echten Speicher (`smartReminders`, Startargument `uitest-seed-own-reminders`, siehe Entscheidung 7), Erledigen über Tagebuch-Sitzung bzw. Health-Schreiben; Neustart-Fall: Diagnose nach Neustart ebenfalls ≤ 60. Grenze: Verhalten von iOS bei > 64 erst am Gerät (S14 #241) |
| D5 ältere App | trifft nicht zu: keine neue Angabe, die eine ältere App nicht lesen könnte | Begründung im Abschlusskommentar |
| D6 Ablehnung | trifft nicht zu: keine neuen Werte; Claude-Grenze 6 bleibt (`REMINDER_LIMIT`), Bestandstest nennen | Begründung im Abschlusskommentar |
| D7 Bestand | ja | Tests #238/#243 grün, Kennungen unverändert |
| D8 Ändern/Zurücknehmen | ja | Bestandstests Löschen/`item_withdraw` der Erinnerung grün; Gekapptes wird beim nächsten Planen entfernt (Unit `identifiersToRemove`) |
| D9 Oberfläche | ja | keine neue Oberfläche, kein Hinweis, keine neuen Kennungen; Tests nur über `reminder.diag.pending`, ohne festen Text |
| D10 Vertrag | ja | `lieferformat.md` fortgeschrieben, `Scripts/test-vertrag.sh` grün |
| D11 Tests | ja | Unit, UI-Tests der Erinnerung, Dienst-Tests mit `Executed N tests` N ≥ 1 |
| D12 Durchlauf | ja | Simulator-Durchlauf (Video per `simctl recordVideo`), Bilder im Issue |
| D13 Nebenbefunde | ja | jede Prüfernotiz (auch LOW) mit Verbleib; F001/F002 aus #243 |
| D14 Gegenprüfung | ja | unabhängige Prüfung gegen D1-D13 nach Auslieferung |

## Ziel vor Ticket

- **Bereich:** übergreifend, Baustein "Erinnerung" des Rahmens (dient Meditation, Workout und Gewohnheiten), ADR 0002.
- **Was die App schon kann:** je Erinnerung und Wochentag planen (#178), heute erledigt: Folgewoche (#238), Leiter bis 52 Wochen nach Budget (#243).
- **Echter Unterschied (kein "abgedeckt"):** Woche 1 (`plannedRequests`) wird nie gekürzt. Sechs tägliche Claude-Erinnerungen plus vier eigene tägliche ergeben 70 Anfragen, mit zehn eigenen 112. Das 6er-Limit gilt nur für Claude (`Models/ClaudeApply.swift`, `REMINDER_LIMIT`), eigene Erinnerungen sind unbegrenzt. Das ist eine fehlende Eigenschaft des Bausteins (Gesamtzahl der an iOS übergebenen Anfragen), kein Einzelfall. Prüfernotiz F002 aus #243 nennt genau das.

## Purpose

Die App übergibt iOS nie mehr als 60 anstehende Mitteilungsanfragen (Systemgrenze 64 je App), egal wie viele Erinnerungen von Claude oder selbst angelegt sind. Welche Anfragen bleiben, bestimmt eine feste Regel statt iOS, dessen Auswahl bei Überschreitung widersprüchlich belegt ist.

## Source

- Issue #246, Epic #160, ADR 0002
- Kontext und Analyse (bindend, Ansatz A, vom PO freigegeben): `DOCS/context/s12d-erinnerung-systemgrenze.md`
- Vorgänger: `DOCS/specs/features/feature-243-s10c-erinnerung-dauerhaft.md` (Leiter, Budget), `feature-238-s10b-erinnerung.md`
- Vertrag: `DOCS/vertrag/lieferformat.md`, Zeile 184-185 (Leiter, Budget, Grenze)
- Prüfernotizen: `DOCS/artifacts/s10c-erinnerung-dauerhaft/adversary-dialog.md` (F001 Sommerzeit, F002 R > 60)
- Code: `Meditationstimer iOS/SmartReminderEngine.swift` (`scheduleNotifications` :376, `plannedRequests` :477, `expandedRequests` :508, `identifiersToRemove` :529), `Meditationstimer iOS/SmartRemindersView.swift` (DEBUG-Diagnose `reminder.diag.pending`, Editor)
- Recherche iOS: 64 gleichzeitig anstehende Anfragen je App (developer.apple.com/forums/thread/811171); welche bei Überschreitung behalten werden, ist widersprüchlich belegt (thread/765490), deshalb kappt die App selbst; eine wiederholende Anfrage zählt als eine.

## Architektur-Entscheidung (ADR)

- **ADR-Nr.:** keine neue; stützt sich auf ADR 0002 und Spec #243. Keine ADR wird gekippt.
- **Gewählt: A, reine Kappungsschicht nach `expandedRequests`** (Budget 60, Vorrang "nähere Auslösung zuerst"). Die Leiterformel K aus #243 bleibt unverändert; die Kappung greift nur, wenn die Summe nach der Leiter über 60 liegt (praktisch nur, wenn Woche 1 selbst über 60 liegt).

| Variante | Urteil |
|---|---|
| **A: Kappung 60 nach Vorrang** (30-45 Z.) | gewählt: Garantie <= 64, Kennungsschema bleibt |
| B: Grenze 64 statt 60 | kein Puffer; kippt, wenn S14 (#241) am Gerät zeigt, dass iOS exakt 64 zuverlässig hält |
| C: tägliche, nicht erledigte Erinnerung als eine Anfrage statt sieben | ändert das Kennungsschema aus #238 und alle Diagnose-Tests (120-180 Z.); als Folgeoptimierung denkbar |
| D: Grenze für eigene Erinnerungen im Editor | verletzt "keine neue Oberfläche, kein Hinweis" |

Was die Wahl kippen würde: Zeigt S14 am Gerät, dass iOS 64 sicher hält, kann das Budget angehoben werden (Konstante). Würde ADR 0002 die Erinnerung in einen Dienst verlegen, entfiele die Schicht.

## Entscheidungen (verbindlich)

1. **Neue reine Funktion** `SmartReminderEngine.cappedRequests(_:now:calendar:budget: Int = 60)` nach `expandedRequests` (keine Seiteneffekte, keine Uhr außer `now`). Hat die Liste höchstens `budget` Einträge, wird sie unverändert zurückgegeben (Bestandstests bleiben gültig).
2. **Vorrangregel (exakt).** Sortierschlüssel je Anfrage, aufsteigend:
   1. Zeitpunkt der nächsten Auslösung ab `now`: für wiederholende Anfragen (`oneShotDate == nil`) `calendar.nextDate(after: now, matching: Uhrzeit + Wochentag, matchingPolicy: .nextTime)`, für Einmal-Anfragen und Leiterstufen `oneShotDate`.
   2. Gleichstand: wiederholend (0) vor einmalig (1).
   3. Weiter Gleichstand: Ursprungsreihenfolge der Eingabeliste (stabil).
   Die ersten `budget` Anfragen bleiben, der Rest entfällt. Da wiederholende Anfragen innerhalb von sieben Tagen auslösen und Einmal-Anfragen frühestens nach sieben, folgt daraus "alle wiederholenden vor jeder Leiterstufe ab Woche 2, nähere vor fernerer Leiterstufe"; für Woche 1 gilt die Abweichung vom Wortlaut „wiederholende vor Leiter-Stufen“ (siehe Anmerkung zu AC-1, mit Begründung und Alternative). Eine Auslösung, die nicht berechenbar ist (`nextDate` liefert nil), sortiert zuletzt.
3. **Budget 60 bleibt** als Sicherheitsabstand zur Systemgrenze 64. Die bisherige Begründung "4 Reserve für die Mitteilung Phasenende" entfällt: `NotificationHelper.schedulePhaseEndNotification` wird in der iPhone-App nicht aufgerufen (nur Watch, `Meditationstimer Watch App/ContentView.swift`), `BackgroundNotifier.schedule` hat keinen Aufrufer. Die iPhone-App plant sonst keine Mitteilungen.
4. **Verhalten bei Kappung.** Eine gekappte Einmal-Anfrage fehlt, bis die App das nächste Mal geöffnet wird (Neuplanen bei Öffnen, Vordergrund, Tageswechsel, `claudeStoreDidChange`, `SessionDiary.didChange`); der betroffene Wochentag ist dann ohne Mitteilung. Bei Kappung wiederholender Anfragen (nur ab mehr als 60 wiederholenden) fehlen die jeweils am weitesten entfernten Wochentage. Beides ist kein Fehler, sondern die Systemgrenze; es gibt keinen Hinweis für den Nutzer.
5. **Einbau.** `scheduleNotifications` übergibt `cappedRequests(expandedRequests(...))`; `lastScheduledRequests` und die Liste `planned` für `identifiersToRemove` stammen aus dem gekappten Ergebnis. `identifiersToRemove` bleibt unverändert und entfernt dadurch Gekapptes aus dem Bestand beim nächsten Planen. `lastPlannedRequests` bleibt die ungekappte Woche-1-Liste (Tests #238 unverändert).
6. **Leiterformel K bleibt** (`clamp(⌊(60 - R) / n⌋, 1, 52)`). Der Fall R = 59, n = 7 ergibt weiter K = 1, nach der Kappung aber 60 statt 66 Anfragen (`testKFormula` wird angepasst).
7. **Eigene Erinnerungen im UI-Test (Korrektur in Phase TDD RED, 2026-12-08):** Seit #178 (AC-7, `ReminderListUITests/testListHasNoAddButtonAndNoTargetPicker`) hat die Liste keinen Anlege-Knopf; eigene Erinnerungen gibt es nur noch als Altbestand aus älteren App-Ständen im Speicher `smartReminders`. Die ursprüngliche Annahme "Anlegen über den Editor" (Kennungen `reminder.add`, `reminder.editor.title`, `reminder.editor.message`) entfällt deshalb ersatzlos, `SmartRemindersView.swift` bleibt unverändert. Neu (nur DEBUG, in `SmartReminderEngine.swift` vor dem Laden): Startargument `uitest-seed-own-reminders` mit `UITEST_OWN_REMINDERS=<n>` legt n eigene, tägliche Achtsamkeits-Erinnerungen ohne Ziel (`claude == nil`, alle Wochentage, Uhrzeiten 08:00 + Minute i) mit fester Kennung je i im echten Speicher an, falls noch nicht vorhanden (idempotent über Neustarts); vorher entfernt es gesetzte Kennungen mit Index >= n, so dass `UITEST_OWN_REMINDERS=0` den Altbestand des Tests wieder räumt (Aufräumen im tearDown, keine Wirkung auf Nachbartests). Das bildet den Altbestand nach, ohne Oberfläche. Ein Argument-Domain-Trick (`-smartReminders <data>`) scheidet aus, weil er Claude-Lieferungen im selben Schlüssel über Neustarts überdecken würde.
8. **Diagnose** `reminder.diag.pending` bleibt unverändert; eigene Erinnerungen zeigen dort `-` als itemId, gezählt werden alle Zeilen.
9. **Keine neue Oberfläche, kein Hinweis für den Nutzer**, keine neuen sichtbaren Texte (`Localizable.xcstrings` ohne Diff), keine Entwurfsvorschau nötig.
10. **Nur Dateien der Erinnerung.** Gewohnheiten-Dateien gehören #233 und werden nicht angefasst.

## Neue sichtbare Texte

Keine.

## Dependencies

| Abhängigkeit | Art | Stand |
|---|---|---|
| #178, #238, #243 (Erinnerung, Folgewoche, Leiter) | Voraussetzung | ausgeliefert (main), #243 geschlossen |
| `uitest-claude-apply`, `uitest-seed-session` (`UITEST_SEED_ITEM`, `UITEST_SEED_KIND`), `uitest-notifications-diag`, `uitest-disk-store` | Wiederverwendung | vorhanden |
| `Contracts/deliveries/vertrag/s10c-sechs-taeglich.json` | Lieferprobe | vorhanden |
| S14 #241 (Gerätenachweis) | nachgelagert, nicht Teil | offen |
| #233 (Gewohnheiten-Dateien) | nicht Teil | andere Sitzung |

## Scope

### Affected Files

| Datei | Änderung | App-LoC ca. |
|---|---|---|
| `Meditationstimer iOS/SmartReminderEngine.swift` | MODIFY: `cappedRequests` (rein), Aufruf in `scheduleNotifications` | 30 |
| `Meditationstimer iOS/SmartReminderEngine.swift` (DEBUG) | MODIFY: Startargument `uitest-seed-own-reminders` (Entscheidung 7) | ca. 15 |
| `LeanHealthTimerTests/ReminderLeiterTests.swift` | MODIFY: neue Kappungstests, `testKFormula` R = 59; `testSixClaudePlusOwnDailyAllDoneStaysWithinBudget` (Z. 184-195): Prüfung `all.count + 4 <= 64` und Reserve-Kommentar auf Budget 60 als Sicherheitsabstand umstellen (`count <= 60`), Aussage bleibt | zählt nicht |
| `LeanHealthTimerUITests/ReminderLieferungUITests.swift` | MODIFY: UI-Test sechs Claude + eigene aus dem Altbestand | zählt nicht |
| `DOCS/specs/features/feature-243-s10c-erinnerung-dauerhaft.md`, `DOCS/vertrag/lieferformat.md` | MODIFY: Grenzen wie im Code (AC-2) | zählt nicht |

### Estimated Changes

- App-Code erwartet ca. +35 Zeilen (Grenze 250), keine Funktion über 50 Zeilen.
- Unverändert (Diff muss leer sein): `Info.plist`, `Localizable.xcstrings`, `Services/TrackerSchema.swift`, `Services/TrackerModels.swift`, Validator, Schema, `felder.json`, `server/`, alle Gewohnheiten-Dateien.

## Implementation Details

**Reihenfolge (Lieferprobe zuerst):** (1) erster roter Test: UI-Lieferprobe (Paar `s10c-sechs-taeglich.json` per `uitest-claude-apply`, vier eigene tägliche aus dem Altbestand (`uitest-seed-own-reminders`), heute alles erledigt, Diagnose zählt <= 60; rot, weil 70); das Startargument kommt mit der Implementierung; (2) Unit-Tests (rot); (3) `cappedRequests` und Einbau; (4) Doku (AC-2); (5) Tests grün, Durchlauf im Simulator, Abschlusskommentar.

**Erledigen im UI-Test (D4, echter Weg):** Claude-Erinnerungen mit Ziel: Tagebuch-Sitzung per `uitest-seed-session` mit `UITEST_SEED_ITEM` -> `isDoneToday`. Eigene Erinnerungen ohne Ziel: `uitest-seed-session` mit `UITEST_SEED_KIND=meditation` schreibt nach Health -> `cancelMatchingReminders` (`Services/HealthKitManager.swift`) -> Storno -> Einmal-Anfrage. Eigene Erinnerungen stammen aus dem Altbestand (Entscheidung 7).

**Zahlenbeispiel:** sechs Claude + vier eigene, alle täglich, alle erledigt: 70 wiederholende Anfragen minus 10 (je Erinnerung ist der heutige Wochentag Einmal-Anfrage) = 60 wiederholende, dazu 10 Einmal-Anfragen mit K = 1 -> 70. Kappung behält die 60 wiederholenden (alle früher als jede Einmal-Anfrage), die 10 Einmal-Anfragen des heutigen Wochentags entfallen bis zum nächsten Öffnen. Mit zehn eigenen: 112 -> 60.

## Test Plan

"Unit" = `LeanHealthTimerTests`, "UI" = `LeanHealthTimerUITests`. UI-Aufrufe nur über `./Scripts/run-uitests.sh Klasse/Methode` oder `Klasse/`; Nachweis nur mit `Executed N tests`, N >= 1. Vor jedem schweren Lauf (xcodebuild, Simulator) die Sperren `/tmp/heavy-build.lock` und `/tmp/loose-ends-testlauf.lock` per `mkdir` nehmen und danach freigeben; nie zwei Simulatorläufe. Tests laufen nur im Simulator, nie auf Hennings Geräten. UI-Tests prüfen nie auf festen Text, nur Kennungen und Zustand.

### Automated Tests (TDD RED)

- [ ] **AC-1 (Lieferprobe, ERSTER roter Test, UI):** `ReminderLieferungUITests/testSixClaudePlusOwnDailyStayWithinSystemLimit`: GIVEN Paar "sechs täglich" per `uitest-claude-apply` und vier eigene tägliche Erinnerungen aus dem Altbestand (`uitest-seed-own-reminders`, `UITEST_OWN_REMINDERS=4`), alle heute erledigt (Claude: das Paar zielt auf zwei Inhalte, `claude.abendruhe-6` (1x) und `claude.tagesmitte-8` (5x); „heute erledigt“ gilt je Inhalt, daher zwei Starts mit `uitest-seed-session` und `UITEST_SEED_ITEM`, je einer pro Inhalt; eigene: ein Start `uitest-seed-session` mit `UITEST_SEED_KIND=meditation`, der über `cancelMatchingReminders` alle eigenen Achtsamkeits-Erinnerungen von heute erledigt), WHEN `reminder.diag.pending` gelesen wird, THEN höchstens 60 Zeilen, alle wiederholenden Zeilen vorhanden (keine `+w<k>`-Zeile vor einer fehlenden wiederholenden).
- [ ] **AC-1 (Unit, Kappung):** `ReminderLeiterTests/testSixClaudePlusFourOwnDailyAllDoneCappedTo60` und `testSixClaudePlusTenOwnDailyAllDoneCappedTo60`: GIVEN sechs Claude- und vier bzw. zehn eigene tägliche Erinnerungen, alle heute erledigt, fester `now` (Europe/Berlin), WHEN `cappedRequests(expandedRequests(...))`, THEN höchstens 60 Anfragen.
- [ ] **AC-1 (Unit, Vorrang):** `testCapKeepsAllRepeatingBeforeAnyLadderStep` (alle wiederholenden Anfragen bleiben vor jeder Leiterstufe, sofern sie selbst höchstens 60 sind), `testCapKeepsNearerFireDatesFirst` (jede Auslösung einer behaltenen Anfrage <= Auslösung jeder gekappten), `testCapTieRepeatingBeforeOneShotThenOriginalOrder` (Gleichstand), `testCapUnderBudgetReturnsInputUnchanged`.
- [ ] **AC-1 (Unit, K-Formel):** `testKFormula` mit R = 59, n = 7 erwartet nach Kappung 60 statt 66; die übrigen Fälle (R=0/n=1 -> K=52, R=0/n=7 -> 8, R=0/n=42 -> 1, n=0 keine Leiter) bleiben.
- [ ] **AC-1 (Unit, Aufräumen):** `testIdentifiersToRemoveDropsCappedIdentifiers`: Kennungen gekappter Anfragen stehen in `identifiersToRemove` und verbleiben nicht im Bestand.
- [ ] **AC-2 (Doku, Skript):** `Scripts/test-vertrag.sh` grün; prüfender Abgleich (Suche nach "wird nie überschritten", "Phasenende" und "Altgrenze" in Spec #243 und Vertrag liefert keine Aussage mehr, die dem Code widerspricht).
- [ ] **AC-3 (Abschluss, Beleg):** Abschlusskommentar im Issue mit D1-D14 einzeln und Beleg je Punkt, F001 und F002 wie unten.
- [ ] **AC-4 (Bestand):** `ReminderLeiterTests` (Bestandstests), `ReminderFolgewocheTests`, `SmartReminderEngineTests` und `ReminderLieferungUITests/`, `ReminderListUITests/`, `ReminderTapUITests/`, `LoeschenRueckfrageUITests/` grün mit `Executed N tests`, N >= 1; iOS-, Watch- und Widget-Build ohne Fehler.
- [ ] **RED-Beleg:** Die neuen Tests scheitern zuerst (70 bzw. 112 Anfragen statt höchstens 60; `cappedRequests` fehlt); Beleg der Lieferprobe ist der erste rote Lauf von AC-1 (UI).

## Acceptance Criteria

- **AC-1 (Systemgrenze):**
  - GIVEN sechs Erinnerungen von Claude und vier bzw. zehn eigene, alle täglich, alle heute erledigt,
  - WHEN die App plant,
  - THEN übergibt sie iOS höchstens 60 Anfragen; alle wiederholenden Anfragen stehen vor jeder Leiterstufe; jede Auslösung einer behaltenen Anfrage liegt nicht nach der einer gekappten; Gekapptes wird beim nächsten Planen entfernt.
  - Tests: siehe Test Plan AC-1 (Unit und UI).
- **AC-2 (Aussagen stimmen mit dem Code):**
  - GIVEN Spec #243 (Z. 66, 70, 118, 154, 170; Zeilen am 2026-12-08 geprüft) und Vertrag (`lieferformat.md` Z. 184-185),
  - WHEN dieser Schritt ausgeliefert ist,
  - THEN stehen dort die Grenzen wie im Code. Spec #243: "wird nie überschritten" (Z. 170) und die Altgrenze (Z. 66, 118) werden durch die Kappung auf 60 ersetzt; die Begründung "4 Reserve für Phasenende" entfällt zugunsten "Sicherheitsabstand zur Systemgrenze 64". Vertrag: Budget 60 als Sicherheitsabstand, Kappung nach Vorrang "nähere Auslösung zuerst" (wiederholend vor einmalig), Altgrenze entfällt, und ausdrücklich: "Ohne Öffnen der App endet die Planung für einen heute erledigten Wochentag nach der letzten Stufe, höchstens 52 Wochen, bei vielen Erinnerungen früher; eine gekappte Einmal-Mitteilung fehlt bis zum nächsten Öffnen der App." Das Lieferformat selbst ändert sich nicht.
  - Tests: `Scripts/test-vertrag.sh`, Abgleich siehe Test Plan.
- **AC-3 (Abschluss belegt):**
  - GIVEN der fertige Schritt,
  - WHEN der Abschlusskommentar im Issue entsteht,
  - THEN nennt er D1-D14 aus Epic #160 einzeln mit Beleg; F001 (Sommerzeit 02:00-03:00, #243) ist begründet erledigt (die Ortszeit existiert an diesem einen Tag nicht; iOS verschiebt auch wiederholende Auslösungen dorthin; nur eine Stufe betroffen); F002 (R > 60) ist durch diesen Schritt behoben; die Prüfgrenze (Gerät erst S14 #241) steht darin.
- **AC-4 (Bestand bleibt grün):**
  - GIVEN die Tests aus #238 und #243,
  - WHEN die Kappungsschicht eingebaut ist,
  - THEN laufen sie ohne Änderung ihrer Aussage grün (angepasst werden nur die Altgrenze in `testKFormula` und der Reserve-Satz in `testSixClaudePlusOwnDailyAllDoneStaysWithinBudget`); keine Kennung ist doppelt geplant, keine gekappte oder veraltete Anfrage bleibt bei iOS stehen.

## Prüfgrenze

- **Nicht prüfbar im Simulator ohne Wartezeit:** das Erscheinen der Mitteilungen zur Uhrzeit. Belegt wird die angemeldete Anfrage (Zahl, `next=`) über die DEBUG-Diagnose an der echten Planung.
- **Nicht geprüft:** Verhalten auf Hennings Geräten und das Verhalten von iOS selbst bei mehr als 64 Anfragen (S14, #241).

## Nicht-Ziele

- Variante B, C und D (siehe Tabelle); Änderung der Leiterformel K, des Kennungsschemas oder der Diagnose-Zeile.
- Neue Oberfläche, Hinweis für den Nutzer, Begrenzung eigener Erinnerungen im Editor, Änderung des 6er-Limits für Claude.
- Änderung des Lieferformats, der Fassung, des Validators oder von `felder.json`.
- Gewohnheiten-Dateien (#233), Gerätetest (S14), Kennzeichen "von Claude".

## Seiteneffekte

- Keine neuen Berechtigungen (`Info.plist` unverändert), keine geänderten AppStorage-Schlüssel, keine Audio-Dateien, keine Datenbankänderung, keine neuen Abhängigkeiten.
- Ein neues DEBUG-Startargument `uitest-seed-own-reminders` (nur Testbetrieb), keine neuen Kennungen, keine sichtbare Änderung.
- Bestehende angemeldete Anfragen jenseits der Kappung werden beim ersten Neuplanen entfernt, nicht vervielfacht.
- Bei sehr vielen Erinnerungen fehlen Einmal-Mitteilungen bis zum nächsten Öffnen (Entscheidung 4).

## Risiken

- **Ändert erwartete Zahlen:** `testKFormula` (66 -> 60); sonst nur Zahlen oberhalb 60 betroffen.
- **Vorrang-Rechnung:** `nextDate` und Zeitumstellung; Unit-Tests mit festem `now` (Europe/Berlin), inkl. Gleichstand.
- **Verwaiste Anfragen:** gekappte müssen entfernt werden; abgedeckt durch `identifiersToRemove` auf dem gekappten Ergebnis (Test).
- **UI-Test:** Altbestand per Startargument, Health-Freigabe, geteilter Simulator; Sperren je Lauf, `HealthSheetHelper` nutzen; Wiederholungen nicht als Grün zählen (`UITEST_NO_RETRY=1` zur Prüfung).
- **iOS-Verhalten bei > 64:** nicht belegbar, erst S14.
- **Risiko gesamt:** niedrig bis mittel.

## Offene Punkte

- Keine: Wortlaut von Issue #246 am 2026-12-08 abgeglichen und oben eingefügt.
- Keine Entscheidung an den PO offen: Ansatz A ist freigegeben.

## Definition of Done

- [ ] AC-1 bis AC-4 erfüllt, alle neuen Unit- und UI-Tests grün (`Executed N tests`, N >= 1)
- [ ] Bestandstests aus #238/#243 grün, iOS-, Watch- und Widget-Build ohne Fehler
- [ ] App-Code höchstens 250 Zeilen (erwartet ca. 35), keine Funktion über 50 Zeilen; `Info.plist`, `Localizable.xcstrings`, `TrackerSchema.swift` ohne Diff
- [ ] Spec #243 und Vertrag stimmen mit dem Code überein, `Scripts/test-vertrag.sh` grün
- [ ] Ablauf im Simulator als Nutzer durchgespielt (Stand, den Henning bekommt), Beleg über die Diagnose
- [ ] Abschlusskommentar im Issue mit D1-D14 einzeln, F001/F002 und Prüfgrenze (S14 #241)

## Changelog

- 2026-12-08 (TDD RED): Entscheidung 7 korrigiert: kein Anlege-Knopf seit #178, eigene Erinnerungen im UI-Test als Altbestand per `uitest-seed-own-reminders`; Kennungen im Editor entfallen.

- 2026-12-08: Initial spec created (Issue #246, Epic #160, S12 Schnitt 4, Ansatz A laut freigegebener Analyse)
- 2026-12-08: Issue-Wortlaut AC-1 bis AC-4 eingefügt, Belegplan D1-D14; Validator-Hinweise eingearbeitet (Seed je Inhalt, Reserve-Test, Zeilen #243).
