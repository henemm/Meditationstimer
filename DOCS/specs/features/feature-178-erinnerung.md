---
entity_id: feature-178-erinnerung
type: feature
created: 2026-12-06
updated: 2026-12-06
status: draft
workflow: feat-178-erinnerung
issue: 178
epic: 160
step: S10/11
parent: epic-160-inhaltsmodell-umbau
---

# S10 Erinnerung an jedem Inhalt (#178, Epic #160)

Von Claude lieferbar: heute nein → nach diesem Schritt ja. Heute lehnt der Validator `target.itemId` ab (`Contracts/validator/src/reminder.ts`, `noUnknown` nur `type` plus `programId`/`breathId`), der Dienst kennt `itemId` im Ziel nicht (`V2_FIELDS` in `server/src/write-tools.ts`), die App liest es nicht (`ClaudeDelivery.readReminder`), und eine Erinnerung an eine Karte unter „Heute“ gibt es nicht. Nach S10 liefert Claude per `reminder_create` eine Erinnerung mit `target {type, itemId}` an Meditation, Atemübung, Workout-Programm oder Karte; Antippen öffnet genau diesen Inhalt, ist der Inhalt am Tag schon erledigt, entfällt die Erinnerung, und die Auswahlliste in der App entfällt. Beleg für „ja“ ist der erste rote Test: die Lieferprobe (Zazen 25 samt Erinnerung, `Contracts/deliveries/valid/reminder-zazen-25.json`, gleich der `delivery` des Paars `s10-zazen-25-erinnerung.json`, heute `deliverableToday: false`) wird per `uitest-claude-apply` eingespeist, ein simulierter Tipp öffnet ohne Zutun genau „Zazen 25“ (AC-1).

## Approval

- [ ] Approved

## Quelle der Akzeptanzkriterien

ACs = Issue #178 wörtlich übernommen (AC-1 bis AC-9 aus dem Issue, AC-10 bis AC-15 aus dem Abschnitt „Ergänzte Akzeptanzkriterien“).

## Ziel vor Ticket

- **Bereich:** quer über Meditation, Workout und Gewohnheiten. **Baustein des Rahmens:** „Erinnerung als Angabe an einem Inhalt“ (ADR 0002 Zeile 30, Vertrag `DOCS/vertrag/lieferformat.md` Abschnitt Erinnerung).
- **Was die App schon kann:** `reminder_create` annehmen, Ziel `breath` mit `breathId` (auch benannte Meditationen wie `claude.zazen-25`, sie sind `AtemView.Preset`), `workout` mit `programId`, `noalc`; Antippen öffnet den Tab und rahmt die Zeile (`ReminderRouting.plan`, `reminder.highlight.<rowId>`); Limit 6; Planung je Wochentag; Tracker-Erinnerungen entfallen beim Eintrag (`cancelMatchingTrackerReminders`).
- **Echter Unterschied (kein „abgedeckt“):** (1) kein Ziel „Karte“, (2) kein einheitliches `itemId` im Ziel, (3) „erledigt“ gilt nur nach Aktivitätsart: eine beliebige andere Meditation ließe die Erinnerung an „Zazen 25“ entfallen, (4) die Auswahlliste besteht noch, (5) kein Nachweis für den Wenn-dann-Text. Das sind Fähigkeiten des Bausteins, keine Einzelfälle; wird gebaut.

## Purpose

Eine Erinnerung ist eine Angabe an einem Inhalt: Uhrzeit, Wochentage, optional ein Satz. Claude liefert sie fertig; die App spielt sie ab. Henning wählt in der App kein Ziel mehr aus.

## Source

- Issue #178 (AC-1 bis AC-15), Epic #160, ADR 0002: `DOCS/adr/0002-inhaltsmodell-drei-bereiche.md`
- Kontext und Analyse (bindend, Variante A): `DOCS/context/feat-178-erinnerung.md`
- Vertrag: `DOCS/vertrag/lieferformat.md`, Lieferprobe `Contracts/deliveries/vertrag/s10-zazen-25-erinnerung.json`
- Code (gelesen): `Contracts/validator/src/reminder.ts`, `Meditationstimer iOS/Models/ClaudeApply.swift` (`resolveReminderTarget`, `applyReminder`, `reminderLimitResult`), `Meditationstimer iOS/Models/ClaudeDelivery.swift` (`readReminder`), `Meditationstimer iOS/SmartReminderEngine.swift`, `Meditationstimer iOS/Models/ReminderRoute.swift`, `Meditationstimer iOS/Models/SessionDiary.swift`, `server/src/write-tools.ts`, `server/src/mcp.ts`, `server/src/forms.ts`
- Vorbilder für Aufbau: `DOCS/specs/features/feature-213-karte-quelle.md`, `feature-212-meditation-satz.md`

## Architektur-Entscheidung (ADR)

- **ADR-Nr.:** keine neue; stützt sich auf ADR 0002 (Baustein Erinnerung, nur Ergänzen).
- **Rationale:** Das Ziel bleibt ein optionales Feld im bestehenden Modell (`ReminderTarget`), kein neues Schema, keine Datenbankänderung (Erinnerungen liegen in UserDefaults `smartReminders`), keine ADR gekippt.

| Variante | App-LoC | Urteil |
|---|---|---|
| **A: `itemId` beim Einlesen auf Bestand abbilden (meditation/breath → Atem-Preset, workout → Programm); Erledigt je Inhalt über Tagebuch-Kennung** | ca. 150 bis 180 (mit Test-Einspeisung und Diagnose ca. 200) | **gewählt** für Meditation, Atem, Workout |
| B: zusätzlich neuer Enum-Fall `.card` und Extra-Aufrufe in den Views | 190 bis 220 | **für die Karte gewählt** (Umsetzung 2026-12-07): beim Annehmen ist die UUID des Trackers noch nicht bekannt, und `userInfo["target"]` muss `{type: card, id: <itemId>}` tragen; Bestand dekodiert unverändert |
| C: neuer Zielfall `.item(type,id)`, Bestand migrieren | 220 bis 280 | reißt die Grenze, Codable-Risiko |
| D: nur Typ-Abgleich beibehalten | 70 bis 90 | verfehlt „erledigt je Inhalt“ (falsches Entfallen) |

Alternative zum Ganzen (ADR-Kipp): Erinnerung als Feld im Inhalt (`breath.reminder`) statt eigenes `reminder_create`. Würde ADR 0002 Zeile 30 wörtlicher treffen, verlangt aber Bestand, Limit 6 und `item_withdraw` je Erinnerung neu zu bauen; verworfen (Umfang; `lieferformat.md` legt `reminder_create` mit `target` fest). Gekippt würde nichts.

## Entscheidungen (verbindlich)

1. **Ziel-Modell:** `target {type: meditation|breath, itemId}` ist ein Alias auf ein Atem-Preset (benannte Meditationen sind Presets). `workout` mit `itemId` ist gleichbedeutend mit `programId`. Neu: Typ `card` mit `itemId` eines Trackers mit Heute-Karte (`ClaudeOrigin.card`). Bestandsformate bleiben gültig: `meditation` ohne `itemId`, `workout` mit `programId`, `breath` mit `breathId`, `noalc`. Gibt eine Lieferung `itemId` und das Bestandsfeld zugleich an, ist das ein Fehler (Doppelangabe).
2. **Reihenfolge der Arbeit:** Vertrag und Validator, danach Dienst, danach App (Lieferprobe zuerst). Alles im selben Änderungssatz.
3. **Validator:** `target.itemId` erlaubt bei `meditation`, `breath`, `workout`, `card`; Kennungsmuster wie `isTargetId`. `card` braucht `itemId` und prüft gegen Trackerkennungen mit Karte im Prüfkontext (`knownCards`, neu neben `knownPrograms`/`knownBreaths`; Karten der Lieferung selbst zählen mit). Unbekanntes Ziel: `TARGET_UNKNOWN` mit Feldpfad (`target.itemId`) und Ausweg (Kennung prüfen oder zuerst den Inhalt liefern).
4. **Dienst:** `V2_FIELDS` += `itemId` im Ziel (Versions-Gating: Umschlag `/2`, nur an Apps, die `2` melden; eine ältere App bekommt neue Ziele nicht, die Lieferung bleibt `waiting`); `card`-Prüfung gegen Tracker im Snapshot (`snapshot()`); Limit 6 inklusive Bestand unverändert; Werkzeugtext (`mcp.ts`) und Hinweistext (`forms.ts`) nennen `itemId`, `card` und den Wenn-dann-Satz in `message`.
5. **Erledigt je Inhalt:** Mit Zielkennung (Preset, Programm) entfällt die heutige Mitteilung, wenn im Sitzungstagebuch (`SessionDiary`) eine Sitzung mit derselben Kennung (`SessionDiary.programId(claudeItemId:uuid:)`) im `lookbackHours`-Fenster liegt. Der Abgleich läuft beim Planen (Neustart-fest, zweiter Schutz) und an der Tagebuch-Schreibstelle (`AtemView`, `WorkoutProgramsView`). Karten: heutiger Eintrag des Trackers (bestehender Weg `cancelMatchingTrackerReminders`). Ziele ohne Kennung (`meditation` ohne `itemId`, `workout` ohne Programm, `noalc`) behalten den Typ-Abgleich. „Entfällt“ heißt: die heutige Mitteilung wird entfernt, die wiederholende Erinnerung bleibt und gilt morgen wieder. Zu AC-4: „Zazen 25 vor 20:00 Uhr abgeschlossen“ heißt Tagebuch-Eintrag mit Kennung und `startedAt` vor der Auslösezeit des Tages innerhalb des Fensters.
6. **Antippen:** Tab plus Rahmen an der Zeile (bestehendes Muster), „bereit zum Start“ = Zeile gerahmt, ohne Zutun. Karte: Tracker-Tab, Rahmen an `card-<itemId>` (`reminder.highlight.card-<itemId>`); kein eigenes Scrollen, der Abschnitt „Heute“ steht oben im Tab.
7. **Auswahlliste:** `Views/ReminderTargetPicker.swift`, der Knopf „Add New Reminder“ und die Zielwahl im Editor entfallen. Bearbeiten von Uhrzeit und Tagen und Löschen eigener Erinnerungen bleibt; eigene Bestandserinnerungen behalten ihr Ziel. Keine neuen sichtbaren Texte.
8. **Gelöschter Zielinhalt, Rücknahme:** Ist der Inhalt weg (in der App gelöscht oder per `item_withdraw`), wird die Erinnerung beim Planen übersprungen (nichts geplant); sie wird nicht automatisch gelöscht, damit ein unvollständig gelesener Bestand nie Erinnerungen vernichtet. Die Rücknahme macht Claude per `item_withdraw`. `item_update` mit höherer `revision` ersetzt die Erinnerung (Uhrzeit, Tage, Ziel) samt geplanter Mitteilung; `item_withdraw` zieht sie zurück.
9. **Mitteilungstext:** Der Wenn-dann-Satz ist `message` und damit der Text der geplanten Mitteilung (`content.body = reminder.message`, bereits so; hier nur nachgewiesen).
10. **Test-Einspeisung für den echten Weg (AC-12):** `uitest-seed-session` schreibt heute nur Health-Einheiten, keinen Tagebucheintrag. Neu im selben Startargument (nur DEBUG): `UITEST_SEED_ITEM` (z. B. `claude.zazen-25`); die App speichert dann über denselben Schreibweg wie `AtemView` (`SessionDiary`, `programId` aus `SessionDiary.programId(claudeItemId:uuid:)`, `startedAt` jetzt) eine Sitzung dieses Inhalts und stößt den Erledigt-Abgleich an. Ohne `UITEST_SEED_ITEM` bleibt das Verhalten unverändert (Health-Einheiten wie in S8).
11. **Diagnose der geplanten Mitteilungen (DEBUG):** Neues Startargument `uitest-notifications-diag` (nur DEBUG) blendet in der Erinnerungsliste ein Element `reminder.diag.pending` ein, dessen `accessibilityValue` je geplanter Mitteilungsanfrage eine Zeile trägt (Erinnerungs-`itemId`, Wochentag, `HH:mm`, Text, Vermerk `cancelledToday`). Damit belegt ein UI-Test, was geplant ist (AC-3, AC-10, AC-12, AC-14, AC-8) und dass es einen Neustart übersteht (`uitest-disk-store`). Sichtbarer Text entsteht nicht (nur DEBUG, nur Accessibility-Wert).
12. **Umfang:** eine Runde, ca. 200 Zeilen App-Code (150 bis 180 Kern, dazu Seed ca. 12 und Diagnose ca. 18). Überschreitet die Messung 250, wird das Karten-Routing als Runde 2 abgetrennt (AC-2-Kartenteil, ggf. AC-10-Karte wandern mit; alles andere bleibt in Runde 1).

## Neue sichtbare Texte

Keine (Issue: „offen: keine neuen Texte im Entwurf“). Alle sichtbaren Texte (Mitteilung, Erinnerungsliste, Editor) bestehen schon; die Mitteilung zeigt den gelieferten `message`. Keine neuen Einträge in `Localizable.xcstrings` (geprüft in `test-178-umfang.sh`). Verwaiste Schlüssel der wegfallenden Auswahlliste bleiben stehen.

## Dependencies

| Abhängigkeit | Art | Stand |
|---|---|---|
| S4 #211 Meditationen (Presets mit Abschnitten, `claude.zazen-25`) | Voraussetzung | ausgeliefert (PR #226) |
| S6 #173 Karte (`ClaudeOrigin.card`, `card-<itemId>`) | Voraussetzung | ausgeliefert |
| S3 #210 Löschen (Erinnerung löschen, Rückfrage) | Voraussetzung für AC-8 | ausgeliefert |
| `SessionDiary` (Kennung je Sitzung) | Wiederverwendung | vorhanden |
| `SmartReminderEngine` (`cancelMatchingReminders`, `CancelledNotification`) | Wiederverwendung | vorhanden |
| `uitest-seed-session` (S8), `uitest-reminder-tap`, `uitest-reminders-list` | Wiederverwendung / Erweiterung | vorhanden |
| `Contracts/validator`, `server/src/write-tools.ts` | Änderung (Ziel `itemId`, `card`) | siehe Scope |
| S11 #202 (PR #231) | parallel, berührt Sperrbildschirm, nicht Erinnerungen | vor Auslieferung Hauptstand einarbeiten |
| S13 #230 Kettenprobe | nachgelagert | offen |

## Beispielinhalte (K4: mindestens drei benannte, verschiedene Lieferungen)

Als Vertragspaare unter `Contracts/deliveries/vertrag/`, je Beispiel `input` (Werkzeug-Eingabe) und `delivery` (Umschlag `hhhaven.delivery/2`, `source: claude`, eigene `deliveryId`); `deliverableToday` nach diesem Schritt `true`. Die `delivery` enthält den Inhalt (Meditation, Programm bzw. Tracker mit Karte, soweit nicht im Bestand) und die Erinnerung, damit der UI-Test sie ohne Vorbedingung einspeisen kann. Eine Kopie der `delivery` liegt unter `Contracts/deliveries/valid/` (AC-1 verlangt `valid/`); `reminder-s10.test.ts` prüft Gleichheit.

1. **Zazen 25** (`s10-zazen-25-erinnerung.json`, fortgeschrieben; valid: `reminder-zazen-25.json`): `target {type: meditation, itemId: claude.zazen-25}`, 06:30 Mo bis Fr, Lookback 12.
2. **Kraft zu Hause** (`s10-kraft-zu-hause-erinnerung.json`; valid: `reminder-kraft-zu-hause.json`): `target {type: workout, itemId: claude.kraft-zu-hause}` (Programm aus S1), abends, Mo, Mi, Fr.
3. **Schlaf-Check** (`s10-schlaf-check-erinnerung.json`; valid: `reminder-schlaf-check.json`): `target {type: card, itemId: claude.schlaf-check}` (Karte aus S6), 21:30 täglich.
4. **Wenn-dann-Anker** (`s10-wenn-dann-anker.json`; valid: `reminder-wenn-dann-anker.json`): `message` „Nach dem Zähneputzen eine Minute atmen“, Ziel eine Atemübung, feste Uhrzeit und Wochentage.
5. **Zazen 25 um 20:00** (`reminder-zazen-25-2000.json`, nur für AC-4): Zazen 25, 20:00 Uhr.

Dazu Angabe-Paare für AC-10 (`Contracts/deliveries/valid/`, je Paar nur die genannte Angabe verschieden): `reminder-wirkung-uhrzeit-a/b.json`, `reminder-wirkung-wochentage-a/b.json`, `reminder-wirkung-text-a/b.json`, `reminder-wirkung-ziel-meditation.json`, `-ziel-atem.json`, `-ziel-workout.json`, `-ziel-karte.json` (die vier Ziel-Dateien unterscheiden sich nur im Ziel und dessen Inhalt). Ablehnung (`Contracts/deliveries/invalid/`): `reminder-seven.json` (bestehend, unverändert, `REMINDER_LIMIT`), neu `reminder-card-unknown.json` und `reminder-target-without-stock.json` (beide `TARGET_UNKNOWN`, Pfad `target.itemId`), `reminder-itemid-and-breathid.json` (Doppelangabe).

## Scope

### Affected Files

App-Code, geschätzt **ca. 200 Zeilen** (Spanne 190 bis 215; Grenze 250; Tests, `Contracts/`, `server/` und `DOCS/` zählen nicht; Löschen zählt nicht). Acht App-Dateien plus eine gelöschte (über der Richtzahl 4 bis 5; Grund: Ziel lesen, auflösen, Erledigt-Abgleich, Routing, Karten-Rahmen, Auswahlliste entfernen, Test-Einspeisung); mit der Spec-Freigabe bestätigt.

| Datei | Änderung | App-LoC ca. |
|---|---|---|
| `Meditationstimer iOS/Models/ClaudeDelivery.swift` | MODIFY: `readReminder` liest `target.itemId` (Alias-Abbildung, `card`) | 20 |
| `Meditationstimer iOS/Models/ClaudeApply.swift` | MODIFY: `resolveReminderTarget` löst `itemId` auf Preset, Programm, Tracker mit Karte auf; `TARGET_UNKNOWN`; Rücknahme bei gelöschtem Ziel | 35 |
| `Meditationstimer iOS/SmartReminderEngine.swift` | MODIFY: Erledigt je Kennung beim Planen und beim Eintrag, Typ-Abgleich ohne Kennung, gelöschtes Ziel überspringen, Lesezugriff für Diagnose | 50 |
| `Meditationstimer iOS/Models/SessionDiary.swift` | MODIFY: Abfrage „Sitzung mit Kennung im Fenster“ | 15 |
| `Meditationstimer iOS/Models/ReminderRoute.swift` | MODIFY: Ziel `card` → Tracker-Tab und Rahmen `card-<itemId>` | 20 |
| `Meditationstimer iOS/Tracker/ChallengeTodayCard.swift` | MODIFY: Rahmen-Haken (Hervorhebung bei `reminder.highlight`) | 10 |
| `Meditationstimer iOS/SmartRemindersView.swift` | MODIFY: Knopf „Add New Reminder“ und Zielwahl entfernen (überwiegend Löschen); DEBUG-Diagnose `reminder.diag.pending` | 20 |
| `Meditationstimer iOS/Meditationstimer_iOSApp.swift` | MODIFY: `UITEST_SEED_ITEM` im Seed, Startargument `uitest-notifications-diag` (nur DEBUG) | 25 |
| `Meditationstimer iOS/Models/SmartReminder.swift`, `Meditationstimer iOS/ContentView.swift` | MODIFY (Umsetzung 2026-12-07): Zielfall `card`, Karten-Kennungen ans Routing | 4 |
| `Meditationstimer iOS/Views/ReminderTargetPicker.swift` | DELETE | Löschen zählt nicht |
| `Contracts/validator/src/reminder.ts`, `index.ts`, `messages.ts`, `Contracts/schema/delivery-v2.schema.json` | MODIFY (zählt nicht) | – |
| `server/src/write-tools.ts`, `mcp.ts`, `forms.ts` | MODIFY (zählt nicht) | – |
| `Contracts/deliveries/**` (Dateien oben), `DOCS/vertrag/lieferformat.md`, `DOCS/vertrag/felder.json` | CREATE/MODIFY (zählt nicht) | – |
| `server/test/reminder-s10.test.ts`, `server/test/vertrag.test.ts` | CREATE/MODIFY | zählt nicht |
| `LeanHealthTimerTests/ReminderItemIdTests.swift`, `ReminderDoneTests.swift`, `ReminderRouteTests.swift`, `ClaudeReminderApplyTests.swift`; `LeanHealthTimerUITests/ReminderLieferungUITests.swift`, `ReminderTapUITests.swift`, `ReminderListUITests.swift`, `LoeschenRueckfrageUITests.swift` | CREATE/MODIFY | zählt nicht |
| `Tests/release/test-178-umfang.sh` | CREATE | zählt nicht |
| `CLAUDE.md` (Abschnitt „Startargumente für UI-Tests“: `UITEST_SEED_ITEM`, `uitest-notifications-diag`), `Meditationstimer iOS/CLAUDE.md` (Abschnitt Erinnerung) | MODIFY | zählt nicht |

### Estimated Changes

- Dateien: 8 App (Swift) plus 1 gelöscht, Validator/Schema, Dienst, Vertrag, Beispiele, Tests, 2 CLAUDE.md
- LoC App-Code: +195/-75 (Löschen der Auswahlliste, Knopf und Zielwahl); die Rechnung der Grenze zählt nur die 195, Schätzung insgesamt ca. 200

Unverändert (Diff muss leer sein): `Services/TrackerSchema.swift`, `Services/TrackerModels.swift`, `Meditationstimer iOS/Models/FlowSpec.swift`, `Localizable.xcstrings`, Kalender- und HabitStrip-Dateien.

## Implementation Details

**Reihenfolge (Lieferprobe zuerst):** (1) Vertrag und Beispieldateien fortschreiben, (2) erster roter Test AC-1 (Lieferprobe Zazen 25 plus Tipp), (3) Validator, (4) Dienst, (5) App: lesen und auflösen, (6) Erledigt je Inhalt, (7) Routing und Karten-Rahmen, (8) Seed-Erweiterung und Diagnose, (9) Auswahlliste entfernen, (10) Doku.

**Abbildung (Variante A):** `readReminder` normalisiert das Ziel beim Einlesen: `meditation` oder `breath` mit `itemId` wird zu `breath(breathId)`, `workout` mit `itemId` zu `workout(programId)`, `card` mit `itemId` zum neuen Zielfall `ReminderTarget.card(itemId:)` (Variante B nur für die Karte, Begründung in der Variantentabelle; Variante C verworfen). Der Bestand dekodiert unverändert.

**Erledigt:** Reine Funktion „ist Ziel heute erledigt“ (Kennung und `lookbackHours`, Tagebuch oder Tracker-Eintrag), vom Planer beim Planen und von der Schreibstelle gerufen. Hauptschalter `smartRemindersEnabled` muss für Claude-Erinnerungen an sein. Wiederholende Trigger bleiben bestehen; nur die Mitteilung des laufenden Tages entfällt (bestehendes `CancelledNotification`, morgen wieder geplant).

**Ziele ohne Bestand:** Beim Annehmen: `TARGET_UNKNOWN` (bestehender Text „Das Ziel der Erinnerung ‚…‘ gibt es in der App nicht.“). Im Betrieb (Inhalt später gelöscht): Planung überspringt (nichts geplant), die Erinnerung bleibt bestehen, bis Claude sie per `item_withdraw` zurücknimmt.

**Vertrag-Fortschreibung (`DOCS/vertrag/lieferformat.md`, `felder.json`):** Abschnitt Erinnerung: `target` mit `type` `meditation`, `breath`, `workout`, `card` und `itemId`; Bestandsfelder `breathId`/`programId` bleiben; Doppelangabe ist ein Fehler; `card` braucht einen Tracker mit Karte; Fassung `/2` bei `itemId`; Limit 6 bleibt; Wenn-dann-Satz steht in `message` (bis 200 Zeichen). Spalte „heute lieferbar“ der Erinnerung auf „ja“. `Scripts/test-vertrag.sh` bleibt grün.

## Test Plan

„Unit“ = `LeanHealthTimerTests`, „UI“ = `LeanHealthTimerUITests`, „Server“ = `server/test/`, „Validator“ = `Contracts/validator/test/`. UI-Tests prüfen nicht fest auf deutschen Text (CI englisch); sie suchen über Kennungen und prüfen Zustand. Startargumente: `enable-testing`, `uitest-claude-apply` (`UITEST_CLAUDE_DELIVERY`), `uitest-reminder-tap` (`UITEST_REMINDER_TARGET`, `UITEST_REMINDER_DELAY`), `uitest-reminders-list`, `uitest-disk-store`, `uitest-seed-session` (mit neuem `UITEST_SEED_ITEM`), `uitest-notifications-diag`. UI-Aufrufe immer `./Scripts/run-uitests.sh Klasse/Methode` oder `Klasse/`; Nachweis nur mit `Executed N tests`, N >= 1; vorher Sperrdatei `/tmp/meditationstimer-uitest.lock` prüfen. Tests laufen im Simulator, nie auf Geräten von Henning.

### Automated Tests (TDD RED)

- [ ] **AC-1 (Lieferprobe, ERSTER roter Test):** UI `ReminderLieferungUITests/testTapZazen25ReminderOpensZazen25`: `valid/reminder-zazen-25.json` per `uitest-claude-apply`, dazu `uitest-reminder-tap` mit dem Ziel der Erinnerung in `UITEST_REMINDER_TARGET`; nach dem simulierten Tipp ist der Meditations-Tab offen und die Zeile „Zazen 25“ gerahmt (bereit zum Start), ohne weiteres Zutun, Kaltstart (Verzögerung 0) und laufende App. Unit `ReminderItemIdTests/testReadReminderMeditationItemIdMapsToBreathPreset`.
- [ ] **AC-2 (Raster, K3/K4):** UI `ReminderLieferungUITests/testTapKraftZuHauseReminderOpensProgram` (Programm „Kraft zu Hause“, Workout-Tab, Zeile gerahmt) und `testTapSchlafCheckReminderOpensCard` (Tab „Heute“, Karte `card-<itemId>` gerahmt), je mit `valid/reminder-kraft-zu-hause.json` bzw. `valid/reminder-schlaf-check.json`, dieselbe App-Fassung, ohne Codeänderung zwischen den Tests. Unit `ReminderRouteTests/testItemIdWorkoutPlansRowHighlight`, `testCardTargetPlansTrackerTabAndCardHighlight`.
- [ ] **AC-3 (Wenn-dann-Anker):** Unit `ReminderDoneTests/testPlannedRequestBodyIsExactWennDannText` (Text genau „Nach dem Zähneputzen eine Minute atmen“) und `testPlannedTriggerMatchesDeliveredTimeAndWeekdays` (Uhrzeit und Wochentage der geplanten Anfragen gleich der Lieferung, je Wochentag eine Anfrage, keine weiteren), Eingabe `valid/reminder-wenn-dann-anker.json`. UI-Gegenprobe über die Diagnose: `ReminderLieferungUITests/testWennDannAnkerPlannedRequestInDiagnosis`.
- [ ] **AC-4 (erledigt entfällt):** Unit `ReminderDoneTests/testSessionBefore2000CancelsTodaysReminder` (Eingabe `reminder-zazen-25-2000.json`, 20:00, Tagebuch-Eintrag Zazen 25 an dem Tag vor 20:00 → Mitteilung für den Tag entfällt), `testNoSessionKeepsTodaysReminder` (erscheint), dazu `testOtherMeditationDoesNotCancelItemReminder`, `testSessionOutsideLookbackDoesNotCancel`, `testOtherProgramDoesNotCancel`, `testSameProgramCancels`, `testCardEntryTodayCancelsCardReminder`, `testCardEntryYesterdayDoesNotCancel`. 20:00 ist ein Testwert.
- [ ] **AC-5 (Dienst, K1):** Server `reminder-s10.test.ts`: `accepts zazen target and schlaf-check card` (Dateien aus AC-1 und AC-2 gehen durch `reminder_create`, `isError` falsch, Fassung `/2`), `rejects target without stock with path and remedy` (`target.itemId`, Ausweg im Text, nichts gespeichert), `rejects seventh reminder` (`invalid/reminder-seven.json`, Pfad `/items`, nichts gespeichert), `rejects itemId together with breathId`; Validator `examples.test.ts` mit den neuen valid/invalid-Dateien. Dieselbe Datei wie AC-1 ist Eingabe von Unit `ReminderItemIdTests/testReadReminderMeditationItemIdMapsToBreathPreset`.
- [ ] **AC-6 (Bestand, K6):** Unit `ClaudeReminderApplyTests` und `SmartReminderEngineTests` und `ReminderRouteTests` unverändert grün, dazu `ReminderItemIdTests/testLegacyTargetsStillDecode`, `testBestandFilesAreAccepted` (`valid/reminder-*.json`: meditation, noalc, workout, breath), `testSeventhReminderStillRejected` (Limit 6 bleibt). UI `ReminderTapUITests` (8 Bestandstests) grün. Validator `valid/reminder-*.json` unverändert grün.
- [ ] **AC-7 (K7, Wortlaut):** UI `ReminderListUITests/testListHasNoAddButtonAndNoTargetPicker` (mit `uitest-reminders-list`: kein Knopf zum Anlegen, kein Zielwahlfeld, keine Auswahlliste), `testEditTimeAndDaysStillWorks`, `testDeleteOwnReminderStillWorks`. Issue-Regel: Entsteht ein neuer sichtbarer Text, steht sein Wortlaut nach PO-Freigabe des Entwurfs als Kommentar im Issue, und der Test prüft genau diesen Wortlaut. Laut Issue („Neue sichtbare Texte: keine neuen Texte im Entwurf“) entsteht keiner; das belegt `Tests/release/test-178-umfang.sh` (`Localizable.xcstrings` ohne Diff). Entsteht beim Bauen doch einer, gilt die Issue-Regel: Wortlaut ins Issue, PO-Freigabe, Test auf genau diesen Wortlaut.
- [ ] **AC-8 (Löschen, K2):** UI `LoeschenRueckfrageUITests/testDeleteDeliveredZazenReminderRemovesItAndNotification` (Muster der bestehenden Löschen-Tests, Weg aus S3 #210: Menü „Delete“ plus Rückfrage `confirmationDialog`): `valid/reminder-zazen-25.json` einspeisen, Erinnerung löschen; danach aus der Liste verschwunden, die Diagnose `reminder.diag.pending` enthält keine Anfrage der Erinnerung, „Zazen 25“ steht weiter in der Liste „Meditationen“.
- [ ] **AC-9 (Abschluss):** `Tests/release/test-178-umfang.sh` (Muster `test-213-umfang.sh`: zählt per `git diff --numstat origin/main` nur App-Dateien laut Scope, scheitert über 250 Zeilen; Löschen und Tests zählen nicht); Komplett-Unit-Suite, `ReminderLieferungUITests/`, `ReminderTapUITests/`, `ReminderListUITests/`, `LoeschenRueckfrageUITests/` grün, je Protokoll `Executed N tests`, N >= 1; Server-Tests, Validator-Tests und `Scripts/test-vertrag.sh` grün.
- [ ] **AC-10 (Wirkung je Angabe, D3):** Je Angabe zwei Lieferungen, die sich nur in ihr unterscheiden (Gleichheit bis auf die Angabe belegt `reminder-s10.test.ts/wirkung pairs differ only in one field`); Wirkungstests siehe Tabelle unten. Keine Angabe wird still ignoriert.
- [ ] **AC-11 (Kette, D2):** Server `vertrag.test.ts/s10 pairs` und `reminder-s10.test.ts/delivery is built from input`: für jede Beispieldatei dieses Schritts (Zazen 25, Kraft zu Hause, Schlaf-Check, Wenn-dann-Anker) erzeugt `reminder_create` aus `input` genau das `delivery` des Paars (bis auf `deliveryId`/`createdAt`, die der Test festsetzt). UI-Tests speisen genau diese `delivery` ein: Konstante je Test lädt die `delivery` aus `Contracts/deliveries/vertrag/<datei>.json`; `ReminderItemIdTests/testVertragDeliveriesAreReadable` liest sie in der App. `valid/`-Kopien sind laut Test gleich der `delivery`.
- [ ] **AC-12 (echter Weg, D4):** UI `ReminderLieferungUITests/testRealSessionOfZazenCancelsTodaysNotificationAndSurvivesRestart` (`uitest-claude-apply` mit `reminder-zazen-25-2000.json` und Uhr so, dass die Erinnerung heute noch ansteht, `uitest-disk-store`, `uitest-seed-session` mit `UITEST_SEED_ITEM=claude.zazen-25`, `uitest-notifications-diag`): vorher `reminder.diag.pending` enthält die Anfrage für heute; nach der Sitzung enthält sie keine Mitteilung für heute (Vermerk `cancelledToday`); App beenden und neu starten (gleicher Disk-Store): Diagnose unverändert, morgen weiter geplant. Eine zweite Variante mit durchgespielter echter Meditation `testPlayedZazenSessionCancelsTodaysNotification` (kurze Sitzung über die Oberfläche, falls im Simulator tragfähig; sonst offen gemeldet, Seed bleibt der Beleg). Unit zusätzlich: `ReminderDoneTests/testReplanAfterRestartKeepsTodayCancelled`, `testReplanAfterRestartSchedulesTomorrow`, `testSeedItemWritesDiaryEntryWithProgramId`.
- [ ] **AC-13 (ältere App, D5):** Server `reminder-s10.test.ts/old app does not get new targets` (App meldet nur `1`: Lieferung mit `itemId` im Ziel bleibt `waiting`), `new app gets it as /2`, `legacy reminder stays /1`.
- [ ] **AC-14 (Ändern und Zurücknehmen, D8):** Unit `ClaudeReminderApplyTests/testItemUpdateTimeChangesPlannedRequest` (`item_update` der Uhrzeit ändert die geplante Mitteilung), `testWithdrawRemovesPlannedRequest`, `ReminderDoneTests/testDeletedTargetLeavesNothingPlanned` (Inhalt gelöscht → für die Erinnerung nichts mehr geplant). UI-Gegenprobe über die Diagnose: `ReminderLieferungUITests/testDeletedZazenLeavesNoPlannedRequest`. Server `reminder-s10.test.ts/item_update and item_withdraw work on reminder`.
- [ ] **AC-15 (Grenze der Prüfung):** Automatischer Beleg der geplanten Mitteilung statt ihres Erscheinens: Unit `ReminderDoneTests/testPlannedRequestCarriesTimeTextAndTarget` (Trigger-Stunde/-Minute und Wochentag, `content.body`, `userInfo["target"]` mit `itemId`) und UI `ReminderLieferungUITests/testDiagShowsPlannedZazenRequest` (`uitest-notifications-diag`, Element `reminder.diag.pending` nennt Zeitpunkt, Text und Ziel); der simulierte Tipp ist durch AC-1/AC-2 belegt. Die Grenze (Erscheinen zur Uhrzeit nicht ohne Wartezeit prüfbar) steht im Abschlusskommentar des Issues.
- [ ] **Wegfallende Tests** in `LeanHealthTimerUITests/ReminderListUITests.swift`: die Zielwahl- und Anlege-Tests (laut Analyse 7 von 8; Auswahl Meditation, Atem, Workout, Programm, Anlegen mit Ziel, Zielwechsel im Editor, Picker-Abbruch) entfallen mit der Auswahlliste; Namen und Anzahl werden beim RED-Bau gegen die Datei festgehalten und im Changelog genannt. Der Rest bleibt oder geht in die Tests aus AC-7.
- [ ] RED-Beleg: Die neuen Tests scheitern zuerst (Validator lehnt `itemId` ab, Dienst kennt es nicht, App liest es nicht, `card` fehlt, Seed und Diagnose fehlen, Auswahlliste besteht); Beleg der Lieferprobe ist der erste rote Lauf von AC-1.

### Angabe → Wirkungstest (AC-10)

| Angabe | Zwei Lieferungen (nur diese Angabe verschieden) | Wirkungstest |
|---|---|---|
| Uhrzeit | `reminder-wirkung-uhrzeit-a.json` / `-b.json` | Unit `ReminderDoneTests/testTimeDifferenceChangesPlannedTrigger`; UI `ReminderLieferungUITests/testTimeDifferenceShowsInDiagnosis` (unterschiedliche geplante Mitteilungen) |
| Wochentage | `reminder-wirkung-wochentage-a.json` / `-b.json` | Unit `ReminderDoneTests/testWeekdaysDifferenceChangesPlannedRequests`; UI `testWeekdaysDifferenceShowsInDiagnosis` |
| Text | `reminder-wirkung-text-a.json` / `-b.json` | Unit `ReminderDoneTests/testTextDifferenceChangesRequestBody`; UI `testTextDifferenceShowsInDiagnosis` |
| Ziel Meditation | `reminder-wirkung-ziel-meditation.json` | UI `ReminderLieferungUITests/testTapTargetMeditationOpensThatMeditation` (Antippen öffnet genau diesen Inhalt: Tab und Zeile gerahmt) |
| Ziel Atemübung | `reminder-wirkung-ziel-atem.json` | UI `testTapTargetBreathOpensThatBreath` |
| Ziel Workout-Programm | `reminder-wirkung-ziel-workout.json` | UI `testTapTargetWorkoutOpensThatProgram` |
| Ziel Karte | `reminder-wirkung-ziel-karte.json` | UI `testTapTargetCardOpensThatCard` |
| Erledigt je Inhalt | – | `ReminderDoneTests/testOtherMeditationDoesNotCancelItemReminder`, `testSessionWithSameItemIdCancelsToday`, `testCardEntryTodayCancelsCardReminder`; UI AC-12 |
| `revision`/`itemId` der Erinnerung | – | `ClaudeReminderApplyTests/testItemUpdateTimeChangesPlannedRequest`, `testWithdrawRemovesPlannedRequest` |

Die vier Ziel-Tests unterscheiden sich nur im Ziel und rahmen jeweils nur die Zeile ihres Inhalts (die Zeilen der anderen drei Inhalte sind nicht gerahmt).

## Acceptance Criteria

AC-1 bis AC-15 wie im Issue #178 (Nummer und Inhalt); Tests je AC siehe Test Plan.

- [ ] **AC-1 (Lieferprobe, K1/K3):** Mit `uitest-claude-apply` (Beispieldatei aus `valid/` mit „Zazen 25“ und Erinnerung) und `uitest-reminder-tap` öffnet der simulierte Tipp ohne weiteres Zutun genau „Zazen 25“, bereit zum Start.
- [ ] **AC-2 (Raster, K3/K4):** Dieselbe App-Fassung: Erinnerung an „Kraft zu Hause“ und an die Karte „Schlaf-Check“ öffnen je genau ihren Inhalt (Programm bzw. „Heute“ mit Karte).
- [ ] **AC-3 (Wenn-dann-Anker):** Die geplante Mitteilung trägt genau „Nach dem Zähneputzen eine Minute atmen“, zur gelieferten Uhrzeit an den gelieferten Wochentagen.
- [ ] **AC-4 (erledigt entfällt):** Erinnerung an „Zazen 25“ für 20:00: vor 20:00 abgeschlossen → erscheint an dem Tag nicht; nicht abgeschlossen → erscheint.
- [ ] **AC-5 (Dienst, K1):** `reminder_create` nimmt Zazen-25-Ziel und Karte „Schlaf-Check“ an; Ziel ohne Inhalt oder siebte Erinnerung → `isError`, Feldpfad und Ausweg im Text, nichts gespeichert.
- [ ] **AC-6 (Bestand, K6):** `meditation`, `noalc`, `workout`, `breath` öffnen dasselbe wie vorher; höchstens sechs; `ClaudeReminderApplyTests` und `ReminderTapUITests` grün.
- [ ] **AC-7 (K7, Wortlaut):** Erinnerungsliste ohne Auswahlliste und ohne Anlegen oder Zielwahl; entsteht ein neuer sichtbarer Text, steht sein Wortlaut nach PO-Freigabe als Issue-Kommentar und der Test prüft ihn (laut Entwurf entsteht keiner).
- [ ] **AC-8 (Löschen, K2):** Zazen-Erinnerung über den Weg aus S3 gelöscht: aus der Liste weg, keine Mitteilung geplant, „Zazen 25“ bleibt.
- [ ] **AC-9 (Abschluss):** Unit-Suite und UI-Tests grün, `Executed N tests` mit N >= 1; höchstens 250 Zeilen App-Code.
- [ ] **AC-10 (Wirkung je Angabe, D3):** Uhrzeit, Wochentage, Text und Ziel je Inhaltsart (Meditation, Atemübung, Workout-Programm, Karte) haben je einen Wirkungstest über zwei Lieferungen, die sich nur in der Angabe unterscheiden.
- [ ] **AC-11 (Kette, D2):** Je Beispieldatei ein Paar `input`/`delivery`; Dienst-Test erzeugt `delivery` aus `input`; UI-Tests speisen genau dieses `delivery` ein.
- [ ] **AC-12 (echter Weg, D4):** Eine per `uitest-seed-session` (mit `UITEST_SEED_ITEM`) gespeicherte oder durchgespielte Sitzung von „Zazen 25“ führt zu keiner geplanten Mitteilung für den Tag; die geplanten Mitteilungen überstehen einen Neustart.
- [ ] **AC-13 (ältere App, D5):** Eine App mit älterer Fassung bekommt keine Erinnerung mit den neuen Zielen.
- [ ] **AC-14 (Ändern und Zurücknehmen, D8):** `item_update` der Uhrzeit ändert die geplante Mitteilung; `item_withdraw` entfernt sie; gelöschter Zielinhalt → nichts mehr geplant.
- [ ] **AC-15 (Grenze der Prüfung):** Belegt wird die geplante Mitteilung (Zeitpunkt, Text, Ziel) und der simulierte Tipp; die Grenze steht im Abschlusskommentar.

## Prüfgrenze (AC-15)

- **Nicht prüfbar im Simulator ohne Wartezeit:** das Erscheinen der Mitteilung selbst zur Uhrzeit und ihre Banner-Darstellung. Belegt wird die geplante Mitteilung (Zeitpunkt, Text, Ziel) über die reine Planungsfunktion und die DEBUG-Diagnose `reminder.diag.pending`, und der simulierte Tipp über `uitest-reminder-tap` (wie `userInfo["target"]`).
- **Nicht geprüft:** Verhalten auf Hennings Geräten (nichts dort ohne sein Wort). Der Walk-Test läuft im Simulator (iPhone 17 Pro, iOS 27.2) als Nutzer: Zazen 25 und Schlaf-Check liefern, Liste ansehen, Tipp auf Erinnerung, Sitzung anlegen, geplante Anfrage entfällt, App neu starten, Anfrage bleibt entfernt; Screenshots Hell und Dunkel.
- **Zeitabhängige Fälle** (Wochentag, Mitternacht, 20:00) laufen über eine eingespeiste Uhr (`now`) in Unit-Tests, im UI-Test über eine Uhrzeit nahe der aktuellen Zeit.
- Diese Grenze wird im Abschlusskommentar des Issues genannt.

## Nicht-Ziele

- Keine neuen Anlege- oder Bearbeiten-Oberflächen; keine Zielwahl in der App (K7, „Claude konfiguriert, die App spielt ab“).
- Kein Kennzeichen „von Claude“ (PO 2026-11-30).
- Kein Vorschlag von Knäuel oder Perle als Ziel (PO 2026-10-26).
- Keine neue Berechtigung, kein `TrackerSchemaVn`, keine Änderung an Tracker-Schema oder Kalender.
- Kein neuer Rhythmus (S9), keine Änderung am Sperrbildschirm (S11).

## Seiteneffekte

- Keine neuen Berechtigungen (Info.plist unverändert), keine AppStorage-Änderung, keine Audio-Dateien, keine Datenbankänderung. `smartReminders` (UserDefaults) bleibt dekodierbar; neue Felder nur optional.
- Neue DEBUG-Startargumente und -Variablen: `uitest-notifications-diag`, `UITEST_SEED_ITEM` (zu `uitest-seed-session`); `CLAUDE.md` unter „Startargumente für UI-Tests“ ergänzen.
- Dienst: Fassung `/2` für Erinnerungen mit `itemId`; ältere Apps bekommen sie nicht (Wartezustand).
- Vorhandene Erinnerungen von Henning aus der früheren Auswahlliste bleiben mit ihrem Ziel bestehen und sind weiter bearbeitbar und löschbar.

## Risiken

- **Neustart-Festigkeit:** wiederholende Trigger plus „nur heute entfällt“; zweiter Schutz durch Abgleich beim Planen (AC-12).
- **Falsches Entfallen:** nur kennungsgenau; Ziele ohne Kennung behalten Typ-Abgleich (bewusst, Entscheidung 5).
- **Seed schreibt anderen Weg als die App (Lehre #136):** Seed nutzt denselben Tagebuch-Schreibweg wie `AtemView`; die zweite Variante in AC-12 spielt eine echte Sitzung durch; trägt das im Simulator nicht, wird es offen gemeldet.
- **Versions-Gating `/1` gegen `/2`:** durch Dienst-Test abgesichert (AC-13).
- **Hauptschalter** `smartRemindersEnabled` aus: Claude-Erinnerungen werden nicht geplant; Annahme der Lieferung unverändert.
- **Limit 6** inklusive Bestand (`reminderLimitResult`), unverändert.
- **Dateizahl 8 App-Dateien** über der Richtzahl; Zeilen ca. 200 von 250. Überschreitet die Messung 250, wird das Karten-Routing als Runde 2 abgetrennt (Entscheidung 12).
- **Parallele Arbeit:** S11 #202 (PR #231) berührt Sperrbildschirm, nicht Erinnerungen; Hauptstand vor Auslieferung einarbeiten.
- **Auswahlliste entfernen:** verwaiste Lokalisierungsschlüssel bleiben stehen; Tests suchen Kennungen, nie Text.

## Offene Punkte

- Keine Entscheidung an den PO nötig: alle Punkte sind Tech-Lead-Entscheidungen (Variante A laut Analyse); der Entwurf kennt keine neuen Texte.

## Definition of Done

- [ ] AC-1 bis AC-15 erfüllt, alle neuen Unit-, UI-, Server- und Validator-Tests grün (`Executed N tests`, N >= 1)
- [ ] Bestandstests aus AC-6 grün, wegfallende Tests in `ReminderListUITests` benannt
- [ ] iOS-, Watch- und Widget-Build ohne Fehler
- [ ] App-Code höchstens 250 Zeilen, keine Funktion über 50 Zeilen, `TrackerSchema.swift` und `Localizable.xcstrings` ohne Diff
- [ ] Vertrag (`lieferformat.md`, `felder.json`) und Beispiele im selben Änderungssatz, `Scripts/test-vertrag.sh` grün
- [ ] Ablauf im Simulator durchgespielt (Walk-Test), Screenshots Hell und Dunkel
- [ ] `Meditationstimer iOS/CLAUDE.md` (Abschnitt Erinnerung) und `CLAUDE.md` (Startargumente `UITEST_SEED_ITEM`, `uitest-notifications-diag`) ergänzt
- [ ] Abschlusskommentar im Issue mit D1 bis D14, Tabelle Angabe → Wirkungstest und Prüfgrenze

## Changelog

- 2026-12-06: Initial spec created (Issue #178, Epic #160, S10/11, Variante A)
- 2026-12-06: ACs auf den Wortlaut und die Nummern des Issues umgestellt (AC-1 bis AC-15); Seed um `UITEST_SEED_ITEM` und Diagnose `uitest-notifications-diag` ergänzt; Schätzung auf ca. 200 Zeilen
- 2026-12-06: Validator-Befunde behoben: AC-7 mit der bedingten Wortlaut-Regel des Issues, AC-15 mit benannten Tests der geplanten Mitteilung
- 2026-12-07: Umsetzung: Karte als eigener Zielfall `ReminderTarget.card` (Variante B für die Karte, Begründung in der Tabelle); gelöschter Zielinhalt wird übersprungen statt entfernt; kein Scrollen zur Karte; `SmartReminder.swift` und `ContentView.swift` zusätzlich berührt (4 Zeilen). Gemessen 210 Zeilen App-Code.
