---
entity_id: feature-170-tageskarte-frage
type: feature
created: 2026-12-05
updated: 2026-12-05
status: draft
workflow: feat-170-tageskarte-frage
issue: 170
epic: 160
parent: claude-challenge
---

# Tageskarte: Frage mit Notiz (#170, Epic #160 G10)

## Approval

- [ ] Approved

Freigabe dieser Spec durch den PO.

## Purpose

Die Karte „Heute“ einer Challenge kann an einem Tag statt eines Impulses eine Frage stellen („Was hat dich heute ruhig gemacht?“). Die Antwort schreibt Henning als Notiz direkt auf die Karte; sie landet wie heute im Kalender, und dort steht die Frage über der Antwort, damit die Notiz auch Wochen später verständlich bleibt.

Was Henning merkt: An Frage-Tagen steht in der Kopfzeile „Frage · Tag 4 von 14“, die Frage groß auf der Karte, darunter ein Notizfeld und der Knopf „Abschließen“. Impuls-Tage sehen aus wie bisher.

## Source

- Analyse und PO-Entscheidung 2026-12-05 (K2 + R1, bindend): `DOCS/context/feat-170-tageskarte-frage.md`
- Entwurf: `DOCS/artifacts/feat-170-tageskarte-frage/index.html` (Variante K2 rechts oben, R1 im Abschnitt „Rückblick im Kalender“); Issue-Kommentar „Entwurf freigegeben“ (#170)
- Modell: `DOCS/adr/0001-inhaltsmodell-grundformen.md` (Tageskarte: Impuls, Frage mit Notiz, Aufgabe, Ziel; Notiz über `TrackerLog.note`, kein Schema V3)
- Vertrag: `openspec/specs/integrations/claude-challenge.md`
- Vorgänger: `DOCS/specs/features/feature-63-3-challenge-fortschritt.md` (Notiz schreiben, `ChallengeEntryWriter`)

## PO-Entscheidungen (2026-12-05, verbindlich)

1. **K2:** Notizfeld direkt auf der Karte, Knopf „Abschließen“, kein Blatt. Verworfen: K1 (Knopf „Antworten“ öffnet das Blatt).
2. **R1:** Im Kalender-Tagesblatt steht an Frage-Tagen die Frage über der Antwort. Verworfen: R2 (Antwort ohne Frage).
3. **Lieferung (Variante a):** je Tag optionales Feld `kind`. Verworfen: (b) Impuls mit `question` als Frage-Karte (Bedeutung bricht bei Altdaten), (c) Stufen-Inhalt `type: "questions"` (kein Mischen je Stufe).

## Architektur-Entscheidung (ADR)

**ADR-Nr.:** keine neue; stützt sich auf ADR 0001.

**Entscheidung:** `ClaudeChallenge.Impulse` bekommt `kind` (`impulse` | `question`). Es gibt keine neue Tabelle, kein neues Schema und keinen neuen Speicherweg für Notizen. Die Frage wird im Kalender nicht gespeichert, sondern je Tag aus dem gespeicherten Challenge-Rahmen nachgeschlagen (Rahmen liegt in UserDefaults `claudeChallenges`).

**Alternative:** Frage zusätzlich in `TrackerLog` ablegen (wäre auch nach Zurücknehmen der Challenge sichtbar), verworfen: braucht `TrackerSchemaV3` plus Migrationsstufe (CLAUDE.md, Tracker-Datenbank), sprengt das Limit. Folge der gewählten Lösung: wird eine Challenge zurückgenommen und ihr Rahmen gelöscht, steht im Tagesblatt nur noch die Antwort.

## Scope

In Scope (nur App-Code):

- Internes Modell und Leser: `Impulse.kind`, Leser `readChallenge` nimmt `kind` an, damit `uitest-claude-apply` Frage-Tage einspeisen kann.
- Karte „Heute“: Kopfzeile „Frage · Tag N von M“ an Frage-Tagen, Fragetext als Haupttext, Notizfeld auf der Karte, Speichern aus der Karte.
- Kalender-Tagesblatt: Frage über der Antwort an Frage-Tagen.
- Lokalisierung DE/EN.

Nicht enthalten:

- **Vertrag** (`Contracts/schema/delivery-v1.schema.json`, `Contracts/validator/src/challenge.ts`, Fixtures valid/invalid) und **Dienst** (`server/src`, `challenge_create`, Bauplan/`forms`): gehören zu **G23 #183** (Cloud). Bis dahin liefert der Dienst kein `kind`; die App ist über `uitest-claude-apply` testbar.
- Volle Annahme der erweiterten Lieferungen (Stufen mit Aufgabe/Ziel, mehrere Stufen): **G25 #185**.
- Aufgabe (G11 #171) und Ziel (G12 #172) als Tagesart; `kind` ist dafür bewusst erweiterbar (weitere Werte später).
- Änderung am Blatt `ChallengeCompleteSheet` (bleibt unverändert, siehe Festlegung 9).
- Rückblick-Liste aller Notizen; der Kalender-Rückblick besteht schon (`CalendarView` → `TrackerDayEntries.group` → `DayDetailSheet.HabitRow`).
- Schema-Änderung, neues `TrackerSchemaVn`, neue Berechtigungen, neue AppStorage-Schlüssel.

## Dependencies

| Abhängigkeit | Art | Stand |
|---|---|---|
| #63-2 Challenge-Annahme, #63-3 Fortschritt, #155 Karte „Heute“ | Voraussetzung | erledigt |
| ADR 0001 Inhaltsmodell | Modell | gültig |
| G23 #183 (Vertrag + Dienst), G25 #185 (volle Annahme) | Nachgelagert, liefern `kind` real | offen |
| G11 #171, G12 #172 | bauen auf `kind` auf | offen, nachgelagert |

## Affected Files

App-Code, erwartet **≈ 150–190 Zeilen** (Grenze ±250; Tests zählen nicht). Fünf Dateien, keine neu:

- `Meditationstimer iOS/Models/ClaudeDelivery.swift` (MODIFY, ca. +35): `Impulse.Kind` (`impulse`, `question`, Rohwert String); `Impulse` bekommt `let kind: Kind`, expliziten `init(text:moment:question:kind: = .impulse)` (bestehende Aufrufer bleiben gültig) und `init(from:)` mit Rückfall auf `.impulse` bei fehlendem oder unbekanntem Wert; Leser `readChallenge`: Schlüsselmenge um `kind` erweitern, Rohwert prüfen, Kombinationsprüfung, Längenprüfung.
- `Meditationstimer iOS/Tracker/ChallengeTodayCard.swift` (MODIFY, ca. +70): `ChallengeTodayItem.startDate` (für das Schreiben); Kopfzeile, Fragetext, Notizfeld, Speichern über `ChallengeEntryWriter` mit `@Environment(\.modelContext)`, lokaler Rückmeldung (`sensoryFeedback`), Fehlerfall.
- `Services/TrackerDayEntries.swift` (MODIFY, ca. +20): `Row` bekommt `challengeItemId: String?` (aus `Tracker.challengeItemId`); reine Funktion `question(challengeItemId:day:frames:calendar:) -> String?`.
- `Meditationstimer iOS/Views/DayDetailSheet.swift` (MODIFY, ca. +30): lädt die Rahmen (`ClaudeStore.loadChallenges(from: .standard)`) beim Erscheinen, reicht die Frage an `HabitRow`, `HabitRow` zeigt sie über der Notiz.
- `Meditationstimer iOS/Localizable.xcstrings` (MODIFY, ca. +10 Zeilen JSON).

Tests (zählen nicht zur Grenze):

- `LeanHealthTimerTests/ClaudeChallengeAnnahmeTests.swift` (MODIFY): Leser.
- `LeanHealthTimerTests/ClaudeDeliveryDecodingTests.swift` (MODIFY): Dekodieren Altdaten und Rückfall.
- `LeanHealthTimerTests/TrackerDayEntriesTests.swift` (MODIFY oder CREATE, vorhandene Datei zuerst suchen): Nachschlagen der Frage.
- `LeanHealthTimerUITests/ChallengeHeuteKarteUITests.swift` (MODIFY): Karte, Tagesblatt.

Unverändert: `ChallengeCompleteSheet.swift`, `TrackerTab.swift`, `CalendarView.swift`, `ChallengeProgress.swift` (Schreiber und Normalisierung bleiben), `TrackerSchema.swift`.

## Festlegungen (Tech Lead)

Verbindlich ist das beschriebene Verhalten; Namen dürfen bei der Umsetzung nur mit Begründung im RED-Bericht abweichen.

1. **Lieferformat je Tag:** `{"text": "…", "moment": "day|evening", "kind": "impulse|question", "question": "…"}`; `kind` optional, fehlt = `impulse`. Der Fragetext steht in `text` (1…300 Zeichen). Bei `kind: question` ist `question` unzulässig.
2. **Leser (Lieferung lesen):** unbekannter `kind`-Rohwert, `kind` kein Text, `question` bei `kind: question`, Fragetext leer oder länger als 300 → Lieferung abgelehnt (`APP_CANNOT_READ`, deutscher Grund). `moment` bleibt Pflicht auch an Frage-Tagen. Die bestehende Prüfung „genau ein Impuls je Tag“ gilt unverändert (ein Eintrag je Tag, ob Impuls oder Frage).
3. **Dekodieren (gespeicherter Rahmen):** fehlender oder unbekannter `kind` → `.impulse`. Alt-Daten ohne `kind` bleiben gültig und verhalten sich unverändert; es gibt keine Migration. Kodiert wird `kind` immer.
4. **Karte, Frage-Tag, offen:** Reihenfolge von oben: Kopfzeile (Symbol, Titel, rechts „Frage · Tag N von M“), Punktereihe, Momentzeile („☀︎ Tagsüber“ / „☾ Abends“), Fragetext, Notizfeld, Knopf „Abschließen“. Impuls-Tage: Kopfzeile „Tag N von M“ und alles andere unverändert.
5. **Notizfeld:** Platzhalter „Notiz …“ (EN „Note …“), freiwillig, einzeilig wie das bestehende Feld. Der Knopf ist auch bei leerem Feld aktiv (Notiz bleibt freiwillig).
6. **Speichern:** „Abschließen“ ruft `ChallengeEntryWriter.complete(itemId:title:symbol:startDate:days:day:note:today:calendar:)` mit der Notiz des Felds; Normalisierung (`normalizedNote`: trimmen, einzeilig, ≤ 300) erfolgt dort wie heute, leere Notiz wird `nil`. Es gibt keine eigene Speicherlogik und keinen eigenen Zähler.
7. **Fehlerfall:** liefert `complete` `false`, bleibt der Text im Feld, die Karte bleibt offen, kein „Erledigt“.
8. **Nach dem Speichern:** Die Karte zeigt wie heute „Erledigt“ und die Antwort in Anführungszeichen (`„…“`); der Fragetext bleibt sichtbar, Feld und „Abschließen“ verschwinden. Leere Notiz: nur „Erledigt“.
9. **Erledigt antippen:** unverändert öffnet es das bestehende Blatt zum Ändern der Notiz; das Blatt zeigt an Frage-Tagen keine Überschrift (Fragetext steht in `text`, nicht in `question`). Bekannte Einschränkung dieser Runde; die Frage bleibt auf der Karte darüber sichtbar.
10. **Tagesblatt (R1):** Zeile eines Challenge-Trackers an einem Frage-Tag, von oben: Name mit Symbol, „✓“, die Frage, darunter die Antwort in Anführungszeichen (`„…“`). Fehlt die Antwort (Notiz leer), steht nur Name, „✓“ und die Frage. Impuls-Tage und alle übrigen Tracker unverändert (Antwort ohne Anführungszeichen wie bisher).
11. **Nachschlagen:** `question(...)` ermittelt den Rahmen über `challengeItemId`, den Tagesindex aus Startdatum (`ChallengeProgress.startDay(from:calendar:)`) und dem Kalendertag der Zeile (`day`) und liefert `impulses[index].text`, wenn dessen `kind` `.question` ist, sonst `nil`. Außerhalb von `0..<impulses.count` oder ohne Rahmen: `nil` (keine Frage, nur Antwort). Keine Schemaänderung, kein `TrackerSchemaVn`.
12. **Kein Eingriff in Bestehendes:** Schreibweg und Tag-Zuordnung (Mittagszeitstempel, `cutoffHour` nicht doppelt) bleiben unverändert (Memory: cutoffHour-Doppelverschiebung). Haptik `.success` beim Abschließen aus der Karte bleibt erhalten.

## Expected Behavior

- Input: Lieferung mit Challenge, deren Tag N `kind: question` trägt (Einspeisung in der App über `uitest-claude-apply`, real später über G23/G25); Notiz im Feld auf der Karte; Tippen auf „Abschließen“.
- Output: Karte an diesem Tag wie in Festlegung 4; nach dem Abschluss „Erledigt“ und `„<Notiz>“`; im Kalender am selben Tag im Tagesblatt Frage über Antwort.
- Side effects: ein `TrackerLog` je Tag mit `note` (wie heute); keine neuen Speicherorte; keine neuen Permissions; keine AppStorage-Schlüssel; keine Audio-Dateien. Ältere App-Versionen lehnen Lieferungen mit `kind` ab (sicher, nichts wird falsch angezeigt).

### Neue sichtbare Texte (wörtlich, DE / EN)

- Kopfzeile an Frage-Tagen: „Frage · Tag 4 von 14“ / „Question · Day 4 of 14“ (allgemein „Frage · Tag %lld von %lld“ / „Question · Day %lld of %lld“). Impuls-Tage: „Tag 4 von 14“ / „Day 4 of 14“ (bestehend).
- Notizfeld-Platzhalter: „Notiz …“ / „Note …“.
- Knopf „Abschließen“ / „Complete“ und „Erledigt“ / „Done“ (bestehende Schlüssel).
- Tagesblatt: Fragetext wie geliefert (keine eigene Übersetzung).

## Kennungen (Accessibility Identifier)

Bestehende weiterverwenden: `challengeCard_<itemId>`, `challengeDayLabel` (Label „Frage · Tag 4 von 14“ bzw. „Tag 4 von 14“), `challengeMoment`, `challengeCompleteButton`, `challengeDoneState`, `challengeDoneNote`, `challengeDots`, `dayDetail.habitRow.<uuid>`, `dayDetail.habitValue.<uuid>` (Wert „✓“).

Neu:

- `challengeQuestionText`: Fragetext auf der Karte (nur an Frage-Tagen; Impuls-Tage behalten `challengeImpulseText`, an Frage-Tagen gibt es `challengeImpulseText` nicht).
- `challengeInlineNote`: Notizfeld auf der Karte (nur Frage-Tag, offen).
- `dayDetail.habitQuestion.<uuid>`: Frage im Tagesblatt (nur Frage-Tage).
- `dayDetail.habitNote.<uuid>`: Notiz im Tagesblatt (neu vergeben, damit „Antwort in Anführungszeichen“ prüfbar ist).

## Acceptance Criteria

„Unit“ = `LeanHealthTimerTests`, „UI“ = `LeanHealthTimerUITests/ChallengeHeuteKarteUITests.swift`. Aufruf immer als `Klasse/Methode`; Nachweis nur mit `Executed N tests`, N ≥ 1.

- **AC-1 (Unit): Leser, kind.** Given eine Challenge-Lieferung, When `kind` fehlt, Then `Impulse.kind == .impulse`. Given `kind: "impulse"`, Then `.impulse`. Given `kind: "question"` mit `text` „Was hat dich heute ruhig gemacht?“ und ohne `question`, Then `.question`, `text` unverändert. Tests in `ClaudeChallengeAnnahmeTests`: `testKindMissingReadsAsImpulse`, `testKindImpulseReadsAsImpulse`, `testKindQuestionReadsAsQuestion`.
- **AC-2 (Unit): Leser lehnt ab.** Given `kind: "task"` (unbekannt), And `kind: 5` (kein Text), And `kind: "question"` mit gesetztem `question`, And Fragetext leer, And Fragetext mit 301 Zeichen, Then wirft `ClaudeDelivery.read` `APP_CANNOT_READ` und es entsteht keine Challenge. Given Fragetext mit genau 300 Zeichen, Then angenommen. Tests: `testUnknownKindRejected`, `testKindNotAStringRejected`, `testQuestionKindWithQuestionFieldRejected`, `testQuestionTextEmptyRejected`, `testQuestionTextOver300Rejected`, `testQuestionText300Accepted`.
- **AC-3 (Unit): Dekodieren Altdaten.** Given gespeicherter Rahmen als JSON ohne `kind` (Bestand von vor #170), When dekodiert, Then `kind == .impulse`, alle übrigen Felder unverändert; Given gespeicherter Rahmen mit `kind: "zukunft"`, Then `.impulse` (Rückfall, kein Fehler); Given `kind: "question"`, Then `.question`; Roundtrip kodieren/dekodieren erhält `.question`. Tests in `ClaudeDeliveryDecodingTests`: `testStoredImpulseWithoutKindDecodesAsImpulse`, `testStoredImpulseUnknownKindFallsBackToImpulse`, `testStoredQuestionKindRoundtrip`. Zusätzlich: ein Bestand `claudeChallenges` aus UserDefaults wird weiter geladen (`ClaudeStoreTests`, bestehender Test bleibt grün).
- **AC-4 (Unit): Nachschlagen der Frage.** Given Rahmen mit Start heute − 3 Tage, 14 Tage, Tag 4 (Index 3) mit `kind: question`, When `TrackerDayEntries.question(challengeItemId:day:frames:calendar:)` mit `day` = heute, Then liefert den Fragetext des Index 3. Given `day` = Tag 2 (Impuls), Then `nil`. Given unbekannte `challengeItemId` oder `nil`, Then `nil`. Given `day` vor dem Start oder nach dem letzten Tag, Then `nil`. Given Start über Monatsgrenze, Then richtiger Index. Tests in `TrackerDayEntriesTests`: `testQuestionLookupReturnsTextOnQuestionDay`, `testQuestionLookupNilOnImpulseDay`, `testQuestionLookupNilWithoutFrame`, `testQuestionLookupNilOutsideRange`, `testQuestionLookupAcrossMonthBoundary`. Zusätzlich: `testRowCarriesChallengeItemId` (Zeile eines Challenge-Trackers trägt `challengeItemId`, normale Tracker `nil`).
- **AC-5 (UI): Kopfzeile und Fragetext.** Given Challenge, Tag 1 mit `kind: question` („Was hat dich heute ruhig gemacht?“), When Tracker-Reiter offen, Then hat `challengeDayLabel` das Label „Frage · Tag 1 von 7“, `challengeQuestionText` enthält die Frage, `challengeImpulseText` existiert nicht, `challengeInlineNote` und `challengeCompleteButton` (Label „Abschließen“) existieren in der Karte; Reihenfolge (Frames): Momentzeile über Frage über Notizfeld über Knopf. Test: `testQuestionDayShowsHeaderQuestionNoteField`.
- **AC-6 (UI): Antworten und Abschließen.** Given Frage-Tag, When Notiz „Der Spaziergang ohne Kopfhörer.“ ins `challengeInlineNote` getippt und `challengeCompleteButton` angetippt wird, Then (ohne dass ein Blatt erscheint, `challengeSheetTitle` existiert nie) zeigt die Karte `challengeDoneState` mit „Erledigt“, `challengeDoneNote` enthält die Notiz in „…“, `challengeQuestionText` bleibt sichtbar, `challengeInlineNote` und `challengeCompleteButton` sind weg. Test: `testQuestionDayCompleteWithNoteShowsDoneAndNoteWithoutSheet`.
- **AC-7 (UI): Leere Notiz.** Given Frage-Tag, When ohne Text „Abschließen“, Then „Erledigt“ ohne `challengeDoneNote`. Test: `testQuestionDayCompleteWithEmptyNoteShowsDoneOnly`.
- **AC-8 (Unit): Fehlerfall behält Text.** Given Karte an einem Frage-Tag und ein Schreiber, dessen `save` wirft, When abgeschlossen wird, Then liefert der Schreibweg `false` und die Karten-Logik behält den Text (geprüft als Unit-Test der Entscheidungsfunktion: Karte leert das Feld nur bei `true`; ist diese Logik nicht ohne View testbar, wird sie als kleine reine Funktion `submitInlineNote(...) -> (clearField: Bool, done: Bool)` neben `ChallengeTodayState` ausgelagert, Zeilen in Budget). Test: `testInlineNoteKeptWhenWriteFails` (nutzt `ChallengeEntryWriter(save:)`, vgl. `ChallengeProgressWriteTests`).
- **AC-9 (UI): Impuls-Tag unverändert.** Given Challenge ohne `kind` (und Challenge mit `kind: "impulse"`), When Tracker-Reiter offen, Then `challengeDayLabel` „Tag 1 von 7“ (ohne „Frage ·“), `challengeImpulseText` vorhanden, `challengeQuestionText` und `challengeInlineNote` nicht vorhanden; „Abschließen“ öffnet weiter das Blatt (`challengeSheetTitle`). Bestehende Tests bleiben unverändert grün: `testCardShowsDayImpulseAndMoment`, `testCompleteWithNoteShowsDoneAndNote`, `testSheetShowsQuestionAsHeading`, `testSheetWithoutQuestionHasNoHeading`, `testCompleteWithEmptyNoteWorks`, `testTapDoneChangesNote`, `testCancelSheetWritesNothing`. Neuer Test: `testImpulseDayKeepsHeaderAndSheetFlow`.
- **AC-10 (UI): Mischtage.** Given 7-Tage-Challenge, Tag 1 Impuls, Tag 2 Frage (Start gestern), When heute (Tag 2) geöffnet, Then Frage-Karte wie AC-5. Test: `testQuestionOnlyOnMarkedDayInMixedChallenge`. (Ein Folgetag ohne Zeitreise ist nicht prüfbar; Tag 1 und 2 über Startdatum gestern/heute getrennt in den Tests AC-5/AC-9 abgedeckt.)
- **AC-11 (UI): Tagesblatt zeigt Frage über Antwort.** Given Frage-Tag heute abgeschlossen mit Notiz, When im Kalender-Tab der heutige Tag geöffnet wird, Then enthält `dayDetail.habitRow.<uuid>` des Challenge-Trackers `dayDetail.habitValue` „✓“, `dayDetail.habitQuestion` mit der Frage und `dayDetail.habitNote` mit `„Notiz“`; Lage: Oberkante der Frage < Oberkante der Antwort, Unterkante von „✓“ ≤ Oberkante der Frage. Given Impuls-Tag mit Notiz, Then keine `dayDetail.habitQuestion` und die Notiz ohne Anführungszeichen (unverändert). Tests: `testDayDetailShowsQuestionAboveAnswerOnQuestionDay`, `testDayDetailImpulseDayUnchanged`. Der Kalender-Tab wird per Position angesprochen (Tab-Knöpfe haben keine Kennung, Memory „UI-Test: Tab-Zugriff“); die Tageszelle über die vorhandene Kennung `yyyy-MM-dd` (`dayIdentifier`).
- **AC-12 (Unit): Tagesblatt-Anzeige ohne Rahmen.** Given Frage-Tag, dessen Rahmen nicht mehr gespeichert ist, Then liefert das Nachschlagen `nil` und das Tagesblatt zeigt nur „✓“ und die Antwort (wie vor #170). Test: `testQuestionLookupNilWithoutFrame` (AC-4) deckt die Funktion ab; kein eigener UI-Test.
- **AC-13 (Build, Budget): Reinheit, Build, Budget.** iOS, Watch und Widget bauen; App-Code-Diff höchstens 250 Zeilen (erwartet 150–190), höchstens 5 App-Dateien, keine Funktion über 50 Zeilen; `ChallengeCompleteSheet.swift`, `TrackerTab.swift`, `CalendarView.swift`, `ChallengeProgress.swift`, `TrackerSchema.swift` unverändert (Diff leer); `TrackerSchemaMigrationTests` und `ClaudeStoreTests` grün; DE/EN-Texte in `Localizable.xcstrings` mit `"extractionState": "manual"` und `"state": "translated"`; Protokoll `Executed N tests` mit N ≥ 1.

## Randfälle

- **Frage-Tag, bereits erledigt beim Öffnen der App:** Karte zeigt direkt „Erledigt“, Frage und Notiz, kein Feld.
- **Notiz länger als 300 Zeichen oder mit Zeilenumbruch:** wird wie heute im Schreiber normalisiert (gekürzt, einzeilig).
- **Karte neu aufgebaut (Tab-Wechsel, Hintergrund) vor dem Abschließen:** das getippte Feld darf verloren gehen (Entwurf wird nicht gespeichert); kein Eintrag entsteht ohne Tippen auf „Abschließen“.
- **Lieferung wird später aktualisiert (neue Revision):** der Rahmen wird wie bisher ersetzt; das Tagesblatt zeigt dann den Fragetext der aktuellen Revision. Bereits gespeicherte Notizen bleiben unberührt.
- **Challenge zurückgenommen, Rahmen weg:** siehe Architektur-Entscheidung; Tagesblatt zeigt nur die Antwort.
- **Dunkel/Hell, Bewegung reduzieren, Englisch:** keine Besonderheit; Fragetext ist, was Claude liefert, und wird nicht übersetzt.
- **Tastatur über der Karte:** Die Liste bleibt scrollbar; das Feld nutzt den Standardfokus. Bei Problemen mit dem Verdecken von „Abschließen“ durch die Tastatur: `scrollDismissesKeyboard(.interactively)` an der Karten-Liste bleibt in `TrackerTab` unverändert; die Prüfung erfolgt im Walk-Test.
- **Ältere App-Version:** lehnt die Lieferung mit `kind` ab (Leser prüft Schlüssel streng), nichts wird falsch angezeigt.

## Test Plan

- [ ] Unit (`ClaudeChallengeAnnahmeTests`): AC-1, AC-2. Pflichttests, die Nutzen beweisen: unbekannter `kind` und `question` + `kind: question` werden abgelehnt, 300/301 Zeichen als Grenze.
- [ ] Unit (`ClaudeDeliveryDecodingTests`, `ClaudeStoreTests`): AC-3, Alt-Daten bleiben gültig (Fixture als JSON-Literal ohne `kind`).
- [ ] Unit (`TrackerDayEntriesTests`): AC-4, AC-12.
- [ ] Unit (`ChallengeProgressWriteTests` oder neue kleine Testdatei, Fehlerfall-Schreiber): AC-8.
- [ ] UI (`ChallengeHeuteKarteUITests`, erweitert): AC-5, AC-6, AC-7, AC-9, AC-10, AC-11. Der Helfer `deliveryJSON` bekommt einen Parameter `kinds: [Int: String]` (Tagesnummer → `kind`) und für Frage-Tage `text` = Fragetext; Aufruf als `./Scripts/run-uitests.sh ChallengeHeuteKarteUITests/<Methode>`. Health-Fenster über `HealthSheetHelper` (`app.dismissHealthSheetIfAny()`), keine eigenen Taps.
- [ ] Bestand grün: komplette Klasse `ChallengeHeuteKarteUITests`, `ChallengeTodayStateTests`, `ChallengeProgressTests`, `ChallengeProgressWriteTests`, `ClaudeApplyTests`, `TrackerSchemaMigrationTests`, bestehende Kalender-/Tagesblatt-Tests (`dayDetail.*`).
- [ ] RED-Beleg: neue Tests scheitern zuerst (Typ `Impulse.Kind`, Funktion `question(...)` und Kennungen fehlen).
- [ ] Walk-Test als Nutzer im Simulator vor Übergabe (iPhone 17 Pro, iOS 27.2, kein Gerät von Henning): Frage-Challenge einspeisen, Karte ansehen, Notiz tippen (Tastatur öffnet, „Abschließen“ erreichbar), abschließen, im Kalender das Tagesblatt öffnen, Screenshots Hell und Dunkel (Video-Verfahren laut Memory „Simulator-Bilder per Video“).

## Definition of Done

- [ ] AC-1 bis AC-13 erfüllt, alle neuen Unit- und UI-Tests grün (`Executed N tests`, N ≥ 1)
- [ ] Bestehende Unit- und UI-Tests der Challenge-Karte und des Tagesblatts grün
- [ ] iOS-, Watch- und Widget-Build ohne Fehler
- [ ] App-Code ≤ 250 Zeilen, höchstens 5 App-Dateien, keine Funktion > 50 Zeilen
- [ ] DE/EN-Texte in `Localizable.xcstrings` übersetzt (keine Großbuchstaben-Schlüssel im Debug)
- [ ] Walk-Test im Simulator mit Screenshots Hell/Dunkel
- [ ] `openspec/specs/integrations/claude-challenge.md` (Abschnitt Tag-Art `kind`, App-Seite) und `Meditationstimer iOS/CLAUDE.md` (kurzer Satz: Frage-Tag über `Impulse.kind`) ergänzt; Hinweis auf G23 #183 und G25 #185 für Vertrag und Dienst

## Lokalisierung

Datei `Meditationstimer iOS/Localizable.xcstrings`, Schlüssel wie im Code, DE und EN mit `"extractionState": "manual"` und `"state": "translated"` (Memory Bug 38):

- „Frage · Tag %lld von %lld“ / „Question · Day %lld of %lld“
- „Notiz …“ / „Note …“
- Wiederverwendet: „Tag %lld von %lld“, „Abschließen“, „Erledigt“.

## Risiken

- **Tastatur und Liste:** Notizfeld in der Liste des Tracker-Reiters kann von der Tastatur verdeckt werden (Entwurf-Hinweis: „Tastatur in der Liste“). Gegenmaßnahme: Walk-Test; Fallback ohne Dateierweiterung ist `FocusState` mit Standardverhalten von `ScrollView`/`List`.
- **Zustand der Karte:** Die Karte hält neu einen Zustand (`@State` Notiz) und Zugriff auf den `modelContext`; vorher war sie reine Anzeige. Gegenmaßnahme: Schreiben nur über `ChallengeEntryWriter`, Entscheidungslogik als reine Funktion (AC-8).
- **Frage nur im Rahmen:** Wird der Rahmen gelöscht, entfällt die Frage im Tagesblatt (siehe Architektur-Entscheidung); bewusst gewählt gegen Schemaänderung.
- **Dienst liefert noch kein `kind`:** Bis G23 #183 ist das Feature nur über die Einspeisung der App erreichbar; Henning sieht noch keine Frage-Tage, bis Dienst und Vertrag nachziehen.
- **Ältere App-Versionen** lehnen Frage-Challenges ab (gewollt).
- **Budget:** erwartet 150–190 Zeilen App-Code; bei Überschreitung von 250 STOP und Rückfrage mit Schätzung.

## Alternativen (verworfen)

- **K1, Knopf „Antworten“ öffnet das bestehende Blatt:** kleiner (kein Zustand auf der Karte), vom PO verworfen zugunsten des Notizfelds auf der Karte.
- **R2, Tagesblatt unverändert:** vom PO verworfen, Antwort wäre später ohne Frage schwer zu deuten.
- **Impuls mit `question` als Frage-Karte (b):** zweideutig mit Alt-Lieferungen.
- **Stufen-Inhalt `type: "questions"` (c):** kein Mischen von Impulsen und Fragen je Stufe.
- **Frage im `TrackerLog` speichern:** braucht neues Schema V3, siehe Architektur-Entscheidung.

## Offene Punkte

- Blatt „Notiz ändern“ (Tippen auf „Erledigt“) zeigt an Frage-Tagen keine Überschrift (Festlegung 9). Soll es die Frage zeigen, ist das eine Einzeilenänderung in `ChallengeCompleteSheet.swift` (sechste App-Datei); Entscheidung des Tech Leads: erst nach dieser Runde, falls Henning es vermisst.
- Wert und Form von `kind` im Vertrag (Schema, Validator, Fixtures) legt G23 #183 fest; die App hier folgt der Festlegung 1.

## Changelog

- 2026-12-05: Initial spec created (Issue #170, Epic #160 G10)
