---
entity_id: feature-155-heute-karte
type: feature
created: 2026-12-01
updated: 2026-12-27
status: draft
workflow: feat-155-heute-karte
issue: 155
parent_issue: 63
epic: 44
round: 63-4
parent: openspec/specs/integrations/claude-challenge.md
risk: medium
depends_on: feature-63-3-challenge-fortschritt (Merge abwarten)
affected_files:
  - Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
  - Meditationstimer iOS/Tracker/ChallengeCompleteSheet.swift
  - Meditationstimer iOS/Tabs/TrackerTab.swift
  - Meditationstimer iOS/Localizable.xcstrings
  - LeanHealthTimerTests/ChallengeTodayStateTests.swift
  - LeanHealthTimerUITests/ChallengeHeuteKarteUITests.swift
---

# Karte „Heute“ im Tracker-Reiter für Impuls-Challenges (#155 = #63, Runde 63-4 von 7)

## Approval

- [ ] Approved

Freigabe dieser Spec durch den PO.

## Purpose

Eine angenommene Impuls-Challenge (63-2) ist bisher unsichtbar. Diese Runde zeigt sie: Im Tracker-Reiter steht oben unter der Überschrift „Heute“ eine Karte je laufender oder bevorstehender Challenge mit Titel, Symbol, „Tag X von N“, Impuls des Tages und einem Knopf „Abschließen“. Der Knopf öffnet ein Blatt mit freiwilliger Notiz (und der Nachfrage der Challenge, falls es eine gibt) und schreibt den Eintrag über die Schnittstelle aus 63-3. Vor dem Start steht „Startet am …“, am letzten Tag (sobald erledigt) und am Tag danach ein ruhiger Abschluss mit der Zahl der erledigten Tage (fortgeschrieben durch #379).

Was Henning merkt: Eine Challenge von Claude erscheint oben im Tracker-Reiter und lässt sich dort täglich abschließen. Ohne Challenge sieht der Reiter aus wie bisher.

**Generisch (PO 2026-12-01):** Die Karte kennt kein Thema. „Handy-Pausen“ im Entwurf ist nur Beispielinhalt; Titel, Symbol, Beschreibung, Impulse, Moment und Nachfrage kommen ausschließlich aus der jeweiligen Challenge.

## Source

- Kontext, Analyse, Freigabe: `DOCS/context/feat-155-heute-karte.md`
- Freigegebener Entwurf (Quelle aller sichtbaren Texte): Kommentar „Entwurf freigegeben“ in Issue #155; Entwurfsseite https://claude.ai/artifact/YT28KzDWZQPx8mX3NZqEqv, im Repo `DOCS/artifacts/feat-155-heute-karte/entwurf.html` (mit `heute-dunkel.png`, `heute-hell.png`)
- Gesamtplan und Datenentscheidung B: `DOCS/context/feat-63-impuls-challenge.md`
- Format: `openspec/specs/integrations/claude-challenge.md`
- Rahmen aus 63-2: `ClaudeStoredChallenge`, `ClaudeStore.loadChallenges(from:)`, `Notification.Name.claudeStoreDidChange`; Spec `DOCS/specs/features/feature-63-2-challenge-annahme.md`
- Fortschritt und Eintrag aus 63-3: Spec `DOCS/specs/features/feature-63-3-challenge-fortschritt.md` (Stand der Sitzung `rippling-doodling-badger`, noch nicht gemergt)

Hinweis zur Quelle der Texte: Die Texte unten sind wörtlich dem freigegebenen Entwurf entnommen; die englischen Fassungen sind Übersetzungen des Tech Leads und gehören nicht zur PO-Freigabe.

## Abhängigkeit und Vermerke

- **Umsetzung erst nach Merge von 63-3.** Die Spec nutzt deren Schnittstelle in der Fassung der Nachbar-Arbeitskopie. Vor Phase 4 (RED) werden alle Namen gegen den gemergten Stand geprüft und bei Abweichung diese Spec nachgezogen (Changelog): `ChallengeProgress.compute(startDate:days:impulseCount:decisions:entryDays:today:calendar:)` mit `day`, `totalDays`, `startDay`, `lastDay`, `isFinished`, `impulseIndex` (0-basiert), `dayList` (Status `done`, `madeUp`, `skipped`, `open`); `ChallengeProgress.normalizedNote`; `ChallengeEntryWriter(context:save:)` mit `complete(itemId:title:symbol:startDate:days:decisions:day:note:today:calendar:) -> Bool` und `tracker(itemId:)`; `ChallengeTrackerFilter.visible`.
- 63-3 ändert bis zu ihrem Merge `TrackerTab.swift` (Query-Filter). Diese Runde wird erst danach auf den neuen `main` aufgesetzt.
- **Tagesgrenze übernommen, nicht neu festgelegt:** Ein Tag ist der Kalendertag (`startOfDay` des übergebenen `Calendar`), **kein** `cutoffHour`. Die Karte rechnet nie selbst mit Uhrzeiten.
- **`Decisions` ist in dieser Runde immer leer** (`extendedBy` 0, keine nachgeholten Tage). Persistenz kommt in 63-5.

## Abgrenzung

- **Nicht in dieser Runde:** ausgelassene Tage nachholen, verlängern oder so lassen (63-5); Challenges als Leiste über dem Kalender und Antworten in der Tagesansicht (63-6); Abschrift an Claude (63-7); Stufenpläne und Tagesziel-Stufen (#65 Runde 2). Die Karte lässt Platz für eine spätere Ziel-Stufe, baut sie aber nicht.
- Kein Schemawechsel, kein neuer `@AppStorage`- oder UserDefaults-Schlüssel, keine Permission, keine Audio-Datei, keine Änderung an Claude-Modellen oder 63-3-Dateien.
- Kein Hinweis „von Claude“ und keine Herkunftsanzeige (PO 2026-11-30).
- Keine Leerzustands-Werbung: Gibt es keine laufende, bevorstehende oder gestern beendete Challenge, erscheinen weder Karte noch Überschrift „Heute“.
- Kein Sperren von Abend-Impulsen: Ein Impuls mit Moment „Abends“ steht den ganzen Tag da und ist abschließbar.

## Alternativen (verworfen laut PO-Freigabe 2026-12-01)

- **Alternative B, schmale Zeile** als erste Tracker-Zeile wie ein Ja/Nein-Tracker, Kreis hakt ab, Notiz per langem Druck: verworfen, weil lange Impulse abgeschnitten werden und die Nachfrage erst nach dem Abhaken sichtbar wäre. Gewählt: Entwurf A (eigene Karte unter eigener Überschrift „Heute“).
- **Sofort-Haken** (ein Tipp hakt ohne Blatt ab, Notiz danach): verworfen. Gewählt: Blatt mit freiwilliger Notiz; „Abschließen“ geht auch mit leerem Notizfeld.
- **Abschluss länger oder dauerhaft sichtbar:** verworfen. Gewählt: ruhiger Abschluss genau einen Tag lang (am Tag nach dem letzten Tag), am Tag darauf ist die Karte weg.
- Mehrere Challenges nur als eine Karte: nicht gewählt; laufen zwei gleichzeitig, stehen zwei Karten untereinander.

## Architektur-Entscheidung (ADR)

- **ADR-Nr.:** keine
- **Rationale:** Rein additive Ansicht auf Daten aus 63-2 und 63-3; die Datenentscheidung B (Rahmen in UserDefaults, Fortschritt aus Einträgen berechnet) steht in `DOCS/context/feat-63-impuls-challenge.md`.

Festgelegt (Tech Lead):

1. **Reine Zustandsfunktion.** Die Anzeigelogik steckt in einer reinen, testbaren Funktion (nur Foundation) in `ChallengeTodayCard.swift`: `ChallengeTodayState.items(frames:entryDaysByItemId:notesByItemId:today:calendar:locale:) -> [ChallengeTodayItem]`. Die Ansicht rendert nur das Ergebnis. Der Name ist ein Vorschlag; maßgeblich sind die Testnamen.
2. **Zustände je Challenge** (`ChallengeTodayItem.phase`):
   - `upcoming`: `progress.day == 0` (heute vor dem Starttag). Anzeige: Symbol, Titel, rechts „N Tage“, Zeile „Startet am <Wochentag>, <Tag>. <Monat>.“, Beschreibung (falls vorhanden), kein Knopf.
   - `running`: `!isFinished` und `day >= 1`, außer am letzten Tag, wenn er erledigt ist (dann `closing`, #379). Anzeige: Titel/Symbol, „Tag X von N“, Punktreihe, Moment, Impulstext, dann entweder Knopf „Abschließen“ (heute offen) oder „Erledigt“ mit Notiz (heute erledigt, `done` oder `madeUp`). Ist `impulseIndex == nil` (kein Impuls zu diesem Tag), entfallen Moment und Impulstext, Knopf bzw. Erledigt bleiben.
   - `closing` (fortgeschrieben durch #379, PO-Entscheidung 27.12.2026): am letzten Tag (`day == totalDays`, `!isFinished`), sobald dieser Tag `done` oder `madeUp` ist, und am Tag nach `lastDay`. `ChallengeTodayItem.doneDays` = Zahl der Tage in `dayList` mit `done` oder `madeUp`. Anzeige: Symbol, Titel, große Zeile „x von y Tagen – geschafft“ (wenn `doneDays == totalDays`), sonst „x von y Tagen“, darunter „Deine Notizen findest du an den einzelnen Tagen im Kalender.“ Kein Lob, keine Wertung, kein Knopf. `challengeClosingText` trägt den Wert `<doneDays>/<totalDays>`. Spec: `feature-379-ruhiger-abschluss.md`.
   - `hidden`: ab dem zweiten Tag nach `lastDay`, und bei nicht berechenbarem Rahmen (`compute == nil`, z. B. ungültiges Startdatum): keine Karte, kein Absturz.
3. **Punktreihe:** je Tag des Rahmens (1 bis `totalDays`) ein Punkt mit drei möglichen Farben: grün (Tag erledigt, auch heute nach dem Abschließen), blau (heute, noch offen), grau (kein Eintrag oder noch nicht erreicht). Ausgelassene Tage stehen neutral grau, ohne Hinweis.
4. **Daten lesen:** Rahmen über `ClaudeStore.loadChallenges(from: .standard)`; Einträge und heutige Notiz aus den Logs des Trackers mit `challengeItemId == itemId` (eigene `@Query` auf Tracker mit `challengeItemId != nil`, weil der Filter aus 63-3 diese Tracker aus der Liste herausnimmt). Die Karte aktualisiert sich bei `claudeStoreDidChange`, beim Erscheinen und beim Tageswechsel (`.NSCalendarDayChanged`). „Heute“ stammt aus einem `@State`-Wert, damit Tests und Tageswechsel steuerbar sind.
5. **Schreiben:** Das Blatt ruft `ChallengeEntryWriter(context:).complete(...)` mit `day` = heute, `today` = heute und der eingegebenen Notiz. Bei `false` bleibt das Blatt offen. Ein zweites Abschließen desselben Tags ersetzt nur die Notiz (Eigenschaft von 63-3). Die Notiz wird von 63-3 (`normalizedNote`) bereinigt; die Karte kürzt nicht selbst.
6. **Reihenfolge mehrerer Challenges:** wie in `claudeChallenges` gespeichert (Annahmereihenfolge).
7. **Karte ohne Kennzeichen:** Die Karte trägt nur Titel und Symbol der Challenge; `ClaudeOrigin` wird ausschließlich für die `itemId` gelesen.

## Dependencies

| Abhängigkeit | Art | Hinweis |
|---|---|---|
| 63-3 `ChallengeProgress`, `ChallengeEntryWriter`, `ChallengeTrackerFilter` | hart, offen | Merge abwarten; Namen vor RED prüfen |
| 63-2 `ClaudeStore.loadChallenges`, `ClaudeStoredChallenge`, `claudeStoreDidChange` | Bestand | nur lesen |
| `Tracker`, `TrackerLog`, `Tracker.challengeItemId` (Schema V2, 63-1) | Bestand | nur lesen (Schreiben macht 63-3) |
| `GlassCard`, `.ultraThinMaterial`-Karten im Tracker-Reiter | Bestand | Optik der Karte |
| `Localizable.xcstrings` | Bestand | neue Schlüssel DE und EN; „Abbrechen“ vorhanden und wiederverwendet |
| UI-Test-Einspeisung `uitest-claude-apply` / `UITEST_CLAUDE_DELIVERY` (`Meditationstimer_iOSApp.swift`) | Bestand | unverändert; Tests bauen die Lieferung mit Datum relativ zu heute |
| Folgerunden 63-5, 63-6, #65 Runde 2 | Dependents | erweitern die Karte bzw. lesen dieselben Daten |

## Scope

App-Code, Grenze ±250 Zeilen, höchstens 5 Dateien; Tests zählen nicht. Geplant 4 App-Dateien. `Meditationstimer iOS/` ist im Xcode-Projekt ein synchronisierter Ordner (kein expliziter Dateiverweis auf `TrackerRow.swift`/`TrackerTab.swift` in `project.pbxproj`), neue Dateien dort brauchen daher voraussichtlich **keinen** pbxproj-Eintrag; vor Phase 5 prüfen, und nur falls doch nötig die Datei als fünfte anfassen.

| Datei | Änderung | Inhalt | ca. Zeilen |
|---|---|---|---|
| `Meditationstimer iOS/Tracker/ChallengeTodayCard.swift` | neu | reine Zustandsfunktion samt Typen (ca. 55), Karte mit Zuständen, Punktreihe, Moment, Erledigt-Zeile (ca. 65) | 120 |
| `Meditationstimer iOS/Tracker/ChallengeCompleteSheet.swift` | neu | Blatt: Titel „Tag X“, Nachfrage als Überschrift, Notizfeld, Abbrechen/Abschließen, Aufruf des Schreibers | 50 |
| `Meditationstimer iOS/Tabs/TrackerTab.swift` | ändern | Abschnitt „Heute“ vor `trackersSection`, Laden der Rahmen, `@Query` auf Challenge-Tracker, Aktualisierung bei Änderung und Tageswechsel | 25 |
| `Meditationstimer iOS/Localizable.xcstrings` | ändern | 11 neue Schlüssel mit DE und EN (siehe Texte) | 100 |

Schätzung App-Code (Swift) ca. 195 Zeilen, unter der Grenze von 250. Der Katalog `Localizable.xcstrings` (ca. 100 Zeilen) zählt laut `.claude/openspec.yaml` (`loc_exclude_patterns: \.xcstrings$`) nicht zur Grenze, wird aber voll geprüft. Ergibt der Swift-Anteil am Ende mehr als 250, **STOP und Rückfrage** mit konkreter Zahl (Vorschlag dann: Blatt in eine eigene Runde). Die Grenze wird nie selbst angehoben. Keine Funktion über 50 Zeilen.

Tests (nicht im Budget): `LeanHealthTimerTests/ChallengeTodayStateTests.swift` (neu), `LeanHealthTimerUITests/ChallengeHeuteKarteUITests.swift` (neu).

## Sichtbare Texte (wörtlich aus dem freigegebenen Entwurf)

| Wo / wann | Deutsch (freigegeben) | Englisch (Übersetzung Tech Lead) |
|---|---|---|
| Abschnittsüberschrift, nur wenn mindestens eine Karte da ist | „Heute“ | „Today“ |
| Kopf der Karte, laufend | „Tag 5 von 14“ (Muster `Tag %lld von %lld`) | „Day 5 of 14“ |
| Kopf der Karte, vor dem Start | „14 Tage“ (Muster `%lld Tage`) | „14 days“ |
| Moment des Impulses `day` / `evening` | „Tagsüber“ (Sonne) / „Abends“ (Mond) | „Daytime“ / „Evening“ |
| Knopf auf der Karte, wenn heute offen | „Abschließen“ | „Complete“ |
| Zustand, wenn heute erledigt | „Erledigt“, darunter die Notiz in Anführungszeichen („Vor allem beim Warten auf den Bus.“), falls vorhanden | „Done“ |
| vor dem Start | „Startet am Montag, 7. Dezember.“ (Muster: Wochentag, Tag. Monat) | „Starts on Monday, December 7.“ |
| am letzten Tag (erledigt) und am Tag danach, alle Tage erledigt (#379) | „14 von 14 Tagen – geschafft“ | „14 of 14 days – done“ |
| am letzten Tag (erledigt) und am Tag danach, nicht alle erledigt (#379) | „12 von 14 Tagen“ | „12 of 14 days“ |
| darunter (#379) | „Deine Notizen findest du an den einzelnen Tagen im Kalender.“ | „You will find your notes on the individual days in the calendar.“ |
| Blatt: Leiste links | „Abbrechen“ (vorhanden) | „Cancel“ |
| Blatt: Titel | „Tag 5“ (Muster `Tag %lld`) | „Day 5“ |
| Blatt: Leiste rechts, auch mit leerem Notizfeld | „Abschließen“ | „Complete“ |
| Blatt: Überschrift | die Nachfrage der Challenge (`question` des Impulses), z. B. „Was ist dir aufgefallen?“; fehlt sie, entfällt die Überschrift | Text der Challenge |
| Blatt: Notizfeld, leer | „Notiz (freiwillig)“ | „Note (optional)“ |

Symbole: Moment wörtlich wie freigegeben als Text „☀︎ Tagsüber“ bzw. „☾ Abends“ (Zeichen ☀︎ U+2600 mit Textvariante U+FE0E und ☾ U+263E, keine SF Symbols). Der Beschreibungstext der Challenge steht unverändert unter „Startet am …“.

## Accessibility-Kennungen

Karte: `challengeTodaySection` (Überschrift „Heute“), `challengeCard_<itemId>` (Karte, enthält die Kinder), `challengeDayLabel` („Tag X von N“ bzw. „N Tage“), `challengeDots` (Punktreihe), `challengeMoment`, `challengeImpulseText`, `challengeCompleteButton`, `challengeDoneState` (Zeile „Erledigt“, antippbar), `challengeDoneNote`, `challengeStartsOn`, `challengeDescription`, `challengeClosingText`.
Blatt: `challengeSheetTitle`, `challengeSheetQuestion`, `challengeSheetNote`, `challengeSheetConfirm`, `challengeSheetCancel`.

## Expected Behavior

- Input: Rahmen aus `claudeChallenges`, Einträge der Challenge-Tracker, heutiges Datum.
- Output: je Rahmen höchstens eine Karte im Zustand `upcoming`, `running` oder `closing`; sonst keine.
- Side effects: beim Bestätigen des Blatts ein Eintrag (Log mit Notiz, Mittag des Kalendertags) über 63-3; beim ersten Abschließen entsteht dort der Challenge-Tracker (63-3), der nicht in der Tracker-Liste erscheint. Sonst keine. Haptik `.sensoryFeedback(.success)` beim erfolgreichen Abschließen.

## Acceptance Criteria

„Unit“ = `LeanHealthTimerTests`, Datei `ChallengeTodayStateTests.swift`, Kalender `Europe/Berlin` und Locale `de_DE`, soweit nicht anders genannt; Beispielrahmen: Start 2026-11-14, `days` 7, 7 Impulse (Impuls 1 `day`, die übrigen `evening`). „UI“ = `LeanHealthTimerUITests`, Datei `ChallengeHeuteKarteUITests.swift`, Simulator `iPhone 17 Pro` iOS 27.2, ausgeführt als `./Scripts/run-uitests.sh ChallengeHeuteKarteUITests/<methode>`, Start mit `enable-testing`, `uitest-claude-apply` und `UITEST_CLAUDE_DELIVERY`; das Startdatum der Lieferung wird im Test aus dem heutigen Datum berechnet. Ein Lauf zählt nur mit `Executed N tests`, N ≥ 1.

**Anzeigelogik (Unit)**

- **AC-1:** **Vor dem Start.** Given heute = 2026-11-13, When die Zustandsfunktion läuft, Then ist die Phase `upcoming`, die Kopfzeile „7 Tage“, es gibt keinen Knopf, keinen Impulstext und keine Punktreihe, und die Beschreibung (falls vorhanden) wird mitgegeben. Test: `testBeforeStartIsUpcomingWithoutButton`.
- **AC-2:** **Laufend, heute offen.** Given heute = 2026-11-17 mit Einträgen am 14. und 16., Then Phase `running`, „Tag 4 von 7“, Impuls 4 mit Moment `evening`, Knopf sichtbar (`isDone == false`), keine Notiz. Test: `testRunningOpenShowsDayImpulseAndButton`.
- **AC-3:** **Laufend, heute erledigt.** Given Eintrag am 17. mit Notiz „Vor allem beim Warten auf den Bus.“, Then `isDone == true`, kein Knopf, Notiz im Ergebnis; ein Eintrag ohne Notiz ergibt `isDone == true` und Notiz `nil`; Einträge anderer Tage liefern keine Notiz für heute. Tests: `testRunningDoneShowsNote`, `testRunningDoneWithoutNote`, `testNoteOfOtherDayIsNotShownToday`.
- **AC-4:** **Ende.** Given heute = 2026-11-20 (letzter Tag), Then `running` mit „Tag 7 von 7“, solange der Tag offen ist (ist er erledigt, `closing`, #379); heute = 2026-11-21 (Tag nach dem letzten Tag), Then `closing` mit `totalDays` 7, `doneDays` = Zahl der erledigten Tage und ohne Knopf; heute = 2026-11-22 und später, Then `hidden` (kein Element). Tests: `testLastDayIsStillRunning`, `testDayAfterLastDayIsClosing`, `testSecondDayAfterEndIsHidden`.
- **AC-5:** **Datumstext.** Given Start 2026-12-07 (ein Montag) und Locale `de_DE`, Then lautet der Text „Startet am Montag, 7. Dezember.“; unter `en_US` „Starts on Monday, December 7.“; der Wochentag stimmt für einen zweiten Starttag (2026-12-24, Donnerstag, „Startet am Donnerstag, 24. Dezember.“). Tests: `testStartsOnTextGerman`, `testStartsOnTextEnglish`.
- **AC-6:** **Mehrere und keine.** Given zwei Rahmen (laufend, vorbereitet) in dieser Reihenfolge, Then zwei Elemente in dieser Reihenfolge; Given ein Rahmen `hidden` und einer `running`, Then genau ein Element; Given keine Rahmen oder nur `hidden`, Then die leere Liste (die Ansicht zeigt dann weder Karte noch Überschrift). Tests: `testTwoChallengesKeepStoredOrder`, `testHiddenChallengesAreDropped`, `testNoChallengesGivesEmptyList`.
- **AC-7:** **Punktreihe.** Given Start 2026-11-14, `days` 7, heute = 2026-11-17, Einträge am 14. und 16., Then sieben Punkte: grün, grau, grün, blau, grau, grau, grau; mit zusätzlichem Eintrag am 17. wird der vierte Punkt grün; ein ausgelassener Tag trägt keine eigene Farbe oder Markierung (grau wie ein künftiger). Tests: `testDotsColorsOpenToday`, `testDotsTodayDoneIsGreen`, `testSkippedDayIsNeutralGrey`.
- **AC-8:** **Defekte Daten.** Given ein Rahmen mit ungültigem Startdatum (`2026-02-30`), Then `hidden` ohne Absturz; Given weniger Impulse als `days` und ein Tag ohne Impuls, Then `running` ohne Moment und Impulstext, Knopf bleibt. Tests: `testInvalidStartDateIsHiddenNotCrash`, `testMissingImpulseKeepsButton`.
- **AC-9:** **Tagesgrenze ist der Kalendertag.** Given Eintrag am 16. um 12:00, When heute = 2026-11-17 um 02:00 (vor jedem `cutoffHour`), Then ist der Tag 4 bereits der aktuelle Tag (nicht noch der 3.); heute um 23:59 und um 00:01 des Folgetags wechseln genau um Mitternacht; in den Zeitzonen `Pacific/Auckland` und `America/Los_Angeles` bleibt der Starttag des Rahmens derselbe Kalendertag. Tests: `testDayChangesAtMidnightNotCutoffHour`, `testStartDayStableInOtherTimeZones`.
- **AC-10:** **Lokalisierung.** Given `Localizable.xcstrings`, Then haben alle neuen Schlüssel dieser Runde (siehe Tabelle der Texte) einen deutschen und einen englischen Eintrag mit `state` `translated`, und die deutschen Texte stimmen wörtlich mit der Tabelle überein. Test: `testNewKeysHaveGermanAndEnglish`.
- **AC-11:** **Generisch und ohne Herkunft.** Given die Quelltexte `ChallengeTodayCard.swift` und `ChallengeCompleteSheet.swift`, Then enthalten sie weder ein Thema der Beispiele („Handy“, „Bewusst essen“, „NoAlc“) noch „Claude“ als sichtbaren Text. Quelltext-Wächter wie `ClaudeStoreTests` (Z. 476). Test: `testCardSourcesAreGenericAndHaveNoOriginLabel`.

**Bedienung (UI)**

- **AC-12:** **Karte sichtbar.** Given eine Challenge mit Start heute, 7 Tage, Impuls 1 mit Moment `day`, When der Tracker-Reiter offen ist, Then stehen dort die Überschrift „Heute“ (`challengeTodaySection`), die Karte mit Titel, „Tag 1 von 7“ (`challengeDayLabel`), Impulstext (`challengeImpulseText`), Moment „Tagsüber“ (`challengeMoment`) und der Knopf „Abschließen“ über der Überschrift „Tracker“. Test: `testCardShowsDayImpulseAndMoment`.
- **AC-13:** **Abschließen mit Notiz.** Given die Karte aus AC-12, When Henning „Abschließen“ antippt, im Blatt „Vor allem beim Warten auf den Bus.“ eintippt und oben rechts „Abschließen“ bestätigt, Then schließt sich das Blatt, die Karte zeigt „Erledigt“ (`challengeDoneState`) mit der Notiz (`challengeDoneNote`), der Knopf `challengeCompleteButton` ist weg, und in der Tracker-Liste erscheint kein Eintrag für die Challenge. Test: `testCompleteWithNoteShowsDoneAndNote`.
- **AC-14:** **Nachfrage und leeres Abschließen.** Given ein Impuls mit `question` „Was ist dir aufgefallen?“, When das Blatt öffnet, Then steht die Nachfrage als Überschrift (`challengeSheetQuestion`) und das Notizfeld trägt „Notiz (freiwillig)“; Given ein Impuls ohne `question`, Then gibt es `challengeSheetQuestion` nicht; „Abschließen“ mit leerem Notizfeld schließt den Tag ab (Karte „Erledigt“, keine Notiz). Tests: `testSheetShowsQuestionAsHeading`, `testSheetWithoutQuestionHasNoHeading`, `testCompleteWithEmptyNoteWorks`.
- **AC-15:** **Notiz ändern.** Given ein erledigter Tag mit Notiz, When Henning auf „Erledigt“ tippt, Then öffnet das Blatt mit der bisherigen Notiz; nach Ändern und Bestätigen zeigt die Karte die neue Notiz, und es bleibt ein Eintrag für den Tag (kein Doppel). Test: `testTapDoneChangesNote`.
- **AC-16:** **Abbrechen schreibt nichts.** Given das offene Blatt mit eingetipptem Text, When Henning „Abbrechen“ wählt, Then bleibt die Karte offen (Knopf „Abschließen“ sichtbar, kein „Erledigt“). Test: `testCancelSheetWritesNothing`.
- **AC-17:** **Start in der Zukunft.** Given eine Challenge mit Start in drei Tagen und Beschreibung, Then zeigt die Karte „N Tage“, „Startet am <Wochentag>, <Tag>. <Monat>.“ (`challengeStartsOn`, der erwartete Text wird im Test aus dem Datum gebildet) und die Beschreibung (`challengeDescription`), aber weder `challengeCompleteButton` noch `challengeImpulseText`. Test: `testFutureStartShowsStartsOnWithoutButton`.
- **AC-18:** **Keine Challenge, kein „Heute“.** Given keine Challenge, Then gibt es weder `challengeTodaySection` noch eine Karte, und die Überschrift „Tracker“ steht wie bisher. Test: `testNoChallengeShowsNoTodaySection`.
- **AC-19:** **Ruhiger Abschluss.** Given eine Challenge mit 7 Tagen und Start vor 7 Tagen (heute ist der Tag nach dem letzten Tag), Then zeigt die Karte den Abschluss „x von 7 Tagen“ (`challengeClosingText`, Wert `<doneDays>/7`, #379) ohne Knopf und ohne „Tag X von N“; Given Start vor 8 Tagen, Then gibt es keine Karte und keine Überschrift „Heute“. Tests: `testQuietClosingOneDayAfterLastDay`, `testNoCardTwoDaysAfterEnd`.
- **AC-20:** **Zwei Challenges.** Given zwei Lieferungen (unterschiedliche `itemId`), beide laufend, Then stehen zwei Karten (`challengeCard_<itemId>`) untereinander unter einer Überschrift „Heute“; Abschließen der einen lässt die andere offen. Test: `testTwoRunningChallengesStackedIndependent`.

**Nachweise (Durchlauf, Suite, Umfang)**

- **AC-21:** **Durchlauf „App benutzen“ (Pflicht).** Given der Simulator `iPhone 17 Pro` (iOS 27.2) mit Start `enable-testing`, `uitest-disk-store`, `uitest-reset-store`, `uitest-claude-apply` und einer Challenge mit Start heute (mit Beschreibung, Impulsen, Nachfrage), When Claude die App als Nutzer bedient (Tracker-Reiter öffnen, Karte ansehen, „Abschließen“, Notiz eintippen, bestätigen, „Erledigt“ antippen und Notiz ändern, App beenden und neu starten, anderer Start mit Startdatum in der Zukunft, anderer mit Start vor `days` Tagen), Then entspricht jeder Zustand dem Entwurf (Bildschirmfotos dunkel und hell, Abgleich mit `entwurf.html`), die Notiz bleibt nach dem Neustart erhalten und es gibt keinen Absturz. Belege (Bildschirmfotos, Lauf-Protokoll) im Validierungsbericht, **keine Aktion auf Hennings Geräten**.
- **AC-22:** **Gesamtsuite grün.** Given die vollständige Unit-Suite und die vollständige UI-Suite (lange Läufe mit `nohup` und Überwachung, nur ein Simulator zugleich), Then sind beide grün (`Executed N tests`, N ≥ 1, 0 Fehler), insbesondere `ChallengeProgress*Tests` und `ChallengeTrackerFilterTests` (63-3), `ClaudeChallengeAnnahmeTests` (63-2), die Tracker-UI-Tests und `TrackerSchemaMigrationTests`.
- **AC-23:** **Umfang und Builds.** Given der Diff, Then sind es höchstens die vier App-Dateien dieser Spec (fünfte nur, wenn `project.pbxproj` doch nötig ist), die zwei Testdateien, diese Spec und Workflow-Dokumente; App-Code höchstens 250 Zeilen (Schätzung siehe Scope, Katalogzeilen getrennt ausgewiesen), keine Funktion über 50 Zeilen, kein neuer `@AppStorage`- oder UserDefaults-Schlüssel, `TrackerModels.swift`, `TrackerSchema.swift`, `Services/ChallengeProgress.swift` und Claude-Modelle ohne Diff; iOS, Watch und Widget bauen. Nachweis: Dateiliste, `git diff --numstat origin/main...HEAD`, drei Builds.
- **AC-24:** **Schnittstelle gegen den gemergten Stand.** Given der Merge von 63-3 auf `main`, Then sind alle in „Abhängigkeit und Vermerke“ genannten Funktionsnamen und Statusregeln gegen den gemergten Code geprüft und diese Spec bei Abweichung nachgezogen, bevor Phase 4 beginnt; die Karte setzt keine Tagesgrenze und keine Statusregel selbst fest. Nachweis: Eintrag im Changelog dieser Spec mit Commit-Kennung des Merges.

## Test Plan

- Unit (neu): AC-1 bis AC-11 in `ChallengeTodayStateTests.swift`.
- UI (Pflicht, neu): AC-12 bis AC-20 in `ChallengeHeuteKarteUITests.swift`, je Test als `Klasse/Methode`.
- Durchlauf: AC-21 im Simulator durch Claude.
- Gesamtsuite, Umfang, Builds, Schnittstellenprüfung: AC-22 bis AC-24.
- RED-Beleg: Alle neuen Tests scheitern zuerst (Typen, Kennungen und Texte fehlen; ohne Karte ist `challengeTodaySection` nie vorhanden).

## Risiken

- **Parallelität mit 63-3:** Noch nicht gemergt; Namen können sich ändern. Gegenmaßnahme AC-24, kein Code vor dem Merge.
- **Satz zum Kalender:** Der freigegebene Schlusssatz verweist auf „die einzelnen Tage im Kalender“, die Anzeige der Notizen dort kommt erst mit 63-6. Bis dahin verspricht der Satz etwas, das noch fehlt. Wortlaut ist freigegeben und bleibt; vor Auslieferung zählt, dass 63-6 unmittelbar folgt. Hinweis an den PO bei der Freigabe dieser Spec.
- **Umfang:** Swift-Schätzung ca. 195 von 250; bei Überschreitung gilt die STOP-Regel (siehe Scope).
- **Tracker-Reiter ist Haupt-Reiter:** Änderung nur additiv; Überschrift „Tracker“ und Liste bleiben unverändert; AC-18 sichert den Altzustand.
- **UI-Test mit Datum relativ zu heute:** Lieferung wird zur Laufzeit gebaut; rund um Mitternacht kann ein Lauf kippen. Tests rechnen das Datum unmittelbar vor dem Start und laufen nicht über Mitternacht (bekanntes, akzeptiertes Restrisiko).
- **Nulllauf:** Einzeltest immer `Klasse/Methode`; nur `Executed N tests` mit N ≥ 1 zählt.

## Hinweis für Folgerunden

- **63-5** ergänzt auf der Karte die Entscheidung bei ausgelassenen Tagen (nachholen, verlängern, so lassen) und füllt `Decisions`; die Zustandsfunktion nimmt `Decisions` dann aus dem Speicher statt leer.
- **63-6** zeigt Challenges als Leiste über dem Kalender und die Notizen an den Tagen; dann trägt der Schlusssatz.
- **#65 Runde 2:** Ziel-Stufen erhalten auf derselben Karte eine eigene Zeile; die Karte hat dafür keine festen Höhen.

## Definition of Done

- [ ] 63-3 gemergt, Schnittstelle geprüft (AC-24).
- [ ] AC-1 bis AC-20 nachgewiesen, im Protokoll `Executed N tests` mit N ≥ 1.
- [ ] Durchlauf AC-21 im Simulator, Belege im Validierungsbericht.
- [ ] Gesamtsuite (Unit und UI) grün (AC-22).
- [ ] Umfang und Builds iOS, Watch, Widget (AC-23).
- [ ] Adversary-Prüfung: Verdict VERIFIED.
- [ ] Freigegebener Entwurf als Kommentar im Issue #155 abgelegt (bereits geschehen); Stand der Runde 63-4 in #63 und #155 aktualisiert (nächste Runde: 63-5 ausgelassene Tage).
- [ ] Änderungen am Gerät von Henning: keine, kein Start auf seinen Geräten.

## Changelog

- 2026-12-27: Fortgeschrieben durch #379 (PO-Entscheidung 27.12.2026, Variante A): ruhiger Abschluss schon am letzten Tag, sobald erledigt, und am Folgetag; mit Zahl „x von y Tagen“ (bei allen Tagen „– geschafft“), weiterhin ohne Lob und ohne Wertung. Der Satz „Die N Tage sind vorbei …“ entfällt.
- 2026-12-01: AC-24 geprüft gegen gemergten 63-3-Stand `23287d9d05673e99034ff1272980fd48a3a9c563` (`Services/ChallengeProgress.swift`): alle genannten Namen und Signaturen stimmen. Präzisierung ohne Spec-Abweichung: `dayList` reicht nur bis heute (Tage 1…`day`); die Punkte nach heute bildet die Zustandsfunktion selbst als grau. Festgelegte Test-Schnittstelle für RED: `ChallengeTodayState.items(frames: [ClaudeStoredChallenge], entryDaysByItemId: [String: Set<Date>], notesByItemId: [String: [Date: String]], today:calendar:locale:) -> [ChallengeTodayItem]` und `ChallengeTodayState.startsOnText(startDay:calendar:locale:) -> String`; `ChallengeTodayItem` mit `itemId`, `title`, `symbol`, `description`, `phase` (`.upcoming`/`.running`/`.closing`), `day`, `totalDays`, `impulse: ClaudeChallenge.Impulse?`, `isDone`, `todayNote`, `dots: [Dot]` (`.done`/`.today`/`.neutral`), `startsOnText: String?`.
- 2026-12-01: Initial spec created (Runde 63-4: Karte „Heute“ im Tracker-Reiter, Entwurf A, Blatt mit Notiz, ruhiger Abschluss einen Tag; Schnittstelle gegen Nachbar-Arbeitskopie 63-3, Merge ausstehend)
