---
entity_id: feature-65-gewohnheiten-von-claude
type: feature
created: 2026-11-30
updated: 2026-11-30
status: draft
workflow: feat-65-gewohnheiten-von-claude
issue: 65
epic: 44
parent: claude-annahme
---

# Gewohnheiten von Claude annehmen (#65, Runde 1 / Schnitt 1a)

## Approval

- [ ] Approved

Freigabe dieser Spec durch den PO.

## Purpose

Die App nimmt Lieferungen der Art `tracker` (Werkzeug `tracker_create`, Dienstseite #64 erledigt) an: Claude legt auf Hennings Auftrag eine neue dauerhafte Gewohnheit an, die in der Tracker-Liste wie jede selbst angelegte erscheint. Eine Rücknahme löst nur die interne Herkunft; die Gewohnheit bleibt mit allen Einträgen als normale eigene Gewohnheit bestehen.

Was Henning merkt: Eine Gewohnheit, die er mit Claude besprochen hat, steht nach dem nächsten Öffnen in der Tracker-Liste, ohne Kennzeichen „von Claude“. Zieht Claude die Lieferung zurück, geht nichts verloren.

## Source

- Analyse: `docs/context/feat-65-gewohnheiten-von-claude.md` (Variante A; Abschnitt „PO-Entscheidung 30.11.2026“ ist bindend und ersetzt ältere Stellen derselben Datei)
- Fachliche Quellen: `openspec/specs/integrations/claude-gewohnheit-stufenplan.md` Abschnitt 1, `openspec/specs/features/claude-annahme.md`
- Vertrag: `Contracts/deliveries/valid/tracker-{counter,yesno,awareness,levels-full,goal-bounds}.json`, Prüfer `Contracts/validator/src/tracker.ts`
- Format-Vorbild: `docs/specs/features/feature-141-claude-uebungen-auswahl.md`

## PO-Entscheidungen (30.11.2026, verbindlich)

1. Henning: „Es ist der Nutzer der mit Claude interagiert und der Claude beauftragt, das anzulegen. Daher: KEIN HINWEIS ‚von Claude‘.“ Gewohnheiten bekommen **kein** sichtbares Kennzeichen; `TrackerRow` bleibt unverändert. Herkunft nur intern (Revision, Rücknahme).
2. Rücknahme = Herkunft lösen. Die Gewohnheit bleibt mit allen Einträgen als normale eigene sichtbar. Nie löschen, nie ausblenden.
3. Challenge-Stufen, `goal.type` und die Abschrift `trackers[]` sind nicht Teil dieser Runde (Runde 2, nach #63).
4. Offen beim PO (eigenes Thema, nicht #65): ob die vorhandenen Abzeichen bei Workouts und Atem ebenfalls entfallen.

## Architektur-Entscheidung (ADR)

**ADR-Nr.:** keine.

**Entscheidung (Variante A):** Der Annahme-Kern (`ClaudeApply.swift`) bleibt rein: Eingang sind Snapshots der vorhandenen Claude-Gewohnheiten, Ausgang sind Operationen (`upsert`, `release`). Eine eigene Gateway-Schicht mit `ModelContext` liest die Snapshots vor und wendet die Operationen nach dem Kern an.

**Begründung:** Nur so ist die Lieferung atomar über zwei Speicher (SwiftData und UserDefaults): Der Kern entscheidet vor jedem Schreiben, ob die ganze Lieferung angenommen wird; danach wird SwiftData gespeichert, und erst bei Erfolg UserDefaults geschrieben.

**Verworfen (B):** Ein Schritt nach `ClaudeStore.apply` mit Container-Zugriff. UserDefaults wäre dann schon geschrieben, bevor SwiftData ablehnen kann; eine Lieferung wäre halb angenommen.

**Verworfen (Rücknahme als Ausblenden, `isActive = false`):** Die Gewohnheit verschwände aus Liste, Wochenleiste, Kalender und Tagesansicht (alle filtern auf `isActive`), die Einträge wären unsichtbar, ohne Weg zurück. Löschen scheidet aus, weil `Tracker.logs` mit `deleteRule: .cascade` alle Einträge mitnimmt.

## Dependencies

| Abhängigkeit | Art | Hinweis |
|---|---|---|
| `ClaudeDelivery.readItem` (`case "challenge", "tracker"`) | Bestand | nur `tracker` wird herausgelöst, `challenge` bleibt `.unsupported` (Zeile gehört auch #63) |
| `ClaudeApplyState`, `apply`, `applyWithdrawal`, `ClaudeOrigin` | Bestand | erweitert, bleiben rein (nur Foundation) |
| `ClaudeStore.apply` (Listen zuerst, `claudeState` zuletzt, Meldung `claudeStoreDidChange`) | Bestand | bekommt optionalen Gateway |
| `Tracker`, `TrackerLog`, `TrackerLevel`, `RewardConfig` (`Services/TrackerModels.swift`) | Bestand | ein neues optionales Feld |
| `CustomTrackerSheet.createTracker()` | Vorlage | Abbildung Lieferung → Tracker identisch |
| `uitest-claude-apply` + `UITEST_CLAUDE_DELIVERY` | Test-Hebel (Bestand) | muss den Container erhalten |
| Parallel: #61 (Erinnerungen, Runde 3), #63 (Challenge) | Konflikt | siehe Risiken |

## Scope

In Scope:

- Leser `tracker` in `ClaudeDelivery` (eigene `case`-Zeile) mit Prüfung aller Felder des Vertrags.
- Kern: `ClaudeApplyState.trackers` (Snapshots), `trackerOps`, `applyTracker`, Erweiterung von `applyWithdrawal` (auch Paket-Rücknahme).
- Gateway mit `ModelContext`: Snapshots lesen, Operationen anwenden, `save()` vor UserDefaults, bei Fehler `rollback()` und Lieferung abgelehnt.
- Durchreichen des Containers in `ClaudeSync` (Abgleich) und App (UI-Test-Einspeisung).
- Neues optionales Feld `Tracker.claudeOriginData: Data?` (leichte Migration, kein `VersionedSchema`).

Nicht in Scope:

- Kennzeichen „von Claude“ an Gewohnheiten (PO-Entscheidung 1), jede Änderung an `TrackerRow`.
- Abschrift `trackers[]` an Claude (`TranscriptBuilder`), Challenge-Stufen, `goal.type`.
- Apple-Health-Kopplung (Lieferung kennt keine), `showInCalendar` bleibt wie bei „Eigener Tracker“ (aus).
- App-Limit für Gewohnheiten (die Grenze „höchstens zwei neue“ liegt im Dienst).
- Meldung „auf dem iPhone geändert“ für Tracker (Tracker haben kein `modifiedAt`; Rücknahme löscht nie Daten).
- Watch und Widget.

## Affected Files

App-Code, erwartet **≈ 165 Zeilen** (Grenze ±250; Tests zählen nicht). Sieben Dateien, davon eine neu; die Eingriffe in App, `ClaudeSync` und `TrackerModels` sind klein (je ≤ 10 Zeilen). Die Dateizahl liegt über der Richtgröße 4–5; die Analyse hat den Zuschnitt (5 Dateien + eine neue Gateway-Datei, App und `ClaudeSync` als ein Eingriff „Container durchreichen“) bereits so gewählt.

- `Meditationstimer iOS/Models/ClaudeDelivery.swift` (MODIFY, ca. +25): `struct ClaudeTracker`, `ClaudeItem.tracker(ClaudeTracker)`, `readTracker`; Zeile `case "challenge", "tracker"` wird zu `case "challenge":` plus eigener `case "tracker":`.
- `Meditationstimer iOS/Models/ClaudeApply.swift` (MODIFY, ca. +50): Snapshot- und Op-Typen, `ClaudeApplyState.trackers` und `trackerOps` (ans Ende), `applyTracker`, `case .tracker` im `switch`, `applyWithdrawal` trifft Tracker; Quelltext-Wächter (nur Foundation) bleibt grün.
- `Meditationstimer iOS/Models/ClaudeTrackerGateway.swift` (CREATE, ca. +55): importiert SwiftData; `snapshots(in:)`, `perform(_:in:)`; Abbildung Lieferung → `Tracker`.
- `Meditationstimer iOS/Models/ClaudeStore.swift` (MODIFY, ca. +15): `apply(... trackerGateway:)` mit der Reihenfolge Ablehnung → nichts, sonst SwiftData zuerst.
- `Meditationstimer iOS/Claude/ClaudeSync.swift` und `Meditationstimer iOS/Meditationstimer_iOSApp.swift` (MODIFY, zusammen ca. +12): Gateway aus `modelContainer.mainContext` bauen und übergeben (Abgleich und `applyUITestDelivery…`).
- `Services/TrackerModels.swift` (MODIFY, ca. +8): `var claudeOriginData: Data?` am Ende der gespeicherten Eigenschaften, berechnetes `claudeOrigin: ClaudeOrigin?` (Lesen/Setzen über JSON). Das Feld wird wegen des Namens `ClaudeOrigin` in einer Erweiterung in der iOS-App abgelegt, falls `ClaudeOrigin` im Ziel `Services/` nicht sichtbar ist (Entscheidung der Umsetzung, im RED-Bericht zu nennen).

Tests (zählen nicht zum Budget):

- `LeanHealthTimerTests/ClaudeTrackerAnnahmeTests.swift` (CREATE)
- `LeanHealthTimerTests/Fixtures/altbestand-tracker.store` (CREATE, Fixture; vor dem Ablegen per Checkpoint zu einer einzelnen Datei ohne `-wal`/`-shm` zusammengeführt)
- `LeanHealthTimerUITests/ClaudeGewohnheitUITests.swift` (CREATE)

Unverändert: `Tracker/TrackerRow.swift`, `Tabs/TrackerTab.swift`, `TrackerManager.swift`, `TranscriptBuilder.swift`.

## Festlegungen (Tech Lead)

Verbindlich ist das beschriebene Verhalten; Namen dürfen bei der Umsetzung nur mit Begründung im RED-Bericht abweichen.

1. **Lesemodell:** `ClaudeTracker { itemId, revision, name, symbol, type, mode, dailyGoal: Int?, levels: [Level]?, joker: Joker?, dayStartHour: Int? }`; `Level { name, icon, effect }`. Der Leser prüft Pflichtfelder, `type` (`good`|`saboteur`), `mode` (good: `counter|yesNo|levels`; saboteur: `awareness|avoidance|levels`), `effect` (`success|needsGrace|breaksStreak`), und lehnt Unlesbares als `APP_CANNOT_READ` ab (wie die anderen Arten). Die inhaltliche Prüfung (Grenzen 1–100, 2–5 Stufen, ≥ 1 `success`, Modusfelder) macht der Dienst; die App prüft nur, was sie zum sicheren Abbilden braucht: Typ-/Modus-Paarung, `levels` bei Modus `levels` mit 2–5 Einträgen und ≥ 1 `success`, `dailyGoal` 1–100, `dayStartHour` 0–23, `joker` > 0.
2. **Snapshot und Ops (rein):** `ClaudeTrackerSnapshot { itemId, revision, packageId }` (Eingang, `ClaudeApplyState.trackers`). `ClaudeTrackerOp` = `upsert(ClaudeTracker, origin: ClaudeOrigin)` | `release(itemId: String)` (Ausgang, `ClaudeApplyState.trackerOps`; nicht persistiert, nur Ergebnis des Kerns). Beide Felder stehen ans Ende von `ClaudeApplyState` mit Vorgabewert `[]`.
3. **`applyTracker`:** Treffer über `snapshots.first { $0.itemId == t.itemId }`. Gefunden und `t.revision <= snapshot.revision` → `.noEffect`. Gefunden und höher → Op `upsert` (Gateway ändert nur Name, Symbol, Tagesziel; Typ und Modus bleiben), Snapshot in `work` wird auf die neue Revision gesetzt. Nicht gefunden → Op `upsert` (neu), Snapshot wird in `work` ergänzt (zweiter Eintrag derselben `itemId` in einer Lieferung ist damit `.noEffect`). Ergebnis `.applied`.
4. **`applyWithdrawal`:** Treffer wie bei den anderen Arten (`itemId` und/oder `packageId` der Snapshot-Herkunft). Treffer erzeugen Op `release` und zählen für die Leer-Prüfung (nur Tracker getroffen → `.applied`, nicht `.noEffect`). Keine Sperrprüfung `isBlockedByIphone` für Tracker. Snapshots werden in `work` entfernt.
5. **Rejected verwirft Ops:** Wie bei den Listen übernimmt `apply` `trackers`/`trackerOps` nur, wenn das Ergebnis nicht `.rejected` ist. Bekannte `deliveryId` im Log liefert das alte Ergebnis ohne Ops.
6. **Herkunft am `Tracker`:** `claudeOriginData` enthält die JSON-Kodierung von `ClaudeOrigin` (itemId, revision, why, packageId, packageName, deliveredAt). `release` setzt `claudeOriginData = nil`, sonst nichts. Das Feld ist optional und braucht keinen Vorgabewert: SwiftData ergänzt `nil` bei bestehenden Beständen (leichte Migration).
7. **Abbildung (wie `CustomTrackerSheet.createTracker()`):**
   - `Tracker(name: t.name, icon: t.symbol, type: .good|.saboteur, trackingMode: mode, dailyGoal: mode == .counter ? t.dailyGoal : nil)`; `isActive` bleibt `true`, `showInCalendar` bleibt `false`, `healthKitType` bleibt `nil`, `saveToHealthKit` bleibt wie im Standard-Initialisierer.
   - Bei `levels`: `tracker.levels = levels.enumerated().map { TrackerLevel(id: index, key: name.lowercased().replacingOccurrences(of: " ", with: "_"), icon: icon, labelKey: name, streakEffect: effect) }`.
   - `joker` → `RewardConfig(earnEveryDays:, maxOnHand:, canHealGrace: true)`; ohne `joker` kein `rewardConfig`.
   - `dayStartHour` → `dayAssignmentRaw = "cutoffHour:N"`; ohne Angabe bleibt `nil`.
   - Einfügen über `TrackerManager.shared.createTracker(_:in:)` (`context.insert`).
8. **Gateway-Ablauf (`ClaudeStore.apply` mit Gateway):**
   1. Listen lesbar? sonst wie bisher `LIST_UNREADABLE`.
   2. `snapshots` per Fetch aller `Tracker` mit `claudeOrigin != nil` bilden.
   3. Kern `apply` auf Kopie.
   4. Ergebnis `rejected` oder `noEffect` → weder SwiftData noch UserDefaults schreiben (nur das Log in `claudeState`, wie bisher).
   5. `applied`: Ops anwenden, `context.save()`. Wirft `save()`, dann `context.rollback()`, Ergebnis `rejected(code: "TRACKER_SAVE_FAILED", …)`, UserDefaults bleibt unberührt (auch das Log, damit eine spätere Lieferung derselben `deliveryId` neu versucht werden kann).
   6. Erst danach UserDefaults wie bisher schreiben, dann `claudeStoreDidChange`.
9. **Ohne Gateway:** Ein Aufruf von `ClaudeStore.apply` ohne Gateway (z. B. alte Aufrufer in Tests) und mit `tracker` in der Lieferung gibt `rejected(code: "TRACKER_STORE_UNAVAILABLE", …)` zurück, schreibt nichts.
10. **Thread:** Der Gateway arbeitet mit `modelContainer.mainContext` auf dem Hauptakteur. `ClaudeSync` ruft ihn über den Hauptakteur auf; die Umsetzung benennt die Stelle im RED-Bericht.

## Expected Behavior

- Input: Eine Lieferung mit einem oder mehreren Elementen der Art `tracker` (einzeln, im Paket oder gemischt mit anderen Arten), oder eine Rücknahme (`withdrawal` mit `itemId` oder `packageId`).
- Output: Je angenommenem `tracker` entsteht genau eine Gewohnheit in der Tracker-Liste, mit Name, Symbol, Typ, Modus, ggf. Tagesziel, Stufen, Joker und Tagesbeginn. Gleiche oder ältere Revision: keine Wirkung. Höhere Revision: Name, Symbol und Tagesziel werden angepasst. Rücknahme: Herkunft gelöscht, Gewohnheit und alle Einträge bleiben.
- Side effects: SwiftData-Schema bekommt ein optionales Feld (leichte Migration). Keine neuen Permissions, keine neuen AppStorage-Keys, keine Audio-Dateien, keine Änderung an `TrackerRow`. Ablehnung schreibt nichts.

## Acceptance Criteria

„Unit“ = `LeanHealthTimerTests/ClaudeTrackerAnnahmeTests.swift` (SwiftData immer in-memory, UserDefaults über eigene Suite), „UI“ = `LeanHealthTimerUITests/ClaudeGewohnheitUITests.swift`.

- **AC-1 (Unit): Leser.** Given je eine Lieferung mit `tracker` der Modi counter, yesNo, awareness, avoidance, levels, When `ClaudeDelivery.read`, Then entsteht `.tracker` mit allen Feldern; `challenge` bleibt `.unsupported` (die Lieferung wird weiter mit `KIND_NOT_SUPPORTED` abgelehnt); ein `tracker` mit unbekanntem Typ, unpassendem Modus (z. B. good + awareness), fehlendem Namen oder Modus `levels` ohne Stufen wird als `APP_CANNOT_READ` abgelehnt. Tests: `testReadTrackerAllModes`, `testReadTrackerInvalidIsRejected`, `testChallengeStaysUnsupported`.
- **AC-2 (Unit): Alle fünf Beispiel-Lieferungen werden angenommen.** Given jede Datei `Contracts/deliveries/valid/tracker-*.json` (counter, yesno, awareness, levels-full, goal-bounds), When über Leser und `ClaudeStore.apply` mit Gateway angewendet, Then ist das Ergebnis `.applied` und in SwiftData liegt genau ein Tracker mit den Werten der Datei (Name, Symbol, Typ, Modus, Tagesziel, Stufenzahl). Test: `testAllFiveExampleDeliveriesAreApplied` (parametrisiert über die fünf Dateien).
- **AC-3 (Unit): Abbildung wie „Eigener Tracker“.** Given `tracker-levels-full.json`, Then hat der Tracker `type == .saboteur`, `trackingMode == .levels`, fünf Stufen mit `id` 0…4, `key` aus Name (Kleinbuchstaben, Leerzeichen → `_`), `labelKey` = Name, `streakEffect` aus `effect`; `rewardConfig` = (30, 10, canHealGrace true); `dayAssignmentRaw == "cutoffHour:23"`; `healthKitType == nil`; `showInCalendar == false`; `isActive == true`. Bei `tracker-counter.json`: `dailyGoal` gesetzt, kein `levels`, kein `rewardConfig`, `dayAssignmentRaw == nil`. Tests: `testLevelsTrackerMappedLikeCustomSheet`, `testCounterTrackerHasDailyGoalOnly`.
- **AC-4 (Unit): Doppellieferung.** Given dieselbe Lieferung zweimal (gleiche `deliveryId`), und dieselbe `itemId` mit gleicher Revision in einer neuen Lieferung, Then legt keine davon einen zweiten Tracker an (SwiftData: 1 Tracker, Ergebnis der zweiten `.noEffect`); eine Lieferung mit zwei gleichen `itemId` ergibt ebenfalls genau einen Tracker. Tests: `testSameDeliveryTwiceCreatesOneTracker`, `testSameItemIdSameRevisionNoSecondTracker`, `testSameItemIdTwiceInOneDeliveryCreatesOne`.
- **AC-5 (Unit): Revision.** Given ein angenommener Tracker (Revision 1) mit einem `TrackerLog`, When Revision 2 mit neuem Namen, Symbol und Tagesziel (und, zur Probe, geändertem Typ/Modus) geliefert wird, Then sind Name, Symbol und Tagesziel neu, Typ und Modus unverändert, `claudeOrigin.revision == 2`, der Eintrag ist noch da; eine Revision ≤ der gespeicherten ändert nichts. Tests: `testHigherRevisionUpdatesNameSymbolGoalOnly`, `testOlderOrEqualRevisionHasNoEffect`.
- **AC-6 (Unit): Ablehnung schreibt nichts.** Given eine Lieferung mit gültigem `tracker` und einem zweiten Element, das abgelehnt wird (z. B. `exercise` mit unbekannter Kategorie), And eine Lieferung, bei der `context.save()` fehlschlägt (Gateway mit einspritzbarem Fehler), Then ist jeweils `rejected`, SwiftData enthält keinen neuen Tracker, UserDefaults (`workoutProgramSets`, `atemPresets`, `smartReminders`, `claudeState`) sind unverändert; bei Speicherfehler ist zusätzlich `rollback()` erfolgt (kein halber Zustand im Kontext). Ohne Gateway ergibt eine `tracker`-Lieferung `TRACKER_STORE_UNAVAILABLE` ohne Schreiben. Tests: `testRejectedDeliveryWritesNothing`, `testSaveFailureRollsBackAndRejects`, `testTrackerWithoutGatewayRejected`.
- **AC-7 (Unit): Paket-Rücknahme trifft Erinnerung und Tracker.** Given ein Paket mit einer Erinnerung und einem Tracker, When eine Rücknahme mit der `packageId` kommt, Then ist die Erinnerung aus `smartReminders` entfernt, der Tracker hat `claudeOrigin == nil`, das Ergebnis ist `.applied`; eine Rücknahme, die nur einen Tracker trifft, ist ebenfalls `.applied` (nicht `.noEffect`); eine zweite Rücknahme ist `.noEffect`. Tests: `testPackageWithdrawalHitsReminderAndTracker`, `testWithdrawalOnlyTrackerIsApplied`.
- **AC-8 (Unit): Rücknahme behält alle Einträge.** Given ein angenommener Tracker mit drei `TrackerLog`, When die Rücknahme angewendet wird, Then existiert der Tracker weiter (`isActive == true`), `logs.count == 3`, und `ModelContext.fetch(TrackerLog)` liefert dieselben drei; der Tracker erscheint in `fetch` auf `isActive` (wie die Liste). Nach erneuter Lieferung derselben `itemId` (Revision 3) entsteht ein neuer Tracker, der alte bleibt unverändert. Tests: `testWithdrawalKeepsAllLogsAndTracker`, `testRedeliveryAfterWithdrawalCreatesNewTrackerKeepsOld`.
- **AC-9 (Unit): Altbestand-Store öffnet.** Given eine Fixture-Datei `altbestand-tracker.store`, erzeugt mit einem Build vom Stand `main` (vor dem Feld `claudeOriginData`) mit mindestens zwei Trackern (einer mit Stufen und `RewardConfig`) und fünf `TrackerLog`, When der Store mit dem neuen Schema (`[Tracker, TrackerLog]`) geöffnet wird, Then öffnet er ohne Fehler, alle Tracker und Logs sind vollständig (Zahlen, Namen, Beziehungen), `claudeOriginData == nil`, und ein anschließend angenommener Claude-Tracker liegt daneben. Test: `testLegacyStoreOpensWithNewSchema` (arbeitet auf einer Kopie der Fixture in einem Temp-Ordner).
- **AC-10 (Unit): Kern bleibt rein.** `ClaudeApply.swift` importiert weiter nur `Foundation`; der Quelltext-Wächter (`testApplyDateiIstFoundationOnlyUndOhneSeiteneffekte`) bleibt grün; der Kern lässt sich ohne `ModelContext` mit Snapshots testen: `applyTracker` und `applyWithdrawal` als reine Funktionen. Test: `testCoreProducesOpsFromSnapshotsWithoutStore`.
- **AC-11 (UI): Eingespeiste Lieferung erscheint als Gewohnheit ohne Kennzeichen.** Given Start mit `uitest-claude-apply`, `uitest-disk-store`, `uitest-reset-store` und einer Lieferung mit einem Tracker (eindeutiger Name, z. B. mit Suffix pro Lauf), When die Tracker-Liste geöffnet wird, Then ist die Gewohnheit mit dem Namen vorhanden, und in der Liste (Zeile der Gewohnheit) steht kein Text „von Claude“ (weder DE noch EN, `app.staticTexts` mit Prädikat `CONTAINS 'von Claude' OR CONTAINS 'from Claude'` existiert nicht). Test: `testGelieferteGewohnheitErscheintOhneKennzeichen`.
- **AC-12 (UI): Nach Rücknahme bleibt sie sichtbar.** Given AC-11 und danach ein zweiter Start ohne Reset (`uitest-disk-store`, ohne `uitest-reset-store`) mit einer Rücknahme-Lieferung auf dieselbe `itemId`, When die Tracker-Liste geöffnet wird, Then ist die Gewohnheit weiter in der Liste, mit demselben Namen. Test: `testGewohnheitBleibtNachRuecknahmeSichtbar`.
- **AC-13 (Build, Budget): Reinheit, Build, Budget.** iOS, Watch und Widget bauen; Produktiv-Diff höchstens 250 Zeilen (erwartet ca. 165), keine Funktion über 50 Zeilen; `TrackerRow.swift` unverändert (Diff leer); Protokoll `Executed N tests` mit N ≥ 1; Bestand (`ClaudeStoreTests`, `ClaudeApply`-Tests, `ClaudeSpeichernUITests`, Erinnerungs-Tests, Tracker-Tests) grün.

## Randfälle

- **Paket mit mehreren Arten:** Wird irgendein Element abgelehnt, entsteht kein Tracker (Atomarität über Kern, dann SwiftData, dann UserDefaults).
- **Erinnerungslimit:** `REMINDER_LIMIT` lehnt die ganze Lieferung ab; Tracker-Ops werden nicht ausgeführt.
- **Henning hat die Gewohnheit selbst geändert (Name, Symbol, Tagesziel):** Eine höhere Revision überschreibt diese drei Felder trotzdem (kein `modifiedAt` bei Trackern, bewusste Vereinfachung; Einträge bleiben unberührt). Als Risiko vermerkt.
- **Henning hat die Gewohnheit gelöscht:** Snapshot fehlt; dieselbe `itemId` in einer späteren Lieferung legt wieder neu an (Revision zählt nur bei vorhandenem Tracker).
- **Mehrere Tracker mit gleichem Namen:** erlaubt (wie „Eigener Tracker“), Zuordnung nur über Herkunft.
- **Rücknahme einer unbekannten `itemId`:** `.noEffect`.
- **Unlesbarer `claudeState`/Listen:** wie bisher `LIST_UNREADABLE`, kein Schreiben.
- **Lieferung kommt, bevor der Container existiert:** nicht möglich, Container entsteht im App-`init` vor dem Abgleich.
- **Kein Hauptakteur-Zugriff:** Aufrufe außerhalb des Hauptakteurs sind ein Programmierfehler und werden im RED-Bericht der Umsetzung geprüft (Swift-6-Isolation).

## Test Plan

- [ ] Unit (neue Datei `LeanHealthTimerTests/ClaudeTrackerAnnahmeTests.swift`): AC-1 bis AC-10; Pflichttests: Ablehnung schreibt nichts (AC-6), Doppellieferung kein zweiter Tracker (AC-4), Paket-Rücknahme trifft Erinnerung und Tracker (AC-7), Rücknahme behält alle TrackerLogs (AC-8), Altbestand-Store öffnet mit neuem Schema (AC-9), alle fünf Beispiel-Lieferungen werden angenommen (AC-2)
- [ ] UI (neue Datei `LeanHealthTimerUITests/ClaudeGewohnheitUITests.swift`): AC-11, AC-12; Aufruf `./Scripts/run-uitests.sh ClaudeGewohnheitUITests/<Methode>` (immer mit Klasse); Nachweis nur mit `Executed N tests`, N ≥ 1
- [ ] Bestand grün: `ClaudeStoreTests`, Quelltext-Wächter `ClaudeApply`, `ClaudeSpeichernUITests`, Tracker-Tests
- [ ] RED-Beleg: neue Tests scheitern zuerst (`tracker` heute `KIND_NOT_SUPPORTED`; Typen und Feld fehlen)
- [ ] Durchlauf als Nutzer im Simulator vor Übergabe: Lieferung mit Tracker einspeisen, Gewohnheit in Liste sehen und einen Eintrag machen, Rücknahme liefern, Gewohnheit und Eintrag weiter sichtbar, Screenshots Dunkel und Hell (kein Gerät von Henning)

### Testweg `uitest-claude-apply` (Stand heute, realistisch)

- Einspeisung: Startargument `uitest-claude-apply` + Umgebungsvariable `UITEST_CLAUDE_DELIVERY` (JSON-Text), optional `UITEST_CLAUDE_DELAY`. Mit Verzögerung 0 läuft `ClaudeStore.apply` im App-`init`, bevor die Oberfläche erscheint; heute **ohne** Container. Nach dieser Runde baut `applyUITestDeliveryAtStart` und `…Delayed` den Gateway aus `modelContainer.mainContext` und übergibt ihn (Pflicht, sonst würde jede `tracker`-Lieferung im Test mit `TRACKER_STORE_UNAVAILABLE` abgelehnt).
- Speicher: Listen und Zustand liegen in UserDefaults und bleiben zwischen Läufen; SwiftData liegt bei `enable-testing` **nur im Arbeitsspeicher** und ist nach einem Neustart leer. Für AC-12 (zwei Starts) ist deshalb `uitest-disk-store` Pflicht: erster Start mit `uitest-reset-store`, zweiter ohne. Für AC-11 genügt ein Start mit `uitest-disk-store` und `uitest-reset-store`.
- Eindeutigkeit: Name, `itemId` und `deliveryId` je Lauf mit Suffix, damit Reste in UserDefaults (Log bekannter `deliveryId`) den Test nicht verfälschen; Teardown liefert eine Rücknahme für die `itemId` (Gewohnheiten im Wegwerf-Store verschwinden mit `uitest-reset-store`).
- Zugriff: Tab-Knöpfe haben keine Kennung, nur positionsbasiert ansprechen (Memory „UI-Test: Tab-Zugriff“); Health-Blätter über `HealthSheetHelper` wegtippen. Gewohnheit in der Liste über ihren Namen als statischen Text suchen.

## Risiken

- **Datenbank-Umstellung:** Neues Feld am `Tracker` ohne `VersionedSchema`. Nur optionales Feld ohne Pflichtvorgabe (leichte Migration); abgesichert durch AC-9 mit Fixture von `main`. Die Fixture muss mit einem Build **vor** der Änderung erzeugt werden (Wegwerf-Kopie von `main`), nicht mit dem neuen Schema.
- **Zwei Speicher in einer Lieferung:** Reihenfolge „rejected → nichts, applied → SwiftData zuerst, dann UserDefaults“ ist der Kern der Atomarität (AC-6). Restrisiko: `save()` gelingt, UserDefaults-Schreiben schlägt fehl (kommt praktisch nicht vor). Folge: Gewohnheit existiert, das Log kennt die `deliveryId` nicht; Wiederholung ist über die Revision-Logik idempotent (kein zweiter Tracker).
- **Rücknahme darf nie löschen:** `context.delete` kaskadiert auf Logs. Der Gateway kennt für `release` nur `claudeOriginData = nil`; AC-8 und ein Quelltext-Test auf `delete(` im Gateway sichern das ab.
- **Überschreiben bei höherer Revision:** Eigene Änderungen von Henning an Name, Symbol, Tagesziel gehen verloren. Bewusst akzeptiert (Einträge bleiben), PO-Information in der Übergabe.
- **Isolation (Swift 6):** `ModelContext` ist Hauptakteur-gebunden; der Abgleich in `ClaudeSync` läuft asynchron. Falsche Isolation zeigt sich beim Bauen, nicht erst zur Laufzeit.
- **Konflikt mit parallelen Sitzungen #61 und #63:** Beide ändern `ClaudeDelivery.swift` (Zeile `case "challenge", "tracker"`, `switch` in `readItem`) und `ClaudeApply.swift` (`switch` in `apply`, `ClaudeApplyState`, `applyWithdrawal`). Gegenmaßnahmen: eigene `case`-Zeile für `tracker`, nur den Namen `tracker` aus der gemeinsamen Zeile lösen, neue Felder von `ClaudeApplyState` ans Ende (nach `reminders`), neue Funktionen unterhalb der bestehenden. Wer später zusammenführt, löst lokal auf; vor dem Zusammenführen neu gegen `main` prüfen.
- **Budget:** erwartet ca. 165 Zeilen App-Code; bei Überschreitung von 250 STOP.
- **Abschrift:** `trackers[]` wird in dieser Runde nicht erzeugt; Claude sieht angelegte Gewohnheiten in `history`/`overview` frühestens mit Runde 2. Auswirkung nur auf die Gesprächsqualität, nicht auf die Annahme.

## Alternativen (verworfen)

- **Schritt nach `ClaudeStore.apply` (B):** nicht atomar (siehe ADR).
- **Rücknahme = ausblenden:** unsichtbare Einträge, kein Weg zurück.
- **Rücknahme = löschen:** kaskadiert auf alle Einträge.
- **Sichtbares Kennzeichen „von Claude“ (Analyse-Entwurf Schnitt 1b):** vom PO verworfen (30.11.2026).
- **`VersionedSchema` mit Migrationsplan:** unnötig für ein optionales Feld; leichte Migration reicht und ist per Fixture belegt.

## Definition of Done

- [ ] Build grün für iOS, Watch und Widget
- [ ] AC-1 bis AC-13 nachgewiesen, im Protokoll `Executed N tests` mit N ≥ 1
- [ ] Vollständige Unit-Suite und die genannten UI-Tests grün
- [ ] Produktiv-Diff ≤ 250 Zeilen, Funktionen ≤ 50 Zeilen, `TrackerRow` unverändert
- [ ] Adversary-Prüfung: Verdict VERIFIED
- [ ] `openspec/specs/features/claude-annahme.md` um die Art `tracker` ergänzt (Annahme, Revision, Rücknahme = Herkunft lösen, kein Kennzeichen)
- [ ] Durchlauf als Nutzer im Simulator belegt
- [ ] Änderungen am Gerät von Henning: keine, kein Start auf seinen Geräten

## Changelog

- 2026-11-30: Initial spec created (Runde 1 / Schnitt 1a: Annahme und Rücknahme `tracker`; PO-Entscheidung 30.11.2026: kein Kennzeichen „von Claude“, Rücknahme = Herkunft lösen).
