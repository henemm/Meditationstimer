---
entity_id: feature-243-s10c-erinnerung-dauerhaft
type: feature
created: 2026-12-08
updated: 2026-12-08
status: draft
workflow: s10c-erinnerung-dauerhaft
issue: 243
epic: 160
step: S10c/11
parent: epic-160-inhaltsmodell-umbau
---

# S10c Erinnerung dauerhaft: Leiter von Einmal-Anfragen nach "erledigt" (#243, Epic #160)

Von Claude lieferbar: ja. Es kommt kein neues Lieferfeld hinzu; jede von Claude gelieferte Erinnerung (Beschreibung unverändert, Vertrag `DOCS/vertrag/lieferformat.md`) erhält das neue Verhalten ohne Zutun. Beleg für "ja" ist der erste rote Test (Lieferprobe zuerst): eine Claude-Lieferung mit einer Erinnerung, die es vorher nie gab (Beispielpaar unter `Contracts/deliveries/vertrag/`, Name beim RED-Bau festgehalten), wird per `uitest-claude-apply` eingespeist; mit `uitest-seed-session` ist der heutige Wochentag erledigt; `reminder.diag.pending` (`uitest-notifications-diag`) zeigt dann für diesen Wochentag nicht nur die Folgewoche, sondern eine Leiter aus mehreren Wochen.

## Approval

- [ ] Approved

## Quelle der Akzeptanzkriterien

ACs = Issue #243 (AC-1 bis AC-7) in der Fassung der freigegebenen Analyse (`DOCS/context/s10c-erinnerung-dauerhaft.md`, Abschnitt "Analysis", Entscheidung Variante B). Wortlaut am 2026-12-08 gegen `gh issue view 243` abgeglichen: AC-1 bis AC-7 decken sich; ergänzt wurde der Nachweis von AC-3 "an der echten Planung" (UI-Test unten).

## Ziel vor Ticket

- **Bereich:** Gewohnheiten/Erinnerungen, quer über Meditation, Workout, Karte. **Baustein des Rahmens:** "Erinnerung als Angabe an einem Inhalt" (ADR 0002, S10 #178, S10b #238).
- **Was die App schon kann:** Erinnerung liefern und planen (je Wochentag eine wiederholende Anfrage); ist der Tag erledigt oder storniert, entfällt die Mitteilung von heute und eine Einmal-Anfrage deckt denselben Wochentag der Folgewoche ab (#238).
- **Echter Unterschied (kein "abgedeckt"):** Nach dieser einen Einmal-Anfrage ist der Wochentag nicht mehr geplant, bis die App wieder öffnet. Das ist eine Lücke im Baustein selbst, kein Einzelfall; wird gebaut.

## Purpose

Wer eine Erinnerung an einem Wochentag erledigt hat, bekommt sie an diesem Wochentag auch in den folgenden Wochen, ohne die App öffnen zu müssen: die App plant statt einer einzigen Einmal-Anfrage eine Leiter aus mehreren Einmal-Anfragen für die Wochen 1 bis K, soweit das Budget von iOS (64 anstehende Anfragen je App) es erlaubt.

## Source

- Issue #243, Epic #160, ADR 0002
- Kontext und Analyse (bindend, Variante B): `DOCS/context/s10c-erinnerung-dauerhaft.md`
- Vorgänger-Spec: `DOCS/specs/features/feature-238-s10b-erinnerung.md` (Folgewoche, `plannedRequests` mit `oneShotDate`)
- Vertrag: `DOCS/vertrag/lieferformat.md`, Abschnitt Folgewoche (Zeile ca. 180); Prüfung `Scripts/test-vertrag.sh`
- Code: `Meditationstimer iOS/SmartReminderEngine.swift` (`PlannedReminderRequest` :443, `plannedRequests` :470, `notificationIdentifier` :495, `identifiersToRemove` :500, `scheduleNotifications`, `schedule(_:for:)` :409-425), `Meditationstimer iOS/SmartRemindersView.swift` (`ReminderDiagnosis` :592-626, DEBUG)
- Recherche iOS (Quellen in der Analyse): `UNCalendarNotificationTrigger` hat kein Startdatum; Systemgrenze 64 anstehende Anfragen je App

## Architektur-Entscheidung (ADR)

- **ADR-Nr.:** keine (keine neue ADR); stützt sich auf ADR 0002 und Spec #238. Keine ADR wird gekippt.
- **Rationale:** Die Leiter ist eine reine Planungsschicht nach `plannedRequests` (Funktion ohne Seiteneffekte, `now` und `calendar` injiziert) und damit ohne Gerät und ohne Wartezeit testbar. Der Auftrag der Spec ist eine Planungsregel, kein Architekturschnitt.

| Variante | 1 Erinnerung Mo/Mi/Fr, Mo erledigt | 6 Claude täglich, alle erledigt | 8 täglich, alle erledigt | Urteil |
|---|---|---|---|---|
| Heute (K=1) | 3 Anfragen | 42 | 56 | Lücke ab Woche 2 |
| A: feste Leiter K=8 | 10 | 84 (über 64) | 112 (über 64) | verletzt AC-3 |
| **B: Leiter nach Budget 60, K = clamp(⌊(60-R)/n⌋, 1, 52)** | 60 (K=52, ein Jahr) | 60 (K=4) | 56 (K=1) | **gewählt** |
| C: Neuplanen im Hintergrund (`BGAppRefreshTask`) | - | - | - | neue Info.plist-Rechte, Lauf nicht garantiert, im Simulator nicht prüfbar; höchstens spätere Ergänzung |

**Gewählt: B.** Alternativen: A bricht die 64 schon bei sechs täglichen Erinnerungen; C ist eine neue Berechtigung mit nicht garantiertem Erfolg und scheidet für diesen Schritt aus.

**Was die Entscheidung kippen würde:** Zeigt S14 (#241) auf dem Gerät, dass iOS bei rund 60 anstehenden Anfragen schon welche verwirft, wird das Budget gesenkt (Konstante, kein Umbau). C käme nur bei einem echten Bedarf über ein Jahr hinaus in Frage. Würde ADR 0002 die Erinnerung aus der App-Planung in einen Dienst verlegen, entfiele die Leiter.

## Entscheidungen (verbindlich)

1. **Leiter nur für Einmal-Anfragen.** Hat `plannedRequests` für Erinnerung und Wochentag eine Anfrage mit `oneShotDate` (heute erledigt oder storniert, Auslösung heute bzw. bis `cancelledUntil`), dann entsteht daraus eine Leiter aus K Einmal-Anfragen für Woche 1 bis K desselben Wochentags. Wiederholende Anfragen bleiben unverändert. Heute entfällt weiter (Mitteilung von heute wird nicht geplant).
2. **Kennungen.** Woche 1 behält `activity-reminder-<uuid>-<weekday>` (Tests aus #238 bleiben gültig). Woche k >= 2 hat `activity-reminder-<uuid>-<weekday>-w<k>`. `notificationIdentifier(reminderId:weekday:week: Int = 1)`.
3. **Datum Woche k** = `calendar.date(byAdding: .weekOfYear, value: k-1, to: oneShotDate)`. Kein Rechnen mit 86400 Sekunden; die Ortszeit bleibt über Sommer-/Winterzeit (Europe/Berlin, März und Oktober) und Jahreswechsel gleich.
4. **Budget.** Konstante Budget = 60 (4 Reserve für die Mitteilung "Phasenende" während einer Sitzung, `NotificationHelper.schedulePhaseEndNotification`). R = Zahl der wiederholenden Anfragen, n = Zahl der Anfragen mit `oneShotDate`. **K = clamp(⌊(60 - R) / n⌋, 1, 52)**; bei n = 0 keine Leiter. Ist 60 - R < n, dann K = 1 (wie bisher, Altgrenze: ab etwa 10 täglichen Erinnerungen allein über 60 wiederholende Anfragen; außerhalb des Scopes, im Vertrag genannt). Die Obergrenze 52 (`maxWeeks`) deckt ein Jahr ohne App-Start ab.
5. **Neue reine Funktion** `SmartReminderEngine.expandedRequests(_:now:calendar:budget:maxWeeks:)` nach `plannedRequests`; `plannedRequests` bleibt unverändert (Tests #238 prüfen weiter genau eine Anfrage je Erinnerung und Wochentag). `PlannedReminderRequest.week: Int = 1`; Woche k >= 2 sind Kopien der Woche-1-Anfrage mit `week = k` und `oneShotDate` aus Entscheidung 3. Reihenfolge der Ausgabe: erst alle Anfragen aus `plannedRequests` (Woche 1), dann Woche 2, 3, ... (stabil, Test).
6. **Planen.** `scheduleNotifications` und `schedule(_:for:)` arbeiten auf der erweiterten Liste (Kennung aus `notificationIdentifier(..., week:)`, Trigger je Anfrage mit `oneShotDate` und `repeats: false`). `identifiersToRemove(pending:planned:)` bleibt wie es ist, bekommt aber die Kennungen der erweiterten Liste; deshalb verwaisen keine `-w<k>`-Anfragen, wenn K schrumpft, die Erinnerung geändert, zurückgenommen (`item_withdraw`) oder gelöscht wird (idempotentes Neuplanen, #238 Entscheidung 3).
7. **Diagnose (nur DEBUG, `ReminderDiagnosis`).** Zerlegung der Kennung: ist das letzte Teilstück `w<Zahl>`, wird es als Woche abgetrennt und das vorletzte ist der Wochentag; sonst wie bisher. **Format der Zeile (eindeutig):** das Wochentag-Feld bleibt für Woche 1 unverändert (`<wochentag>`), für Woche k >= 2 lautet es `<wochentag>+w<k>`; alle übrigen Felder, ihre Reihenfolge und `next=<ISO>` am Ende bleiben gleich: `<itemId> | <wochentag>[+w<k>] | <HH:mm> | <Text> | target=<type>:<id>[ | cancelledToday] | next=<ISO>`. So bleiben bestehende UI-Tests, die das Feld exakt vergleichen, gültig (je Wochentag genau eine Zeile mit reinem Wochentag-Feld), und die Leiter ist an `+w<k>` und an `next=` sichtbar. `CLAUDE.md` (Startargumente, Zeile `uitest-notifications-diag`) wird ergänzt.
8. **Vertrag.** `DOCS/vertrag/lieferformat.md`, Abschnitt Folgewoche: im selben Änderungssatz Leiter (K Wochen), Budget (60 von 64 mit 4 Reserve), Formel für K, Obergrenze 52 Wochen, Altgrenze bei sehr vielen wiederholenden Anfragen und "App füllt die Leiter bei jedem Öffnen wieder auf". Das Lieferformat selbst ändert sich nicht (`felder.json`, Fassung unverändert). `Scripts/test-vertrag.sh` bleibt grün.
9. **Engine-Seam (RED-Bau, 2026-12-08):** `lastPlannedRequests` bleibt die Woche-1-Liste aus `plannedRequests` (Tests #238 gültig). Neu `lastScheduledRequests: [PlannedReminderRequest]`, synchron in `scheduleNotifications()` gesetzt: genau die erweiterte Liste aus `expandedRequests`, die per `add` angemeldet wird.
10. **Keine neue Oberfläche**, keine neuen sichtbaren Texte, keine neue Berechtigung (`Info.plist` unverändert), kein neuer AppStorage-Schlüssel, keine Schemaänderung.

## Neue sichtbare Texte

Keine. Die Änderung wirkt nur auf angemeldete Mitteilungen; `Localizable.xcstrings` bleibt ohne Diff. Keine Entwurfsvorschau nötig.

## Dependencies

| Abhängigkeit | Art | Stand |
|---|---|---|
| S10 #178, S10b #238 (Erinnerung, Folgewoche, idempotentes Neuplanen) | Voraussetzung | ausgeliefert (main) |
| `plannedRequests`, `identifiersToRemove`, `notificationIdentifier` | Erweiterung | vorhanden |
| `uitest-claude-apply`, `uitest-seed-session` (`UITEST_SEED_ITEM`), `uitest-notifications-diag`, `uitest-disk-store` | Wiederverwendung | vorhanden |
| `Contracts/deliveries/vertrag/`, `Scripts/test-vertrag.sh` | Beispielpaar, Prüfung | vorhanden |
| S14 #241 (Gerätenachweis) | nachgelagert, nicht Teil | offen |
| #230 Kettenprobe, Dateien anderer Sitzungen | nicht Teil | Sperrdateien `/tmp/meditationstimer-uitest.lock` und `/tmp/heavy-build.lock` einhalten |

## Scope

### Affected Files

| Datei | Änderung | App-LoC ca. |
|---|---|---|
| `Meditationstimer iOS/SmartReminderEngine.swift` | MODIFY: `PlannedReminderRequest.week`, `notificationIdentifier(..., week:)`, `expandedRequests(...)`, `scheduleNotifications`/`schedule` auf erweiterte Liste | 50 bis 60 |
| `Meditationstimer iOS/SmartRemindersView.swift` | MODIFY (nur DEBUG): `ReminderDiagnosis` trennt `w<k>` ab, Wochentag-Feld `<wochentag>+w<k>` | 10 bis 20 |
| `DOCS/vertrag/lieferformat.md` | MODIFY: Leiter, Budget, Grenzen (zählt nicht) | - |
| `Contracts/deliveries/vertrag/` | CREATE: ein Beispielpaar `input`/`delivery` (Lieferprobe, Name beim RED-Bau festgehalten); `valid/` und `felder.json` unverändert | - |
| `LeanHealthTimerTests/ReminderLeiterTests.swift` | CREATE (Unit, AC-1, AC-3, AC-4) | zählt nicht |
| `LeanHealthTimerUITests/ReminderLieferungUITests.swift` | MODIFY (AC-1 am echten Speicher, AC-5) | zählt nicht |
| `CLAUDE.md`, `Meditationstimer iOS/CLAUDE.md` | MODIFY: Diagnose-Zeile `+w<k>`, Abschnitt Erinnerung: Leiter | zählt nicht |
| `Scripts/test-vertrag.sh`, `server/test/vertrag.test.ts` | MODIFY: Schritt S10c und Dateinamen `s10c-*.json` zulassen | zählt nicht |
| `LeanHealthTimerUITests/ReminderListUITests.swift` | MODIFY: Diagnose wertet nur Woche-1-Zeilen aus | zählt nicht |
| `Tests/release/test-243-umfang.sh` | CREATE (Muster `test-238-umfang.sh`): zählt App-Zeilen der zwei App-Dateien, scheitert über 250 | zählt nicht |

### Estimated Changes

- Dateien: 2 App-Dateien (Swift), 1 Vertrag, 1 Beispielpaar, 1 neue Unit-Testdatei, 1 geänderte UI-Testdatei, Doku
- LoC App-Code: ca. +60 bis +80 / -5 (Grenze 250; Tests, `Contracts/`, `DOCS/` zählen nicht)

Unverändert (Diff muss leer sein): `Info.plist`, `Localizable.xcstrings`, `Services/TrackerSchema.swift`, `Services/TrackerModels.swift`, Validator, Schema, `felder.json`, `server/`.

## Implementation Details

**Reihenfolge (Lieferprobe zuerst):** (1) Beispielpaar und Vertrag fortschreiben, (2) erster roter Test: Lieferprobe als UI-Test (Paar per `uitest-claude-apply`, heute erledigt per `uitest-seed-session`, Diagnose zeigt Leiter; rot, weil nur eine Einmal-Anfrage geplant ist), (3) Unit-Tests `ReminderLeiterTests` (rot), (4) App: `expandedRequests`, Kennung, Planen, (5) Diagnose, (6) UI-Tests grün, (7) Doku und Abschlusskommentar.

**`expandedRequests` (rein):** Eingabe `[PlannedReminderRequest]` aus `plannedRequests`, `now`, `calendar`, `budget` (Standard 60), `maxWeeks` (Standard 52). Zählt R (ohne `oneShotDate`) und n (mit `oneShotDate`), berechnet K nach Entscheidung 4 und hängt für jede Einmal-Anfrage die Wochen 2 bis K an. Keine Seiteneffekte, keine Uhr außer dem übergebenen `now`.

**Selbstheilung:** Die App plant bei jedem Öffnen, Vordergrund, Tageswechsel (S10b) neu. Dabei rückt die Leiter nach: vergangene Wochen entfallen von selbst, `oneShotDate` wird aus dem neuen `now` berechnet, fehlende Wochen kommen hinzu.

**Restgrenze (offen genannt):** Unbegrenzt "dauerhaft" ist ohne laufende App technisch nicht möglich. Die Leiter deckt höchstens K Wochen ab (bei wenigen Erinnerungen bis zu 52, bei sechs täglichen Claude-Erinnerungen 4). Bei mehr als 60 wiederholenden Anfragen bleibt es bei K = 1 (Altgrenze). Das Verhalten von iOS bei Überschreitung der 64 (frühere oder spätere Anfragen fallen weg) ist widersprüchlich belegt und wird erst in S14 (#241) am Gerät geprüft (AC-7).

## Test Plan

"Unit" = `LeanHealthTimerTests`, "UI" = `LeanHealthTimerUITests`. UI-Aufrufe immer `./Scripts/run-uitests.sh Klasse/Methode` oder `Klasse/`; Nachweis nur mit `Executed N tests`, N >= 1; vorher Sperrdateien per `mkdir` nehmen. Tests laufen im Simulator, nie auf Geräten von Henning. UI-Tests prüfen nie auf festen Text, nur Kennungen und Zustand (`reminder.diag.pending`).

### Automated Tests (TDD RED)

- [ ] **AC-1 (Lieferprobe, ERSTER roter Test, UI):** `ReminderLieferungUITests/testDoneTodayBuildsLadderOfFollowingWeeks`: GIVEN eine Claude-Lieferung mit einer Erinnerung, die es vorher nie gab (neues Paar, `uitest-claude-apply`, `uitest-disk-store`), Auslösung heute noch bevorstehend und die Einheit heute erledigt (`uitest-seed-session` mit `UITEST_SEED_ITEM`), WHEN die Diagnose (`uitest-notifications-diag`) gelesen wird, THEN steht für den heutigen Wochentag genau eine Zeile mit reinem Wochentag-Feld (Woche 1, `next=` in sieben Tagen) und mindestens eine weitere Zeile `<wochentag>+w2` mit `next=` in 14 Tagen; die Zahl der Zeilen entspricht K aus Entscheidung 4.
- [ ] **AC-1 (rein, Unit):** `ReminderLeiterTests/testMondayDoneYieldsMondaysInOneTwoThreeAndEightWeeks`: GIVEN eine Erinnerung Mo/Mi/Fr, Montag erledigt, fester `now` (Europe/Berlin), WHEN `expandedRequests`, THEN Auslösungen am Montag in 1, 2, 3 und 8 Wochen vorhanden, Kennungen Woche 1 ohne Zusatz, Woche k mit `-w<k>`; Mittwoch und Freitag bleiben wiederholend (nur eine Anfrage, `week == 1`).
- [ ] **AC-2 (Heute entfällt, #238 grün):** Unit `testTodayStaysCancelledInLadder` (keine Anfrage mit Datum heute); die Bestandstests `ReminderFolgewocheTests` laufen unverändert grün (`plannedRequests` unverändert).
- [ ] **AC-3 (Budget, Unit):** `testSixClaudePlusOwnDailyAllDoneStaysWithinBudget`: GIVEN sechs Claude-Erinnerungen täglich plus eigene tägliche Erinnerungen, alle erledigt, WHEN `expandedRequests`, THEN höchstens 60 Anfragen und zusammen mit 4 Reserve höchstens 64; zusätzlich `testKFormula` (R, n, erwartetes K für R=0/n=1 -> 52, R=0/n=7 -> 8, R=0/n=42 -> 1, R=59/n=7 -> 1 (Altgrenze), n=0 -> keine Leiter), `testLadderOrderIsStable`.
- [ ] **AC-3 (Budget an der echten Planung, UI):** `ReminderLieferungUITests/testSixDailyClaudeRemindersStayWithinBudget`: GIVEN sechs tägliche Claude-Erinnerungen (eine Lieferung, `uitest-claude-apply`) plus eine eigene tägliche, eine davon heute erledigt (`uitest-seed-session` mit `UITEST_SEED_ITEM`), WHEN die Diagnose gelesen wird, THEN zählt `reminder.diag.pending` höchstens 60 Zeilen der Erinnerungen und die Zahl der `+w<k>`-Zeilen entspricht K aus Entscheidung 4 (R = 48, n = 1 -> K = 12).
- [ ] **AC-4 (keine Doppelten, Unit):** `testNoDuplicateFireDatePerReminderAndDay` (je Erinnerung und Kalendertag höchstens eine Anfrage über alle Wochen), `testNoDuplicateIdentifiers`, `testDstMarchKeepsLocalTime` (Zeitumstellung März, Europe/Berlin, 20:00 bleibt 20:00), `testDstOctoberKeepsLocalTime`, `testYearEndKeepsLocalTime` (Jahreswechsel).
- [ ] **AC-5 (Ändern, Zurücknehmen, Löschen ohne verwaiste `-w<k>`, UI):** `ReminderLieferungUITests/testLadderFollowsUpdateWithdrawAndDelete`: nach `item_update` (andere Uhrzeit, höhere Revision) zeigen alle Leiter-Zeilen die neue `HH:mm` und keine die alte; nach `item_withdraw` und nach Löschen steht keine Zeile mit `+w<k>` mehr in der Diagnose. Unit `testIdentifiersToRemoveDropsOrphanLadderIdentifiers` (K schrumpft, Erinnerung entfällt: alte `-w<k>`-Kennungen stehen in `identifiersToRemove`).
- [ ] **AC-6 (Vertrag):** `Scripts/test-vertrag.sh` grün mit dem fortgeschriebenen Folgewoche-Abschnitt.
- [ ] **AC-7 (nachgelagert):** Erscheinen auf dem Gerät erst in S14 (#241); hier kein Gerätetest. Abschlusskommentar nennt Prüfgrenze und Verbleib.
- [ ] **Abschluss:** `Tests/release/test-243-umfang.sh` (App-Code höchstens 250 Zeilen, `Info.plist`, `Localizable.xcstrings`, `TrackerSchema.swift` ohne Diff); Komplett-Unit-Suite und `ReminderLieferungUITests/`, `ReminderListUITests/`, `ReminderTapUITests/`, `LoeschenRueckfrageUITests/` grün mit `Executed N tests`, N >= 1; iOS-, Watch- und Widget-Build ohne Fehler.
- [ ] **RED-Beleg:** Die neuen Tests scheitern zuerst (keine Leiter, keine `-w<k>`-Kennungen, Diagnose kennt `+w<k>` nicht); Beleg der Lieferprobe ist der erste rote Lauf von AC-1.

## Acceptance Criteria

AC-1 bis AC-7 wie im Issue #243 (Nummer und Inhalt, siehe Hinweis oben); Tests je AC siehe Test Plan.

- **AC-1 (Leiter, Lieferprobe):** Ist die Erinnerung an einem Wochentag erledigt oder storniert und die Auslösung heute noch bevorstehend, sind die Wochen 1 bis K desselben Wochentags als Einmal-Anfragen geplant (Mo/Mi/Fr, Mo erledigt: Montage in 1, 2, 3 und 8 Wochen). Nachweis rein und am echten Speicher über die Diagnose.
- **AC-2 (Heute entfällt):** Die Mitteilung von heute wird nicht geplant; die Tests aus #238 bleiben grün.
- **AC-3 (Budget):** Bei sechs Claude-Erinnerungen plus eigenen täglichen, alle erledigt, bleibt die Planung bei höchstens 60 Anfragen (höchstens 64 mit Reserve).
- **AC-4 (Zeit stabil, keine Doppelten):** Je Erinnerung und Tag keine doppelte Anfrage, auch über mehrere Wochen, Zeitumstellung (März/Oktober Europe/Berlin) und Jahreswechsel; die Ortszeit bleibt gleich.
- **AC-5 (Ändern, Zurücknehmen, Löschen):** `item_update`, `item_withdraw` und Löschen lassen keine verwaisten `-w<k>`-Anfragen zurück.
- **AC-6 (Vertrag):** `DOCS/vertrag/lieferformat.md` beschreibt Leiter, Budget und Grenzen; `Scripts/test-vertrag.sh` grün.
- **AC-7 (nachgelagert):** Erscheinen auf dem Gerät erst in S14 (#241); die Spec behauptet es nicht.

## Prüfgrenze

- **Nicht prüfbar im Simulator ohne Wartezeit:** das Erscheinen der Mitteilungen zur Uhrzeit. Belegt wird die angemeldete Anfrage (Zeitpunkt, Text, Ziel, `next=`) über `expandedRequests` und die DEBUG-Diagnose am echten Speicher.
- **Nicht geprüft:** Verhalten auf Hennings Geräten und das Verhalten von iOS bei mehr als 64 Anfragen (S14, #241).
- **Altgrenze:** Ab etwa 10 täglichen Erinnerungen (über 60 wiederholende Anfragen) bleibt es bei K = 1 wie bisher; außerhalb dieses Scopes, im Vertrag genannt.
- Die Grenzen stehen im Abschlusskommentar des Issues.

## Nicht-Ziele

- Variante A (feste Leiter) und Variante C (Neuplanen im Hintergrund, `BGAppRefreshTask`).
- Neue Oberfläche, neue sichtbare Texte, neue Anlege- oder Bearbeiten-Funktionen.
- Änderung des Lieferformats, der Fassung, des Validators oder von `felder.json`.
- Änderung der wiederholenden Anfragen, der Auslöser (S10b) oder des 6er-Limits für Claude-Erinnerungen.
- Kein Gerätetest (S14, #241); kein Kennzeichen "von Claude".

## Seiteneffekte

- Keine neuen Berechtigungen (`Info.plist` unverändert), keine AppStorage-Änderung, keine Audio-Dateien, keine Datenbankänderung, keine neuen Abhängigkeiten.
- Mitteilungskennungen: Woche 1 unverändert `activity-reminder-<uuid>-<weekday>`; neu `…-<weekday>-w<k>`. Bestehende angemeldete Anfragen werden beim ersten Neuplanen ersetzt, nicht vervielfacht; `-w<k>` ältere Stände gibt es nicht.
- Diagnose-Zeile (nur DEBUG): Wochentag-Feld für Woche k >= 2 `<wochentag>+w<k>`; `CLAUDE.md` unter "Startargumente für UI-Tests" ergänzen.
- Mehr angemeldete Anfragen (bis 60 statt bis 56): die Systemgrenze 64 wird nie überschritten.

## Risiken

- **64er-Grenze:** Budget 60 begrenzt K; bei vielen täglichen Erinnerungen bleibt die Leiter kurz (gewollt, im Vertrag). Verhalten bei Überschreitung am Gerät erst in S14.
- **Bestehende #238-Tests:** bleiben gültig, weil `plannedRequests` unverändert ist und die Leiter eine eigene Schicht ist.
- **Diagnose muss Zusatz lesen:** sonst sähe der UI-Test die Leiter nicht (Entscheidung 7, Test AC-1 UI).
- **Kalenderrechnung:** nur `Calendar`-Arithmetik (`.weekOfYear`), Unit-Tests mit festen Daten für März, Oktober, Jahreswechsel.
- **Mitteilungsplanung ist unsichtbar:** Fehler fielen erst Wochen später auf; deshalb Beleg am echten Speicher über die Diagnose.
- **Geteilter Simulator:** Sperrdateien einhalten, nie zwei Simulatorläufe.
- **Risiko gesamt:** Gering bis mittel.

## Offene Punkte

- Keine Entscheidung an den PO nötig: Variante B ist Tech-Lead-Entscheidung laut freigegebener Analyse.
- Name des neuen Beispielpaars wird beim RED-Bau gegen die Datei festgehalten und im Changelog genannt.
- Wortlaut von Issue #243 abgeglichen (2026-12-08), keine Abweichung offen.

## Definition of Done

- [ ] AC-1 bis AC-6 erfüllt, AC-7 als nachgelagert benannt; alle neuen Unit- und UI-Tests grün (`Executed N tests`, N >= 1)
- [ ] Bestandstests (`ReminderFolgewocheTests`, `SmartReminderEngineTests`, `ReminderLieferungUITests`, `ReminderTapUITests`, `LoeschenRueckfrageUITests`) grün
- [ ] iOS-, Watch- und Widget-Build ohne Fehler
- [ ] App-Code höchstens 250 Zeilen (erwartet ca. +60 bis +80), keine Funktion über 50 Zeilen; `Info.plist`, `Localizable.xcstrings`, `TrackerSchema.swift` ohne Diff
- [ ] Vertrag und Beispielpaar im selben Änderungssatz, `Scripts/test-vertrag.sh` grün
- [ ] Ablauf im Simulator als Nutzer durchgespielt (Stand, den Henning bekommt), Beleg über die Diagnose
- [ ] `CLAUDE.md` (Diagnose-Zeile) und `Meditationstimer iOS/CLAUDE.md` (Abschnitt Erinnerung) ergänzt
- [ ] Abschlusskommentar im Issue mit Prüfgrenze und Verweis auf S14 (#241)

## Changelog

- 2026-12-08: RED-Bau: Beispielpaare `s10c-abendruhe-taeglich.json` (Lieferprobe, mit `update`) und `s10c-sechs-taeglich.json` (AC-3). AC-3-UI rechnet K aus der tatsächlich geplanten Lage (im Simulator ohne eigene tägliche Erinnerung: R=41, n=1, K=19 statt Beispiel K=12).
- 2026-12-08: RED-Bau: Entscheidung 9 (Engine-Seam `lastScheduledRequests`); bestehender UI-Helfer `matchesDone` (#238) wertet nur Zeilen ohne `+w<k>` aus; `Scripts/test-vertrag.sh` kennt Schritt S10c.
- 2026-12-08: Initial spec created (Issue #243, Epic #160, S10c/11, Variante B laut freigegebener Analyse)
