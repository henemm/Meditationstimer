# Nachtrag zur Spec feature-233-wirkung-gewohnheiten (Verbindlicher Maßstab, Lückenprüfung 2026-12-07)

Stand der Quellen: Arbeitsbaum `feat-233-schnitt1` (Commits bis af91220, dazu nicht eingecheckte Änderungen an `ChainDelivery.swift`, `KetteUITestCase.swift`, `kette.ts`, `ChallengeTodayCard.swift`, `TrackerRow.swift`, `challenge.ts`, `tracker.ts`). Alle Fundstellen sind Zeilen dieses Stands. Wo ich etwas nicht belegen konnte, steht es in „Offene Annahmen“ und am Ende unter „Nicht belegt“. Eingefügt wird nach den Zielabschnitten unten; Reihenfolge der Abschnitte ist die der Spec.

**Vorab, was der Nachtrag grundsätzlich ändert.**

1. Der Schnitt umfasst jetzt auch S9 #177 (Wochenrhythmus): die drei vorhandenen S9-Paare kommen in die Tabellen; die Lücken stehen in B1, B2, D5.
2. E5 („Grenze“) und E7 („Bestand bleibt“) fallen. Alle UI-Klassen des Bereichs beziehen Lieferungen aus Paaren; neue Paare für Bestand `tracker_create` und für die Ziel-Stufe auf einen von Claude gelieferten Tracker.
3. Kein UI-Test des Bereichs setzt eine Sprache oder sucht über festen Text. Dafür braucht die App vier Dateien mit rund 22 neuen Zeilen (Grenze 250 Zeilen und 5 Dateien nicht berührt).
4. Kein stilles Überspringen mehr.

**Befund, den der Auftrag nicht kannte (belegt).**

- `server/test/mcp-write.test.ts` Z. 283: `if (… !(items[0]?.kind in KINDS)) continue; // nicht über ein Werkzeug ausdrückbar` mit `KINDS` nur für `exercise`, `program`, `breath` (Z. 274). Damit überspringt der Gleichlauf-Test **jede** `tracker`- und `challenge`-Datei unter `valid/` und `invalid/` ohne Meldung, obwohl `tracker_create` und `challenge_create` existieren. Das ist die größte stille Auslassung des Bereichs (siehe F).
- `Contracts/deliveries/vertrag/`: Dateiname und Schritt sind durch `server/test/vertrag.test.ts` Z. 123 bis 125 und `Scripts/test-vertrag.sh` Z. 213 bis 216 festgelegt (`s<N>-…` oder `zusatz-s<N>-…`, `step` = `S<N>`, N = 1 bis 11). Ein Paar für Bestand `tracker_create` (vor S1 entstanden) muss deshalb einem S-Schritt zugeordnet werden (Entscheidung E9).
- Alle sechs alten UI-Klassen und zwei weitere sind sprach- und textgebunden: `-AppleLanguages` in `ChallengeBeendenUITests.swift` Z. 85, `ChallengeHeuteKarteUITests.swift` Z. 99, `ChallengeQuelleUITests.swift` Z. 124 und 167, `ChallengeStufenUITests.swift` Z. 87, `ClaudeGewohnheitUITests.swift` Z. 74, `KarteFrageSkalaUITests.swift` Z. 81, `DayDetailHabitsUITests.swift` Z. 26, `HabitStripUITests.swift` Z. 24. Sieben davon lesen oder schreiben zudem Lieferungen von Hand (`hhhaven.delivery`, `"kind"`) oder aus `valid/`.

---

## Einfügen in „## Acceptance Criteria“

### Zu ersetzende Zeilen (Wortlaut neu)

- Einleitung des Abschnitts: „Eigene Nummern AC-G-1 bis AC-G-26“ wird „AC-G-1 bis AC-G-53“.
- **AC-G-1:** „Die zehn Paare der Tabelle „Paare“ tragen `delivery`“ wird „Die sechzehn Gewohnheiten-Paare (zehn aus Schritt S3 bis S8, sechs neue: fünf Bestand `tracker_create`, eines für die Ziel-Stufe auf einen Claude-Tracker) tragen `delivery`“. Zusätzliche Dienst-Tests (je Paar eine Kette): `testKetteBestandZaehlerInputErzeugtDelivery`, `testKetteBestandJaNeinInputErzeugtDelivery`, `testKetteBestandStufenInputErzeugtDelivery`, `testKetteBestandBewusstseinInputErzeugtDelivery`, `testKetteBestandVermeidenInputErzeugtDelivery`, `testKetteZielStufeAufClaudeTrackerInputErzeugtDelivery` (Letzterer über zwei Aufrufe, siehe AC-G-34).
- **AC-G-4:** Testname `testAllFilesEnthaeltDieZehnGewohnheitenPaare` heißt jetzt `testAllFilesEnthaeltDieSechzehnGewohnheitenPaare` (Umbenennung des roten Tests in `KetteGeruestUITests.swift`); Inhalt: `allFiles` enthält die sechzehn Gewohnheiten-Paare plus die drei S9-Paare.
- **AC-G-16:** Zusatz am Ende: „Die Lieferungen der sechs Fälle kommen aus den Paaren `zusatz-s6-bestand-*` (AC-G-39), nicht aus handgebautem JSON (`bestandDeliveryJSON` entfällt).“
- **AC-G-18 (E5 neu, ersetzt „Grenze“):** Ziel-Stufe auf Tracker: `builtin.noalc` wirkt in der Oberfläche (AC-G-31), `claude.<id>` wirkt in der Oberfläche (AC-G-34), `own.<uuid>` wird in App und Dienst mit zwei Lieferungen belegt, die sich nur in der Kennung unterscheiden (AC-G-34). Keine Grenze. Die Zeile „Grenze E5“ in der Tabelle entfällt (siehe Tabelle unten).
- **AC-G-19:** Tabelle um drei Zeilen: `testZielStufeAufUnbekanntenClaudeTrackerWirdAbgelehnt` (`claude.…` ohne Lieferung, Pfad `/items/0/stages/0/content/goal/trackerId`), `testWhyLeerWirdAbgelehnt`, `testWhyUeberDreihundertZeichenWirdAbgelehnt` (Pfad `/why`, siehe AC-G-35), `testFulfilledOhneAnswerWirdAbgelehnt` (Pfad `/items/0/fulfilled`, siehe AC-G-42). Aus „21 Ablehnungen“ werden 25.
- **AC-G-20:** Zusatz: „Je Angabe, die `/2` auslöst, ein eigener Test gegen die ältere App (AC-G-42 bis AC-G-45).“
- **AC-G-21 bis AC-G-23:** Zusatz: „Zusätzlich für S3 (AC-G-41) und S9 (vorhandene Tests `testWochenstandUeberstehtNeustart`, `testAktualisierungDreiAufZweiMalZeigtVonZwei`, `testRuecknahmeEntferntKarteAusHeute`).“ Die Aussage „Nur diese drei Paare tragen `update` und `withdraw`“ wird zu: „`s3-handy-beim-essen-weg`, `s6-schlaf-check`, `s7-dehnen-einfuehren`, `s8-meditation-einueben` und `s9-kraft-dreimal-die-woche` tragen `update` und `withdraw`; Regel: je Schritt genügt ein Paar (Entscheidung E12).“
- **AC-G-24 (ersetzt):** App-Code höchstens 250 Zeilen und höchstens 5 App-Dateien; erwartet rund 32 Zeilen (bisher rund 10, neu rund 22) in 4 Dateien: `ChallengeTodayCard.swift`, `TrackerRow.swift`, `TrackerEditorSheet.swift`, `DayDetailSheet.swift`; keine Funktion über 50 Zeilen; „Nicht anfassen“ ohne Diff gegen `origin/main`. Skript `Tests/release/test-233-umfang.sh`.
- **AC-G-25 (ersetzt Ausnahme (1) und (2)):** Ausnahmen für Kennungen und Werte, ausdrücklich: (1) die Kennungen `challengeSymbol`, `trackerStatus_<mode>`, `challengeMenuEnd_<itemId>`, `challengeEndConfirm_<itemId>`, `trackerQuickLog_awareness`, `trackerEditorDone`; (2) die `accessibilityValue` an `challengeMoment`, `challengeDayLabel`, `challengeStartsOn`, `challengeDoneState` (Skala), `challengeGoalLine_<itemId>`, `dayDetail.habitValue.<uuid>`; (3) Korrektur bei echtem Fehler, im Abschlusskommentar benannt. Prüfung: Diff der Swift-Dateien unter `Meditationstimer iOS/` zeigt außer (3) nur `accessibilityIdentifier`-/`accessibilityValue`-Zeilen samt der kleinen Hilfsvariable für `challengeGoalLine`; `Localizable.xcstrings` unverändert.
- **AC-G-26:** Die Klassenliste wird: `KarteFrageSkalaUITests`, `ChallengeHeuteKarteUITests`, `ChallengeStufenUITests`, `ChallengeQuelleUITests`, `ChallengeBeendenUITests`, `ClaudeGewohnheitUITests`, `HabitStripUITests`, `DayDetailHabitsUITests`, `KarteWocheUITests`, `KetteGeruestUITests` und die drei Kette-Klassen; dazu Unit `KarteWocheAnnahmeTests`, `ClaudeChallengeAnnahmeTests`, `ClaudeTrackerAnnahmeTests`, `WeekRhythmTests`, `ClaudeTrackerWirkungTests`. Die Durchlauf-Aussage bleibt.

### Neue Kriterien (am Ende der Langliste einfügen, hinter AC-G-26)

**Wirkung je Angabe, Lücken (A)**

- **AC-G-27 (Anzeige-Texte):** Jeder Anzeige-Text hat eine Variante mit anderem Wert an einem Paar, und der UI-Test vergleicht zwei Lieferungen, die sich nur in diesem Text unterscheiden: Grundfassung und Variante werden nacheinander gestartet (`uitest-reset-store`), verglichen wird der Wert der Kennung mit dem Wert aus der gelieferten Datei (gelieferte Daten, kein fester Text). Neue Varianten: `s3-handy-beim-essen-weg` `titel-andere` (`title`), `beschreibung-andere` (`description`), `impuls-text-andere` (`stages.0.content.impulses.0.text`); `s6-schlaf-check` `text-andere` (`text`), `name-andere` (`name`). Ebene UI, Datei `LeanHealthTimerUITests/KetteKarteUITests.swift`: `testVarianteTitelAendertDieKarte` (`challengeTitle`), `testVarianteBeschreibungAendertDenText` (`challengeDescription` vor dem Starttag), `testVarianteImpulsTextAendertDieAnzeige` (`challengeImpulseText`), `testVarianteFrageTextAendertDieKarte` (`challengeQuestionText`), `testVarianteNameAendertDenZeilennamenImTagesblatt` (Zeile in `dayDetail.habitRow.<uuid>`, Name über den gelieferten Text gefunden, O15). Ebene Dienst, Datei `server/test/kette-gewohnheiten.test.ts`: die Namenlisten in `testKetteVariantenErzeugenDeliveryHandyBeimEssenWeg` (neu: `moment-evening`, `symbol`, `titel-andere`, `beschreibung-andere`, `impuls-text-andere`, `nachfrage`) und `testKetteVariantenErzeugenDeliverySchlafCheck` (neu: `note-false`, `text-andere`, `name-andere`, `symbol-andere`) werden erweitert (geänderte rote Tests, keine neuen Namen).
- **AC-G-28 (Symbol bei tracker_create):** Das Symbol der Karte eines Karten-Trackers wirkt an zwei Lieferungen, die sich nur im Symbol unterscheiden. Variante `symbol-andere` an `s6-schlaf-check` (`symbol` → anderes Symbol, Dienst-Variantenzeile in `testKetteVariantenErzeugenDeliverySchlafCheck`). Ebene UI, Datei `KetteKarteUITests.swift`: `testVarianteSymbolSchlafCheckAendertDieKarte` (Wert von `challengeSymbol`, Karte `challengeCard_card-<itemId>`). `testKarteZeigtGeliefertesSymbol` bleibt als Grundfall.
- **AC-G-29 (Nachfrage vorhanden oder fehlt):** `impulses[].question` wirkt an zwei Lieferungen: Variante `nachfrage` an `s3-handy-beim-essen-weg` fügt `stages.0.content.impulses.0.question` hinzu. Ebene UI, Datei `KetteKarteUITests.swift`: `testVarianteNachfrageZeigtUeberschriftImBlatt` (Tipp auf `challengeCompleteButton`, dann `challengeSheetQuestion` vorhanden und mit dem gelieferten Wert; in der Grundfassung fehlt `challengeSheetQuestion`). Ebene Dienst: Namenliste von `testKetteVariantenErzeugenDeliveryHandyBeimEssenWeg` (siehe AC-G-27).
- **AC-G-30 (sechs Stufen):** Die Variante `stufen-sechs` an `s7-dehnen-einfuehren` wirkt am Bildschirm: `challengeDayLabel` trägt am ersten Tag den Wert `1/6 1/<Tage der ersten Stufe>`, die Zahl der Tage liest der Test aus `stages[0].days` der gelieferten Variante. Ebene UI, Datei `LeanHealthTimerUITests/KetteStufenplanUITests.swift`: `testVarianteStufenSechsZeigtSechsStufen`. Die Zeile „nur Dienst“ der Variantentabelle entfällt.
- **AC-G-31 (NoAlc füllt):** Eine Ziel-Stufe auf `builtin.noalc` füllt sich aus einem NoAlc-Eintrag und nicht aus einer Meditation; die Variante `quelle-meditation` an `zusatz-s8-noalc` kehrt das um. Muster: `KarteWocheUITests.swift` Z. 517 (`testQuelleTrackerFuelltKarteAusTagesergebnis`) samt Zeitzweig (vor 18 Uhr Ortszeit zählt der NoAlc-Tag für gestern, ab 18 Uhr für heute; O17). `tapNoAlcSteady()` wird aus `KarteWocheUITests.swift` in `KetteUITestCase.swift` gehoben. Ebene UI, Datei `LeanHealthTimerUITests/KetteZielStufeUITests.swift`: `testNoalcEintragFuelltTagDerZielStufe`, `testNoalcQuelleMeditationFuelltNichtAusNoalc`. Der bisherige `testNoalcKarteIstQuelleTracker` bleibt (Ziel-Zeile ohne Eintragen-Knopf).
- **AC-G-32 (Bewegung, Minuten):** Die Variante `minutes-andere` an `zusatz-s8-bewegung-am-tag` (20 → 30) wirkt am Bildschirm: Eine Workout-Sitzung von 20 Minuten füllt die Grundfassung und füllt die Variante nicht. Ebene UI, Datei `KetteZielStufeUITests.swift`: `testBewegungAmTagVarianteMinutesAndereFuelltNichtBei20Minuten` (Sitzung per `uitest-seed-session`, Art `workout`). Die Zeile „nur Dienst“ der Variantentabelle entfällt.
- **AC-G-33 (kind-impulse am Dienst):** Die Variante `kind-impulse` an `zusatz-s6-abendrueckblick` wird vom Dienst gegen `variant.delivery` verglichen, nicht nur auf `format` und `kind` geprüft. Ebene Dienst, Datei `server/test/kette-gewohnheiten.test.ts`: `testKetteVariantenErzeugenDeliveryAbendrueckblick` (Namenliste `kind-impulse`, Schleife `variantsGiveDelivery`). `testFassungKindImpulseIstZwei` bleibt.
- **AC-G-34 (goal.trackerId):** Die Kennung des Ziel-Trackers wirkt in allen drei Formen, ohne Grenze (E5 neu). (a) `claude.<id>`: Neues Paar `zusatz-s8-tracker-claude` (Ziel-Stufe auf den Tracker aus dem Paar `zusatz-s6-bestand-ja-nein`) mit Variante `quelle-noalc` (`goal.trackerId` → `builtin.noalc`); die Zahl der Lieferungen ist zwei (erst Tracker, dann Challenge). Ebene UI, Datei `KetteZielStufeUITests.swift`: `testZielStufeAufClaudeTrackerZeigtTrackerName` (Wert von `challengeGoalLine_<itemId>` ist `tracker:<Name des gelieferten Trackers>` in der Grundfassung und ein anderer Wert in der Variante `quelle-noalc`). Ebene Dienst, Datei `kette-gewohnheiten.test.ts`: `testKetteZielStufeAufClaudeTrackerInputErzeugtDelivery` (Aufruf 1 `tracker_create` aus `zusatz-s6-bestand-ja-nein`, Aufruf 2 `challenge_create` mit der zurückgegebenen `itemId` statt der Datei-Kennung, Vergleich über `chainWithTracker` und `normalized`), `testKetteVariantenErzeugenDeliveryZielStufeAufClaudeTracker`, `testZielStufeAufUnbekanntenClaudeTrackerWirdAbgelehnt` (Ablehnung mit Feldpfad `/items/0/stages/0/content/goal/trackerId`, Grund, Ausweg). Der Dienst nimmt `claude.<id>` einer wartenden oder abgeholten `tracker_create`-Lieferung an (Beleg `server/src/write-tools.ts` Z. 96 bis 100, `trackers: idsOf(entries, "tracker")` aus Abschrift und Lieferungen; Test `server/test/mcp-habit.test.ts` Z. 245 bis 252). (b) `own.<uuid>`: Zwei Lieferungen, die sich nur in der Kennung unterscheiden, in App und Dienst: Unit `LeanHealthTimerTests/ClaudeTrackerAnnahmeTests.swift` `testStoreApplyResolvesExistingOwnTrackerForGoalStage` (bekannt: angenommen, Name im Ziel) gegen `testStoreApplyRejectsUnknownOwnTrackerForGoalStage` (unbekannt: `TARGET_UNKNOWN`, nichts gespeichert); Dienst `challenge_create: Ziel-Stufe auf Tracker aus der Abschrift (Claude, eigen, builtin.noalc)` gegen `challenge_create: Ziel-Stufe auf unbekannten Tracker -> isError mit Pfad, nichts gespeichert` (`server/test/mcp-habit.test.ts` Z. 236 und 254). Eine UI-Fassung für `own.<uuid>` gibt es nicht: die Kennung des eigenen Trackers entsteht erst zur Laufzeit in der App und lässt sich vor dem Start nicht in eine Paar-Datei schreiben (offene Annahme O22, Rückfall dort). (c) `builtin.noalc`: AC-G-31.
- **AC-G-35 (why):** `why` ist Pflicht der Lieferung, 1 bis 300 Zeichen, eine Zeile (Prüfer `Contracts/validator/src/index.ts` Z. 63 mit `single(300)`, `rules.ts` Z. 25 bis 33; Schema `server/src/mcp.ts` Z. 64). Der Dienst lehnt leeres und zu langes `why` mit Feldpfad `/why`, Grund und Ausweg ab, nichts wird gespeichert (O18 zum Pfad). Ebene Dienst, Datei `server/test/kette-gewohnheiten.test.ts` (Hilfsfunktion `refused`, `challenge_create` und `tracker_create`, je Werkzeug im selben Test): `testWhyLeerWirdAbgelehnt` (nur Leerzeichen), `testWhyUeberDreihundertZeichenWirdAbgelehnt` (301 Zeichen). Die Zeilen `why` der Tabelle („nur Vermerk, keine Anzeige“) bleiben als Wirkung, dazu diese Ablehnung.

**S9 #177 im Schnitt (B)**

- **AC-G-36 (S9 in den Tabellen):** Die drei S9-Paare (`s9-kraft-dreimal-die-woche`, `zusatz-s9-wochenrueckblick-sonntag`, `zusatz-s9-dehnen-zweimal-die-woche`, mit `delivery`, Varianten, `update`, `withdraw`, ausgeliefert in #177) stehen in „Paare“ und je Angabe in „Angabe → Wirkungstest“ (`rhythm.unit`, `rhythm.times`, `answer.type auto`, `answer.goal.type`, `answer.goal.minutes`, `answer.goal.trackerId`, `fulfilled.rule`, `fulfilled.value`, `answer.note`, `answer.min`, `answer.max`), keine Zeile „fehlt“, alle Testnamen vorhanden. Ebene Skript, Datei `Tests/release/test-233-umfang.sh` (Tabellenprüfung wie AC-G-9).
- **AC-G-37 (S9, Ablehnungen am Dienst-Aufruf):** Jede Ablehnung, die heute nur der Prüfer zeigt (`Contracts/validator/test/karte-s9.test.ts` Z. 94 bis 193), steht zusätzlich als Dienst-Test mit Feldpfad, Grund, Ausweg und „nichts gespeichert“ (Hilfsfunktion `refused` in `server/test/karte-s9.test.ts` Z. 47). Ebene Dienst, Datei `server/test/karte-s9.test.ts`, je Fall ein Test (16, Pfad aus dem Prüfer): `testAutoOhneGoalWirdAbgelehnt` (`/items/0/answer/goal`), `testAutoMitSaboteurWirdAbgelehnt` (`/items/0/type`), `testGoalMinutenNullWirdAbgelehnt`, `testGoalMinutenEinhunderteinundachtzigWirdAbgelehnt` (beide `/items/0/answer/goal/minutes`), `testGoalTrackerOhneIdWirdAbgelehnt`, `testGoalTrackerUnbekanntWirdAbgelehnt` (beide `/items/0/answer/goal/trackerId`), `testGoalGemischtTrackerMitMinutenWirdAbgelehnt` (`/items/0/answer/goal/minutes`), `testGoalGemischtWorkoutMitTrackerIdWirdAbgelehnt` (`/items/0/answer/goal/trackerId`), `testGoalAnSkalaWirdAbgelehnt`, `testGoalAnNotizWirdAbgelehnt` (beide `/items/0/answer/goal`), `testAutoMitNoteWirdAbgelehnt` (`/items/0/answer/note`), `testAutoMitMinWirdAbgelehnt` (`/items/0/answer/min`), `testAutoMitMaxWirdAbgelehnt` (`/items/0/answer/max`), `testAutoMitTextWirdAbgelehnt` (`/items/0/text`), `testAtLeastAtMostAnNotizWirdAbgelehnt` (einer der Pfade `/items/0/fulfilled`, `…/fulfilled/rule`, `…/fulfilled/value`, wie im Prüfer-Test Z. 182 bis 185; beide Regeln im selben Test), `testAutoMitAtLeastWirdAbgelehnt` (`/items/0/fulfilled`). „`fulfilled.value` 0 und 6 bei Rhythmus“ ist schon AC-G-19 (`testFulfilledValueNullWirdAbgelehnt`, `testFulfilledValueSechsWirdAbgelehnt` mit wöchentlichem Rhythmus, `kette-gewohnheiten.test.ts` Z. 219 bis 225): kein neuer Test.
- **AC-G-38 (S9, Randwerte rhythm.times):** `rhythm.times` 1 und 7 wirken im Verhalten, und die Anzeige nutzt dieselbe Rechnung: `ChallengeTodayState.cardItems` ruft `WeekRhythm.progress(… times: rhythm.times …)` (`ChallengeTodayCard.swift` Z. 95), die Zeile `challengeWeekLine_<itemId>` zeigt `week.done`/`week.times` aus derselben `Progress` (Z. 354 bis 358). Ebene Unit, Datei `LeanHealthTimerTests/WeekRhythmTests.swift`: `testTimesOneReachedAfterOneDay`, `testTimesSevenNeedsSevenDays`. Ebene Dienst, Datei `server/test/karte-s9.test.ts`: `testRhythmEinsUndSiebenWerdenAngenommen` (beide Randwerte, Vertragsgrenze 1 bis 7, Gegenstück zu `testRhythmNullMalWirdAbgelehntMitFeldpfadUndAusweg` und `testRhythmAchtMalWirdAbgelehntMitFeldpfadUndAusweg`).

**Kette in allen UI-Klassen (C)**

- **AC-G-39 (kein handgeschriebenes JSON):** Alle UI-Klassen des Bereichs beziehen jede Lieferung über `ChainDelivery` aus einem Paar unter `Contracts/deliveries/vertrag/`: `ChallengeHeuteKarteUITests`, `ChallengeBeendenUITests`, `ChallengeStufenUITests`, `ChallengeQuelleUITests`, `KarteFrageSkalaUITests`, `ClaudeGewohnheitUITests`, `HabitStripUITests`, `DayDetailHabitsUITests`; sie erben von `KetteUITestCase` (Start, Neustart, Abbau, Health, keine Sprache). Neue Paare (alle mit Dienst-Kette, `input` erzeugt `delivery`): `zusatz-s6-bestand-zaehler` (Zähler, `dailyGoal` 6), `zusatz-s6-bestand-ja-nein`, `zusatz-s6-bestand-stufen` (drei Stufen; Variante `stufen-vier` mit vier Stufen), `zusatz-s6-bestand-bewusstsein` (Variante `name-andere`, anderer Name und damit andere `itemId`, für zwei Karten in der Gewohnheitsleiste), `zusatz-s6-bestand-vermeiden`, `zusatz-s8-tracker-claude`. Abgrenzung: `*AnnahmeTests` (Unit) lesen weiter `valid/` und `invalid/`, weil sie den Leser prüfen und nicht die Kette. Gerüsttests ohne App-Start (`KetteGeruestUITests`, Wegwerf-Eingaben) bleiben die einzige Ausnahme. Rücknahmen zum Aufräumen leitet `ChainDelivery` aus dem Paar ab (`Item.withdrawalJSON`: `withdraw.delivery`, sonst aus `delivery` gebaut); die Handbau-Funktion `withdrawal()` in `KetteUITestCase.swift` Z. 30 bis 36 entfällt. Ebene UI, Datei `KetteGeruestUITests.swift`: `testAbgeleiteteRuecknahmeGleichtDemDienst` (abgeleitete Rücknahme gleicht `withdraw.delivery` von `s6-schlaf-check` bis auf `deliveryId`). Ebene Dienst, Datei `server/test/kette-gewohnheiten.test.ts`: die sechs Ketten aus AC-G-1; Datei `server/test/kette-geruest.test.ts`: `testNormalizedErsetztClaudeTrackerReferenz`, `testChainWithTrackerErsetztDieKennungDesTrackers`. Umgebaute Tests: ChallengeHeuteKarteUITests 19, ChallengeBeendenUITests 5, ChallengeStufenUITests 4, ChallengeQuelleUITests 7, KarteFrageSkalaUITests 14, ClaudeGewohnheitUITests 8, HabitStripUITests 5, DayDetailHabitsUITests 3 (Namen unverändert, Zahlen laut `func test`-Zählung).
- **AC-G-40 (Skript, Kette):** `Tests/release/test-233-umfang.sh` schlägt fehl, wenn in den Dateien der Bereichsliste (AC-G-39 plus `KetteUITestCase.swift`, ohne `KetteGeruestUITests.swift` und `ChainDelivery.swift`) ein Lieferungs-Literal steht: `hhhaven.delivery`, `"kind"` als Zeichenkette in einem Wörterbuch, `Contracts/deliveries/valid`, `Contracts/deliveries/invalid`. Ebene Skript. Zusätzlich prüft es, dass jedes Paar der Schritte S3, S6, S7, S8, S9 mit Werkzeug `tracker_create` oder `challenge_create` ein `delivery` trägt.

**Echter Weg, Neustart, ältere App, Ändern, Zurücknehmen je Schritt (D)**

- **AC-G-41 (S3 #210):** Das Paar `s3-handy-beim-essen-weg` bekommt `update` (mit `startDate` „+1“ in `fields`, Änderung des Titels, Revision 2) und `withdraw`. Dienst, `kette-gewohnheiten.test.ts`: `testUpdateKarteHandyBeimEssenWeg`, `testWithdrawKarteHandyBeimEssenWeg` (Hilfsfunktionen `updateGivesDelivery`, `withdrawGivesDelivery`). UI, `KetteKarteUITests.swift`: `testHandyBeimEssenWegUpdateAendertTitel` (`challengeTitle` trägt nach `update.delivery` den neuen Titel), `testHandyBeimEssenWegWithdrawNimmtKarteAusHeute` (mit `assertNothingPlanned`), `testHandyBeimEssenWegUeberstehtNeustart` (Tag über das Blatt abschließen, Neustart ohne Lieferung, `challengeDoneState` bleibt). Das Beenden („Challenge beenden“) läuft über die neuen Kennungen in `ChallengeBeendenUITests` (AC-G-46).
- **AC-G-42 (S6 #173, ältere App je Angabe, Neustart):** Je Angabe der Karte, die Fassung `/2` auslöst, liefert der Dienst die Lieferung nicht an eine App mit Kopfzeile `1` (bleibt `waiting`), mit Kopfzeile `1,2` schon (Hilfsfunktion `onlyForVersion2`). Ebene Dienst, Datei `kette-gewohnheiten.test.ts`: `testFassungAnswerTypeNoteWartetBeiAlterApp` (`answer.type note`, Paar `zusatz-s6-dankbarkeit`), `testFassungKindQuestionWartetBeiAlterApp` (Paar `zusatz-s6-abendrueckblick`), `testFassungKindImpulseWartetBeiAlterApp` (Variante `kind-impulse`), `testFassungAnswerNoteWartetBeiAlterApp` (Paar `s6-schlaf-check` und Variante `note-false`). `fulfilled` ist allein nicht lieferbar: `testFulfilledOhneAnswerWirdAbgelehnt` (Pfad `/items/0/fulfilled`, Beleg `Contracts/validator/src/tracker.ts` Z. 150: ohne `answer` sind `text` und `fulfilled` verboten); mit `answer` hängt `fulfilled` an der Fassung von `answer`, ein eigener Test gegen die ältere App ist dort nicht herstellbar (jede Karte trägt `answer` und ist schon `/2`). Ebene UI, Datei `KetteKarteUITests.swift`: `testSchlafCheckAntwortUeberstehtNeustart` (Antwort 4 auf der Skala geben, Neustart ohne Lieferung, `challengeDoneState` mit Wert `4`).
- **AC-G-43 (S7 #175):** Ältere App für die zwei Zusatz-Paare und die Variante `stufen-sechs`; echter Abschluss eines Tages über den Neustart. Ebene Dienst, Datei `kette-gewohnheiten.test.ts`: `testFassungMeditationEinuebenS7WartetBeiAlterApp`, `testFassungAbendroutineWartetBeiAlterApp`, `testFassungStufenSechsWartetBeiAlterApp`. Ebene UI, Datei `KetteStufenplanUITests.swift`: `testStufenplanTagAbschlussUeberstehtNeustart` (Tag 1 über das Blatt abschließen, Neustart ohne Lieferung, `challengeDoneState` bleibt, `challengeDayLabel` unverändert).
- **AC-G-44 (S8 #213):** Ältere App für NoAlc und Bewegung (Meditation steht in `testFassungZielStufeS8IstZweiUndWartetBeiAlterApp`). Ebene Dienst, Datei `kette-gewohnheiten.test.ts`: `testFassungBewegungAmTagWartetBeiAlterApp`, `testFassungNoalcWartetBeiAlterApp`. Neustart, Ändern, Zurücknehmen für S8 stehen schon in AC-G-21 bis AC-G-23.
- **AC-G-45 (S9 #177, ältere App je Angabe):** Jede Angabe der Wochenkarte, die `/2` auslöst, wird einzeln gegen die ältere App geprüft, nicht gebündelt am Paar Kraft: `rhythm` an Skala und `rhythm` an Notiz, `fulfilled`, `goal` (schon `testGoalNurAnAppsMitFassung2`). Ebene Dienst, Datei `server/test/karte-s9.test.ts`: `testRhythmAnSkalaNurAnAppsMitFassung2` (Eingabe aus `s6-schlaf-check` plus `rhythm`), `testRhythmAnNotizNurAnAppsMitFassung2` (Eingabe aus `zusatz-s6-dankbarkeit` plus `rhythm`), `testFulfilledAtLeastNurAnAppsMitFassung2` (Eingabe aus `zusatz-s9-dehnen-zweimal-die-woche`, Variante `erfuellt-atleast-4`). Vorhanden und unverändert: `testRhythmNurAnAppsMitFassung2`, `testGoalNurAnAppsMitFassung2`. Begründung, warum drei und nicht mehr: `rhythm` und `fulfilled` gibt es nur zusammen mit `answer`, das für sich schon `/2` auslöst; der Test zeigt, dass die Lieferung mit der jeweiligen Angabe wartet, nicht dass die Angabe allein die Fassung hebt.

**Sprache und Kennungen (E)**

- **AC-G-46 (keine Sprache, kein fester Text):** Kein UI-Test des Bereichs setzt `-AppleLanguages` oder `-AppleLocale` oder sucht über festen Text; gefunden wird über Kennungen, ihre Werte und gelieferte Daten. Betrifft die Klassen aus AC-G-39. Neue Kennungen und Werte siehe Tabelle „Kennungen für Tests“ unter „Scope“. Ebene UI: Wirkung je Klasse über die vorhandenen Tests; neue Prüfung der Menüeinträge: `ChallengeBeendenUITests/testKarteHatNurBeendenImMenue` (Menü hat genau einen Eintrag, `challengeMenuEnd_<itemId>` da, `challengeMenuDelete_<itemId>` fehlt; Zählung ohne Text), `testChallengeBeendenUndNeustart` (Menü, `challengeMenuEnd_<itemId>`, `challengeEndConfirm_<itemId>`). Ausdrückliche Ausnahme: Die Prüfung `ClaudeGewohnheitUITests/testGelieferteGewohnheitErscheintOhneKennzeichen` sucht nach den Zeichenketten „von Claude“ und „from Claude“; das ist ein Negativbefund auf ein verbotenes Kennzeichen (PO 2026-11-30), kein Erwartungswert, und bleibt. `KarteFrageSkalaUITests/testKeineVorlageCheckInUndKeinBearbeitenBlatt` verliert die Textsuche nach „Check-in“; ihr Inhalt steht als Unit `LeanHealthTimerTests/ClaudeTrackerAnnahmeTests.swift` `testPresetsContainNoCheckIn` (Z. 738).
- **AC-G-47 (Skript, Sprache und Text):** `Tests/release/test-233-umfang.sh` schlägt fehl bei `AppleLanguages` oder `AppleLocale` in den Dateien der Bereichsliste (AC-G-40), bei Zugriffen mit Zeichenketten-Literal der Form `staticTexts["…"]`, `buttons["…"]` und bei `label == '…'` oder `label CONTAINS '…'` mit Literal; erlaubt ist allein die benannte Ausnahme „von Claude“ aus AC-G-46. Ebene Skript.

**Kein stilles Überspringen (F)**

- **AC-G-48 (Unit, Dienst, UI):** Kein Test des Bereichs überspringt eine Beispieldatei oder einen Fall still. Ebene Unit: `LeanHealthTimerTests/KarteWocheAnnahmeTests.swift` Z. 61 (`throw XCTSkip("\(file): kein Tracker")`) und `LeanHealthTimerTests/ClaudeChallengeAnnahmeTests.swift` Z. 832 (`throw XCTSkip("keine challenge")`) schlagen mit `XCTFail` fehl (Hilfsfunktionen `readCard`, `firstImpulse`; kein neuer Testname, geänderte Hilfen). Ebene Dienst, Datei `server/test/mcp-write.test.ts`: `server/test/mcp-write.test.ts` erweitert `KINDS` um `tracker` und `challenge` (Startdatum der Challenge „+1“ wie `challengeInputFrom`) und führt jede Datei unter `valid/` und `invalid/`, die der Test nicht ausführt, in einer festen Liste mit Grund (Konstante `SKIPPED`), die der Test gegen die tatsächlich übersprungenen Dateien vergleicht: `testGleichlaufUebersprungeneDateienSindFesteListe`. Die Liste wird im ersten Lauf festgelegt (O21). Ebene UI, Datei `LeanHealthTimerUITests/DayDetailHabitsUITests.swift` Z. 144 bis 146: `test_dayWithOnlyEmptyTrackers_doesNotOpenSheet` überspringt nicht mehr am Monatsersten, sondern nimmt wie `HabitStripUITests.otherDay` (Z. 49 bis 53) den folgenden Tag. Ebene UI, Datei `LeanHealthTimerUITests/LeanHealthTimerUITests.swift`: `testEditorSheetShowsHistoryLink` (Z. 2366), `testEditorSheetShowsIntegrationToggles` (Z. 2419), `testEditorSheetShowsHealthKitToggleForCompatibleTracker` (Z. 2464) schlagen fehl statt zu überspringen und legen ihren Tracker aus dem Paar `zusatz-s6-bestand-zaehler` an (O19). Namentlich bleibt: `LeanHealthTimerTests/TrackerSchemaMigrationTests.swift` Z. 137 (`TRACKER_FIXTURE_GENERATE nicht gesetzt`), ein bewusst abschaltbarer Generatorlauf, kein Prüffall; Grund und Name stehen im Abschlusskommentar. Die übrigen 25 `XCTSkip` in `LeanHealthTimerUITests.swift` (Bug 36, Workout, Meditation, Layout) liegen außerhalb des Bereichs und werden nicht angefasst; sie stehen nicht in der Liste.
- **AC-G-49 (Skript, XCTSkip):** `Tests/release/test-233-umfang.sh` schlägt fehl bei `XCTSkip` oder `t.skip` in den Dateien der Bereichsliste sowie in den drei benannten Funktionen von `LeanHealthTimerUITests.swift` (awk je `func`); erlaubt ist allein die Zeile `TRACKER_FIXTURE_GENERATE nicht gesetzt` in `TrackerSchemaMigrationTests.swift`. Ebene Skript.

**Nebenbefunde (G) und Abschluss (H)**

- **AC-G-50 (F004 und F006, Antwortart-Wechsel):** Der Dienst meldet bei einer nicht-textlichen Antwortart den richtigen Grund; die App nennt im Ablehnungstext den Ausweg; der Fall „nur Abschrift“ ist geprüft. Beleg: `server/src/write-tools.ts` Z. 221 bis 230 (`const now = … typeof fields.answer.type === "string" ? … : undefined`, danach „jetzt ohne Antwort“ für `answer: {type: 5}`); Korrektur: ist `answer.type` vorhanden und kein Text, gibt `answerTypeChange` `undefined` zurück und der Prüfer meldet `/items/0/answer/type` („ein Text“); Umfang 2 Zeilen in `server/src` (zählt nicht zur Grenze). Ebene Dienst, Datei `server/test/antwortart-wechsel.test.ts`: `testNichtTextAntwortartMeldetPrueferGrund` (Pfad `/items/0/answer/type`, Text enthält nicht „ohne Antwort“), `testAbschriftNurUebergehtDenVergleich` (höchste Fassung nur in der Abschrift, `source: "transcript"`: kein Vergleich, F006; Fixture wie `withTranscript` in `mcp-write.test.ts`, O20). Ebene Unit, Datei `LeanHealthTimerTests/ClaudeTrackerAnnahmeTests.swift`: `testChangingAnswerTypeRejectionNamesWayOut` (Ablehnungstext enthält „neuen itemId“; die App-Meldung steht in `ClaudeStore.swift` Z. 182: „liefere sie unter einer neuen itemId neu“, der Test hält sie fest).
- **AC-G-51 (Verbleib F001 bis F006, F008):** Der Abschlusskommentar von #233 nennt je Befund einen Verbleib (Tabelle in „Offene Annahmen“, O24); F005 wird durch das Skript geprüft: jede Datei `DOCS/artifacts/feat-233-wirkung-gewohnheiten/green-*.txt` trägt eine Zeile `Executed N tests` mit N ≥ 1 und ist eingecheckt. Ebene Skript, Datei `test-233-umfang.sh`. F003 wird im Test abgefangen: Ebene UI, Datei `KetteGeruestUITests.swift`: `testSeedListenSindParallel` (`KetteSeed` weist unterschiedlich lange Listen von Minuten und Tagen ab).
- **AC-G-52 (Abschluss, D1 bis D14 einzeln):** Der Abschlusskommentar von #233 nennt D1 bis D14 einzeln mit Beleg (Testname und Protokollzeile `Executed N tests`) und enthält die Tabelle „Angabe → Wirkungstest“ vollständig, einschließlich S9, ohne Zeile „fehlt“ und ohne Zeile „Grenze“, die keinen Test nennt. Ebene Skript: `test-233-umfang.sh` prüft die Tabelle und zusätzlich: kein Wort „Grenze“ in der Spalte Wirkung ohne Testnamen in der Spalte Ebene.
- **AC-G-53 (Reihenfolge, Lieferprobe):** Der erste rote Test bleibt die Lieferprobe (Paar `s7-dehnen-einfuehren`, Dienst und UI). Die zweite Lieferprobe dieses Nachtrags ist das neue Paar `zusatz-s8-tracker-claude` mit `zusatz-s6-bestand-ja-nein`: eine Lieferung von Claude mit einem Inhalt, den es vorher nie gab, die in der Karte ohne Zutun läuft. Ebene UI, Datei `KetteZielStufeUITests.swift`: `testZielStufeAufClaudeTrackerZeigtTrackerName`; Ebene Dienst: `testKetteZielStufeAufClaudeTrackerInputErzeugtDelivery`. Beide rot, weil Paare und Wert fehlen; der Rot-Beleg steht vor der Umsetzung im Issue.

### Neue Kriterien als Kurzliste (am Ende der Liste „Dieselben Kriterien als Liste“ einfügen)

- **AC-G-27 (Anzeige-Texte):** Titel, Beschreibung, Impulstext, Frage und Name wirken je an einer Variante.
- **AC-G-28 (Symbol tracker_create):** Symbol der Karte wirkt an einer Variante des Schlaf-Checks.
- **AC-G-29 (Nachfrage):** Impuls-Nachfrage vorhanden oder fehlt wirkt im Blatt.
- **AC-G-30 (sechs Stufen):** Variante `stufen-sechs` zeigt `1/6` am Bildschirm.
- **AC-G-31 (NoAlc füllt):** NoAlc-Eintrag füllt die Ziel-Stufe, Quelle Meditation nicht.
- **AC-G-32 (Bewegung Minuten):** 20 Minuten füllen die Grundfassung, nicht die Variante mit 30.
- **AC-G-33 (kind-impulse Dienst):** Variante `kind-impulse` wird gegen `variant.delivery` verglichen.
- **AC-G-34 (goal.trackerId):** `claude.<id>`, `own.<uuid>` und `builtin.noalc` wirken, ohne Grenze.
- **AC-G-35 (why):** Leeres und zu langes `why` werden am Dienst abgelehnt.
- **AC-G-36 (S9 in den Tabellen):** Paare und Angaben von S9 stehen in beiden Tabellen.
- **AC-G-37 (S9 Ablehnungen Dienst):** 16 Ablehnungen der Wochenkarte stehen als Dienst-Tests.
- **AC-G-38 (S9 times 1 und 7):** Randwerte von `rhythm.times` wirken (Unit, Dienst).
- **AC-G-39 (Kette überall):** Alle UI-Klassen des Bereichs nehmen Lieferungen aus Paaren.
- **AC-G-40 (Skript Kette):** Kein Lieferungs-Literal in den UI-Klassen des Bereichs.
- **AC-G-41 (S3 Weg):** Ändern, Zurücknehmen und Neustart für S3.
- **AC-G-42 (S6 alt, Neustart):** Ältere App je Angabe, Neustart mit Antwort für S6.
- **AC-G-43 (S7 alt, Abschluss):** Ältere App für S7, Tagesabschluss über den Neustart.
- **AC-G-44 (S8 alt):** Ältere App für NoAlc und Bewegung.
- **AC-G-45 (S9 alt):** Ältere App je Angabe der Wochenkarte.
- **AC-G-46 (Sprache und Text):** Kein UI-Test des Bereichs setzt eine Sprache oder sucht festen Text.
- **AC-G-47 (Skript Sprache):** Skript findet `AppleLanguages` und Textsuche in den Klassen des Bereichs.
- **AC-G-48 (Kein Überspringen):** Kein stilles `XCTSkip` oder `continue` im Bereich.
- **AC-G-49 (Skript XCTSkip):** Skript findet `XCTSkip` außer der benannten Zeile.
- **AC-G-50 (F004, F006):** Antwortart-Wechsel meldet den richtigen Grund und den Ausweg.
- **AC-G-51 (Nebenbefunde):** Verbleib je Befund F001 bis F006 und F008 im Abschlusskommentar.
- **AC-G-52 (Abschluss):** D1 bis D14 und die vollständige Tabelle stehen im Abschlusskommentar.
- **AC-G-53 (Lieferprobe):** Zweite Lieferprobe aus neuem Paar zuerst rot, dann grün.

---

## Einfügen in „## Maßstab #229 (AC-1 bis AC-16) und Epic #160 (D1 bis D14)“ (Zeilen ersetzen)

| Kriterium | Gegenstand | Betrifft diesen Schnitt | Beleg |
|---|---|---|---|
| AC-2 | Wirkung je Angabe | ja | AC-G-10 bis AC-G-18, AC-G-27 bis AC-G-38 |
| AC-3 | geschlossene Kette | ja, sechzehn Paare plus drei S9-Paare, alle UI-Klassen | AC-G-1 bis AC-G-5, AC-G-39, AC-G-40 |
| AC-4 | Neustart | ja, S3, S6, S7, S8 | AC-G-21, AC-G-41 bis AC-G-43 |
| AC-5 | ältere App | ja, je Angabe | AC-G-20, AC-G-42 bis AC-G-45 |
| AC-6 | Ändern und Zurücknehmen | ja, je Schritt ein Paar | AC-G-22, AC-G-23, AC-G-41 |
| AC-7a bis AC-7d | Nebenbefunde | Verbleib im Abschlusskommentar (F001 bis F006, F008) | AC-G-50, AC-G-51 |
| D1 | Lieferprobe zuerst | ja | AC-G-1, AC-G-53 |
| D4 | echter Weg | ja | AC-G-15, AC-G-21, AC-G-41 bis AC-G-43 |
| D5 | ältere App | ja | AC-G-20, AC-G-42 bis AC-G-45 |
| D8 | Ändern und Zurücknehmen | ja | AC-G-22, AC-G-23, AC-G-41 |
| D9 | Oberfläche und Sprache | ja (Kennungen, Werte, keine Sprache) | AC-G-25, AC-G-46, AC-G-47 |
| D13 | Nebenbefunde | ja (Verbleib je Befund) | AC-G-50, AC-G-51 |

Übrige Zeilen der Tabelle unverändert; Zeile „AC-9 bis AC-12“ bleibt „nein“.

---

## Einfügen in „## Paare unter `Contracts/deliveries/vertrag/`“

Absatz davor ersetzen: „Zehn Paare“ wird „Sechzehn Paare des Bereichs und drei S9-Paare (S9 #177, ausgeliefert, jetzt Teil des Schnitts)“. Der Satz „`update` und `withdraw` tragen nur die drei Paare“ wird: „`update` und `withdraw` tragen je Schritt ein Paar (E12): `s3-handy-beim-essen-weg`, `s6-schlaf-check`, `s7-dehnen-einfuehren`, `s8-meditation-einueben`, `s9-kraft-dreimal-die-woche`.“ Der Satz „Abweichung … Varianten, `update` und `withdraw` ohne Test würden nur mitgeschleppt“ bleibt für die übrigen Paare.

### Zeilen der Paar-Tabelle (ersetzen und ergänzen)

| Datei | Werkzeug | Inhalt | Stand |
|---|---|---|---|
| `s3-handy-beim-essen-weg` | `challenge_create` | 1 Stufe, 7 Impulse, `moment: day` | erweitern: `delivery`, sechs Varianten, `update`, `withdraw` |
| `s6-schlaf-check` | `tracker_create` | Skala, `note: true`, `fulfilled entered`, Frage | erweitern: `delivery`, vier Varianten, `update`, `withdraw` |
| `zusatz-s6-bestand-zaehler` | `tracker_create` | Zähler, `dailyGoal` 6, Ja/Nein-frei | neu: `delivery` (E9) |
| `zusatz-s6-bestand-ja-nein` | `tracker_create` | Ja/Nein, `type good` | neu: `delivery` |
| `zusatz-s6-bestand-stufen` | `tracker_create` | drei Stufen (Ruhig, Unruhig, Schwer) | neu: `delivery`, Variante `stufen-vier` |
| `zusatz-s6-bestand-bewusstsein` | `tracker_create` | Bewusstsein (`saboteur`, `awareness`) | neu: `delivery`, Variante `name-andere` |
| `zusatz-s6-bestand-vermeiden` | `tracker_create` | Vermeiden (`saboteur`, `avoidance`) | neu: `delivery` |
| `zusatz-s8-tracker-claude` | `challenge_create` | 1 Ziel-Stufe auf den Tracker aus `zusatz-s6-bestand-ja-nein` (Kennung der Datei) | neu: `delivery`, Variante `quelle-noalc` |
| `s9-kraft-dreimal-die-woche` | `tracker_create` | Wochenkarte `auto`, Workout 15 Minuten, 3-mal | ausgeliefert (#177): `delivery`, drei Varianten, `update`, `withdraw` |
| `zusatz-s9-wochenrueckblick-sonntag` | `tracker_create` | Wochenkarte mit Notiz | ausgeliefert: `delivery` |
| `zusatz-s9-dehnen-zweimal-die-woche` | `tracker_create` | Wochenkarte Skala, `fulfilled` | ausgeliefert: `delivery`, drei Varianten |

Die Zeilen der übrigen Paare (`zusatz-s6-abendrueckblick`, `zusatz-s6-dankbarkeit`, `s7-dehnen-einfuehren`, `s8-meditation-einueben`, vier neue `zusatz-s7-…`/`zusatz-s8-…`) bleiben unverändert.

### Zeilen der Variantentabelle (ergänzen; zwei Zeilen ersetzen)

Ersetzen (Zeile „nur Dienst“ wird UI-belegt):

| Paar | Variante | Geänderte Angabe | Test |
|---|---|---|---|
| `s7-dehnen-einfuehren` | `stufen-sechs` | `stages` auf sechs Stufen (Obergrenze) | UI `testVarianteStufenSechsZeigtSechsStufen` (AC-G-30); Dienst `testKetteVariantenErzeugenDeliveryDehnenEinfuehren` |
| `zusatz-s8-bewegung-am-tag` | `minutes-andere` | `stages.0.content.goal.minutes` 20 → 30 | UI `testBewegungAmTagVarianteMinutesAndereFuelltNichtBei20Minuten` (AC-G-32); Dienst `testKetteVariantenErzeugenDeliveryBewegungAmTag` |
| `zusatz-s8-noalc` | `quelle-meditation` | `stages.0.content.goal` → Meditation mit Minuten | UI `testNoalcQuelleMeditationFuelltNichtAusNoalc` (AC-G-31); Dienst `testKetteVariantenErzeugenDeliveryNoalc` |

Neu:

| Paar | Variante | Geänderte Angabe | Test |
|---|---|---|---|
| `s3-handy-beim-essen-weg` | `titel-andere` | `title` | UI `testVarianteTitelAendertDieKarte` (AC-G-27); Dienst `testKetteVariantenErzeugenDeliveryHandyBeimEssenWeg` |
| `s3-handy-beim-essen-weg` | `beschreibung-andere` | `description` | UI `testVarianteBeschreibungAendertDenText`; Dienst wie oben |
| `s3-handy-beim-essen-weg` | `impuls-text-andere` | `stages.0.content.impulses.0.text` | UI `testVarianteImpulsTextAendertDieAnzeige`; Dienst wie oben |
| `s3-handy-beim-essen-weg` | `nachfrage` | `stages.0.content.impulses.0.question` hinzugefügt | UI `testVarianteNachfrageZeigtUeberschriftImBlatt` (AC-G-29); Dienst wie oben |
| `s6-schlaf-check` | `text-andere` | `text` (Frage der Karte) | UI `testVarianteFrageTextAendertDieKarte` (AC-G-27); Dienst `testKetteVariantenErzeugenDeliverySchlafCheck` |
| `s6-schlaf-check` | `name-andere` | `name` | UI `testVarianteNameAendertDenZeilennamenImTagesblatt`; Dienst wie oben |
| `s6-schlaf-check` | `symbol-andere` | `symbol` | UI `testVarianteSymbolSchlafCheckAendertDieKarte` (AC-G-28); Dienst wie oben |
| `zusatz-s6-bestand-stufen` | `stufen-vier` | `levels` mit vier Stufen | UI `testBestandStufenZahlZeigtAnzahl` (AC-G-16); Dienst `testKetteVariantenErzeugenDeliveryBestandStufen` |
| `zusatz-s6-bestand-bewusstsein` | `name-andere` | `name` (andere `itemId`, zweite Karte in der Leiste) | UI `test_switchOn_cardVisible` und die Auswahl-Tests von `HabitStripUITests`; Dienst `testKetteVariantenErzeugenDeliveryBestandBewusstsein` |
| `zusatz-s8-tracker-claude` | `quelle-noalc` | `stages.0.content.goal.trackerId` → `builtin.noalc` | UI `testZielStufeAufClaudeTrackerZeigtTrackerName` (AC-G-34); Dienst `testKetteVariantenErzeugenDeliveryZielStufeAufClaudeTracker` |

Zusatz: Die Variante `kind-impulse` an `zusatz-s6-abendrueckblick` bekommt den Dienst-Test `testKetteVariantenErzeugenDeliveryAbendrueckblick` (AC-G-33) zusätzlich zu `testFassungKindImpulseIstZwei`.

S9-Varianten (ausgeliefert, unverändert): `s9-kraft-dreimal-die-woche` `quelle-meditation`, `minuten-20`, `quelle-tracker`; `zusatz-s9-dehnen-zweimal-die-woche` `ohne-rhythmus`, `erfuellt-atleast-4`, `erfuellt-atmost-2`; Dienst `testKetteVariantenErzeugenDelivery` in `server/test/karte-s9.test.ts`, UI `KarteWocheUITests`.

Hinweis zur Dienst-Kette von `zusatz-s8-tracker-claude`: `input.stages[0].content.goal.trackerId` trägt die feste Kennung aus `delivery.items[0].itemId` von `zusatz-s6-bestand-ja-nein`. Der Dienst-Test legt zuerst den Tracker an, ersetzt in der Eingabe die Kennung durch die zurückgegebene `itemId` und lässt `normalized` die Tracker-Referenz in beiden Lieferungen auf `TRACKER` setzen (`kette.ts` Z. 61 bis 71 wird erweitert, O23). In der App liefert der UI-Test zuerst den Tracker aus dem Paar, dann ohne Zurücksetzen die Challenge.

---

## Einfügen in „## Angabe → Wirkungstest (Abnahmekriterium des Issues)“

Vorgabe zur Prüfung: keine Zeile mit „Grenze“ in der Wirkungsspalte ohne Testnamen in der dritten Spalte (AC-G-52). Die Zeile „`goal.trackerId` `own.<uuid>`, `claude.<id>` | **Grenze** (E5)“ der Tabelle `challenge_create` **entfällt**. Die Zeilen `why` (beide Tabellen) lauten neu, die übrigen Zeilen unten **ersetzen** die Zeile gleicher Angabe oder kommen **neu** dazu.

**`tracker_create`: ersetzen**

| Angabe | Wirkung / Ablehnung / Grenze | Ebene und Test |
|---|---|---|
| `name` | Zeilenname im Tagesblatt und in der Liste; zwei Lieferungen, nur der Name verschieden | UI `testVarianteNameAendertDenZeilennamenImTagesblatt`; Bestand `testGelieferteGewohnheitErscheintOhneKennzeichen` |
| `symbol` | Symbol der Karte; zwei Lieferungen, nur das Symbol verschieden | UI `testVarianteSymbolSchlafCheckAendertDieKarte`, `testKarteZeigtGeliefertesSymbol` |
| `text` | die Frage der Karte; zwei Lieferungen, nur die Frage verschieden | UI `testVarianteFrageTextAendertDieKarte`; Bestand `testWortlautKarteSkala` |
| `why` | Pflichtfeld der Lieferung (1 bis 300 Zeichen), keine Anzeige; leer und zu lang werden abgelehnt (Pfad `/why`) | Dienst `testWhyLeerWirdAbgelehnt`, `testWhyUeberDreihundertZeichenWirdAbgelehnt`, `testKetteSchlafCheckInputErzeugtDelivery` |
| `answer.type` `note` | Notiz-Karte; Fassung `/2`, ältere App bekommt sie nicht | UI `testDankbarkeitKarteMitNotiz`; Dienst `testFassungNotizIstZwei`, `testFassungAnswerTypeNoteWartetBeiAlterApp` |
| `answer.note` (Skala) | Notizfeld an/aus; `/2` | UI `testVarianteNoteFalseZeigtKeinNotizfeld`; Dienst `testFassungAnswerNoteWartetBeiAlterApp` |
| `fulfilled` ohne `answer` | **Ablehnung** `/items/0/fulfilled` (nie allein lieferbar) | Dienst `testFulfilledOhneAnswerWirdAbgelehnt`; Bestand Prüfer `fulfilled ohne answer wird abgelehnt` |
| `fulfilled.rule entered` | Wirkung im Verhalten; an Skala mit `answer`, `/2` | Unit `testEnteredGleichFehlendeFulfilledRegel`; Dienst `testFassungAnswerNoteWartetBeiAlterApp` |
| `rhythm.unit` | nur `week`; Wochenzeile statt „täglich“ | UI `testWochenzeileGegenTaeglich`; Dienst `testRhythmUnitDayWirdAbgelehnt` |
| `rhythm.times` | 1 bis 7; Zeile `x von N` | UI `testZweiGegenDreiMalZeigtVonZweiGegenVonDrei`; Unit `testTimesOneReachedAfterOneDay`, `testTimesSevenNeedsSevenDays`; Dienst `testRhythmNullMalWirdAbgelehntMitFeldpfadUndAusweg`, `testRhythmAchtMalWirdAbgelehntMitFeldpfadUndAusweg`, `testRhythmEinsUndSiebenWerdenAngenommen` |
| `rhythm` ohne `answer` | **Ablehnung** | Dienst `testRhythmOhneAnswerWirdAbgelehnt` |
| `rhythm` an Skala und Notiz, ältere App | Lieferung wartet bei Kopfzeile `1` | Dienst `testRhythmAnSkalaNurAnAppsMitFassung2`, `testRhythmAnNotizNurAnAppsMitFassung2`, `testRhythmNurAnAppsMitFassung2` |
| `answer.type` `auto` | Karte füllt sich aus der Quelle, Wochenstand | UI `testKraftDreimalDieWocheZeigtNullVonDrei`, `testWochenstandUeberstehtNeustart`; Dienst `testKraftWirdAngenommen`, `testAutoOhneRhythmWirdAbgelehnt`, `testAutoOhneGoalWirdAbgelehnt`, `testAutoMitSaboteurWirdAbgelehnt` |
| `answer.goal.type` | Quelle Workout gegen Meditation | UI `testQuelleWorkoutGegenMeditation`; Unit `testWorkoutSourceIgnoresMeditationMinutes`, `testMeditationSourceIgnoresWorkoutMinutes`; Dienst `testAutoZielUnbekannterTypWirdAbgelehnt`, `testGoalNurAnAppsMitFassung2` |
| `answer.goal.minutes` | Schwelle der Sitzung; 1 bis 180 | UI `testMinutenFuenfzehnGegenZwanzig`; Unit `testFifteenMinutesFulfillDay`, `testFourteenMinutesDoNotFulfillDay`; Dienst `testGoalMinutenNullWirdAbgelehnt`, `testGoalMinutenEinhunderteinundachtzigWirdAbgelehnt` |
| `answer.goal.trackerId` | Quelle Tracker (NoAlc); fehlt oder unbekannt wird abgelehnt | UI `testQuelleTrackerFuelltKarteAusTagesergebnis`; Dienst `testKarteQuelleTrackerWirdAngenommen`, `testGoalTrackerOhneIdWirdAbgelehnt`, `testGoalTrackerUnbekanntWirdAbgelehnt`, `testGoalGemischtTrackerMitMinutenWirdAbgelehnt`, `testGoalGemischtWorkoutMitTrackerIdWirdAbgelehnt` |
| `answer.goal` an Skala oder Notiz | **Ablehnung** `/items/0/answer/goal` | Dienst `testGoalAnSkalaWirdAbgelehnt`, `testGoalAnNotizWirdAbgelehnt` |
| `answer.note`, `answer.min`, `answer.max`, `text` bei `auto` | **Ablehnung** (keine Wirkung bei `auto`) | Dienst `testAutoMitNoteWirdAbgelehnt`, `testAutoMitMinWirdAbgelehnt`, `testAutoMitMaxWirdAbgelehnt`, `testAutoMitTextWirdAbgelehnt` |
| `fulfilled.rule` `atLeast`, `atMost` | nur mit `rhythm` und Skala: Wirkung; an Notiz oder `auto` Ablehnung | UI `testErfuelltRegelBeiEintragDrei`, `testErfuelltRegelBeiEintragZwei`; Unit `testScaleAtLeastThreeRule`, `testScaleAtMostRule`; Dienst `testAtLeastAnTaeglicherKarteWirdAbgelehnt`, `testAtLeastAtMostAnNotizWirdAbgelehnt`, `testAutoMitAtLeastWirdAbgelehnt`, `testAutoMitFulfilledWirdAbgelehnt`, `testFulfilledAtLeastNurAnAppsMitFassung2` |
| `fulfilled.value` | 1 bis 5; Grenzwert der Erfüllung | Unit `testAtLeastAtMostBoundary`; Dienst `testFulfilledValueNullWirdAbgelehnt`, `testFulfilledValueSechsWirdAbgelehnt` |
| `mode` Ja/Nein, Stufen, Bewusstsein, Vermeiden, Zähler | Statusanzeige je Modus; Lieferung aus den Bestand-Paaren | UI `testBestandJaNeinZeigtStatus`, `testBestandStufenZeigtStatus`, `testBestandBewusstseinZeigtStatus`, `testBestandVermeidenZeigtStatus`, `testBestandTagesZielZeigtZaehlerStand`; Dienst `testKetteBestandJaNeinInputErzeugtDelivery`, `testKetteBestandStufenInputErzeugtDelivery`, `testKetteBestandBewusstseinInputErzeugtDelivery`, `testKetteBestandVermeidenInputErzeugtDelivery`, `testKetteBestandZaehlerInputErzeugtDelivery` |
| `levels` | Anzahl der Stufen; zwei Lieferungen mit drei und vier Stufen | UI `testBestandStufenZahlZeigtAnzahl`; Dienst `testKetteVariantenErzeugenDeliveryBestandStufen` |

Die übrigen Zeilen (`type good`, `type saboteur` mit Skala oder Notiz, `answer.type scale`, `answer.type check/count/levels`, `impulses`, `answer.min/max`, `dailyGoal`, `joker`, `dayStartHour`, `answer` mit `mode`/`levels`/…) bleiben; Zeile `answer.goal` und Zeile `answer.type auto` und Zeile `rhythm` der alten Fassung entfallen zugunsten der Zeilen oben.

**`challenge_create`: ersetzen und ergänzen**

| Angabe | Wirkung / Ablehnung / Grenze | Ebene und Test |
|---|---|---|
| `title` | Titel der Karte; zwei Lieferungen, nur der Titel verschieden | UI `testVarianteTitelAendertDieKarte`, `testHandyBeimEssenWegUpdateAendertTitel` |
| `symbol` | Symbol der Karte; zwei Lieferungen | UI `testVarianteSymbolAendertDieAnzeige` |
| `description` | Text vor dem Starttag; zwei Lieferungen, nur der Text verschieden | UI `testBeschreibungErscheintVorDemStarttag`, `testBeschreibungVerschwindetAmStarttag`, `testVarianteBeschreibungAendertDenText` |
| `startDate` | Starttag; Anzeige „Startet am“ trägt das Datum als Wert; Fenster am Dienst | UI `testBeschreibungVerschwindetAmStarttag`, `testStufe2NachDreiTagen`; Dienst `testUpdateOhneStartdatumWirdAbgelehnt` |
| `stages[].days`, Stufenzahl | Anzeige „Stufe x von y · Tag x von y“ (Wert der Kennung); sechs Stufen | UI `testStufe1Von3AusDerKette`, `testStufe2NachDreiTagen`, `testLetzterTagDerLetztenStufe`, `testVarianteStufenzahlZwei`, `testVarianteStufenSechsZeigtSechsStufen` |
| `impulses[].text` | Impuls des Tages; zwei Lieferungen | UI `testStufe1Von3AusDerKette`, `testVarianteImpulsTextAendertDieAnzeige` |
| `impulses[].question` | Nachfrage als Überschrift im Blatt, vorhanden gegen fehlt | UI `testVarianteNachfrageZeigtUeberschriftImBlatt`; Bestand UI `testSheetShowsQuestionAsHeading` |
| `impulses[].kind` `impulse` | Impuls des Tages, Fassung `/2`; Dienst vergleicht gegen `variant.delivery` | UI `testVarianteKindImpulseZeigtImpulsText`; Dienst `testKetteVariantenErzeugenDeliveryAbendrueckblick`, `testFassungKindImpulseIstZwei`, `testFassungKindImpulseWartetBeiAlterApp` |
| `impulses[].kind` `question` | Frage des Tages, Fassung `/2`, ältere App bekommt sie nicht | UI `testAbendrueckblickZeigtMomentAbend`; Dienst `testFassungKindQuestionIstZwei`, `testFassungKindQuestionWartetBeiAlterApp` |
| `goal.type` `meditation`, `workout` | füllt sich aus Sitzung; Stufenplan und Ziel-Stufe ältere App | UI `testSitzungFuelltTagDerZielStufe`, `testBewegungAmTagFuelltNachWorkout`, `testBewegungAmTagMeditationZaehltNicht`; Dienst `testFassungBewegungAmTagWartetBeiAlterApp`, `testFassungMeditationEinuebenS7WartetBeiAlterApp`, `testFassungAbendroutineWartetBeiAlterApp`, `testFassungStufenSechsWartetBeiAlterApp` |
| `goal.minutes` | Schwelle der Sitzung; zwei Lieferungen (2 gegen 3, 20 gegen 30) | UI `testZuWenigMinutenFuelltNicht`, `testVarianteMinutesAendertSchwelle`, `testBewegungAmTagVarianteMinutesAndereFuelltNichtBei20Minuten` |
| `goal.trackerId` `builtin.noalc` | Tracker NoAlc füllt den Tag, Quelle Meditation nicht; im Prüfer immer bekannt (E4) | UI `testNoalcKarteIstQuelleTracker`, `testNoalcEintragFuelltTagDerZielStufe`, `testNoalcQuelleMeditationFuelltNichtAusNoalc`; Dienst `testKetteNoalcInputErzeugtDelivery`, `testFassungNoalcWartetBeiAlterApp`; Prüfer `knownTrackers fehlt: builtin.noalc ist immer bekannt` |
| `goal.trackerId` `claude.<id>` | Ziel-Zeile trägt den Namen des gelieferten Trackers; unbekannte Kennung wird abgelehnt | UI `testZielStufeAufClaudeTrackerZeigtTrackerName`; Dienst `testKetteZielStufeAufClaudeTrackerInputErzeugtDelivery`, `testKetteVariantenErzeugenDeliveryZielStufeAufClaudeTracker`, `testZielStufeAufUnbekanntenClaudeTrackerWirdAbgelehnt`; Unit `testApplyChallengeResolvesBuiltinOwnAndClaudeTracker` |
| `goal.trackerId` `own.<uuid>` | bekannt: angenommen mit Name; unbekannt: Ablehnung `TARGET_UNKNOWN` bzw. Pfad `/items/0/stages/0/content/goal/trackerId` | Unit `testStoreApplyResolvesExistingOwnTrackerForGoalStage`, `testStoreApplyRejectsUnknownOwnTrackerForGoalStage`; Dienst `challenge_create: Ziel-Stufe auf Tracker aus der Abschrift (Claude, eigen, builtin.noalc)`, `challenge_create: Ziel-Stufe auf unbekannten Tracker -> isError mit Pfad, nichts gespeichert` |
| `why` | Pflichtfeld der Lieferung, keine Anzeige; leer und zu lang werden abgelehnt | Dienst `testWhyLeerWirdAbgelehnt`, `testWhyUeberDreihundertZeichenWirdAbgelehnt`, `testKetteDehnenEinfuehrenInputErzeugtDelivery` |
| Neustart, Ändern, Zurücknehmen je Schritt | S3, S6, S7, S8, S9 | UI `testHandyBeimEssenWegUeberstehtNeustart`, `testSchlafCheckAntwortUeberstehtNeustart`, `testStufenplanTagAbschlussUeberstehtNeustart`, `testZielStufeUeberstehtNeustart`, `testHandyBeimEssenWegUpdateAendertTitel`, `testHandyBeimEssenWegWithdrawNimmtKarteAusHeute`; Dienst `testUpdateKarteHandyBeimEssenWeg`, `testWithdrawKarteHandyBeimEssenWeg` |

---

## Einfügen in „## Scope“

**Summe (ersetzt):** App-Code 4 Dateien, rund 32 Zeilen (bisher 2 Dateien, rund 10; neu rund 22 in `ChallengeTodayCard.swift`, `TrackerRow.swift`, `TrackerEditorSheet.swift`, `DayDetailSheet.swift`). Die Grenze von 250 Zeilen und 5 Dateien ist nicht berührt; sie wäre es erst bei einer fünften Datei mit mehr als 200 Zeilen. Dienst 8 Dateien (7 Test, `write-tools.ts` mit 2 Zeilen, `forms.ts`), Prüfer 5 Dateien (unverändert), Tests App 20 Dateien (davon 3 neue Kette-Klassen, 1 neue Unit-Klasse, 8 umgebaute alte UI-Klassen, 4 Unit-Klassen mit kleinen Änderungen, `LeanHealthTimerUITests.swift`), Skript 1, Contracts 16 Paare plus 3 S9-Paare (6 neu, 5 erweitert), Doku 3 Dateien.

### App-Code (ersetzt, zählt zur Grenze)

Neue Zeilen (zu den vorhandenen rund 10 in `ChallengeTodayCard.swift` Z. 252, 259 bis 260, 276 bis 280, 398 bis 399 und `TrackerRow.swift` Z. 127, 177):

| Datei | Stelle | Kennung / Wert | Zeilen | Ersetzt (Fundstelle des Tests) |
|---|---|---|---|---|
| `Meditationstimer iOS/Tracker/ChallengeTodayCard.swift` | Z. 289 (Menüeintrag „Challenge beenden“) | Kennung `challengeMenuEnd_<itemId>` | 1 | Text „Challenge beenden“: `ChallengeBeendenUITests` Z. 129, 254, 258; `ChallengeQuelleUITests` Z. 347, 350, 373; `ChallengeStufenUITests` Z. 185, 187; `KarteFrageSkalaUITests` Z. 425 |
| `ChallengeTodayCard.swift` | Z. 298 (Knopf „End“ der Rückfrage) | Kennung `challengeEndConfirm_<itemId>` | 1 | `questionButton("Beenden")`: `ChallengeBeendenUITests` Z. 145, 201, 226; `ChallengeQuelleUITests` Z. 376; `ChallengeStufenUITests` Z. 197 |
| `ChallengeTodayCard.swift` | Z. 234 (`challengeStartsOn`) | Wert `item.startDate` (`yyyy-MM-dd`) | 1 | Text „Startet am …“: `ChallengeHeuteKarteUITests` Z. 302; `ChallengeBeendenUITests` Z. 198 |
| `ChallengeTodayCard.swift` | Z. 329 (`challengeDoneState`, Karte) | Wert Skalenzahl (`item.scaleValue`), leer sonst | 1 | „✓ 4 von 5“: `KarteFrageSkalaUITests` Z. 210, 221, 242, 324 |
| `ChallengeTodayCard.swift` | Z. 389 (`challengeGoalLine_<itemId>`) | Wert `meditation:<Min>`, `workout:<Min>`, `tracker:<Name>` (kleine Hilfsvariable `goalValue`) | 4 | `goal.label.contains("10")`: `ChallengeQuelleUITests` Z. 244; AC-G-34 |
| `Meditationstimer iOS/Tracker/TrackerRow.swift` | Z. 457 (Knopf „Notice“ bei `awareness`) | Kennung `trackerQuickLog_awareness` | 1 | Text „Hinweis“ oder „Notice“: `HabitStripUITests` Z. 108 |
| `Meditationstimer iOS/Tracker/TrackerEditorSheet.swift` | Z. 198 (Knopf „Done“) | Kennung `trackerEditorDone` | 1 | Text „Fertig“ oder „Done“: `HabitStripUITests` Z. 138 |
| `Meditationstimer iOS/Views/DayDetailSheet.swift` | Z. 463 und 478 (`dayDetail.habitValue.<uuid>`) | Wert `filled` bzw. `empty` | 2 | Text „kein Eintrag“: `DayDetailHabitsUITests` Z. 119 |

Das ergibt 12 Zeilen; mit Zeilenumbrüchen an den bestehenden Aufrufen (Änderung zählt als Löschen plus Hinzufügen im Skript, `test-233-umfang.sh` Z. 34) höchstens 22. Gesamt mit dem Bestand höchstens 32 Zeilen in 4 Dateien.

Ohne neue Kennung ersetzbar (belegt, nichts zu bauen): „Heute“-Überschrift (`challengeTodaySection`, Existenz), „Tag 1 von 7“ und „7 Tage“ (Wert von `challengeDayLabel`: `1/7` bzw. `0/7`, `ChallengeTodayCard.swift` Z. 277 bis 280), „Tagsüber“ (Wert von `challengeMoment`), „Abschließen“ und „Erledigt“ (Existenz), „Löschen“, „Tracker löschen?“ (`challengeMenuDelete_<itemId>` Z. 287, `challengeDeleteConfirm_<itemId>` Z. 304, schon aus #229), „Tracker“-Überschrift als Beweis „Reiter offen“ (`app.tabBars.buttons.element(boundBy: 2).isSelected`), „ausgewählt“ an der Gewohnheitskarte (`isSelected`, die Tests prüfen es schon in `HabitStripUITests` Z. 225, 254), „Zusammenfassung“ (`dayDetail.habitsSection`, `DayDetailSheet.swift` Z. 153), „Check-in“ (Unit `testPresetsContainNoCheckIn`), „4 von 5“ im Tagesblatt (Ziffern aus dem Wert lesen: `numbers(in:)` wie `ClaudeGewohnheitUITests` Z. 163), „Doomscrolling“ und „Snacking“ aus dem Vorlagenblatt (Namen kommen aus den Bestand-Paaren).

### Dienst (ergänzen)

| Datei | Änderung |
|---|---|
| `server/test/kette.ts` | MODIFY: `normalized` ersetzt Tracker-Referenzen `claude.…` in `goal.trackerId` durch `TRACKER`; neuer Helfer `chainWithTracker(t, trackerFile, challengeFile)`; Helfer für Update und Rücknahme, falls nötig (O8) |
| `server/test/kette-geruest.test.ts` | MODIFY: `testNormalizedErsetztClaudeTrackerReferenz`, `testChainWithTrackerErsetztDieKennungDesTrackers` |
| `server/test/kette-gewohnheiten.test.ts` | MODIFY: 25 neue Tests (6 Ketten, 4 Varianten-Tests, 2 Update und Rücknahme S3, 1 unbekannter Claude-Tracker, 2 `why`, 5 S6 alt, 3 S7 alt, 2 S8 alt); Namenlisten der Tests für S3 und S6 erweitert |
| `server/test/karte-s9.test.ts` | MODIFY: 20 neue Tests (16 Ablehnungen, 1 Randwerte, 3 alte App) |
| `server/test/antwortart-wechsel.test.ts` | MODIFY: `testNichtTextAntwortartMeldetPrueferGrund`, `testAbschriftNurUebergehtDenVergleich` |
| `server/test/mcp-write.test.ts` | MODIFY: `KINDS` um `tracker`, `challenge`; feste Liste `SKIPPED` mit Grund; `testGleichlaufUebersprungeneDateienSindFesteListe` |
| `server/src/write-tools.ts` | MODIFY: `answerTypeChange` ohne Vergleich bei nicht-textlichem `answer.type` (2 Zeilen, F004) |
| `server/src/forms.ts` | unverändert gegenüber dem Plan (ein Satz zu E1 und E4) |

### Tests App (ergänzen)

| Datei | Änderung |
|---|---|
| `LeanHealthTimerUITests/ChainDelivery.swift` | MODIFY: `Item.withdrawalJSON` (aus `withdraw.delivery` oder aus `delivery` abgeleitet) |
| `LeanHealthTimerUITests/KetteUITestCase.swift` | MODIFY: Handbau-Funktion `withdrawal()` entfällt, Abbau nimmt `Item.withdrawalJSON`; `tapNoAlcSteady()` und Hilfen der alten Klassen werden aufgenommen |
| `LeanHealthTimerUITests/KetteGeruestUITests.swift` | MODIFY: `testAbgeleiteteRuecknahmeGleichtDemDienst`, `testSeedListenSindParallel`, Umbenennung `testAllFilesEnthaeltDieSechzehnGewohnheitenPaare` |
| `LeanHealthTimerUITests/KetteKarteUITests.swift` | MODIFY: 11 neue Tests (zu den 14 geplanten, zusammen 25) |
| `LeanHealthTimerUITests/KetteStufenplanUITests.swift` | MODIFY: 2 neue Tests (zusammen 10) |
| `LeanHealthTimerUITests/KetteZielStufeUITests.swift` | MODIFY: 4 neue Tests (zusammen 14) |
| `LeanHealthTimerUITests/ChallengeHeuteKarteUITests.swift`, `ChallengeBeendenUITests.swift`, `ChallengeStufenUITests.swift`, `ChallengeQuelleUITests.swift`, `KarteFrageSkalaUITests.swift`, `ClaudeGewohnheitUITests.swift`, `HabitStripUITests.swift`, `DayDetailHabitsUITests.swift` | MODIFY: von `KetteUITestCase` erben, Lieferungen aus Paaren, keine Sprache, keine Textsuche (AC-G-39, AC-G-46); `ClaudeGewohnheitUITests` bekommt seine sechs Fälle aus den Bestand-Paaren |
| `LeanHealthTimerUITests/LeanHealthTimerUITests.swift` | MODIFY: drei Tests ohne `XCTSkip` (Z. 2366, 2419, 2464), Tracker aus dem Paar `zusatz-s6-bestand-zaehler` |
| `LeanHealthTimerTests/KarteWocheAnnahmeTests.swift`, `ClaudeChallengeAnnahmeTests.swift` | MODIFY: `XCTFail` statt `XCTSkip` (Z. 61, 832) |
| `LeanHealthTimerTests/WeekRhythmTests.swift` | MODIFY: 2 Tests (AC-G-38) |
| `LeanHealthTimerTests/ClaudeTrackerAnnahmeTests.swift` | MODIFY: `testChangingAnswerTypeRejectionNamesWayOut` |
| `Tests/release/test-233-umfang.sh` | MODIFY: fünf neue Prüfungen (AC-G-40, AC-G-47, AC-G-49, AC-G-51, AC-G-52) |

### Contracts (ersetzt)

Fünf Dateien erweitert (`s3-handy-beim-essen-weg.json` mit `update`, `withdraw` und vier Varianten, `s6-schlaf-check.json` um drei Varianten, `s7-dehnen-einfuehren.json`, `s8-meditation-einueben.json`, `zusatz-s6-abendrueckblick.json`, `zusatz-s6-dankbarkeit.json` wie geplant); zehn Dateien neu (vier wie geplant, dazu `zusatz-s6-bestand-zaehler.json`, `-ja-nein.json`, `-stufen.json`, `-bewusstsein.json`, `-vermeiden.json` und `zusatz-s8-tracker-claude.json`); S9-Paare unverändert; die `invalid/`-Datei wie geplant.

### Doku (ergänzen)

`Meditationstimer iOS/CLAUDE.md` nennt die neuen Kennungen und Werte (unter „Tageskarte“, kein neuer Abschnitt, Wurzel-`CLAUDE.md` unverändert, AC-8 des Vertragsskripts). `DOCS/vertrag/lieferformat.md`: der Satz zur Grenze E5 wird ersetzt durch: „Ziel einer Stufe auf einen Tracker: `builtin.noalc` ist immer bekannt; `claude.<id>` gilt, wenn der Tracker in einer Lieferung oder der Abschrift steht; `own.<uuid>` gilt, wenn die Abschrift ihn führt; sonst wird abgelehnt.“ Nur im Abschnitt „Gewohnheiten“.

---

## Einfügen in „## Nicht anfassen“

Die Liste und der Satz zu `lieferformat.md` bleiben. Ergänzung: „S10 #178 ist inzwischen ausgeliefert; die Liste bleibt als Vorsicht, bis der Hauptstand eingearbeitet ist.“ Prüfung, ob ein Punkt dieses Nachtrags eine gesperrte Datei braucht: **keine der aufgeführten Dateien wird gebraucht.**

- `server/test/vertrag.test.ts` und `Scripts/test-vertrag.sh` prüfen die neuen Paare ohne Änderung mit (Dateinamenregel Z. 123 bis 125 bzw. Z. 213 bis 216). **Bedingung:** Das Ergebnis des ersten Laufs entscheidet; verlangt eine Regel dort etwas, das ein `zusatz-s6-bestand-*`-Paar nicht erfüllt (O14), ist das die einzige Stelle, an der ich eine gesperrte Datei nennen müsste, und ich melde sie dann vor der Änderung.
- `DeleteConfirmHelper.swift` wird nur gelesen (`dismissQuestionBubble()` bleibt in den Tests, `questionButton(_:excluding:)` entfällt aus den Bereichsklassen). Ob `dismissQuestionBubble` ohne Textsuche arbeitet, ist nicht belegt (O25).
- `LoeschenRueckfrageUITests.swift`, `ReminderListUITests.swift`, `s10-*.json`, Erinnerungs-Tests, `mcp-reminder.test.ts`: nicht berührt.

---

## Einfügen in „## Entscheidungen (verbindlich, aus der Analysis)“

**Zeilen E5 und E7 ersetzen:**

| Nr | Thema | Entscheidung |
|---|---|---|
| E5 | `goal.trackerId` `own.<uuid>` und `claude.<id>` | **Keine Grenze (ersetzt die frühere Fassung).** Belegt am Code: Der Dienst nimmt `claude.<id>` eines von Claude gelieferten Trackers an (`server/src/write-tools.ts` Z. 96 bis 100: `trackers: idsOf(entries, "tracker")` aus Abschrift und Lieferungen; Test `mcp-habit.test.ts` Z. 245 bis 252) und `own.<uuid>` nur, wenn die Abschrift es führt (Test Z. 236 bis 243), sonst lehnt er mit Feldpfad `/items/0/stages/0/content/goal/trackerId` ab (Z. 254 bis 261). Folge: (a) `claude.<id>` wird am Bildschirm belegt: Paar `zusatz-s8-tracker-claude` nach `zusatz-s6-bestand-ja-nein`, Variante `quelle-noalc`, zwei Lieferungen mit unterschiedlichem Wert an `challengeGoalLine_<itemId>`; (b) `own.<uuid>` wird als Paar zweier Lieferungen in der App (Unit, über `ClaudeStore.apply`) und im Dienst belegt (angenommen gegen abgelehnt); eine UI-Fassung gibt es nicht, weil die Kennung des eigenen Trackers erst zur Laufzeit entsteht (O22, Rückfall dort). Verworfen bleibt das Startargument zum Anlegen eigener Tracker (App-Code nur für einen Test). |
| E7 | UI-Tests und Beispieldateien | **Umhängen gilt (ersetzt die frühere Fassung „Bestand bleibt“).** Alle UI-Klassen des Bereichs (`ChallengeHeuteKarteUITests`, `ClaudeGewohnheitUITests`, `ChallengeBeendenUITests`, `ChallengeStufenUITests`, `ChallengeQuelleUITests`, `KarteFrageSkalaUITests`, dazu `HabitStripUITests`, `DayDetailHabitsUITests`) beziehen ihre Lieferungen über `ChainDelivery` aus Paaren (D2, „kein handgeschriebenes JSON“). Ausnahme, ausdrücklich: Gerüsttests, die den Helfer selbst prüfen (`KetteGeruestUITests`, Wegwerf-Eingaben ohne App-Start). Abgrenzung: Unit-Tests des Lesers (`*AnnahmeTests`) nutzen weiter `valid/` und `invalid/`, weil sie den Leser prüfen und nicht die Kette Eingabe, Dienst, Lieferung, App; die Dateien unter `valid/` bleiben ohne Diff (D7). Verworfen: Bestandstests unverändert lassen (verletzt den Maßstab, Kette und Wirkung am selben Paar). |

**Neue Zeilen:**

| Nr | Thema | Entscheidung |
|---|---|---|
| E9 | Dateinamen der Bestand-Paare | `zusatz-s6-bestand-<modus>.json` mit `step` `S6`. Grund: Dateiname und Schritt sind vorgeschrieben (`vertrag.test.ts` Z. 123 bis 125); Bestand `tracker_create` hat keinen S-Schritt, S6 ist der Schritt, der die Gewohnheiten von Claude als Karten und Tracker einführt. `newFields` ist leer. Verworfen: Dateien ohne `step` (Bruch der gesperrten Prüfung). |
| E10 | Rücknahmen zum Aufräumen | `ChainDelivery.Item.withdrawalJSON`: `withdraw.delivery` des Paares, sonst aus `delivery` abgeleitet (Fassung `/1`, `kind withdrawal`, gleiche `itemId`). Ein Gerüsttest vergleicht die Ableitung mit `withdraw.delivery` von `s6-schlaf-check` (Dienst-Ausgabe). Verworfen: Rücknahme in jedes Paar schreiben (mitgeschleppte Dateiteile ohne Test). |
| E11 | Texte in UI-Tests | Verglichen werden gelieferte Daten (Titel, Frage, Name, Beschreibung, Impulstext aus der Paar-Datei), Kennungen und ihre Werte, nie Texte, die die App selbst bildet. Neue Werte und Kennungen: Tabelle in „Scope“. Verworfen: Sprache festlegen (CI läuft englisch, `-AppleLanguages` ist verboten, D9). |
| E12 | Regel für Ändern, Zurücknehmen, Neustart | Je Schritt genügt ein Paar (S3: `s3-handy-beim-essen-weg`, S6: `s6-schlaf-check`, S7: `s7-dehnen-einfuehren`, S8: `s8-meditation-einueben`, S9: `s9-kraft-dreimal-die-woche`). Die übrigen Paare des Schritts tragen weder `update` noch `withdraw`. |
| E13 | Gleichlauf-Test des Dienstes | `mcp-write.test.ts` führt `tracker`- und `challenge`-Dateien mit aus, soweit sie ohne Kontext ausführbar sind; der Rest steht in einer festen Liste mit Grund, die der Test prüft (F). Verworfen: weiter still überspringen. |

---

## Einfügen in „## Test Plan“

### Reihenfolge der roten Tests (ersetzt)

1. **Lieferprobe, ein Paar (`s7-dehnen-einfuehren.json`) auf zwei Ebenen** (unverändert): UI `KetteStufenplanUITests/testStufe1Von3AusDerKette` und Dienst `testKetteDehnenEinfuehrenInputErzeugtDelivery`. Rot-Protokolle sichern.
2. **Zweite Lieferprobe (neu): `zusatz-s8-tracker-claude` mit `zusatz-s6-bestand-ja-nein`**, eine Lieferung von Claude mit Inhalt, den es nie gab (Ziel-Stufe auf einen von Claude gelieferten Tracker), die ohne Zutun läuft: UI `KetteZielStufeUITests/testZielStufeAufClaudeTrackerZeigtTrackerName` und Dienst `testKetteZielStufeAufClaudeTrackerInputErzeugtDelivery` (rot: Paare, Helfer `chainWithTracker` und Wert an `challengeGoalLine_<itemId>` fehlen).
3. **Gerüst:** `testNormalizedSetztStartdatumAlsVersatz`, `testNormalizedErsetztClaudeTrackerReferenz`, `testChainWithTrackerErsetztDieKennungDesTrackers`, `testStartDaysAgoSetztNurStartdatumUndDeliveryId`, `testAbgeleiteteRuecknahmeGleichtDemDienst`.
4. **Dienst:** Ketten der sechs neuen Paare, Varianten (Namenlisten), S3 Update und Rücknahme, Ablehnungen (`why`, S9, unbekannter Claude-Tracker, `testFulfilledOhneAnswerWirdAbgelehnt`), ältere App je Angabe, F004/F006, `mcp-write` (Liste).
5. **UI, neue Tests:** Varianten-Tests (A), S3-Weg, Neustart S6 und S7, NoAlc, Bewegung.
6. **UI, umgebaute alte Klassen:** zuerst `ChallengeBeendenUITests` (kleinste, nutzt zwei neue Kennungen), `ChallengeStufenUITests`, `ChallengeQuelleUITests`, `ChallengeHeuteKarteUITests`, `KarteFrageSkalaUITests`, `ClaudeGewohnheitUITests`, `HabitStripUITests`, `DayDetailHabitsUITests`; rot, weil Kennungen und Paare fehlen.
7. **Unit:** `joker`, `dayStartHour`, `entered` (wie geplant), dazu `testTimesOneReachedAfterOneDay`, `testTimesSevenNeedsSevenDays`, `testChangingAnswerTypeRejectionNamesWayOut`; `XCTSkip` → `XCTFail` in den zwei Annahme-Tests.
8. **Skript:** `test-233-umfang.sh` mit den fünf neuen Prüfungen (rot, solange Literale, `AppleLanguages` und `XCTSkip` stehen).
9. Grün machen: `kette.ts`, `ChainDelivery`, `KetteUITestCase`; Paar-Dateien; Kennungen und Werte (22 App-Zeilen); Umbau der alten Klassen; `write-tools.ts` (2 Zeilen); Prüfer (E1, E4) mit Vertrag; Skript; Abschlussläufe.

### Automated Tests (TDD RED) (ergänzen)

- [ ] Dienst `kette-gewohnheiten.test.ts`: 25 neue Tests (AC-G-1, AC-G-33 bis AC-G-35, AC-G-41 bis AC-G-44, AC-G-53); Namenlisten der Variantentests für S3 und S6 erweitert (AC-G-27)
- [ ] Dienst `karte-s9.test.ts`: 16 Ablehnungen, `testRhythmEinsUndSiebenWerdenAngenommen`, drei Tests gegen die ältere App (AC-G-37, AC-G-38, AC-G-45)
- [ ] Dienst `kette-geruest.test.ts`: `testNormalizedErsetztClaudeTrackerReferenz`, `testChainWithTrackerErsetztDieKennungDesTrackers` (AC-G-39)
- [ ] Dienst `antwortart-wechsel.test.ts`: `testNichtTextAntwortartMeldetPrueferGrund`, `testAbschriftNurUebergehtDenVergleich` (AC-G-50); `mcp-write.test.ts`: `testGleichlaufUebersprungeneDateienSindFesteListe` (AC-G-48)
- [ ] Unit: `WeekRhythmTests` (2), `ClaudeTrackerAnnahmeTests` `testChangingAnswerTypeRejectionNamesWayOut`; `XCTFail` statt `XCTSkip` in `KarteWocheAnnahmeTests` und `ClaudeChallengeAnnahmeTests`
- [ ] UI `KetteKarteUITests` (11 neue), `KetteStufenplanUITests` (2 neue), `KetteZielStufeUITests` (4 neue), `KetteGeruestUITests` (2 neue und 1 umbenannt)
- [ ] UI umgebaute Klassen (Kette, keine Sprache, kein fester Text): `ChallengeHeuteKarteUITests` (19), `ChallengeBeendenUITests` (5), `ChallengeStufenUITests` (4), `ChallengeQuelleUITests` (7), `KarteFrageSkalaUITests` (14), `ClaudeGewohnheitUITests` (8), `HabitStripUITests` (5), `DayDetailHabitsUITests` (3) und drei Tests in `LeanHealthTimerUITests.swift`
- [ ] Skript `Tests/release/test-233-umfang.sh`: App-Umfang 4 Dateien, Kette-Literale, Sprache und Textsuche, `XCTSkip`, Beleg-Logs `Executed N`, Tabelle ohne „fehlt“ und ohne „Grenze“ ohne Test

---

## Einfügen in „## Nicht-Ziele“ (Änderungen)

**Streichen:**

- Der Halbsatz „Rhythmus und `auto` an `tracker_create` (S9, ausgeliefert)“ im ersten Punkt (S9 gehört jetzt zum Schnitt).
- Der Punkt „Die Nebenbefunde F001 bis F006 aus Schnitt 0 (alle LOW): F004 (Ausweg im App-Test) berührt den Bereich nicht; sie bleiben für den Abschluss von #229.“ vollständig.
- In der Aufzählung „Typ-Anzeige …, Umhängen der Bestandstests (E7), eigener Schnitt 1b (E8)“ der Teil „Umhängen der Bestandstests (E7)“.

**Hinzufügen:**

- Neue Inhaltsarten oder Felder für S9 (nur Nachweis; der Wochenrhythmus bleibt, wie #177 ihn lieferte).
- UI-Test für `goal.trackerId` `own.<uuid>` (nicht herstellbar, belegt in E5 und O22).
- Die 25 `XCTSkip` in `LeanHealthTimerUITests.swift` außerhalb von Tracker bearbeiten (Workout, Meditation, Layout).
- Änderung des DEBUG-Parsings von `UITEST_SEED_*` in `Meditationstimer_iOSApp.swift` (F003, im Test abgefangen).

---

## Einfügen in „## Offene Annahmen“ (ergänzen)

- **O14:** Die Dateinamenregel (`vertrag.test.ts` Z. 123 bis 125) lässt `zusatz-s6-bestand-*` zu. Ob eine weitere Regel dort oder im Skript (Z. 177, Z. 188 bis 196: je `sN-` genau eine Datei; `zusatz-` ausgenommen) die Zahl der `zusatz-s6-*`-Dateien zählt, ist nicht geprüft. Rückfall: Die Datei, die zählt, wird umbenannt; geht es nicht ohne Änderung der gesperrten Dateien, melde ich die Ausnahme (siehe „Nicht anfassen“).
- **O15:** Der Name eines Karten-Trackers erscheint im Tagesblatt als `Text(row.name)` (`DayDetailSheet.swift` Z. 457) ohne Kennung. Der Test findet ihn über den gelieferten Text innerhalb von `dayDetail.habitRow.<uuid>`. Ob der Text im Zugriffsbaum des Behälters (`children: .contain`, Z. 494) auffindbar ist, zeigt der erste rote Lauf. Rückfall: Test mit `app.staticTexts[<Name aus der Lieferung>]` im ganzen Blatt.
- **O16:** Ob `accessibilityValue` an `Text` mit zusammengesetztem Wert im Zugriffsbaum ankommt, ist wie O5 nicht belegt, gilt hier für `challengeStartsOn`, `challengeDoneState`, `challengeGoalLine_<itemId>`, `dayDetail.habitValue.<uuid>`. Rückfall: `accessibilityElement(children: .ignore)` an der jeweiligen Stelle (kein neuer sichtbarer Text).
- **O17:** NoAlc-Tag: vor 18 Uhr Ortszeit zählt ein NoAlc-Eintrag für gestern (Beleg `KarteWocheUITests.swift` Z. 514 bis 545 für die Wochenkarte, `ChallengeProgress`/`DayAssignment` für die Ziel-Stufe nach `Meditationstimer iOS/CLAUDE.md` „Tageskarte füllt sich aus der Quelle“). Der Test von AC-G-31 folgt dem Zeitzweig; dass die Ziel-Stufe denselben Zweig nimmt, ist nicht am Code der Ziel-Stufe geprüft. Rückfall: Challenge-Start `startDaysAgo: 1` und Prüfung am Vortag.
- **O18:** Der Pfad für `why` ist `/why` (`Contracts/validator/src/index.ts` Z. 63: `field(st, d, 'why', '', true, single(300))`); die Pfadbildung für den Wurzelpunkt (`ptr('', 'why')`) ist nicht nachgelesen. Der erste Lauf bestätigt oder ändert den Pfad.
- **O19:** Die drei Tracker-Editor-Tests in `LeanHealthTimerUITests.swift` öffnen den Editor eines Claude-Trackers aus dem Paar `zusatz-s6-bestand-zaehler`; ob der Editor dort alle drei Abschnitte (Verlauf, Integrationen, HealthKit-Schalter) zeigt, ist nicht geprüft. Rückfall: Eingebauter NoAlc-Tracker als Ziel (kein Paar nötig) und `XCTFail` bleibt.
- **O20:** Die Fixture für F006 (Abschrift ohne Lieferung) baut `antwortart-wechsel.test.ts` aus dem Abschrift-Helfer von `mcp-write.test.ts` oder `mcp-habit.test.ts` (`stored`, dort lokal); ob die Datei einen eigenen Helfer hat, ist nicht gelesen.
- **O21:** Wie viele `tracker`- und `challenge`-Dateien der Gleichlauf-Test ausführen kann, legt der erste Lauf fest (Kontext `knownTrackers`, feste Startdaten). Die Liste `SKIPPED` mit Grund wird dann geschrieben; der Test schlägt fehl, wenn eine nicht gelistete Datei übersprungen wird.
- **O22:** `own.<uuid>` in der Oberfläche: nur als Unit und Dienst belegt (E5). Rückfall, falls der Tech Lead eine UI-Fassung verlangt: Tracker aus einem Bestand-Paar anlegen, am Kalendertag den Eintrag setzen, die Kennung aus `dayDetail.habitRow.<uuid>` lesen und eine Challenge mit dieser Kennung zur Laufzeit bauen; das wäre handgebautes JSON und widerspricht D2, deshalb nicht Teil dieses Nachtrags.
- **O23:** `kette.ts` `normalized` setzt `goal.trackerId` auf `TRACKER`, wenn der Wert mit `claude.` beginnt; die Challenge-Dateien der Paare tragen die Kennung des Tracker-Paares als Klartext (`delivery.items[0].itemId` von `zusatz-s6-bestand-ja-nein`). Ob `vertrag.test.ts` Z. 163 bis 173 (`validateDelivery` ohne Kontext) die Datei `zusatz-s8-tracker-claude` annimmt: Der Prüfer lässt `claude.<id>` ohne Kontext nicht zu (`trackerRef` Z. 53 bis 59 verlangt `knownTrackers`). **Das ist ein echtes Risiko:** Ohne Kontext ist die Challenge des Paares ungültig. Rückfall: Das Paar trägt als `delivery` zwei Einträge (Tracker, Challenge) in **einer** Lieferung (App: `ClaudeApply.swift` Z. 394 löst den Tracker aus derselben Lieferung auf); dann braucht der Dienst-Test statt zweier Aufrufe nur einen, aber das Werkzeug `challenge_create` liefert einen Eintrag je Aufruf. Entscheidung dafür im ersten roten Lauf; bleibt es ein Fehler, entfällt Teil (a) von AC-G-34 und `claude.<id>` bleibt als Unit-Beleg (`testApplyChallengeResolvesBuiltinOwnAndClaudeTracker`), mit Begründung im Abschlusskommentar.
- **O24 (Verbleib je Nebenbefund, für den Abschlusskommentar):** F001 (`UITEST_SEED_DAYS_AGO` am Montag): offen, weil heute (2026-12-07, Montag) nur ein Tag herstellbar ist; Nachholung am Mittwoch 2026-12-09 oder später mit Messprotokoll, vom Tech Lead gemerkt (Memory mit Datum). F002: Aussage im Abschlusskommentar („Wackeln nicht nachstellbar, Test unverändert“; `AtemSectionsUITests` liegt außerhalb des Bereichs). F003: durch `testSeedListenSindParallel` abgefangen; App-Parsing unverändert (DEBUG). F004 und F006: AC-G-50. F005: AC-G-51 (Skript prüft `Executed`-Zeilen und Einchecken der Logs dieses Schnitts). F008 (S10): im Repo nicht auffindbar (siehe „Nicht belegt“).
- **O25:** `app.dismissQuestionBubble()` (`DeleteConfirmHelper.swift`, gesperrt) arbeitet ohne Textsuche; die Datei ist nicht gelesen. Zeigt sie Text, bleibt der Aufruf als benannte Ausnahme und AC-G-47 nimmt `dismissQuestionBubble` aus.
- **O26:** Die Zahlen der umgebauten Tests je Klasse (19, 5, 4, 7, 14, 8, 5, 3) sind die Zählung der Zeilen `func test…` am Stand; `ClaudeGewohnheitUITests` mit 8 enthält die sechs Bestandsfälle.

---

## Einfügen in „## Changelog“

- 2026-12-07: Nachtrag zum Verbindlichen Maßstab aus #233 eingearbeitet (Lückenprüfung): AC-G-27 bis AC-G-53 (Wirkung je Angabe A1 bis A9, S9 B1 und B2, Kette in allen UI-Klassen C, Neustart und ältere App je Schritt D1 bis D5, Sprache E, kein stilles Überspringen F, Nebenbefunde G, Abschluss H); E5 und E7 ersetzt, E9 bis E13 neu; sechs neue Paare (fünf Bestand `tracker_create`, `zusatz-s8-tracker-claude`), zehn neue Varianten, `update` und `withdraw` an S3; vier App-Dateien mit rund 22 neuen Zeilen (Kennungen und Werte, kein neuer sichtbarer Text); F004 und F006 in den Schnitt; Nebenbefunde-Satz aus „Nicht-Ziele“ gestrichen.

---

## Neue Summen (gegenüber der Spec)

| Größe | Spec bisher | Neu (Nachtrag) |
|---|---|---|
| Paare im Bereich | 10 (plus 3 S9 ausgeliefert) | 16 (plus 3 S9), davon 6 neu und 5 mit `update`/`withdraw` |
| neue Varianten | 10 (6 Dienst-Zeilen) | +10 (S3 vier, S6 drei, Bestand zwei, Claude-Tracker eins) |
| Dienst-Tests neu | rund 48 plus 3 Gerüst | +50 (25 `kette-gewohnheiten`, 20 `karte-s9`, 2 Gerüst, 2 `antwortart-wechsel`, 1 `mcp-write`); geändert: 2 Namenlisten, Gleichlauf |
| Prüfer-Tests | 2 geändert, 1 neu | unverändert |
| Unit neu | 3 | +3 (`WeekRhythmTests` 2, `ClaudeTrackerAnnahmeTests` 1); geändert: 2 Hilfen (`XCTFail`) |
| UI neu | 41 | +19 (Karte 11, Stufenplan 2, Zielstufe 4, Gerüst 2), zusammen 60 |
| UI umgebaut (Namen gleich) | 0 | 65 in 8 Klassen plus 3 in `LeanHealthTimerUITests.swift`, 1 Skip in `DayDetailHabitsUITests` (in den 65 enthalten) |
| Skript | 1 Datei (Umfang, Tabelle) | dieselbe Datei, fünf zusätzliche Prüfungen |
| App-Zeilen | rund 10 | rund 32 (neu rund 22; Obergrenze mit Umbrüchen 40) |
| App-Dateien | 2 | 4 (`ChallengeTodayCard`, `TrackerRow`, `TrackerEditorSheet`, `DayDetailSheet`) |
| Kriterien | AC-G-1 bis AC-G-26 | AC-G-1 bis AC-G-53 (27 neu) |
| UI-Laufzeit (Schätzung, proportional zur Zahl der Tests) | rund 24 Minuten | rund 50 bis 60 Minuten (60 neue plus 68 umgebaute Tests); Gesamtsuite entsprechend länger |

**Grenzprüfung (E).** 250 Zeilen und 5 App-Dateien werden nicht gerissen (22 neue, 32 gesamt, 4 Dateien). Reißen würde die **Runde**, nicht die Zeilengrenze: 128 betroffene UI-Tests, sechs neue Paare, 50 neue Dienst-Tests. Vorgeschlagener Schnitt, falls die Runde reißt (nicht heute entschieden, nur Rückfall): **Zuerst** A, B, F, G, H und D (Dienst und Skript, ohne App-Zeile außer den bereits vorhandenen) sowie die Lieferproben 1 und 2; **danach** als zweite Runde desselben Issues in der Reihenfolge `ChallengeBeendenUITests`, `ChallengeStufenUITests`, `ChallengeQuelleUITests`, `ChallengeHeuteKarteUITests`, `KarteFrageSkalaUITests`, `ClaudeGewohnheitUITests`, `HabitStripUITests`, `DayDetailHabitsUITests` (C und E) mit den 22 App-Zeilen. Nach der Regel „ein Schritt je Issue“ wäre die zweite Runde ein eigenes Issue im Epic.

## Risiken mit Rückfall (zusätzlich)

- **Hoch: O23.** Das Paar `zusatz-s8-tracker-claude` ist ohne Prüfkontext ungültig (`vertrag.test.ts` Z. 163 bis 173 prüft jede `delivery` ohne Kontext, `trackerRef` lehnt unbekannte `claude.<id>` ab). Rückfall: Teil (a) von AC-G-34 entfällt und `claude.<id>` bleibt Unit-Beleg; die Variante `quelle-noalc` allein trägt das Paar nicht.
- **Mittel:** Umbau von 68 UI-Tests und 8 Klassen auf `KetteUITestCase` (Abbau-Verhalten, Health-Blätter, feste `itemId`). Rückfall: Zweite Runde (siehe Grenzprüfung).
- **Mittel:** NoAlc-Zeitzweig (O17) und Health-Freigabe bei Sitzungen machen die UI-Tests von AC-G-31 und AC-G-32 anfällig; Läufe mit `UITEST_NO_RETRY=1`, `UITEST_ITERATIONS=3`.
- **Mittel:** `accessibilityValue` kommt nicht an (O16). Rückfall am Code (zwei Zeilen je Stelle) oder Test über `label`-Ziffern (`numbers(in:)`).
- **Mittel:** `mcp-write`-Gleichlauf deckt mehr Dateien ab, als das Werkzeug ohne Kontext ausdrückt (O21); Rückfall: nur feste Liste mit Grund.
- **Niedrig:** Änderung in `write-tools.ts` (F004) berührt `answerTypeChange`, `antwortart-wechsel.test.ts` (vorhandene sechs Tests) bleibt grün (`testAntwortEntferntWirdAbgelehnt`, `testAntwortNeuHinzugekommenWirdAbgelehnt` prüfen Fälle ohne `type` bzw. neu).
- **Niedrig:** Sperren: Vor jedem `xcodebuild`-/Simulator-Lauf die rechnerweiten Sperren nehmen (wie im Abschnitt „Test Plan“).

## Was ich nicht belegen konnte

- Git-Stand der S10-Sitzung und Inhalt von `origin/worktree-feat-178-erinnerung` (kein Shell-Werkzeug in dieser Sitzung); **F008 aus S10** ist im Arbeitsbaum nicht auffindbar (Suche in `DOCS/` ohne Treffer, nur eine Zufallsfundstelle in `project.pbxproj`). Verbleib im Abschlusskommentar: „nicht auffindbar, bei Einarbeitung des Hauptstands erneut suchen“.
- Dass die neuen Paare die gesperrten Prüfungen `vertrag.test.ts` und `test-vertrag.sh` bestehen (O14, O23); kein Lauf möglich.
- Ob die App `dayDetail.habitRow` den Zeilennamen im Baum trägt (O15), und ob alle neuen `accessibilityValue` ankommen (O16).
- Inhalte der Paare `s6-schlaf-check` (`update`), `s7-…`, `s8-…` im Einzelnen und die Impulsanzahl von `stufen-sechs` (nur die Variantennamen und Zeilenzahl gelesen).
- Ob `ChallengeTodayItem.Goal` neben `trackerName` ein `trackerId`-Feld trägt (der Wert `tracker:<Name>` braucht nur `trackerName`, Z. 224 der Karte).
- `DeleteConfirmHelper.swift` (O25) und die Testkörper von `ChallengeStufenUITests`, `ChallengeQuelleUITests`, `HabitStripUITests` ab Z. 190 im Einzelnen; die Zahl der Tests je Klasse stammt aus der Zählung der `func test…`-Zeilen.
- Laufzeitschätzung (proportional, keine Messung).
