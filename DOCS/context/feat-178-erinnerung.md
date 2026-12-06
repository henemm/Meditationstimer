# Context: feat-178-erinnerung (#178, S10/11 Epic #160, Spur Meditation/Workout, MacBook Pro)

## Request Summary
Eine Erinnerung ist eine Angabe an jedem Inhalt (Uhrzeit, Wochentage). Claude liefert sie per `reminder_create` mit
`target` = `{type, itemId}`; Antippen öffnet genau diesen Inhalt (benannte Meditation, Atemübung, Workout-Programm,
Karte unter „Heute“); ist der Inhalt an dem Tag schon erledigt, entfällt die Erinnerung. Die Auswahlliste („Beim
Antippen öffnen“) in der App entfällt. AC-1 … AC-15 im Issue sind bindend, DoD D1–D14 aus Epic #160.

## Bereich / Baustein (Ziel vor Ticket)
Quer über alle drei Bereiche; Baustein „Erinnerung als Angabe an einem Inhalt“ (ADR 0002 Z. 30, Vertrag
`DOCS/vertrag/lieferformat.md:127-129`). Die App kann heute schon: Erinnerung von Claude annehmen (`reminder_create`),
Ziel `breath` mit `breathId` (also auch benannte Meditationen wie `claude.zazen-25`, die als `AtemView.Preset`
gespeichert sind) und `workout` mit `programId`; Antippen öffnet den Tab und rahmt die Zeile blau. Echte Lücken:
(1) kein Ziel „Karte“ (Heute-Karte), (2) kein einheitliches `itemId`, (3) „erledigt“ wird nur nach Aktivitätsart
erkannt, nicht nach genau diesem Inhalt, (4) die Auswahlliste in der App besteht noch (K7), (5) kein Wenn-dann-Text-
Nachweis an der geplanten Mitteilung.

## Related Files
| Datei | Rolle |
|---|---|
| `Meditationstimer iOS/Models/SmartReminder.swift:38-53, 50-194` | `ReminderTarget` (`.meditation`, `.workout(programId?)`, `.breath(breathId)`, `.noalc`), `userInfo` `{type,id}`; `SmartReminder` (UserDefaults `smartReminders`) |
| `Meditationstimer iOS/Models/ClaudeDelivery.swift:57-61, 347-372` | `ClaudeReminder`; `readReminder` (Zeit, Wochentage, lookback 1–24, Ziel-Typen) |
| `Meditationstimer iOS/Models/ClaudeApply.swift:252-266, 278-295, 304-338` | Rücknahme, `resolveReminderTarget` (`TARGET_UNKNOWN`), `applyReminder`, `reminderLimitResult` (6) |
| `Meditationstimer iOS/SmartReminderEngine.swift:155-175, 241-321, 372-448` | Planung: je Wochentag `UNCalendarNotificationTrigger(repeats:true)`, Kennung `activity-reminder-<uuid>-<weekday>`; „erledigt“ = `cancelMatchingReminders` nach `activityType` + `lookbackHours`; Tracker per `trackerID` |
| `Meditationstimer iOS/Models/ReminderRoute.swift:40-62, 97` | `ReminderRouting.plan` → Tab + Rahmen (`reminder.highlight.<rowId>`) |
| `Meditationstimer iOS/Meditationstimer_iOSApp.swift:117-135, 173-189, 255-282` | `uitest-claude-apply`, `uitest-reminder-tap`, Tipp → `ReminderRouter.pending` |
| `Meditationstimer iOS/ContentView.swift:164-175` | `routePendingReminder` |
| `Meditationstimer iOS/Tabs/MeditationTab.swift:147-150`, `Tabs/WorkoutTab.swift:113` | Rahmen + Scroll an Zeilen |
| `Meditationstimer iOS/Tracker/ChallengeTodayCard.swift:75` | Heute-Karten (`card-<claude itemId>`), noch ohne Rahmen-Haken |
| `Meditationstimer iOS/SmartRemindersView.swift:123-175, 405-565` | Liste, „Add New Reminder“, Editor mit Aktivität + `ReminderTargetPicker` |
| `Meditationstimer iOS/Views/ReminderTargetPicker.swift` (82) | die zu entfernende Auswahlliste |
| `Meditationstimer iOS/Models/SessionDiary.swift:20,49,79` | Tagebuch je Sitzung mit `programId` (`claude.<id>`/`own.<uuid>`) + `startedAt` → Nachweis „genau dieser Inhalt erledigt“ |
| `Services/HealthKitManager.swift:167, 227, 786`, `TrackerManager.swift:95-98`, `Tracker/TrackerRow.swift:395` | heutige Auslöser für „erledigt“ |
| `server/src/mcp.ts:95-102,174-177`, `server/src/forms.ts:74-76` | Werkzeug `reminder_create`, Hinweistext |
| `server/src/write-tools.ts:17, 89-122, 131-201` | Limit 6, Bestand `snapshot()`, `usesV2`/`V2_FIELDS` (Versions-Gating), `check()` |
| `Contracts/validator/src/reminder.ts:10, 30-50`, `index.ts:19, 381-401`, `messages.ts:105-110` | Zielregeln (nur `type`+`programId`/`breathId`), `knownX`-Kontext, `TARGET_UNKNOWN` |
| `Contracts/schema/delivery-v1.schema.json` (+ v2) | Schema des Ziels |
| `Contracts/deliveries/vertrag/s10-zazen-25-erinnerung.json` | Lieferprobe, heute `deliverableToday:false`, `newFields:["itemId"]` |
| `server/test/vertrag.test.ts:27,106-112,180-200`, `server/test/mcp-reminder.test.ts`, `app-routes.test.ts:256-300` | Muster Vertrags-, Werkzeug-, Claim-Format-Tests |
| `LeanHealthTimerTests/ClaudeReminderApplyTests.swift`, `SmartReminderEngineTests.swift`, `ReminderRouteTests.swift`, `ClaudeDeliveryDecodingTests.swift:248,273` | Unit-Bestand |
| `LeanHealthTimerUITests/ReminderTapUITests.swift` (8), `ReminderListUITests.swift` (8, Zielwahl), `LoeschenRueckfrageUITests.swift` | UI-Bestand; ReminderListUITests-Zielwahl-Tests fallen mit der Auswahlliste |

## Existing Patterns
- Optionale Codable-Erweiterung (Alt-Daten ohne Feld bleiben gültig), unbekannte Ziel-Typen → `APP_CANNOT_READ`.
- Neue Felder schalten den Umschlag auf `/2` (`usesV2`), ältere Apps holen nur `/1` (D5).
- Referenzen auf Bestand: `knownX` im Prüfkontext + `TARGET_UNKNOWN` mit Ausweg (S8-Muster Tracker).
- Kennungen wie im Tagebuch: `SessionDiary.programId(claudeItemId:uuid:)`.

## Dependencies / Dependents
- Upstream: S4 #211 (Meditationen), S6 #173 (Karten) – geschlossen. S11 #202 (PR #231) läuft noch, berührt Sperrbildschirm,
  nicht Erinnerungen; vor Spec und vor Auslieferung Hauptstand einarbeiten.
- Downstream: S13 #230 Kettenprobe.

## Risiken
- 250 Zeilen App-Code: neues Ziel `card`/`itemId`, Routing auf Karte, Erledigt-Abgleich je Inhalt, Wegfall der
  Auswahlliste (Löschen zählt nicht), Planung mit Text.
- Wiederholende Trigger: „erledigt entfällt nur heute“ heißt, die heutige Mitteilung entfernen und morgen wieder planen
  (heute: `CancelledNotification` + Neuplanung) – Neustart-Festigkeit (AC-12) prüfen.
- Eigene Erinnerungen mit Ziel aus der Auswahlliste (Bestand, K6) müssen weiter funktionieren.
- Mitteilungen im Simulator nur als geplante Anfrage prüfbar (AC-15).
- Hauptschalter `smartRemindersEnabled` muss für Claude-Erinnerungen an sein.

## Übergabe-Notizen (Ende Phase 1)
- PO-Auftrag: ohne Halt bis zur Auslieferung. herdr w1E (#202) idle, PR #231 wartet auf CI – nicht schließen, solange
  ihr PR offen ist; vor Ende erneut prüfen.
- Offen für die Analyse: was „erledigt“ je Inhaltsart heißt (Tagebuch-Eintrag mit `programId` / Karten-Eintrag heute)
  und Verhältnis zu `lookbackHours`; Umgang mit eigenen Erinnerungen aus der Auswahlliste; ob `type` künftig
  `meditation`+`itemId` (Vertragsdatei) oder Wiederverwendung von `breath`; „bereit zum Start“ = Rahmen an der Zeile
  oder Startblatt öffnen.

## Analysis

### Art
Feature (Umbau-Schritt S10/11, Epic #160), quer über alle drei Bereiche. Von Claude lieferbar: heute nein (Validator lehnt
`target.itemId` ab, Dienst kennt es nicht, App liest es nicht) – nach diesem Schritt ja.

### Befunde (belegt)
- Validator `Contracts/validator/src/reminder.ts:9,71-72`: Zieltypen meditation/workout/breath/noalc; `meditation` erlaubt nur
  `type`, `itemId` wird abgelehnt; Kontext `index.ts:19,381` ohne Karten.
- Dienst `server/src/write-tools.ts:112` `V2_FIELDS` ohne `itemId`; Werkzeugtext `mcp.ts:95-102`, `forms.ts:74-76` ohne `itemId`;
  `item_update`/`item_withdraw` generisch vorhanden (`write-tools.ts:215,279`).
- App `ClaudeDelivery.swift:347-371` liest `target.itemId` nicht; `ClaudeApply.swift:278-295` löst Ziele auf, `:317-320` bildet
  Ziel auf Aktivitätsart ab.
- „Zazen 25“ ist eine Lieferung `kind: breath`, `itemId: claude.zazen-25` (Atem-Preset, Abschnitte aus S4). Die Vertragsdatei
  `s10-zazen-25-erinnerung.json` adressiert sie als `target {type: meditation, itemId}`.
- „Schlaf-Check“ ist ein Tracker mit Heute-Karte im Tracker-Tab (`ChallengeTodayCard.swift:74-84`, Kennung `card-<itemId>`);
  erledigt = heute ein Eintrag; `TrackerManager.logEntry` ruft schon `cancelMatchingTrackerReminders(trackerID)`; `SmartReminder`
  hat schon `trackerID`.
- „Erledigt“ heute nur nach Aktivitätsart (`SmartReminderEngine.swift:241`, Aufrufer HealthKitManager mindfulness/workout) – eine
  beliebige andere Meditation würde die Erinnerung an „Zazen 25“ entfallen lassen. Das Sitzungstagebuch (`SessionDiary`) kennt
  je Sitzung den Inhalt (`programId` = `claude.<id>`/`own.<uuid>`), geschrieben in `AtemView.swift:1021` und
  `WorkoutProgramsView.swift:865`.
- Mitteilungstext: Engine setzt `content.body = reminder.message` → Wenn-dann-Text ist bereits der Mitteilungstext (AC-3 = Nachweis).
- Routing `ReminderRoute.swift:47-60`: Atem/Programm → Tab + Rahmen; kein Kartenziel.
- Auswahlliste: `Views/ReminderTargetPicker.swift`, Knopf „Add New Reminder“ (`SmartRemindersView.swift:152-156`), Zielwahl im
  Editor (`:498`). 7 Tests in `ReminderListUITests` prüfen Zielwahl/Anlegen und fallen mit weg.

### Varianten (App-Zeilen geschätzt)
| Variante | Kern | Zeilen | Bewertung |
|---|---|---|---|
| A | `target.itemId` beim Einlesen auf Bestand abbilden (meditation/breath → Atem-Preset, workout → Programm, card → `trackerID`); Erledigt je Inhalt an der Tagebuch-Schreibstelle, Typ-Abgleich für inhaltsgenaue Ziele aus; Karten-Rahmen im Tracker-Tab; Anlegen + Zielwahl entfernen | ca. 150–180 | **empfohlen** |
| B | wie A, plus neuer Enum-Fall `.card` und Extra-Aufrufe in den Views | ca. 190–220 | Mehraufwand ohne Nutzen |
| C | neuer Zielfall `.item(type,id)`, Bestand migrieren | 220–280 | reißt Grenze, Codable-Risiko |
| D | nur Typ-Abgleich beibehalten | 70–90 | verfehlt AC-4/AC-12 (falsches Entfallen) |

Alternative zum Ganzen (ADR-Kipp): Erinnerung als Feld *im* Inhalt (`breath.reminder`) statt eigenes `reminder_create` – würde
ADR 0002 Z. 30 wörtlicher treffen, aber Bestand K6, Limit 6 und `item_withdraw` je Erinnerung neu bauen; verworfen (Umfang, Vertrag
`lieferformat.md:32` legt `reminder_create` mit `target` fest).

### Entscheidungen (Tech Lead)
1. Variante A. `meditation`+`itemId` ist Alias auf ein Atem-Preset (benannte Meditationen sind Presets); neuer Zieltyp `card` mit
   `itemId` eines Trackers mit Karte; `workout`+`itemId` gleichbedeutend mit `programId`. Bestand-Formate bleiben gültig.
2. Erledigt je Inhalt: Tagebuch-Eintrag mit passender Kennung im `lookbackHours`-Fenster (bestehende `CancelledNotification`
   bis zum nächsten Auslöser, morgen wieder). Karten: Eintrag heute (bestehender Tracker-Weg). Ziele ohne Kennung (meditation,
   workout ohne Programm, noalc) behalten den Typ-Abgleich.
3. Editor: Knopf „Add New Reminder“ und Zielwahl entfallen (AC-7); Bearbeiten (Uhrzeit, Tage) bestehender eigener Erinnerungen
   und Löschen bleiben, eigene Bestandserinnerungen behalten ihr Ziel. Keine neuen sichtbaren Texte.
4. „Bereit zum Start“ = Tab + Rahmen an der Zeile (bestehendes Muster), Karte: Tracker-Tab + Rahmen an `card-<itemId>`.
5. Gelöschter Zielinhalt → Erinnerung wird beim Planen übersprungen/entfernt (AC-14).
6. Reihenfolge: Vertrag/Validator → Dienst (`V2_FIELDS` += `itemId`, `card`-Prüfung gegen Tracker im Snapshot, Werkzeugtext) →
   App. Eine Runde; falls >250 App-Zeilen: Karten-Routing als Runde 2.

### Betroffene App-Dateien
`Models/ClaudeDelivery.swift`, `Models/ClaudeApply.swift`, `SmartReminderEngine.swift`, `Models/ReminderRoute.swift` (+ Karten-Rahmen
in `Tracker/ChallengeTodayCard.swift`), `SmartRemindersView.swift`; Löschen `Views/ReminderTargetPicker.swift`. Tagebuch-Haken in
`Models/SessionDiary.swift`.

### Risiken
Neustart-Festigkeit (Abgleich mit Tagebuch beim Planen als zweiter Schutz), Versions-Gating `/1` vs `/2` (Dienst-Test),
Hauptschalter `smartRemindersEnabled`, Limit 6 inkl. Bestand, Dateizahl 6–7 (über 4–5: Löschen + Einzeiler).
