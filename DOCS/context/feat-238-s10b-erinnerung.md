# Kontext: #238 S10b Erinnerung – Nachbesserung zu S10 (#178)

Epic #160 (ADR 0002), Stand main = 6b8106c (keine neueren Commits auf origin/main am 2026-12-07 14:45).

## Ziel vor Ticket
- Bereich: alle drei (Erinnerung zeigt auf Meditation, Workout, Karte). Baustein: Erinnerung.
- Kann die App schon: liefern, planen, Tipp öffnet Inhalt, „heute erledigt“ entfällt (S10, #178).
- Echter Unterschied: Folgewoche nach „erledigt“ (Verdacht), Nachweise D2/D3/D8/D9/D11/D12/D13 für S10.

## Betroffene Stellen (App)
- `Meditationstimer iOS/SmartReminderEngine.swift`
  - `scheduleNotifications()` :365–397: entfernt alle `activity-reminder-*`, plant je `plannedRequests` neu;
    **:391 `where !request.cancelledToday && !isCancelled(...)` lässt den Wochentag ganz aus.**
  - `schedule(_:for:)` :400–415: `UNCalendarNotificationTrigger(dateMatching: weekday/hour/minute, repeats: true)`,
    Kennung `activity-reminder-<uuid>-<weekday>`. → Wird der Wochentag ausgelassen, fehlt die wöchentlich
    wiederholende Anfrage, bis die App neu plant. Verdacht AC-1 im Code plausibel, Beleg steht aus.
  - `plannedRequests` :452–466 (rein), `isDoneToday` :470–480, `liveContext` :483.
  - Neuplan-Auslöser: Init (App-Start) :46, Observer `.claudeStoreDidChange` + `SessionDiary.didChange` :35–41,
    add/remove/update :119/:128/:138. **Kein** Auslöser für Vordergrund (App :106 ruft nur `claudeSync?.run()`)
    und **keiner** für Tageswechsel (`NSCalendarDayChanged` nur in TrackerTab :86, `significantTimeChange` fehlt).
  - Alt-Pfad `cancelMatchingTrackerReminders` :179 / `cancelMatchingReminders` :245 (Ziele ohne Kennung):
    entfernt die wiederholende Anfrage direkt per `removePendingNotificationRequests` → gleiche Fehlerklasse
    (Wochentag fehlt bis zum nächsten Neuplanen). Nebenbefund.
- `Meditationstimer iOS/SmartRemindersView.swift`
  - Diagnose `ReminderDiagnosis` :575–610 (DEBUG, `uitest-notifications-diag`): liest echte
    `pendingNotificationRequests()`; Zeile `<itemId> | <wochentag> | <HH:mm> | <Text> | target=…`; zeigt kein Datum
    des nächsten Auslösens → für AC-1 nötig (`next=`).
  - Editor: Picker „Activity“ :464–481 ändert nur `selectedSource`; `saveReminder` :535–570 setzt `r.target = target`
    (:568) unverändert → Art wechselt, Ziel der alten Art bleibt (AC-5).
- `Meditationstimer iOS/Models/ClaudeApply.swift` `applyReminder` :315–338: höhere Revision ersetzt am selben Index,
  UUID/isEnabled bleiben; Neuplanen indirekt über `claudeStoreDidChange`.

## Tests heute
- Unit: `ClaudeReminderApplyTests` :458 `testItemUpdateTimeChangesPlannedRequest` prüft nur `plannedRequests`
  (rein), nicht die angemeldeten Mitteilungen → AC-3 fehlt am echten Speicher.
- UI `ReminderLieferungUITests`: Lieferungen aus `Contracts/deliveries/valid/` (Kopien der Paare); nicht aus Paaren:
  `reminder-zazen-25-2000.json`, `reminder-wirkung-*-a/b.json`, `reminder-wirkung-ziel-*.json`.
  `XCTSkip` :466 („Zu nah an Mitternacht“, jetzt+30 min). Sprache fest en (:147), Textsuche u. a. :268, :445, :537.
- UI `ReminderListUITests`: handgeschriebenes JSON (:60, :69), Sprache en/de (:83), Textsuche (:98 ff.).
- UI `ReminderTapUITests`: handgeschriebenes JSON (delivery/1), Sprache de (:110).
- Dienst: `server/test/vertrag.test.ts` :398–430 `s10 pairs` (S10_PAIRS → valid/-Kopien), `reminder-s10.test.ts`.

## F008 (aus #178, LOW)
`server/src/write-tools.ts:108` `cardIds` wertet alle Revisionen; spätere Revision ohne Karte lässt das Kartenziel
weiter zu; App lehnt per `hasCard` mit TARGET_UNKNOWN ab. Abhilfe: je Kennung nur höchste Revision.

## Risiken
- 64-Anfragen-Grenze von iOS bei zusätzlichen Einmal-Anfragen.
- Uhrzeitabhängige UI-Tests (Mitternacht), geteilter Simulator mit #235 (Sperrdatei).
- Viele Testdateien betroffen (AC-4, AC-8); App-Code bleibt klein.

## Analysis

**Art:** Bugfix (AC-1 widerspricht Spec #178 Entscheidung 5, Z. 64/142: „wiederholende Trigger bleiben“) plus Nachweis-Nachholung (AC-2..AC-8). Phase 2, 2026-12-07.

### Belege
- AC-1 bestätigt am Code: `scheduleNotifications()` :391 `where !request.cancelledToday …` lässt die wöchentlich
  wiederholende Anfrage des heutigen Wochentags ganz weg → Folgewoche ohne Mitteilung, bis die App neu plant.
  Gleiche Klasse: `cancelMatchingTrackerReminders` :179 / `cancelMatchingReminders` :245 entfernen direkt.
- Randfall: Auslösezeit heute schon vorbei (erledigt nach 20:00) → `cancelledToday` trotzdem wahr → Wochentag fehlt grundlos.
- AC-2: kein Neuplanen bei Vordergrund (App :106 nur `claudeSync.run`, plant nur indirekt bei geänderter Ablage),
  kein `significantTimeChange`/`NSCalendarDayChanged` in der Engine. App :122 ist nur DEBUG.
- Race: `getPending → remove alle → add` asynchron; zwei Läufe (z. B. Aktivierung + `claudeStoreDidChange`) können
  sich überschneiden.
- AC-3: Neuplanen nach `item_update` läuft schon über `claudeStoreDidChange`; es fehlt nur der Test am echten Speicher.
- AC-5: `saveReminder` (SmartRemindersView :568) übernimmt `target` beim Artwechsel unverändert.
- AC-4: ohne Paar unter `Contracts/deliveries/vertrag/`: `valid/reminder-zazen-25-2000.json`, zehn `valid/reminder-wirkung-*.json`;
  `ReminderListUITests` :55-69, `ReminderTapUITests` :52-81 bauen JSON als Strings.
- Seams: `plannedRequests`/`isDoneToday` rein (now, calendar injiziert); `UNUserNotificationCenter` nicht abstrahiert →
  Beleg am echten Speicher nur über DEBUG-Diagnose `uitest-notifications-diag` (UI-Test).

### Varianten AC-1
| Variante | App-Zeilen | Anfragen bei 5× täglich | Restlücke | Spec #178 |
|---|---|---|---|---|
| A Einmal-Anfrage am selben Wochentag +7 Tage, sonst wiederholend | ~+30 | 35 | ein Wochentag, wenn App ≥ 8 Tage nicht geöffnet | Wiederholung bleibt, nur heute ersetzt |
| B rollendes Fenster nur Einmal-Anfragen (N Tage) | ~+50 | 5×N (N=12 → 60/64) | alle Tage nach N Tagen | widerspricht |
| C wiederholende nie entfernen, heute unterdrücken | – | 35 | – | iOS erlaubt es nicht (willPresent nur Vordergrund, keine Service-Extension für lokale Mitteilungen) |

**Empfehlung A** mit Regeln (rein in `plannedRequests`, Feld `oneShotDate`):
- `occ` = nächste Auslösung ab `now`; liegt `occ` heute und ist erledigt/storniert → Einmal-Anfrage auf `occ + 7 Tage`
  (`calendar.date(byAdding: .day, value: 7)`, DateComponents Jahr/Monat/Tag/h/m, `repeats: false`, gleiche Kennung).
- Sonst wiederholende Anfrage, auch wenn heute erledigt aber Auslösung schon vorbei.
- Neuplanen idempotent: nur Kennungen entfernen, die nicht neu geplant werden (`add` mit gleicher Kennung ersetzt).
- Auslöser in der Engine (bestehende Observer-Liste :35-41): `didBecomeActive`, `significantTimeChange`, `NSCalendarDayChanged`.
- `cancelMatching*` danach über `scheduleNotifications()` statt Restlücke.
**Alternative:** B (rollendes Fenster) würde nur gelten, wenn Spec #178 Entscheidung 5 („wiederholende Trigger bleiben“)
fällt; kein Gewinn, mehr Anfragen. Zusatz „zwei Einmal-Anfragen (+7/+14)“ verworfen: Lücke betrifft nur einen Tag
nach ≥ 8 Tagen ohne Öffnen, und der Tipp auf die Mitteilung öffnet die App.

### Scope (eine Runde)
- App (~55 Z., 2 Dateien): `SmartReminderEngine.swift` (Regel, Auslöser, idempotent, cancelMatching), `SmartRemindersView.swift`
  (Diagnose `next=<ISO>` aus `nextTriggerDate()`, AC-5 Ziel beim Artwechsel zurücksetzen).
- Tests: Unit an `plannedRequests` (fester `now`: heute vor/nach Auslösung, Sonntag, Jahreswechsel, Sommerzeit), Editor-Artwechsel;
  UI `ReminderLieferungUITests` (AC-1 per Seed + `next=`, AC-3 item_update, AC-6 relative Zeit statt XCTSkip, AC-8 Kennungen,
  AC-2 Aktivierung/Tageswechsel), `ReminderListUITests`/`ReminderTapUITests` (AC-4, AC-8).
- Contracts: ~12 neue Paare `vertrag/*.json` (input+delivery); server: `vertrag.test.ts`/`reminder-s10.test.ts` erzeugen delivery
  über `reminder_create`; F008 `write-tools.ts:108` höchste Revision je Kennung (+Test).
- Doku: Spec #178 Entscheidung 5 präzisieren; Vertrag Erinnerung (Folgewoche); Abschlusskommentar D1–D14 (AC-7).
- Kein sichtbarer Umbau (Editor-Verhalten, keine neue Oberfläche) → keine Entwurfsvorschau nötig.

### Risiken
- Kalenderrechnung (Sommerzeit, Jahreswechsel) → nur `Calendar`-Arithmetik, Unit-Tests mit festen Daten.
- `nextTriggerDate()` nil bei vergangener Einmal-Anfrage → Diagnose fängt ab.
- Geteilter Simulator mit #235 → Sperrdateien (`/tmp/meditationstimer-uitest.lock`, `/tmp/heavy-build.lock`).
- Risiko gesamt: Mittel (Mitteilungsplanung ist für Nutzer unsichtbar; Fehler fallen erst Tage später auf).
