# Adversary Dialog — feat-170-tageskarte-frage
Spec: DOCS/specs/features/feature-170-tageskarte-frage.md
Datum: 2026-12-05 08:57

## Checkliste
- [x] Input: Lieferung mit Challenge, deren Tag N `kind: question` trägt (Einspeisung in der App über `uitest-claude-apply`, real später über G23/G25); Notiz im Feld auf der Karte; Tippen auf „Abschließen“.
- [x] Output: Karte an diesem Tag wie in Festlegung 4; nach dem Abschluss „Erledigt“ und `„<Notiz>“`; im Kalender am selben Tag im Tagesblatt Frage über Antwort.
- [x] Side effects: ein `TrackerLog` je Tag mit `note` (wie heute); keine neuen Speicherorte; keine neuen Permissions; keine AppStorage-Schlüssel; keine Audio-Dateien. Ältere App-Versionen lehnen Lieferungen mit `kind` ab (sicher, nichts wird falsch angezeigt).
- [x] Kopfzeile an Frage-Tagen: „Frage · Tag 4 von 14“ / „Question · Day 4 of 14“ (allgemein „Frage · Tag %lld von %lld“ / „Question · Day %lld of %lld“). Impuls-Tage: „Tag 4 von 14“ / „Day 4 of 14“ (bestehend).
- [x] Notizfeld-Platzhalter: „Notiz …“ / „Note …“.
- [x] Knopf „Abschließen“ / „Complete“ und „Erledigt“ / „Done“ (bestehende Schlüssel).
- [x] Tagesblatt: Fragetext wie geliefert (keine eigene Übersetzung).
- [x] **AC-1 (Unit): Leser, kind.** Given eine Challenge-Lieferung, When `kind` fehlt, Then `Impulse.kind == .impulse`. Given `kind: "impulse"`, Then `.impulse`. Given `kind: "question"` mit `text` „Was hat dich heute ruhig gemacht?“ und ohne `question`, Then `.question`, `text` unverändert. Tests in `ClaudeChallengeAnnahmeTests`: `testKindMissingReadsAsImpulse`, `testKindImpulseReadsAsImpulse`, `testKindQuestionReadsAsQuestion`.
- [x] **AC-2 (Unit): Leser lehnt ab.** Given `kind: "task"` (unbekannt), And `kind: 5` (kein Text), And `kind: "question"` mit gesetztem `question`, And Fragetext leer, And Fragetext mit 301 Zeichen, Then wirft `ClaudeDelivery.read` `APP_CANNOT_READ` und es entsteht keine Challenge. Given Fragetext mit genau 300 Zeichen, Then angenommen. Tests: `testUnknownKindRejected`, `testKindNotAStringRejected`, `testQuestionKindWithQuestionFieldRejected`, `testQuestionTextEmptyRejected`, `testQuestionTextOver300Rejected`, `testQuestionText300Accepted`.
- [x] **AC-3 (Unit): Dekodieren Altdaten.** Given gespeicherter Rahmen als JSON ohne `kind` (Bestand von vor #170), When dekodiert, Then `kind == .impulse`, alle übrigen Felder unverändert; Given gespeicherter Rahmen mit `kind: "zukunft"`, Then `.impulse` (Rückfall, kein Fehler); Given `kind: "question"`, Then `.question`; Roundtrip kodieren/dekodieren erhält `.question`. Tests in `ClaudeDeliveryDecodingTests`: `testStoredImpulseWithoutKindDecodesAsImpulse`, `testStoredImpulseUnknownKindFallsBackToImpulse`, `testStoredQuestionKindRoundtrip`. Zusätzlich: ein Bestand `claudeChallenges` aus UserDefaults wird weiter geladen (`ClaudeStoreTests`, bestehender Test bleibt grün).
- [x] **AC-4 (Unit): Nachschlagen der Frage.** Given Rahmen mit Start heute − 3 Tage, 14 Tage, Tag 4 (Index 3) mit `kind: question`, When `TrackerDayEntries.question(challengeItemId:day:frames:calendar:)` mit `day` = heute, Then liefert den Fragetext des Index 3. Given `day` = Tag 2 (Impuls), Then `nil`. Given unbekannte `challengeItemId` oder `nil`, Then `nil`. Given `day` vor dem Start oder nach dem letzten Tag, Then `nil`. Given Start über Monatsgrenze, Then richtiger Index. Tests in `TrackerDayEntriesTests`: `testQuestionLookupReturnsTextOnQuestionDay`, `testQuestionLookupNilOnImpulseDay`, `testQuestionLookupNilWithoutFrame`, `testQuestionLookupNilOutsideRange`, `testQuestionLookupAcrossMonthBoundary`. Zusätzlich: `testRowCarriesChallengeItemId` (Zeile eines Challenge-Trackers trägt `challengeItemId`, normale Tracker `nil`).
- [x] **AC-5 (UI): Kopfzeile und Fragetext.** Given Challenge, Tag 1 mit `kind: question` („Was hat dich heute ruhig gemacht?“), When Tracker-Reiter offen, Then hat `challengeDayLabel` das Label „Frage · Tag 1 von 7“, `challengeQuestionText` enthält die Frage, `challengeImpulseText` existiert nicht, `challengeInlineNote` und `challengeCompleteButton` (Label „Abschließen“) existieren in der Karte; Reihenfolge (Frames): Momentzeile über Frage über Notizfeld über Knopf. Test: `testQuestionDayShowsHeaderQuestionNoteField`.
- [x] **AC-6 (UI): Antworten und Abschließen.** Given Frage-Tag, When Notiz „Der Spaziergang ohne Kopfhörer.“ ins `challengeInlineNote` getippt und `challengeCompleteButton` angetippt wird, Then (ohne dass ein Blatt erscheint, `challengeSheetTitle` existiert nie) zeigt die Karte `challengeDoneState` mit „Erledigt“, `challengeDoneNote` enthält die Notiz in „…“, `challengeQuestionText` bleibt sichtbar, `challengeInlineNote` und `challengeCompleteButton` sind weg. Test: `testQuestionDayCompleteWithNoteShowsDoneAndNoteWithoutSheet`.
- [x] **AC-7 (UI): Leere Notiz.** Given Frage-Tag, When ohne Text „Abschließen“, Then „Erledigt“ ohne `challengeDoneNote`. Test: `testQuestionDayCompleteWithEmptyNoteShowsDoneOnly`.
- [x] **AC-8 (Unit): Fehlerfall behält Text.** Given Karte an einem Frage-Tag und ein Schreiber, dessen `save` wirft, When abgeschlossen wird, Then liefert der Schreibweg `false` und die Karten-Logik behält den Text (geprüft als Unit-Test der Entscheidungsfunktion: Karte leert das Feld nur bei `true`; ist diese Logik nicht ohne View testbar, wird sie als kleine reine Funktion `submitInlineNote(...) -> (clearField: Bool, done: Bool)` neben `ChallengeTodayState` ausgelagert, Zeilen in Budget). Test: `testInlineNoteKeptWhenWriteFails` (nutzt `ChallengeEntryWriter(save:)`, vgl. `ChallengeProgressWriteTests`).
- [x] **AC-9 (UI): Impuls-Tag unverändert.** Given Challenge ohne `kind` (und Challenge mit `kind: "impulse"`), When Tracker-Reiter offen, Then `challengeDayLabel` „Tag 1 von 7“ (ohne „Frage ·“), `challengeImpulseText` vorhanden, `challengeQuestionText` und `challengeInlineNote` nicht vorhanden; „Abschließen“ öffnet weiter das Blatt (`challengeSheetTitle`). Bestehende Tests bleiben unverändert grün: `testCardShowsDayImpulseAndMoment`, `testCompleteWithNoteShowsDoneAndNote`, `testSheetShowsQuestionAsHeading`, `testSheetWithoutQuestionHasNoHeading`, `testCompleteWithEmptyNoteWorks`, `testTapDoneChangesNote`, `testCancelSheetWritesNothing`. Neuer Test: `testImpulseDayKeepsHeaderAndSheetFlow`.
- [x] **AC-10 (UI): Mischtage.** Given 7-Tage-Challenge, Tag 1 Impuls, Tag 2 Frage (Start gestern), When heute (Tag 2) geöffnet, Then Frage-Karte wie AC-5. Test: `testQuestionOnlyOnMarkedDayInMixedChallenge`. (Ein Folgetag ohne Zeitreise ist nicht prüfbar; Tag 1 und 2 über Startdatum gestern/heute getrennt in den Tests AC-5/AC-9 abgedeckt.)
- [x] **AC-11 (UI): Tagesblatt zeigt Frage über Antwort.** Given Frage-Tag heute abgeschlossen mit Notiz, When im Kalender-Tab der heutige Tag geöffnet wird, Then enthält `dayDetail.habitRow.<uuid>` des Challenge-Trackers `dayDetail.habitValue` „✓“, `dayDetail.habitQuestion` mit der Frage und `dayDetail.habitNote` mit `„Notiz“`; Lage: Oberkante der Frage < Oberkante der Antwort, Unterkante von „✓“ ≤ Oberkante der Frage. Given Impuls-Tag mit Notiz, Then keine `dayDetail.habitQuestion` und die Notiz ohne Anführungszeichen (unverändert). Tests: `testDayDetailShowsQuestionAboveAnswerOnQuestionDay`, `testDayDetailImpulseDayUnchanged`. Der Kalender-Tab wird per Position angesprochen (Tab-Knöpfe haben keine Kennung, Memory „UI-Test: Tab-Zugriff“); die Tageszelle über die vorhandene Kennung `yyyy-MM-dd` (`dayIdentifier`).
- [x] **AC-12 (Unit): Tagesblatt-Anzeige ohne Rahmen.** Given Frage-Tag, dessen Rahmen nicht mehr gespeichert ist, Then liefert das Nachschlagen `nil` und das Tagesblatt zeigt nur „✓“ und die Antwort (wie vor #170). Test: `testQuestionLookupNilWithoutFrame` (AC-4) deckt die Funktion ab; kein eigener UI-Test.
- [x] **AC-13 (Build, Budget): Reinheit, Build, Budget.** iOS, Watch und Widget bauen; App-Code-Diff höchstens 250 Zeilen (erwartet 150–190), höchstens 5 App-Dateien, keine Funktion über 50 Zeilen; `ChallengeCompleteSheet.swift`, `TrackerTab.swift`, `CalendarView.swift`, `ChallengeProgress.swift`, `TrackerSchema.swift` unverändert (Diff leer); `TrackerSchemaMigrationTests` und `ClaudeStoreTests` grün; DE/EN-Texte in `Localizable.xcstrings` mit `"extractionState": "manual"` und `"state": "translated"`; Protokoll `Executed N tests` mit N ≥ 1.

## Dialog

### Runde 1
**Adversary:**
Angriffe: (a) kind=question plus question-Feld, (b) 300/301 Zeichen, (c) Altdaten ohne kind, (d) Tagesindex ueber Monatsgrenze, (e) Schreibfehler behaelt Text, (f) Impuls-Tage und Blatt-Flow, (g) Lokalisierung, (h) Budget/Reinheit.
Code reference: Meditationstimer iOS/Models/ClaudeDelivery.swift:274 - kind question mit question-Feld wird abgelehnt (guard kind == .impulse || question == nil); Zeile 277 Laenge 1...300; Zeile 67 Rueckfall auf .impulse bei fehlendem oder unbekanntem gespeichertem kind.
Code reference: Services/TrackerDayEntries.swift:71 - Nachschlagen ueber challengeItemId, startDay, Kalendertag-Differenz, Bereichspruefung (Zeile 75-76), nil ohne Rahmen oder bei Impuls.
Code reference: Meditationstimer iOS/Tracker/ChallengeTodayCard.swift:57 - submitInlineNote leert das Feld nur bei Erfolg; Zeile 181-189 ruft ChallengeEntryWriter.complete mit day/today = now wie das Blatt (ChallengeCompleteSheet.confirm), keine cutoffHour-Doppelverschiebung.
Code reference: Meditationstimer iOS/Views/DayDetailSheet.swift:156 - Frage wird nur ueber die Antwort gezeigt; Anfuehrungszeichen nur wenn question != nil (Zeile 470), Impuls-Tage unveraendert.
Eigene Laeufe: Unit (ClaudeChallengeAnnahme, ClaudeDeliveryDecoding, TrackerDayEntries, ChallengeProgressWrite, ClaudeStore, TrackerSchemaMigration): 114 Tests, 0 failures, 1 skipped (Fixture-Generator, erwartet) - DOCS/artifacts/feat-170-tageskarte-frage/adversary-unit.txt. UI ChallengeHeuteKarteUITests/: 19 Tests je einmal passed, TEST SUCCEEDED - adversary-ui.txt.
**Implementierer:**
Keine Rueckfragen aus Runde 1 offen; Belege vorhanden.

### Runde 2
**Adversary:**
Nachbohren: Whitespace-Frage ("   ") wird vom Leser akzeptiert (nur count 1...300, kein Trimmen) - Spec nennt nur "leer"; LOW. Build-Belege (Watch, Widget) sind juenger (08:56/08:57) als die letzte Quelländerung (08:16): gueltig. Verbotene Dateien (ChallengeCompleteSheet, TrackerTab, CalendarView, ChallengeProgress, TrackerSchema) nicht im Diff; App-Diff 84 Zeilen netto-hinzu/12 geloescht in 4 Swift-Dateien plus xcstrings, keine Funktion ueber 50 Zeilen. Lokalisierung: beide neuen Schluessel manual/translated, DE+EN.
Code reference: Meditationstimer iOS/Models/ClaudeDelivery.swift:277 - Whitespace-only-Frage zaehlt als gueltig (LOW).
Code reference: Meditationstimer iOS/Views/DayDetailSheet.swift:464 - Frage nur im Zweig mit Eintrag; ohne Eintrag "kein Eintrag" wie zuvor.
**Implementierer:**
Whitespace-Frage ist Spec-konform (nur leer/Laenge geregelt); kein Fix noetig.

## Herkunft der Vorbedingungen

Vorbedingungen: kein Rahmen im Speicher (AC-12) und Altdaten ohne kind stammen aus den Tests selbst (Fixtures per JSON), nicht aus echtem Produktivbestand; der Kalender-/Karten-Durchlauf nutzt die echte App im Simulator mit uitest-claude-apply.

## Verdict

**VERIFIED**

## Geprüfte Dateien

- sha256:59b78f8eda3c0d31fd8caeef54b4225bc78a18834e1c759a91a0c5d9fea945d3  Meditationstimer iOS/Models/ClaudeDelivery.swift
- sha256:c94749436a5cdc403727e918e360903ddd42cfbd222910727b52cde730d66437  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
- sha256:b4d0fb679f89354d69fa42edb39c72e9abdec986e973be18f0e76a939d6091db  Meditationstimer iOS/Views/DayDetailSheet.swift
- sha256:4259d45c5791bf93f362fe58a57046ce43127d97982eebdfedc25264a4317540  Services/TrackerDayEntries.swift

## Prüfbasis

- base: 3ab0a0b4ae404e2bfeb3ac345d72f81ac128320e
- blob:240f70ecff9b511909306a5cf2428879727868ca  Meditationstimer iOS/Models/ClaudeDelivery.swift
- blob:92c78b53eb932b5fffa16004cbbfe7cb98924476  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
- blob:6a8f91bd1854637391d93c22bd9726529aed124c  Meditationstimer iOS/Views/DayDetailSheet.swift
- blob:28269660f1dbc9e73e02bce7b7be1eb984e527c6  Services/TrackerDayEntries.swift
- fp:09db49a4c48ea2fca7b2a34af4f3097df23660b86f7638dedd6994d7596c268a  Meditationstimer iOS/Models/ClaudeDelivery.swift
- fp:f36ff158801a040f887b5c829af72e864f5fcea45ec8b2e05bea182a9f212932  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
- fp:dbf55863fc2ced0f885b6d28821b9707432d42aacfb77f874fb2cf8f8dbc40be  Meditationstimer iOS/Views/DayDetailSheet.swift
- fp:041220727e3e601d85d101083188c210fb9ac29a1e4b024e9e4fe4a58edfe131  Services/TrackerDayEntries.swift
