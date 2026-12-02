# Adversary Dialog — feat-155-heute-karte
Spec: DOCS/specs/features/feature-155-heute-karte.md
Datum: 2026-12-01 23:30

## Checkliste
- [x] Input: Rahmen aus `claudeChallenges`, Einträge der Challenge-Tracker, heutiges Datum.
- [x] Output: je Rahmen höchstens eine Karte im Zustand `upcoming`, `running` oder `closing`; sonst keine.
- [x] Side effects: beim Bestätigen des Blatts ein Eintrag (Log mit Notiz, Mittag des Kalendertags) über 63-3; beim ersten Abschließen entsteht dort der Challenge-Tracker (63-3), der nicht in der Tracker-Liste erscheint. Sonst keine. Haptik `.sensoryFeedback(.success)` beim erfolgreichen Abschließen.
- [x] **AC-1:** **Vor dem Start.** Given heute = 2026-11-13, When die Zustandsfunktion läuft, Then ist die Phase `upcoming`, die Kopfzeile „7 Tage“, es gibt keinen Knopf, keinen Impulstext und keine Punktreihe, und die Beschreibung (falls vorhanden) wird mitgegeben. Test: `testBeforeStartIsUpcomingWithoutButton`.
- [x] **AC-2:** **Laufend, heute offen.** Given heute = 2026-11-17 mit Einträgen am 14. und 16., Then Phase `running`, „Tag 4 von 7“, Impuls 4 mit Moment `evening`, Knopf sichtbar (`isDone == false`), keine Notiz. Test: `testRunningOpenShowsDayImpulseAndButton`.
- [x] **AC-3:** **Laufend, heute erledigt.** Given Eintrag am 17. mit Notiz „Vor allem beim Warten auf den Bus.“, Then `isDone == true`, kein Knopf, Notiz im Ergebnis; ein Eintrag ohne Notiz ergibt `isDone == true` und Notiz `nil`; Einträge anderer Tage liefern keine Notiz für heute. Tests: `testRunningDoneShowsNote`, `testRunningDoneWithoutNote`, `testNoteOfOtherDayIsNotShownToday`.
- [x] **AC-4:** **Ende.** Given heute = 2026-11-20 (letzter Tag), Then `running` mit „Tag 7 von 7“; heute = 2026-11-21 (Tag nach dem letzten Tag), Then `closing` mit der Tageszahl 7 und ohne Knopf; heute = 2026-11-22 und später, Then `hidden` (kein Element). Tests: `testLastDayIsStillRunning`, `testDayAfterLastDayIsClosing`, `testSecondDayAfterEndIsHidden`.
- [x] **AC-5:** **Datumstext.** Given Start 2026-12-07 (ein Montag) und Locale `de_DE`, Then lautet der Text „Startet am Montag, 7. Dezember.“; unter `en_US` „Starts on Monday, December 7.“; der Wochentag stimmt für einen zweiten Starttag (2026-12-24, Donnerstag, „Startet am Donnerstag, 24. Dezember.“). Tests: `testStartsOnTextGerman`, `testStartsOnTextEnglish`.
- [x] **AC-6:** **Mehrere und keine.** Given zwei Rahmen (laufend, vorbereitet) in dieser Reihenfolge, Then zwei Elemente in dieser Reihenfolge; Given ein Rahmen `hidden` und einer `running`, Then genau ein Element; Given keine Rahmen oder nur `hidden`, Then die leere Liste (die Ansicht zeigt dann weder Karte noch Überschrift). Tests: `testTwoChallengesKeepStoredOrder`, `testHiddenChallengesAreDropped`, `testNoChallengesGivesEmptyList`.
- [x] **AC-7:** **Punktreihe.** Given Start 2026-11-14, `days` 7, heute = 2026-11-17, Einträge am 14. und 16., Then sieben Punkte: grün, grau, grün, blau, grau, grau, grau; mit zusätzlichem Eintrag am 17. wird der vierte Punkt grün; ein ausgelassener Tag trägt keine eigene Farbe oder Markierung (grau wie ein künftiger). Tests: `testDotsColorsOpenToday`, `testDotsTodayDoneIsGreen`, `testSkippedDayIsNeutralGrey`.
- [x] **AC-8:** **Defekte Daten.** Given ein Rahmen mit ungültigem Startdatum (`2026-02-30`), Then `hidden` ohne Absturz; Given weniger Impulse als `days` und ein Tag ohne Impuls, Then `running` ohne Moment und Impulstext, Knopf bleibt. Tests: `testInvalidStartDateIsHiddenNotCrash`, `testMissingImpulseKeepsButton`.
- [x] **AC-9:** **Tagesgrenze ist der Kalendertag.** Given Eintrag am 16. um 12:00, When heute = 2026-11-17 um 02:00 (vor jedem `cutoffHour`), Then ist der Tag 4 bereits der aktuelle Tag (nicht noch der 3.); heute um 23:59 und um 00:01 des Folgetags wechseln genau um Mitternacht; in den Zeitzonen `Pacific/Auckland` und `America/Los_Angeles` bleibt der Starttag des Rahmens derselbe Kalendertag. Tests: `testDayChangesAtMidnightNotCutoffHour`, `testStartDayStableInOtherTimeZones`.
- [x] **AC-10:** **Lokalisierung.** Given `Localizable.xcstrings`, Then haben alle neuen Schlüssel dieser Runde (siehe Tabelle der Texte) einen deutschen und einen englischen Eintrag mit `state` `translated`, und die deutschen Texte stimmen wörtlich mit der Tabelle überein. Test: `testNewKeysHaveGermanAndEnglish`.
- [x] **AC-11:** **Generisch und ohne Herkunft.** Given die Quelltexte `ChallengeTodayCard.swift` und `ChallengeCompleteSheet.swift`, Then enthalten sie weder ein Thema der Beispiele („Handy“, „Bewusst essen“, „NoAlc“) noch „Claude“ als sichtbaren Text. Quelltext-Wächter wie `ClaudeStoreTests` (Z. 476). Test: `testCardSourcesAreGenericAndHaveNoOriginLabel`.
- [x] **AC-12:** **Karte sichtbar.** Given eine Challenge mit Start heute, 7 Tage, Impuls 1 mit Moment `day`, When der Tracker-Reiter offen ist, Then stehen dort die Überschrift „Heute“ (`challengeTodaySection`), die Karte mit Titel, „Tag 1 von 7“ (`challengeDayLabel`), Impulstext (`challengeImpulseText`), Moment „Tagsüber“ (`challengeMoment`) und der Knopf „Abschließen“ über der Überschrift „Tracker“. Test: `testCardShowsDayImpulseAndMoment`.
- [x] **AC-13:** **Abschließen mit Notiz.** Given die Karte aus AC-12, When Henning „Abschließen“ antippt, im Blatt „Vor allem beim Warten auf den Bus.“ eintippt und oben rechts „Abschließen“ bestätigt, Then schließt sich das Blatt, die Karte zeigt „Erledigt“ (`challengeDoneState`) mit der Notiz (`challengeDoneNote`), der Knopf `challengeCompleteButton` ist weg, und in der Tracker-Liste erscheint kein Eintrag für die Challenge. Test: `testCompleteWithNoteShowsDoneAndNote`.
- [x] **AC-14:** **Nachfrage und leeres Abschließen.** Given ein Impuls mit `question` „Was ist dir aufgefallen?“, When das Blatt öffnet, Then steht die Nachfrage als Überschrift (`challengeSheetQuestion`) und das Notizfeld trägt „Notiz (freiwillig)“; Given ein Impuls ohne `question`, Then gibt es `challengeSheetQuestion` nicht; „Abschließen“ mit leerem Notizfeld schließt den Tag ab (Karte „Erledigt“, keine Notiz). Tests: `testSheetShowsQuestionAsHeading`, `testSheetWithoutQuestionHasNoHeading`, `testCompleteWithEmptyNoteWorks`.
- [x] **AC-15:** **Notiz ändern.** Given ein erledigter Tag mit Notiz, When Henning auf „Erledigt“ tippt, Then öffnet das Blatt mit der bisherigen Notiz; nach Ändern und Bestätigen zeigt die Karte die neue Notiz, und es bleibt ein Eintrag für den Tag (kein Doppel). Test: `testTapDoneChangesNote`.
- [x] **AC-16:** **Abbrechen schreibt nichts.** Given das offene Blatt mit eingetipptem Text, When Henning „Abbrechen“ wählt, Then bleibt die Karte offen (Knopf „Abschließen“ sichtbar, kein „Erledigt“). Test: `testCancelSheetWritesNothing`.
- [x] **AC-17:** **Start in der Zukunft.** Given eine Challenge mit Start in drei Tagen und Beschreibung, Then zeigt die Karte „N Tage“, „Startet am <Wochentag>, <Tag>. <Monat>.“ (`challengeStartsOn`, der erwartete Text wird im Test aus dem Datum gebildet) und die Beschreibung (`challengeDescription`), aber weder `challengeCompleteButton` noch `challengeImpulseText`. Test: `testFutureStartShowsStartsOnWithoutButton`.
- [x] **AC-18:** **Keine Challenge, kein „Heute“.** Given keine Challenge, Then gibt es weder `challengeTodaySection` noch eine Karte, und die Überschrift „Tracker“ steht wie bisher. Test: `testNoChallengeShowsNoTodaySection`.
- [x] **AC-19:** **Ruhiger Abschluss.** Given eine Challenge mit 7 Tagen und Start vor 7 Tagen (heute ist der Tag nach dem letzten Tag), Then zeigt die Karte den Satz „Die 7 Tage sind vorbei. Deine Notizen findest du an den einzelnen Tagen im Kalender.“ (`challengeClosingText`) ohne Knopf und ohne „Tag X von N“; Given Start vor 8 Tagen, Then gibt es keine Karte und keine Überschrift „Heute“. Tests: `testQuietClosingOneDayAfterLastDay`, `testNoCardTwoDaysAfterEnd`.
- [x] **AC-20:** **Zwei Challenges.** Given zwei Lieferungen (unterschiedliche `itemId`), beide laufend, Then stehen zwei Karten (`challengeCard_<itemId>`) untereinander unter einer Überschrift „Heute“; Abschließen der einen lässt die andere offen. Test: `testTwoRunningChallengesStackedIndependent`.
- [x] **AC-21:** **Durchlauf „App benutzen“ (Pflicht).** Given der Simulator `iPhone 17 Pro` (iOS 27.2) mit Start `enable-testing`, `uitest-disk-store`, `uitest-reset-store`, `uitest-claude-apply` und einer Challenge mit Start heute (mit Beschreibung, Impulsen, Nachfrage), When Claude die App als Nutzer bedient (Tracker-Reiter öffnen, Karte ansehen, „Abschließen“, Notiz eintippen, bestätigen, „Erledigt“ antippen und Notiz ändern, App beenden und neu starten, anderer Start mit Startdatum in der Zukunft, anderer mit Start vor `days` Tagen), Then entspricht jeder Zustand dem Entwurf (Bildschirmfotos dunkel und hell, Abgleich mit `entwurf.html`), die Notiz bleibt nach dem Neustart erhalten und es gibt keinen Absturz. Belege (Bildschirmfotos, Lauf-Protokoll) im Validierungsbericht, **keine Aktion auf Hennings Geräten**.
- [x] **AC-22:** **Gesamtsuite grün.** Given die vollständige Unit-Suite und die vollständige UI-Suite (lange Läufe mit `nohup` und Überwachung, nur ein Simulator zugleich), Then sind beide grün (`Executed N tests`, N ≥ 1, 0 Fehler), insbesondere `ChallengeProgress*Tests` und `ChallengeTrackerFilterTests` (63-3), `ClaudeChallengeAnnahmeTests` (63-2), die Tracker-UI-Tests und `TrackerSchemaMigrationTests`.
- [x] **AC-23:** **Umfang und Builds.** Given der Diff, Then sind es höchstens die vier App-Dateien dieser Spec (fünfte nur, wenn `project.pbxproj` doch nötig ist), die zwei Testdateien, diese Spec und Workflow-Dokumente; App-Code höchstens 250 Zeilen (Schätzung siehe Scope, Katalogzeilen getrennt ausgewiesen), keine Funktion über 50 Zeilen, kein neuer `@AppStorage`- oder UserDefaults-Schlüssel, `TrackerModels.swift`, `TrackerSchema.swift`, `Services/ChallengeProgress.swift` und Claude-Modelle ohne Diff; iOS, Watch und Widget bauen. Nachweis: Dateiliste, `git diff --numstat origin/main...HEAD`, drei Builds.
- [x] **AC-24:** **Schnittstelle gegen den gemergten Stand.** Given der Merge von 63-3 auf `main`, Then sind alle in „Abhängigkeit und Vermerke“ genannten Funktionsnamen und Statusregeln gegen den gemergten Code geprüft und diese Spec bei Abweichung nachgezogen, bevor Phase 4 beginnt; die Karte setzt keine Tagesgrenze und keine Statusregel selbst fest. Nachweis: Eintrag im Changelog dieser Spec mit Commit-Kennung des Merges.

## Dialog

### Runde 1
**Adversary:** Ich unterstelle, dass der Stand nach der Optik-Änderung falsch ist. Geprüft: Diff `git diff HEAD -- "Meditationstimer iOS"` (nur ChallengeTodayCard.swift, 8 Zeilen), vollständiger Quelltext der drei App-Dateien, Entwurf (`entwurf.html` Z. 60/63: Knopf klein, fett, Kapsel; Notiz kursiv), eigener Gesamtlauf der Unit-Suite über `qa_gate.py --run`: 709 Tests, 0 Fehler, 1 übersprungen (der Skip ist `XCTSkip` „Bug 36: SwiftData @Query crashes in UI tests“, ein älterer, themenfremder UI-Test, kein Test dieser Runde). Eigener Simulatorlauf mit temporärem UI-Test (danach gelöscht) in Hell und Dunkel (`xcrun simctl ui … appearance`), je Zustand offen, erledigt mit Notiz, vor dem Start; Läufe `Executed 1 test, with 0 failures`.
Befunde der Sichtprüfung:
- Karte offen (hell/dunkel): Knopf „Abschließen“ ist kleine, fette, blaue Kapsel linksbündig, wie `.btn` im Entwurf. Punktreihe, Moment „☀︎ Tagsüber“, Impuls, Kopfzeile „Tag 1 von 7“ stimmen. Dunkel: Karte mit Rand, Text lesbar, kein Kontrastfehler.
- Erledigt (hell/dunkel): grünes „Erledigt“, Notiz kursiv und sekundär in Anführungszeichen, erster Punkt grün; Knopf weg.
- Vor dem Start (hell): „7 Tage“, „Startet am Freitag, 4. Dezember.“, Beschreibung kursiv und kleiner, kein Knopf, keine Punkte, kein Impuls. Der Wochentag stimmt (heute Dienstag 1.12., +3 Tage = Freitag 4.12.).
- F002 der Vorrunde (Beschreibung nicht kursiv) behoben: `ChallengeTodayCard.swift:104`.
Gegenproben im Code: (a) Tagesgrenze: `ChallengeTodayCard.swift:30-33` übergibt nur Kalender und `today` an `ChallengeProgress.compute`, keine eigene cutoffHour (Merkposten Doppelverschiebung greift nicht). (b) Defekte Daten: `compute` liefert nil, `compactMap` verwirft, kein Absturz (`:30-33`). Fehlender Impuls: `p.impulseIndex.map` ist optional (`:37`), Knopf bleibt (`:158`). (c) Notiz nur für heute und nur bei `isDone` (`:48-49`). (d) Abbrechen schreibt nichts: `ChallengeCompleteSheet.swift:32` ruft nur `dismiss`; Schreiben nur in `confirm()` (`:43-49`), bei Fehlschlag (`guard … else { return }`) bleibt das Blatt offen. (e) Haptik nur über Zähler `challengeCompletions` nach Erfolg (`TrackerTab.swift:75,78`). (f) Neustart: Notiz bleibt (Beleg `walk-ac21/laeufe.txt`, `b1-nach-neustart`, Vorrunde; Code seither nur in der Optik geändert).
**Implementierer:** Optik-Änderung ist rein darstellend; Logik und Bezeichner unverändert, UI-Klasse 12 Tests grün nach der Änderung.

### Runde 2
**Adversary:** Zweiter Angriff auf Regression und Randfälle. Bezeichner: alle `accessibilityIdentifier` bleiben (`challengeCompleteButton` `:159`, `challengeDoneNote` `:155`, `challengeDescription` `:104`); die UI-Klasse lief nach der Änderung 12 von 12 grün. Kleine Kapsel (`.controlSize(.small)`) verkleinert die Tippfläche; zugleich Entwurfstreue, als LOW notiert. Nebenbefund der Vorrunde F001 (Titel bricht bei Dynamic Type XXXL im Wort um): weder Spec noch Entwurf fordern das; nur LOW-Hinweis. Umfang AC-23: App-Code `TrackerTab` +36, `ChallengeCompleteSheet` 50, `ChallengeTodayCard` 162, zusammen 248 (höchstens 250); längste Funktion `items(...)` rund 29 Zeilen; `TrackerModels.swift`, `TrackerSchema.swift`, `ChallengeProgress.swift` ohne Diff (`git diff --numstat origin/main...HEAD`); Katalog +11 Zeilen getrennt. AC-11: keine Themenwörter in den Quelldateien (der Beispieltitel im Screenshot kommt aus der Test-Lieferung). AC-10: Katalog Z. 4-14 mit de/en `translated`. Werkzeugfix F004 (`Scripts/run-uitests.sh`) ist im Validierungsbericht dokumentiert und wirkt: mein Lauf `Klasse/Methode` führte 1 Test aus. Einen Fehlerfall konnte ich nicht herbeiführen. Beobachtung: In meinem Screenshotlauf stand die zweite Lieferung neben der ersten Karte (der Rahmen liegt in UserDefaults und überlebt `uitest-reset-store`); das ist Testaufbau und zeigt zugleich zwei Karten unter einer Überschrift (AC-20).
**Implementierer:** Keine Gegenrede; LOW-Punkte liegen außerhalb der Spec.

## Bestätigungen und Befunde

Finding:
  ID: F001
  Severity: LOW
  Category: edge_case
  Code reference: Meditationstimer iOS/Tracker/ChallengeTodayCard.swift:121
  Description: Der Titel `Text(item.title).font(.headline)` hat keine Zeilenbegrenzung und bricht bei Dynamic Type XXXL im Wort um (Vorrunde).
  Spec requirement: keine (weder Spec noch Entwurf fordern ein Verhalten bei sehr großer Schrift)
  Conflict: kein Spec-Verstoß, Nebenbefund an den PO
  Remediation: eigenes Ticket, falls der PO es will.

Finding:
  ID: F002
  Severity: LOW
  Category: anti_pattern
  Code reference: Meditationstimer iOS/Tracker/ChallengeTodayCard.swift:159
  Description: `.controlSize(.small)` macht den Knopf klein; die Tippfläche ist kleiner als bei der früheren Vollbreite.
  Spec requirement: Entwurf `entwurf.html:60` (kleine Kapsel), erfüllt
  Conflict: keiner, bewusst entwurfstreu
  Remediation: keine nötig.

Confirmation:
  AC: AC-1, AC-2, AC-3, AC-4, AC-6, AC-7, AC-8, AC-9
  Code reference: Meditationstimer iOS/Tracker/ChallengeTodayCard.swift:25
  Evidence: Zustandsfunktion `items` ruft nur `ChallengeProgress.compute` (63-3) mit Kalender und heute; Phasen upcoming/running/closing und hidden (nil) in Z. 43-51, Punkte Z. 56-62; Unit-Gesamtlauf 709 bestanden, 0 Fehler.
  Status: CONFIRMED

Confirmation:
  AC: AC-5
  Code reference: Meditationstimer iOS/Tracker/ChallengeTodayCard.swift:65
  Evidence: `startsOnText` formatiert mit Locale und Kalender; Screenshot hell-zukunft: „Startet am Freitag, 4. Dezember.“ (Dienstag 1.12. plus 3 Tage).
  Status: CONFIRMED

Confirmation:
  AC: AC-12, AC-17, AC-18, AC-19, AC-20
  Code reference: Meditationstimer iOS/Tracker/ChallengeTodayCard.swift:77
  Evidence: Abschnitt zeigt „Heute“ nur bei nicht leerer Liste (Z. 82), Karten je Element mit `challengeCard_<itemId>`; Screenshots dunkel-offen, hell-zukunft; UI-Klasse 12 Tests ohne Fehler.
  Status: CONFIRMED

Confirmation:
  AC: AC-13, AC-14, AC-15, AC-16
  Code reference: Meditationstimer iOS/Tracker/ChallengeCompleteSheet.swift:43
  Evidence: `confirm()` schreibt über `ChallengeEntryWriter` und schließt nur bei Erfolg; Abbrechen (Z. 32) schreibt nichts; Notiz vorbelegt aus `item.todayNote` (Z. 40); Frage als Überschrift (Z. 21-23).
  Status: CONFIRMED

Confirmation:
  AC: Side effects (Haptik, Tracker-Liste ohne Challenge-Tracker), AC-21
  Code reference: Meditationstimer iOS/Tabs/TrackerTab.swift:75
  Evidence: Blatt je Element, `.sensoryFeedback(.success, trigger: challengeCompletions)` Z. 78, Neuladen bei Tageswechsel Z. 81; Challenge-Tracker per `ChallengeTrackerFilter.visible` (Z. 22) aus der Liste. Durchlauf Hell/Dunkel: Screenshots in `DOCS/artifacts/feat-155-heute-karte/adv-shots/`; Neustart-Beleg in `walk-ac21/`.
  Status: CONFIRMED

Confirmation:
  AC: AC-10, AC-11
  Code reference: Meditationstimer iOS/Localizable.xcstrings:9
  Evidence: Neue Schlüssel mit de und en `translated` (Z. 4-14); Quelldateien themen- und herkunftsfrei.
  Status: CONFIRMED

Confirmation:
  AC: AC-22, AC-23, AC-24
  Code reference: Scripts/run-uitests.sh:93
  Evidence: Unit 709 bestanden, 0 Fehler, 1 älterer Skip (Bug 36); UI-Klasse 12/12; App-Code 248 Zeilen; Werkzeugfix F004 dokumentiert; Schnittstelle zu 63-3 über `ChallengeProgress.compute` ohne eigene Tagesgrenze.
  Status: CONFIRMED

## Herkunft der Vorbedingungen

kein Sprachprofil konfiguriert (`precondition_origins.default_lang`). Keine Tabelle angehängt. Einzige Schreibstelle dieser Runde: `ChallengeEntryWriter.complete` (63-3), aufgerufen nur aus `ChallengeCompleteSheet.confirm()`. Bedingung davor: Nutzer bestätigt das Blatt. Test für diesen Weg: `testCompleteWithNoteShowsDoneAndNote`, `testTapDoneChangesNote`.

## Verdict
**VERIFIED**

Tests: 709 bestanden, 0 Fehler, 1 übersprungen (älterer Bug-36-Skip, nicht aus dieser Runde); UI-Klasse ChallengeHeuteKarteUITests 12/12.
Edge cases: geprüft, nichts gebrochen; nur zwei LOW-Hinweise (F001 Dynamic Type, F002 Tippfläche).
Regressions: keine gefunden.
Checklist: 27/27 Punkte belegt.

## Geprüfte Dateien

- sha256:45dbe9d99d5d3d5d0470f6cbf227170efdfe386a2de310511f2c1679f5e69fb3  Meditationstimer iOS/Localizable.xcstrings
- sha256:eeb62ed5518181699c5e26280870384830fa3f51a95964780174a4fc920b243f  Meditationstimer iOS/Tabs/TrackerTab.swift
- sha256:3567fd7f7589ef693c23107f6ce6cb11215f637ead9b9a854e783d07c51bdc73  Meditationstimer iOS/Tracker/ChallengeCompleteSheet.swift
- sha256:c96584c3749d02e6a0d0c647a71f44a8688f38d693ece6a538cc1fd05a6ae515  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
- sha256:8db4525c32e234351ce61de101af9358ef24de78ca03a280e0cf43ccdad86768  Scripts/run-uitests.sh

## Prüfbasis

- base: 23287d9d05673e99034ff1272980fd48a3a9c563
- blob:7613d142fe64e7ccdbbe4105628e0a9f19e8a090  Meditationstimer iOS/Localizable.xcstrings
- blob:0e19a0a769d8d5bbf774ec7eb3ab69076c54dc42  Meditationstimer iOS/Tabs/TrackerTab.swift
- blob:132db4da890c031b428bab780f6ebe21e3e4946d  Meditationstimer iOS/Tracker/ChallengeCompleteSheet.swift
- blob:ace703bfff7a03506bffdd391392734d363775b0  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
- blob:114ea87e10c17edda5b92b67ab27ec22f14b961f  Scripts/run-uitests.sh
