# Kontext: s10c-erinnerung-dauerhaft (#243, Epic #160 S10c)

## Ziel vor Ticket
- Bereich: Gewohnheiten/Erinnerungen (Baustein „Erinnerung an jedem Inhalt“, S10 #178, S10b #238).
- Kann die App schon: heute erledigt → heutige Mitteilung entfällt, eine Einmal-Anfrage für denselben Wochentag der Folgewoche.
- Echter Unterschied: Nach dieser Einmal-Anfrage ist für den Wochentag nichts mehr geplant, bis die App wieder öffnet. Kein Einzelfall, sondern eine Lücke im Baustein selbst → bauen.

## Betroffene Stellen
- `Meditationstimer iOS/SmartReminderEngine.swift`
  - `plannedRequests` (rein): je Erinnerung und Wochentag eine Anfrage, `oneShotDate = occ + 7 Tage` bei heute erledigt / storniert.
  - `scheduleNotifications()`: holt `getPendingNotificationRequests`, entfernt veraltete `activity-reminder-*`-Kennungen (`identifiersToRemove`), plant jede Anfrage per `schedule(_:for:)` (`repeats: oneShotDate == nil`).
  - `notificationIdentifier` = `activity-reminder-<uuid>-<weekday>` (Weekday rawValue String).
- `Meditationstimer iOS/SmartRemindersView.swift` `ReminderDiagnosis` (DEBUG): zerlegt die Kennung (`parts.last` = Wochentag, Rest = UUID); Zeile mit `cancelledToday` bei nicht wiederholend und `next=<ISO>` aus `nextTriggerDate()`. Eine Kennung mit Zusatz würde heute verworfen.
- Andere Mitteilungen der App: `NotificationHelper.schedulePhaseEndNotification` (Phasenende während einer Sitzung, kurzlebig), `BackgroundNotifier.schedule` (ungenutzt).
- Vertrag `DOCS/vertrag/lieferformat.md` Abschnitt S10-Regeln, Punkt „Folgewoche (S10b, #238)“ (Zeile ~180), „Grenze: Höchstens sechs Erinnerungen von Claude“.

## Bestehende Tests
- `LeanHealthTimerTests/ReminderFolgewocheTests.swift` (#238, rein, feste Uhr Europe/Berlin): u. a. `testOneShotUsesSameIdentifierAsRepeating`, `testNoDuplicateWeekdaysForOneReminder` (je Erinnerung+Wochentag genau eine *geplante* Anfrage), Jahreswechsel, Zeitumstellung.
- `LeanHealthTimerUITests/ReminderLieferungUITests.swift` (#178/#238): `testDoneTodayKeepsSameWeekdayNextWeek`, `testReactivationReplansAfterDayChange`, `testRealSessionOfZazenCancelsTodaysNotificationAndSurvivesRestart`, Löschen/`item_update` über `reminder.diag.pending`.
- Startargumente: `uitest-claude-apply`, `uitest-seed-session` (`UITEST_SEED_ITEM`), `uitest-notifications-diag`.

## Recherche iOS (Quellen in der Analyse)
- `UNCalendarNotificationTrigger` hat kein Startdatum; ein wiederholender Auslöser mit Wochentag feuert beim nächsten Treffer, also auch heute. Workaround laut Apple-Foren: Einmal-Anfrage plus Neuanmeldung der Serie, wenn sie feuert (braucht laufende App).
- Grenze 64 anstehende Anfragen je App (Apple DTS); Berichte, dass bei Überschreitung gar keine mehr kommen.

## Risiken
- 64er-Grenze bei vielen täglichen Erinnerungen.
- Bestehende #238-Tests (eine Anfrage je Erinnerung und Wochentag) müssen grün bleiben → Erweiterung als eigene Schicht nach `plannedRequests`.
- Diagnose muss Zusatz-Kennungen lesen können, sonst sieht der UI-Test sie nicht.

## Analysis

### Art und Ziel
Feature-Nachbesserung im Baustein „Erinnerung an jedem Inhalt“ (Gewohnheiten, S10/S10b). Von Claude lieferbar: ja. Es kommt kein neues Lieferfeld hinzu; jede gelieferte Erinnerung erhält das neue Verhalten ohne Zutun.

### Recherche iOS (Quellen)
- `UNCalendarNotificationTrigger` hat kein Startdatum. Eine wiederholende Serie aus Wochentag und Uhrzeit löst beim nächsten Treffer aus, also auch heute. Der Ausweg „Einmal-Anfrage, dann Serie anmelden, wenn sie feuert“ braucht die laufende App. Quellen: https://developer.apple.com/forums/thread/766158, https://developer.apple.com/forums/thread/674860, https://developer.apple.com/forums/thread/697599
- Je App gelten höchstens 64 anstehende Anfragen. Das ist eine Systemgrenze ohne Fehlermeldung. Ob iOS bei Überschreitung die frühesten oder die zuletzt angelegten Anfragen behält, ist widersprüchlich belegt. Quellen: https://developer.apple.com/forums/thread/811171, https://developer.apple.com/forums/thread/765490, https://developer.apple.com/forums/thread/860039
- Folge: Ohne laufende App lässt sich der übersprungene Wochentag nur durch mehrere Einmal-Anfragen im Voraus abdecken. Unbegrenzt „dauerhaft“ ist technisch nicht möglich. Die App plant bei jedem Öffnen neu und füllt die Leiter dabei wieder auf.

### Varianten (strategische Bewertung)
| Variante | 1 Erinnerung Mo/Mi/Fr, Mo erledigt | 6 Claude täglich, alle erledigt | 8 täglich, alle erledigt | Urteil |
|---|---|---|---|---|
| Heute (K=1) | 3 Anfragen | 42 | 56 | Lücke ab Woche 2 |
| A: feste Leiter K=8 | 10 | 84 (über 64) | 112 (über 64) | verletzt AC-3 |
| B: Leiter nach Budget 60, K = clamp(⌊(60−R)/n⌋, 1, 52) | 60 (K=52, ein Jahr) | 60 (K=4) | 56 (K=1) | **gewählt** |
| C: Neuplanen im Hintergrund (BGAppRefreshTask) | — | — | — | neue Info.plist-Rechte, Lauf nicht garantiert, nicht prüfbar; höchstens Ergänzung |

Dabei ist R die Zahl der wiederholenden Anfragen und n die Zahl der übersprungenen Erinnerungs-Wochentage. Die Reserve von 4 Anfragen bleibt für die Mitteilung „Phasenende“ während einer Sitzung.

**Entscheidung: B.** Die Obergrenze liegt bei 52 Wochen statt bei 8. Wer wenige Erinnerungen hat, ist damit ein Jahr ohne App-Start abgedeckt; das kommt dem Ziel „dauerhaft“ am nächsten. Die feste Leiter (A) bricht die 64. Die Hintergrund-Variante (C) wäre eine neue Berechtigung, und ihr Erfolg ist nicht garantiert. Kippen würde die Entscheidung, wenn S14 (#241) auf dem Gerät zeigt, dass iOS bei rund 60 anstehenden Anfragen schon welche verwirft. Dann wird das Budget gesenkt; C käme nur bei einem echten Bedarf über ein Jahr hinaus in Frage.

### Regeln
- Woche 1 behält die Kennung `activity-reminder-<uuid>-<weekday>`. Damit bleiben die Tests aus #238 gültig. Woche k ≥ 2 hat die Kennung `…-<weekday>-w<k>`.
- Das Datum für Woche k ist `calendar.date(byAdding: .weekOfYear, value: k-1, to: oneShotDate)`. So bleibt die Ortszeit über Sommer-/Winterzeit und Jahreswechsel gleich (AC-4).
- Die Leiter gibt es nur für Anfragen mit `oneShotDate`, also für heute erledigt oder storniert. Wiederholende Anfragen bleiben unverändert.
- Sind die wiederholenden Anfragen allein schon zu viele (ab 10 täglichen Erinnerungen sind es über 60), plant die App wie bisher: K=1, nichts zusätzlich. Das ist eine Altgrenze außerhalb dieses Scopes; der Vertrag und der Abschluss nennen sie.
- Ändern, Zurücknehmen und Löschen laufen über das idempotente Neuplanen. `identifiersToRemove` behält nur Kennungen, die neu geplant werden (Präfixfilter). Deshalb verwaisen keine `-w<k>`-Anfragen (AC-5), sofern `planned` aus der erweiterten Liste gebaut wird.

### Betroffene Dateien
- `Meditationstimer iOS/SmartReminderEngine.swift` (MODIFY):
  - neue reine Funktion `expandedRequests(_:now:calendar:budget:maxWeeks:)` nach `plannedRequests`, die `plannedRequests` unverändert lässt;
  - `PlannedReminderRequest.week` (Default 1);
  - `notificationIdentifier(…, week: Int = 1)`;
  - `scheduleNotifications` und `schedule` nutzen die erweiterte Liste.
- `Meditationstimer iOS/SmartRemindersView.swift` (MODIFY): `ReminderDiagnosis` trennt einen Zusatz `w<k>` vor dem Wochentag ab.
- `DOCS/vertrag/lieferformat.md` (MODIFY): Abschnitt Folgewoche um Leiter, Budget und Grenzen ergänzen (AC-6).
- Tests: neu `LeanHealthTimerTests/ReminderLeiterTests.swift` (AC-1, AC-3, AC-4 rein); UI-Test in `ReminderLieferungUITests.swift` über `reminder.diag.pending` (AC-1, AC-5).
- Schätzung: rund 60–80 Zeilen App-Code in 2 App-Dateien.

### Risiken
- Die Systemgrenze verhält sich auf dem Gerät womöglich anders als dokumentiert. Das wird in S14 (#241) belegt (AC-7).
- Die Diagnosezeile muss Zusatzkennungen lesen, sonst sieht der UI-Test sie nicht.
- Bei vielen täglichen Erinnerungen bleibt die Leiter kurz. Das ist gewollt und steht im Vertrag.

## RED-Bau (2026-12-08, Umsetzungsdetails ohne Änderung an ACs und Freigabe)

- **Engine-Seam (RED-Bau, 2026-12-08):** `lastPlannedRequests` bleibt die Woche-1-Liste aus `plannedRequests` (Tests #238 gültig). Neu `lastScheduledRequests: [PlannedReminderRequest]`, synchron in `scheduleNotifications()` gesetzt: genau die erweiterte Liste aus `expandedRequests`, die per `add` angemeldet wird.
- | `Scripts/test-vertrag.sh`, `server/test/vertrag.test.ts` | MODIFY: Schritt S10c und Dateinamen `s10c-*.json` zulassen | zählt nicht |
- | `LeanHealthTimerUITests/ReminderListUITests.swift` | MODIFY: Diagnose wertet nur Woche-1-Zeilen aus | zählt nicht |
- 2026-12-08: RED-Bau: Beispielpaare `s10c-abendruhe-taeglich.json` (Lieferprobe, mit `update`) und `s10c-sechs-taeglich.json` (AC-3). AC-3-UI rechnet K aus der tatsächlich geplanten Lage (im Simulator ohne eigene tägliche Erinnerung: R=41, n=1, K=19 statt Beispiel K=12).
- 2026-12-08: RED-Bau: Entscheidung 9 (Engine-Seam `lastScheduledRequests`); bestehender UI-Helfer `matchesDone` (#238) wertet nur Zeilen ohne `+w<k>` aus; `Scripts/test-vertrag.sh` kennt Schritt S10c.
