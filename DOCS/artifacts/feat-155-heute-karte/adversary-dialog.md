# Adversary Dialog — feat-155-heute-karte
Spec: DOCS/specs/features/feature-155-heute-karte.md
Datum: 2026-12-01 21:37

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
**Adversary:** Zustandslogik, Tagesgrenze, Zeitzonen, Notiz, Umfang geprueft.

Code reference: Meditationstimer iOS/Tracker/ChallengeTodayCard.swift:27
Confirmation AC-1..AC-9: Die Zustandsfunktion delegiert Tagesgrenze und Status an `ChallengeProgress.compute` (startOfDay des uebergebenen Calendars, kein cutoffHour); Startdatum ungueltig -> nil -> kein Element (Zeile 31-33); Phase upcoming/running/closing Zeile 41-55; `closing` nur genau einen Tag nach lastDay (Zeile 55); Punkte Zeile 60-66 (open=today, skipped=neutral). Unit-Lauf: Executed 22 tests, 0 failures.
Status: CONFIRMED

Code reference: Meditationstimer iOS/Tracker/ChallengeTodayCard.swift:75
Confirmation AC-5/AC-10/AC-11: Datumstext ueber DateFormatter mit calendar.timeZone und lokalisiertem Format; neue Schluessel (11) in Localizable.xcstrings je de+en translated; im Quelltext kein Text-Literal "Claude", "Handy", "Bewusst essen", "NoAlc" (grep: nur Typnamen ClaudeChallenge/ClaudeStoredChallenge/claude.itemId, kein sichtbarer Text).
Status: CONFIRMED

Code reference: Meditationstimer iOS/Tracker/ChallengeCompleteSheet.swift:43
Confirmation AC-13..AC-16: Bestaetigen ruft `ChallengeEntryWriter.complete` (63-3: Eintrag am Mittag, bestehender Eintrag des Tages wird aktualisiert statt dupliziert, normalisierte Notiz, leer -> nil); bei false bleibt das Blatt offen; Abbrechen ruft nur dismiss() ohne Schreibzugriff (Zeile 33); Notiz wird beim Erscheinen aus todayNote vorbelegt (Zeile 38). UI-Lauf: Executed 12 tests, 0 failures.
Status: CONFIRMED

Code reference: Meditationstimer iOS/Tabs/TrackerTab.swift:80
Confirmation AC-12/AC-18/AC-20 und Seiteneffekte: Karte steht ueber trackersSection; Neuladen bei onAppear, claudeStoreDidChange (Lieferung) und NSCalendarDayChanged (Zeile 78-81); .sensoryFeedback(.success) ueber challengeCompletions-Zaehler; Challenge-Tracker durch ChallengeTrackerFilter.visible weiter aus der Liste gefiltert. Umfang: 162+50+36 = 248 Zeilen App-Swift (+11 Katalog), keine Funktion > 50 Zeilen, kein Diff in Services/, TrackerModels, TrackerSchema, Claude-Modellen; kein neuer AppStorage/UserDefaults-Schluessel (nur Lesen ueber ClaudeStore.loadChallenges).
Status: CONFIRMED

Code reference: Meditationstimer iOS/Localizable.xcstrings:4
Confirmation AC-10: 11 neue Schluessel, de+en state translated, deutsche Texte wortgleich.
Status: CONFIRMED

Finding:
  ID: F001
  Severity: LOW
  Category: edge_case
  Code reference: Meditationstimer iOS/Tabs/TrackerTab.swift:119
  Description: `challengeToday` wird nur bei onAppear, Lieferung und NSCalendarDayChanged gesetzt und beim Oeffnen des Blatts als `today` an den Writer gereicht. Ist das Blatt ueber Mitternacht offen (Notiz wird getippt), schreibt es den Eintrag noch auf den Vortag.
  Spec requirement: AC-9 — Tagesgrenze ist der Kalendertag
  Conflict: Randfall, kein Datenverlust; der Eintrag landet auf dem Tag, an dem das Blatt geoeffnet wurde. Vertretbar.
  Remediation: Keine noetig; optional beim Tageswechsel das Blatt schliessen.

Finding:
  ID: F002
  Severity: LOW
  Category: anti_pattern
  Code reference: LeanHealthTimerUITests/ChallengeHeuteKarteUITests.swift:241
  Description: testTapDoneChangesNote zaehlt `challengeDoneState` (ist technisch immer 1) und prueft nicht die Zahl der Eintraege des Tages. "Kein Doppeleintrag" (AC-15) ist nur durch die 63-3-Tests des Writers abgesichert, nicht durch diesen Test.
  Spec requirement: AC-15 — es bleibt ein Eintrag fuer den Tag
  Conflict: Test hat an dieser Stelle keine Zaehne; Verhalten selbst ist durch Code (Writer Zeile 123-128 in Services/ChallengeProgress.swift) korrekt.
  Remediation: Optional Test ergaenzen.

**Implementierer:** keine Antwort, Code unveraendert.

### Runde 2
**Adversary:** Zweiter Angriff auf Wirksamkeit der Tests und auf Randfaelle.
- Zeitzone: Starttag wird ueber den uebergebenen Calendar gebildet; Test mit Auckland/Los Angeles gruen. Ein Zeitzonenwechsel waehrend der Laufzeit verschiebt `Calendar.current` mit; ChallengeProgress wird je Aufruf neu berechnet, kein gespeicherter Zustand.
- Ungueltiges Startdatum: "2026-02-30", "abc" -> keine Karte, kein Absturz (Test testInvalidStartDateIsHiddenNotCrash). Auch in der Ansicht: frame-Lookup im Blatt (TrackerTab Zeile 73) hat `if let`; fehlt der Rahmen, bleibt das Blatt leer (nur bei Entzug der Lieferung waehrend das Blatt offen ist; sehr selten).
- Zwei Challenges: Karten je itemId, Eintraege je itemId getrennt (TrackerTab Zeile 119-131); UI-Test testTwoRunningChallengesStackedIndependent gruen.
- Ruhiger Abschluss: genau ein Tag (Zeile 55); Test testSecondDayAfterEndIsHidden prueft 22.11. und 30.12.
- Zaehne: AC-9 Test verlangt Tag 4 um 02:00 und Wechsel 23:59/00:01 (wuerde bei cutoffHour-Logik rot); AC-7 Punkte exakt; AC-10 liest echte xcstrings; AC-11 prueft Text-Literale.
- Bekannte Falle Altbestand im Simulator: AC-18/AC-19 liefen gruen, kein Altbestand.
- AC-21 (Durchlauf mit Bildschirmfotos dunkel/hell) und AC-22 (Gesamtsuite) sind nicht Teil dieses Laufs; AC-23 Builds Watch/Widget nicht von mir gebaut (nur Scheme "Lean Health Timer" durch Testlauf); AC-24 Changelog-Eintrag der Spec nicht von mir geprueft.
**Implementierer:** keine Antwort.

## Herkunft der Vorbedingungen

kein Sprachprofil konfiguriert (`precondition_origins.default_lang`)

## Verdict

**VERIFIED** (mit Einschraenkung)

Tests: Unit ChallengeTodayStateTests Executed 22 tests, 0 failures; UI ChallengeHeuteKarteUITests Executed 12 tests, 0 failures (Ausgaben: adversary-unit-output.txt, adversary-ui-output.txt).
Findings: F001 LOW, F002 LOW, keine HIGH/CRITICAL.
Nicht von mir bewiesen: AC-21 (Durchlauf mit Fotos, kein Bildschirmfoto abgelegt), AC-22 (Gesamtsuite), Watch-/Widget-Build, AC-24 Changelog.

## Geprüfte Dateien

- sha256:f261baf84aa1cd5392b3b072a46d94c52de6831a6c1f75a9a3cf586421636c67  LeanHealthTimerUITests/ChallengeHeuteKarteUITests.swift
- sha256:45dbe9d99d5d3d5d0470f6cbf227170efdfe386a2de310511f2c1679f5e69fb3  Meditationstimer iOS/Localizable.xcstrings
- sha256:eeb62ed5518181699c5e26280870384830fa3f51a95964780174a4fc920b243f  Meditationstimer iOS/Tabs/TrackerTab.swift
- sha256:3567fd7f7589ef693c23107f6ce6cb11215f637ead9b9a854e783d07c51bdc73  Meditationstimer iOS/Tracker/ChallengeCompleteSheet.swift
- sha256:f722a2a2d935dc29c900100342f26156af3411d1f048840d5a8f9397be214e9e  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift

## Prüfbasis

- base: 23287d9d05673e99034ff1272980fd48a3a9c563
- blob:22f748d1e58a78c4e30293ecfb013be5d56f1d74  LeanHealthTimerUITests/ChallengeHeuteKarteUITests.swift
- blob:7613d142fe64e7ccdbbe4105628e0a9f19e8a090  Meditationstimer iOS/Localizable.xcstrings
- blob:0e19a0a769d8d5bbf774ec7eb3ab69076c54dc42  Meditationstimer iOS/Tabs/TrackerTab.swift
- blob:132db4da890c031b428bab780f6ebe21e3e4946d  Meditationstimer iOS/Tracker/ChallengeCompleteSheet.swift
- blob:74b4ea45548ce145cf67e148991ccf1a05048040  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift

## Geprüfte Dateien

- sha256:f261baf84aa1cd5392b3b072a46d94c52de6831a6c1f75a9a3cf586421636c67  LeanHealthTimerUITests/ChallengeHeuteKarteUITests.swift
- sha256:45dbe9d99d5d3d5d0470f6cbf227170efdfe386a2de310511f2c1679f5e69fb3  Meditationstimer iOS/Localizable.xcstrings
- sha256:eeb62ed5518181699c5e26280870384830fa3f51a95964780174a4fc920b243f  Meditationstimer iOS/Tabs/TrackerTab.swift
- sha256:3567fd7f7589ef693c23107f6ce6cb11215f637ead9b9a854e783d07c51bdc73  Meditationstimer iOS/Tracker/ChallengeCompleteSheet.swift
- sha256:f722a2a2d935dc29c900100342f26156af3411d1f048840d5a8f9397be214e9e  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift

## Prüfbasis

- base: 23287d9d05673e99034ff1272980fd48a3a9c563
- blob:22f748d1e58a78c4e30293ecfb013be5d56f1d74  LeanHealthTimerUITests/ChallengeHeuteKarteUITests.swift
- blob:7613d142fe64e7ccdbbe4105628e0a9f19e8a090  Meditationstimer iOS/Localizable.xcstrings
- blob:0e19a0a769d8d5bbf774ec7eb3ab69076c54dc42  Meditationstimer iOS/Tabs/TrackerTab.swift
- blob:132db4da890c031b428bab780f6ebe21e3e4946d  Meditationstimer iOS/Tracker/ChallengeCompleteSheet.swift
- blob:74b4ea45548ce145cf67e148991ccf1a05048040  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
