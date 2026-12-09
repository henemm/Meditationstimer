## Abschluss #233 · S12 Schnitt 1: Wirkungsnachweis Gewohnheiten

Für den Bereich Gewohnheiten (S3 #210, S6 #173, S7 #175, S8 #213, S9 #177) ist jede lieferbare Angabe von `tracker_create` und `challenge_create` entweder durch einen Test mit zwei Lieferungen belegt, die sich nur in dieser Angabe unterscheiden, oder der Dienst lehnt sie mit Feldpfad und Ausweg ab. Die Kette Werkzeug → Lieferung → App ist über 16 Paare plus 3 S9-Paare unter `Contracts/deliveries/vertrag/` geschlossen; die App bekam nur Kennungen und Werte (43 Zeilen in 4 Dateien, kein neuer sichtbarer Text). Adversary-Verdict: VERIFIED nach 4 Runden.

**Von Claude lieferbar: ja.**

Belege liegen unter `DOCS/artifacts/feat-233-wirkung-gewohnheiten/` (Logs `green-*.txt`, Dialog `adversary-dialog.md`); die Spec ist `DOCS/specs/features/feature-233-wirkung-gewohnheiten.md`.

---

### 1. Verbindlicher Maßstab (Tech Lead, 2026-12-07)

| Punkt | Stand | Beleg |
|---|---|---|
| Wirkung je Angabe (D3) | erfüllt | Tabelle „Angabe → Wirkungstest“ unten, 59 Zeilen; `test-233-umfang.sh`: „keine Zeile mit „fehlt“ in der Wirkung“, „keine Zeile mit leerer Spalte“, „jeder genannte Testname kommt in den Testdateien vor“ (213 Namen, 0 fehlend), `green-umfang.txt` |
| Kette (D2) | erfüllt | `ok AC-G-40 alle 19 Paare (S3, S6 bis S9) tragen delivery`; `ok AC-G-40 Literal hhhaven.delivery / "kind" / valid / invalid: keine Treffer`; Handbau-Helfer keine Treffer; Dienst `testKette…InputErzeugtDelivery` je Paar und `testKetteVariantenErzeugenDelivery…` je Paar (`green-dienst.txt`) |
| Echter Weg und Neustart (D4) | erfüllt | S3 `testHandyBeimEssenWegUeberstehtNeustart`; S6 `testKarteUeberstehtNeustart`, `testSchlafCheckAntwortUeberstehtNeustart`; S7 `testStufenplanUeberstehtNeustart`, `testStufenplanTagAbschlussUeberstehtNeustart`; S8 `testZielStufeUeberstehtNeustart`, `testZielStufeAufClaudeTrackerZeigtTrackerName`; S9 `testWochenstandUeberstehtNeustart` (Logs `green-ui-Kette*`, `green-ui-KarteWocheUITests.txt`). Grenze: Der Zweig ab 18 Uhr von `testNoalcEintragFuelltTagDerZielStufe` und der Fall „3 von 3 an drei Tagen“ am Montag/Dienstag sind im Simulator an diesen Tagen nicht herstellbar (siehe Verbleib F011 und Schnitt-0-F001) |
| Ältere App je Angabe (D5) | erfüllt | Dienst: `testFassungAnswerTypeNoteWartetBeiAlterApp`, `testFassungAnswerWartetBeiAlterApp`, `testFassungKindQuestionWartetBeiAlterApp`, `testFassungKindImpulseWartetBeiAlterApp`, `testFassungMeditationEinuebenS7WartetBeiAlterApp`, `testFassungAbendroutineWartetBeiAlterApp`, `testFassungStufenSechsWartetBeiAlterApp`, `testFassungBewegungAmTagWartetBeiAlterApp`, `testFassungNoalcWartetBeiAlterApp`, `testFassungZielStufeS8IstZweiUndWartetBeiAlterApp`; S9 `testRhythmAnSkalaNurAnAppsMitFassung2`, `testRhythmAnNotizNurAnAppsMitFassung2`, `testRhythmNurAnAppsMitFassung2`, `testFulfilledAtLeastNurAnAppsMitFassung2`, `testGoalNurAnAppsMitFassung2` (`green-dienst.txt`: 1300 Tests, 0 Fehler) |
| Ändern und Zurücknehmen (D8) | erfüllt | je Schritt ein Paar mit `update` und `withdraw`: Dienst `testUpdateKarteHandyBeimEssenWeg`, `testWithdrawKarteHandyBeimEssenWeg`, `testUpdateKarteSchlafCheck`, `testWithdrawKarteSchlafCheck`, `testUpdateStufenplanDehnen`, `testWithdrawStufenplanDehnen`, `testUpdateZielStufeMeditation`, `testWithdrawZielStufeMeditation`; UI `testHandyBeimEssenWegUpdateAendertTitel`, `testHandyBeimEssenWegWithdrawNimmtKarteAusHeute`, `testUpdateAendertKarte`, `testWithdrawNimmtKarteAusHeute`, `testUpdateAendertStufenplan`, `testWithdrawNimmtStufenplanAusHeute`, `testUpdateAendertZielStufe`, `testWithdrawNimmtZielStufeAusHeute`; S9 `testAktualisierungDreiAufZweiMalZeigtVonZwei`, `testRuecknahmeEntferntKarteAusHeute` |
| Sprache (D9) | erfüllt | `ok AC-G-47 AppleLanguages/AppleLocale: keine Treffer`, `staticTexts["…"]`, `buttons["…"]`, `label ==`/`CONTAINS` mit Literal, „von Claude“/„from Claude“: je keine Treffer; ohne Ausnahme in der Bereichsliste inklusive `ChallengeQuelleUITests`; neue Kennungen statt Text (`challengeMenuEnd_<itemId>`, `challengeEndConfirm_<itemId>`, `trackerQuickLog_awareness`/`_avoidance`, `trackerEditorDone`, `dayDetail.habitValue.<uuid>`) |
| Kein stilles Überspringen | erfüllt | `ok AC-G-49 XCTSkip/t.skip in der Bereichsliste: keine Treffer`; `ok AC-G-49 kein XCTSkip in den drei Editor-Tests von LeanHealthTimerUITests.swift`; `ok AC-G-48 XCTSkip in KarteWocheAnnahmeTests/ClaudeChallengeAnnahmeTests (muss XCTFail sein)`. Genannte Skips: Unit 1 (erlaubter Generator `TRACKER_FIXTURE_GENERATE nicht gesetzt` in `TrackerSchemaMigrationTests.swift`); Dienst 1 (`server/test/vertrag.test.ts` „Ablehnung: nur bekannte neue Felder und ersetzte Pflichtfelder“, Datei unverändert gegen `origin/main`, stammt aus #237; Ersatz ist AC-19 aus #229, nicht dieser Schnitt) |
| Nebenbefunde (D13) | erfüllt | Verbleib je Befund unten (Abschnitt 6) |
| S9 #177 im Schnitt | erfüllt | `KarteWocheUITests` 23 Tests grün (`green-ui-KarteWocheUITests.txt`); `KarteWocheAnnahmeTests` ohne stilles Überspringen (AC-G-48); drei S9-Paare mit Dienst-Kette `testKetteVariantenErzeugenDelivery` in `karte-s9.test.ts` |
| Ältere App und Neustart für S6 | erfüllt | `testFassungAnswerTypeNoteWartetBeiAlterApp`, `testSchlafCheckAntwortUeberstehtNeustart` |
| Fertig, wenn: D1 bis D14 einzeln | siehe Abschnitt 4; D12 belegt (2026-12-09), D14 siehe dort | – |

---

### 2. Kriterien aus #229 (AC-1 bis AC-16)

| AC | Status | Beleg |
|---|---|---|
| AC-1 Tabelle je Schritt | erfüllt | Abschnitt 5 (59 Zeilen); `green-umfang.txt`: „keine Zeile mit „fehlt““ |
| AC-2 Wirkung je Angabe | erfüllt | je Zeile der Tabelle ein Test mit zwei Lieferungen oder eine Ablehnung am Dienst; 38 Ablehnungen am Dienst (`green-dienst.txt`: 1300 Tests, 0 Fehler) |
| AC-3 Kette | erfüllt | 16 Paare plus 3 S9-Paare mit `delivery`; Dienst erzeugt `delivery` aus `input`; alle 8 UI-Klassen des Bereichs erben von `KetteUITestCase`; `ok AC-G-40 alle 19 Paare …` und `ok Paar vorhanden mit delivery` für die sechs neuen Paare |
| AC-4 Echter Weg, Neustart | erfüllt für Gewohnheiten | Tests siehe Abschnitt 1 (D4); Logs `green-ui-KetteKarteUITests.txt` (27), `green-ui-KetteStufenplanUITests.txt` (10), `green-ui-KetteZielStufeUITests.txt` (14), `green-ui-KarteWocheUITests.txt` (23). Echter Weg über `uitest-seed-session` mit Einträgen und Sitzungen (z. B. `testSitzungFuelltTagDerZielStufe`, `testNoalcEintragFuelltTagDerZielStufe`) |
| AC-5 Ältere App | erfüllt | Tests siehe Abschnitt 1 (D5) |
| AC-6 Ändern und Zurücknehmen | erfüllt | Tests siehe Abschnitt 1 (D8) |
| AC-7 Nebenbefunde (Migrate-Test, Anmelde-Test, `test_AC16_163`, Ablehnungsgrund Antwortart) | nicht in diesem Schnitt | Schnitt 0 (#236); der Ablehnungsgrund bei geänderter Antwortart (Dienst und App-Ausweg) ist hier nachgezogen: `testNichtTextAntwortartMeldetPrueferGrund`, `testAbschriftNurUebergehtDenVergleich`, `testChangingAnswerTypeRejectionNamesWayOut` |
| AC-8 Abschluss, Tabellen im Endstand | erfüllt für Gewohnheiten | dieser Kommentar; Übernahme nach #229 am Ende |
| AC-9 Zeit-Texte Live Activity | nicht in diesem Schnitt | #235 (Meditation) |
| AC-10 Übergabe an ActivityKit | nicht in diesem Schnitt | #235 |
| AC-11 toter Rest `liveActivityEndDate` | nicht in diesem Schnitt | #235 |
| AC-12 Abschnitt mit Satz | nicht in diesem Schnitt | #235 |
| AC-13 Menü an Wochenkarten dunkel | nicht in diesem Schnitt | Schnitt 0 (#236), Bilder `DOCS/artifacts/feat-229-wirkungsnachweis/ac13-*.png` |
| AC-14 Woche erfüllt auf echtem Weg | in Schnitt 0 geliefert; Rest offen | Schnitt 0; hier nur gegen den Bestand geprüft: `testWocheErreichtNachDreiTagenAufEchtemWeg` und `testZweiMalErreichtNachZweiTagenAufEchtemWeg` stehen in `KarteWocheUITests` (23 Tests grün). Am Wochenanfang ist nur `min(3, Tag seit Wochenbeginn + 1)` herstellbar; der volle Fall „3 von 3“ ist nachholbar ab Mittwoch 2026-12-09 (siehe Schnitt-0-F001) |
| AC-15 `KarteWocheUITests` ohne festen Text | nicht in diesem Schnitt | Schnitt 0 (#236); die Klasse steht nicht in der Bereichsliste des Sprach-Skripts (AC-G-39, 8 Klassen), ein eigener Beleg aus diesem Schnitt: Beleg fehlt |
| AC-16 Lieferung im offenen Reiter | nicht in diesem Schnitt | Schnitt 0 (#236); Testname im Schnitt nicht nachgeprüft, Beleg aus diesem Schnitt: `KarteWocheUITests` mit `Executed 23 tests, with 0 failures` (`green-ui-KarteWocheUITests.txt`) |

---

### 3. Testläufe (Executed-Zeilen aus `green-*.txt`)

| Suite | Ergebnis | Beleg |
|---|---|---|
| Unit | Executed 1169 tests, 1 übersprungen, 0 Fehler | `green-unit.txt` |
| Dienst | 1300 Tests, 1299 bestanden, 1 übersprungen, 0 Fehler | `green-dienst.txt` |
| Prüfer | 972 Tests, 972 bestanden, 0 Fehler | `green-pruefer.txt` |
| Vertrag | Checks: 8 passed, Exit 0 | `green-vertrag.txt` |
| Umfang | 42 Prüfungen des Skripts, 42 ok, 0 FAIL (keine Testfälle) | `green-umfang.txt` |

UI-Klassen (jeweils 0 Fehler, 0 unerwartet):

| Klasse | Executed |
|---|---|
| `ChallengeBeendenUITests` | 5 |
| `ChallengeHeuteKarteUITests` | 19 |
| `ChallengeQuelleUITests` | 7 |
| `ChallengeStufenUITests` | 4 |
| `ClaudeGewohnheitUITests` | 9 |
| `DayDetailHabitsUITests` | 3 |
| `HabitStripUITests` | 5 |
| `KarteFrageSkalaUITests` | 14 |
| `KarteWocheUITests` | 23 |
| `KetteGeruestUITests` | 6 |
| `KetteKarteUITests` | 27 |
| `KetteStufenplanUITests` | 10 |
| `KetteZielStufeUITests` | 14 |
| `KetteZielStufe-noalc` (Einzeltest NoAlc) | 1 |
| `LeanHealthTimerUITests` Editor (3 Einzeltests) | 1 + 1 + 1 |

Skript: `ok AC-G-51 alle 22 Beleg-Logs tragen Executed N (N >= 1) und sind eingecheckt`, `ok AC-G-26 alle 13 UI-Klassen haben ein Beleg-Log`. App-Code: 43 Zeilen in 4 Dateien (Grenze 250 Zeilen, 5 Dateien).

---

### 4. Definition of Done D1 bis D14 (Epic #160)

| D | Status | Beleg |
|---|---|---|
| D1 Lieferprobe | erfüllt | erste rote Lieferung: Paar `s7-dehnen-einfuehren` (Dienst `testKetteDehnenEinfuehrenInputErzeugtDelivery`, UI `testStufe1Von3AusDerKette`); zweite Lieferprobe `zusatz-s8-tracker-claude` mit `zusatz-s6-bestand-ja-nein` (`testZielStufeAufClaudeTrackerZeigtTrackerName`, `testKetteZielStufeAufClaudeTrackerInputErzeugtDelivery`); Rot-Belege `red-*.txt`, `red2-*.txt`; weitere Beispiele ohne Codeänderung: 10 neue Paare |
| D2 Kette | erfüllt | Abschnitt 1 (Kette) |
| D3 Wirkung je Angabe | erfüllt | Abschnitt 5; 25 Varianten ohne S9 plus 6 S9-Varianten |
| D4 Echter Weg | erfüllt | Abschnitt 1; Grenzen im Text |
| D5 Ältere App | erfüllt | Abschnitt 1 |
| D6 Ablehnung | erfüllt | 38 Ablehnungen am Dienst (Feldpfad und Ausweg, nichts gespeichert); Prüfer `saboteur mit Skala wird abgelehnt` mit `Contracts/deliveries/invalid/tracker-saboteur-scale.json`; `green-pruefer.txt` 972/0 |
| D7 Bestand | erfüllt | `ok unverändert: Contracts/deliveries/valid`; Bestandsklassen grün (`ChallengeHeuteKarteUITests` 19, `KarteFrageSkalaUITests` 14, `ClaudeGewohnheitUITests` 9, `HabitStripUITests` 5, `DayDetailHabitsUITests` 3, `ChallengeBeendenUITests` 5, `ChallengeStufenUITests` 4, `ChallengeQuelleUITests` 7); Unit 1169/0; `ok Localizable.xcstrings unverändert` |
| D8 Ändern und Zurücknehmen | erfüllt | Abschnitt 1 |
| D9 Oberfläche | erfüllt | `ok AC-G-25 App-Diff nur Kennungen, Werte und Hilfsvariable`; kein neuer sichtbarer Text, keine neue Anlege-Oberfläche, kein „von Claude“ (`ok AC-G-47 …`); Sprache siehe Abschnitt 1; Vorbehalt F006 (VoiceOver) |
| D10 Vertrag | erfüllt | `DOCS/vertrag/lieferformat.md` im selben Änderungssatz fortgeschrieben (Saboteur mit Skala abgelehnt, `builtin.noalc` immer bekannt, Fassungsregel nach `usesV2`, Ziel einer Stufe auf einen Tracker); `Scripts/test-vertrag.sh`: Checks: 8 passed, Gegenprobe 7 Exit 0 (`green-vertrag.txt`); Abweichung `felder.json`: nur `icon` (habits), siehe F004 |
| D11 Tests | erfüllt | Abschnitt 3 |
| D12 Durchlauf | erfüllt | 2026-12-09 12:50–12:52 Uhr MEZ im Simulator (iPhone 17 Pro, iOS 27.2) mit dem ausgelieferten Stand: Lieferungen `s6-schlaf-check`, `s7-dehnen-einfuehren`, `s8-meditation-einueben` per `uitest-disk-store` + `uitest-claude-apply`, Karte per simuliertem Mitteilungstipp geöffnet, je hell und dunkel; Bilder `d12/*.png`, Übersicht ![D12](https://github.com/henemm/Meditationstimer/blob/ab410cc/DOCS/artifacts/feat-233-wirkung-gewohnheiten/d12/uebersicht.png?raw=true) |
| D13 Nebenbefunde | erfüllt | Abschnitt 6 |
| D14 Gegenprüfung | nach Auslieferung durch den Tech Lead | – |

---

### 5. Angabe → Wirkungstest

Kurzfassung der Spec-Tabelle (59 Zeilen); jede Angabe eine Zeile, alle Testnamen vom Skript in den Testdateien gefunden (213 Namen, 0 fehlend). Nicht Feld eines Werkzeug-Eintrags und daher ausgenommen: `format`, `deliveryId`, `source`, `createdAt`, `items` (Umschlag), `kind`, `itemId`, `revision` (setzt der Dienst; der Aufruf kann sie nicht setzen, `reserved`/`serviceField` lehnt ab).

**`tracker_create`**

| Angabe | Wirkung / Ablehnung | Test |
|---|---|---|
| `name` | Zeilenname im Tagesblatt | UI `testVarianteNameAendertDenZeilennamenImTagesblatt`; Bestand `testGelieferteGewohnheitErscheintOhneKennzeichen` |
| `symbol` | Symbol der Karte | UI `testVarianteSymbolSchlafCheckAendertDieKarte`, `testKarteZeigtGeliefertesSymbol` |
| `type` `good` | Typ aus der Lieferung; passt er nicht zum Modus, Ablehnung `/items/0/mode` | UI `testBestandStufenZeigtStatus`; Unit `testTypWirdAusDerLieferungUebernommen`; Dienst `testKetteVariantenErzeugenDeliveryBestandStufen`, `testTypPasstNichtZumModusWirdAbgelehnt` |
| `type` `saboteur` mit Skala | Ablehnung `/items/0/type` | Prüfer `saboteur mit Skala wird abgelehnt`; Dienst `testSaboteurMitSkalaWirdAbgelehnt` |
| `type` `saboteur` mit Notiz | Ablehnung `/items/0/answer/type` | Prüfer `saboteur mit Antwort note wird abgelehnt`; Dienst `testSaboteurMitNotizWirdAbgelehnt` |
| `type` `saboteur` ohne `answer` | Statusanzeige | UI `testBestandBewusstseinZeigtStatus`, `testBestandVermeidenZeigtStatus` |
| `answer.type` `scale` | Skala 1 bis 5 an der Karte | UI `testSchlafCheckZeigtNotizfeld`, `testVarianteArtNotizZeigtKeineSkala`; Dienst `testKetteVariantenErzeugenDeliverySchlafCheck` |
| `answer.type` `note` | Notiz-Karte; ältere App bekommt es nicht | UI `testDankbarkeitKarteMitNotiz`; Dienst `testFassungNotizIstZwei`, `testFassungAnswerTypeNoteWartetBeiAlterApp` |
| `answer.type` `check`, `count`, `levels` | Ablehnung `/items/0/answer/type` | Dienst `testAnswerTypeCheckWirdAbgelehnt`, `testAnswerTypeCountWirdAbgelehnt`, `testAnswerTypeLevelsWirdAbgelehnt` |
| `impulses` an `tracker_create` | Ablehnung (Text des Tages gibt es nur am Stufenplan) | Dienst `testImpulsesAnTrackerCreateWirdAbgelehnt` |
| `answer.type` `auto` | Karte füllt sich aus der Quelle, Wochenstand | UI `testKraftDreimalDieWocheZeigtNullVonDrei`, `testWochenstandUeberstehtNeustart`, `testErfuelltRegelBeiEintragDrei`; Dienst `testKraftWirdAngenommen`, `testAutoOhneRhythmWirdAbgelehnt`, `testAutoOhneGoalWirdAbgelehnt`, `testAutoMitSaboteurWirdAbgelehnt`, `testGoalAnSkalaWirdAbgelehnt` |
| `answer.goal.type` | Quelle Workout gegen Meditation | UI `testQuelleWorkoutGegenMeditation`; Unit `testWorkoutSourceIgnoresMeditationMinutes`, `testMeditationSourceIgnoresWorkoutMinutes`; Dienst `testAutoZielUnbekannterTypWirdAbgelehnt`, `testGoalNurAnAppsMitFassung2` |
| `answer.goal.minutes` | Schwelle der Sitzung, 1 bis 180 | UI `testMinutenFuenfzehnGegenZwanzig`; Unit `testFifteenMinutesFulfillDay`, `testFourteenMinutesDoNotFulfillDay`; Dienst `testGoalMinutenNullWirdAbgelehnt`, `testGoalMinutenEinhunderteinundachtzigWirdAbgelehnt` |
| `answer.goal.trackerId` | Quelle Tracker (NoAlc); ohne Angabe oder unbekannt: Ablehnung | UI `testQuelleTrackerFuelltKarteAusTagesergebnis`; Dienst `testKarteQuelleTrackerWirdAngenommen`, `testGoalTrackerOhneIdWirdAbgelehnt`, `testGoalTrackerUnbekanntWirdAbgelehnt`, `testGoalGemischtTrackerMitMinutenWirdAbgelehnt`, `testGoalGemischtWorkoutMitTrackerIdWirdAbgelehnt` |
| `answer.goal` an Skala oder Notiz | Ablehnung `/items/0/answer/goal` | Dienst `testGoalAnSkalaWirdAbgelehnt`, `testGoalAnNotizWirdAbgelehnt` |
| `answer.note` (Skala) | Notizfeld an/aus | UI `testVarianteNoteFalseZeigtKeinNotizfeld`; Dienst `testFassungAnswerWartetBeiAlterApp` |
| `answer.note`, `answer.min`, `answer.max`, `text` bei `auto` | Ablehnung | Dienst `testAutoMitNoteWirdAbgelehnt`, `testAutoMitMinWirdAbgelehnt`, `testAutoMitMaxWirdAbgelehnt`, `testAutoMitTextWirdAbgelehnt` |
| `answer.min`, `answer.max` | nur 1 und 5 | Dienst `testAnswerMinNullWirdAbgelehnt`, `testAnswerMinZweiWirdAbgelehnt`; Prüfer `answer.max 7 wird abgelehnt` |
| `text` | Frage der Karte | UI `testVarianteFrageTextAendertDieKarte`; Bestand `testWortlautKarteSkala` |
| `fulfilled.rule entered` | gleich wie ohne Angabe; allein nicht lieferbar | Unit `testEnteredGleichFehlendeFulfilledRegel`; Dienst `testFulfilledOhneAnswerWirdAbgelehnt`, `testFassungAnswerWartetBeiAlterApp` |
| `fulfilled.rule` `atLeast`, `atMost` | nur mit `rhythm` und Skala | UI `testErfuelltRegelBeiEintragDrei`, `testErfuelltRegelBeiEintragZwei`; Unit `testScaleAtLeastThreeRule`, `testScaleAtMostRule`; Dienst `testAtLeastAnTaeglicherKarteWirdAbgelehnt`, `testAtMostAnTaeglicherKarteWirdAbgelehnt`, `testAtLeastAtMostAnNotizWirdAbgelehnt`, `testAutoMitAtLeastWirdAbgelehnt`, `testAutoMitFulfilledWirdAbgelehnt`, `testFulfilledAtLeastNurAnAppsMitFassung2` |
| `fulfilled` ohne `answer` | Ablehnung `/items/0/fulfilled` | Dienst `testFulfilledOhneAnswerWirdAbgelehnt`; Prüfer `fulfilled ohne answer wird abgelehnt` |
| `fulfilled.value` | 1 bis 5; 0 und 6 abgelehnt | Unit `testAtLeastAtMostBoundary`; Dienst `testFulfilledValueNullWirdAbgelehnt`, `testFulfilledValueSechsWirdAbgelehnt` |
| `mode` (Ja/Nein, Stufen, Bewusstsein, Vermeiden, Zähler) | Statusanzeige je Modus | UI `testBestandJaNeinZeigtStatus`, `testBestandStufenZeigtStatus`, `testBestandBewusstseinZeigtStatus`, `testBestandVermeidenZeigtStatus`, `testBestandTagesZielZeigtZaehlerStand`; Dienst `testKetteBestandJaNeinInputErzeugtDelivery`, `testKetteBestandStufenInputErzeugtDelivery`, `testKetteBestandBewusstseinInputErzeugtDelivery`, `testKetteBestandVermeidenInputErzeugtDelivery`, `testKetteBestandZaehlerInputErzeugtDelivery` |
| `levels` | Anzahl der Stufen, 2 bis 5 | UI `testBestandStufenZahlZeigtAnzahl`; Dienst `testKetteVariantenErzeugenDeliveryBestandStufen`, `testLevelsEinsWirdAbgelehnt`, `testLevelsSechsWirdAbgelehnt` |
| `dailyGoal` | Tagesziel am Zähler (6 gegen 10), 1 bis 100 | UI `testBestandTagesZielZeigtZaehlerStand`, `testVarianteDailyGoalAendertZaehlerStand`; Dienst `testKetteVariantenErzeugenDeliveryBestandZaehler`, `testDailyGoalNullWirdAbgelehnt`, `testDailyGoalEinhunderteinsWirdAbgelehnt` |
| `joker` | Wirkung im Streak (ohne gegen mit Joker) | Unit `testJokerAendertStreakBeiGleichenEintraegen`; Dienst `testKetteVariantenErzeugenDeliveryBestandStufen`, `testJokerEarnEveryDaysNullWirdAbgelehnt`, `testJokerEarnEveryDaysEinunddreissigWirdAbgelehnt`, `testJokerMaxOnHandNullWirdAbgelehnt`, `testJokerMaxOnHandElfWirdAbgelehnt` |
| `dayStartHour` | Tagesgrenze (ohne gegen 4), 0 bis 23 | Unit `testDayStartHourVerschiebtDenTag`; Dienst `testKetteVariantenErzeugenDeliveryBestandStufen`, `testDayStartHourMinusEinsWirdAbgelehnt`, `testDayStartHourVierundzwanzigWirdAbgelehnt` |
| `answer` zusammen mit `mode` | Ablehnung `/items/0/mode` | Prüfer `answer mit mode wird abgelehnt` |
| `answer` zusammen mit `levels`, `dailyGoal`, `joker`, `dayStartHour` | Ablehnung | Dienst `testAnswerMitLevelsWirdAbgelehnt`, `testAnswerMitDailyGoalWirdAbgelehnt`, `testAnswerMitJokerWirdAbgelehnt`, `testAnswerMitDayStartHourWirdAbgelehnt` |
| `rhythm.unit` | nur `week`; Wochenzeile statt „täglich“ | UI `testWochenzeileGegenTaeglich`; Dienst `testRhythmUnitDayWirdAbgelehnt` |
| `rhythm.times` | 1 bis 7; Zeile `x von N` | UI `testZweiGegenDreiMalZeigtVonZweiGegenVonDrei`; Unit `testTimesOneReachedAfterOneDay`, `testTimesSevenNeedsSevenDays`; Dienst `testRhythmNullMalWirdAbgelehntMitFeldpfadUndAusweg`, `testRhythmAchtMalWirdAbgelehntMitFeldpfadUndAusweg`, `testRhythmEinsUndSiebenWerdenAngenommen` |
| `rhythm` ohne `answer` | Ablehnung | Dienst `testRhythmOhneAnswerWirdAbgelehnt` |
| `rhythm` an Skala und Notiz, ältere App | wartet bei Kopfzeile 1 | Dienst `testRhythmAnSkalaNurAnAppsMitFassung2`, `testRhythmAnNotizNurAnAppsMitFassung2`, `testRhythmNurAnAppsMitFassung2` |
| `why` | Pflichtfeld, 1 bis 300 Zeichen, keine Anzeige; leer und zu lang abgelehnt | Dienst `testWhyLeerWirdAbgelehnt`, `testWhyUeberDreihundertZeichenWirdAbgelehnt`, `testKetteSchlafCheckInputErzeugtDelivery` |
| `package` | Paket wird mit einem `item_withdraw` gemeinsam zurückgenommen | Dienst `testPackageNimmtTrackerUndChallengeZusammenZurueck`; Unit `testPaketRuecknahmeNimmtKarteUndTrackerZurueck` |

**`challenge_create`**

| Angabe | Wirkung / Ablehnung | Test |
|---|---|---|
| `title` | Titel der Karte | UI `testVarianteTitelAendertDieKarte`, `testHandyBeimEssenWegUpdateAendertTitel` |
| `symbol` | Symbol der Karte | UI `testVarianteSymbolAendertDieAnzeige` |
| `description` | Text vor dem Starttag | UI `testBeschreibungErscheintVorDemStarttag`, `testBeschreibungVerschwindetAmStarttag`, `testVarianteBeschreibungAendertDenText` |
| `startDate` | Starttag; Fenster am Dienst: ein Tag vor bis 30 Tage nach `createdAt` | UI `testBeschreibungVerschwindetAmStarttag`, `testStufe2NachDreiTagen`; Dienst `testUpdateOhneStartdatumWirdAbgelehnt`, `testStartdatumZuFruehWirdAbgelehnt`, `testStartdatumZuSpaetWirdAbgelehnt` |
| `stages[].days`, Stufenzahl | „Stufe x von y · Tag x von y“, bis sechs Stufen | UI `testStufe1Von3AusDerKette`, `testStufe2NachDreiTagen`, `testLetzterTagDerLetztenStufe`, `testVarianteStufenzahlZwei`, `testVarianteStufenSechsZeigtSechsStufen` |
| 0 oder 7 Stufen | Ablehnung `/items/0/stages` | Dienst `testNullStufenWerdenAbgelehnt`; Bestand `challenge_create: sechs Stufen gültig, sieben abgelehnt mit Pfad /items/0/stages` |
| Stufe über 90 Tage, Gesamtdauer über 90 Tage | Ablehnung | Dienst `testStufeUeberNeunzigTageWirdAbgelehnt`, `testGesamtdauerUeberNeunzigTageWirdAbgelehnt` |
| `impulses[].text` | Impuls des Tages | UI `testStufe1Von3AusDerKette`, `testVarianteImpulsTextAendertDieAnzeige` |
| `impulses[].moment` `day`/`evening` | `challengeMoment` mit Wert | UI `testHandyBeimEssenWegZeigtMomentTag`, `testAbendrueckblickZeigtMomentAbend`, `testVarianteMomentEveningAnS3`; Dienst `testFassungHandyBeimEssenWegIstEinsUndKommtBeiAlterAppAn` |
| `impulses[].question` | Nachfrage als Überschrift im Blatt | UI `testVarianteNachfrageZeigtUeberschriftImBlatt`; Bestand `testSheetShowsQuestionAsHeading` |
| `impulses[].kind` `impulse` | Impuls des Tages, Fassung 2 | UI `testVarianteKindImpulseZeigtImpulsText`; Dienst `testKetteVariantenErzeugenDeliveryAbendrueckblick`, `testFassungKindImpulseIstZwei`, `testFassungKindImpulseWartetBeiAlterApp` |
| `impulses[].kind` `question` | Frage des Tages, Fassung 2 | UI `testAbendrueckblickZeigtMomentAbend`; Dienst `testFassungKindQuestionIstZwei`, `testFassungKindQuestionWartetBeiAlterApp` |
| `goal.type` `meditation`, `workout` | füllt sich aus der Sitzung; ältere App bekommt es nicht | UI `testSitzungFuelltTagDerZielStufe`, `testBewegungAmTagFuelltNachWorkout`, `testBewegungAmTagMeditationZaehltNicht`; Dienst `testFassungBewegungAmTagWartetBeiAlterApp`, `testFassungMeditationEinuebenS7WartetBeiAlterApp`, `testFassungAbendroutineWartetBeiAlterApp`, `testFassungStufenSechsWartetBeiAlterApp` |
| `goal.minutes` | Schwelle (2 gegen 3, 20 gegen 30) | UI `testZuWenigMinutenFuelltNicht`, `testVarianteMinutesAendertSchwelle`, `testBewegungAmTagVarianteMinutesAndereFuelltNichtBei20Minuten` |
| `goal.trackerId` `builtin.noalc` | NoAlc füllt den Tag, Quelle Meditation nicht; im Prüfer immer bekannt | UI `testNoalcKarteIstQuelleTracker`, `testNoalcEintragFuelltTagDerZielStufe`, `testNoalcQuelleMeditationFuelltNichtAusNoalc`; Dienst `testKetteNoalcInputErzeugtDelivery`, `testFassungNoalcWartetBeiAlterApp`; Prüfer `knownTrackers fehlt: builtin.noalc ist immer bekannt` |
| `goal.trackerId` `claude.<id>` | Ziel-Zeile trägt den Trackernamen; unbekannt abgelehnt | UI `testZielStufeAufClaudeTrackerZeigtTrackerName`; Dienst `testKetteZielStufeAufClaudeTrackerInputErzeugtDelivery`, `testKetteVariantenErzeugenDeliveryZielStufeAufClaudeTracker`, `testZielStufeAufUnbekanntenClaudeTrackerWirdAbgelehnt`; Unit `testApplyChallengeResolvesBuiltinOwnAndClaudeTracker` |
| `goal.trackerId` `own.<uuid>` | bekannt: angenommen mit Name; unbekannt: `TARGET_UNKNOWN`; keine UI-Fassung, weil die Kennung erst zur Laufzeit entsteht | Unit `testStoreApplyResolvesExistingOwnTrackerForGoalStage`, `testStoreApplyRejectsUnknownOwnTrackerForGoalStage`; Dienst `challenge_create: Ziel-Stufe auf Tracker aus der Abschrift (Claude, eigen, builtin.noalc)` |
| unbekannte `trackerId` | Ablehnung `/items/0/stages/0/content/goal/trackerId` | Dienst `testUnbekannterTrackerBleibtAbgelehnt` |
| gemischte Stufen | je Tag die passende Zeile | UI `testGemischteStufenZeigenJeTagDieRichtigeZeile` |
| `moment` an Ziel-Stufe | Ablehnung `/items/0/stages/0/content/moment` | Dienst `testMomentAnZielStufeWirdAbgelehnt` |
| `why` | Pflichtfeld, keine Anzeige | Dienst `testWhyLeerWirdAbgelehnt`, `testWhyUeberDreihundertZeichenWirdAbgelehnt`, `testKetteDehnenEinfuehrenInputErzeugtDelivery` |
| `package` | Paket gemeinsam zurückgenommen | Dienst `testPackageNimmtTrackerUndChallengeZusammenZurueck`; Unit `testPaketRuecknahmeNimmtKarteUndTrackerZurueck` |
| Neustart, Ändern, Zurücknehmen je Schritt | S3, S6, S7, S8, S9 | siehe Abschnitt 1 (D4, D8) |

---

### 6. Verbleib der Prüfernotizen

**6a. Befunde des Adversary-Dialogs dieses Schnitts (F001 bis F012, `adversary-dialog.md`)**

| ID | Schwere | Befund | Verbleib |
|---|---|---|---|
| F001 | MEDIUM | Unit-Tests für `joker`, `dayStartHour`, `type` lasen keines der Paare unter `vertrag/`; Varianten `mit-joker`, `tagesstart-vier`, `typ-saboteur` von keinem App-Test benutzt | **behoben** (Runde 3): `ClaudeTrackerWirkungTests` liest `zusatz-s6-bestand-stufen.json` (`pairDelivery`, `pairItem`, `pairTracker`); Streak 1 gegen 9, Tagesgrenze 03:30/04:30, Typ good gegen saboteur; `green-unit.txt`: `testJokerAendertStreakBeiGleichenEintraegen`, `testDayStartHourVerschiebtDenTag`, `testTypWirdAusDerLieferungUebernommen` passed, 1169 Tests, 0 Fehler. Nicht zu verwechseln mit Schnitt-0-F001 (6b) |
| F002 | MEDIUM | Beleg-Log für `KarteWocheUITests` fehlte | **behoben** (Runde 3): `green-ui-KarteWocheUITests.txt`, Executed 23, 0 Fehler; Skript prüft je UI-Klasse Datei und Klassenname im Log (`ok AC-G-26 alle 13 UI-Klassen haben ein Beleg-Log`) |
| F003 | MEDIUM | `testNoalcEintragFuelltTagDerZielStufe` prüfte vor 18 Uhr nur „bleibt offen“ | **behoben** (Runde 3): liest `challengeDots` vor und nach dem Eintrag, Beleg `green-ui-KetteZielStufe-noalc.txt` (`F003-BELEG … vorher=-o… nachher=xo…`, Executed 1, 0 Fehler); Rest siehe F011 |
| F004 | LOW | `DOCS/vertrag/felder.json` verändert, obwohl die Spec „unverändert“ sagt | **bewusst belassen**, Tech-Lead-Freigabe 2026-12-08: gegen die Basis (`c5148fb`) trägt `felder.json` nur noch den Eintrag `icon` (area habits, status bestand); `effect` (habits) entfiel nach der Zusammenführung, `effect` (workout) stammt aus #234. Grund: `lieferformat.md` nennt `icon` in Backticks, der Vertragstest vergleicht Namen. `Scripts/test-vertrag.sh`: Checks: 8 passed |
| F005 | LOW | Negativprüfung auf `s10-` in `allFiles` entfiel, Zahl der Paare in der Spec veraltet | **bewusst belassen**: Zusicherung in `KetteGeruestUITests.swift` Z. 43 ersetzt, weil die `s1`-/`s10`-Paare jetzt `delivery` tragen (alle 58 Dateien unter `vertrag/` tragen es, einzeln geprüft); `allFiles` gleich der Dateiliste mit `delivery` bleibt geprüft (Z. 33 bis 37), dazu `testAllFilesEnthaeltDieSechzehnGewohnheitenPaare` und der Wegwerf-Test Z. 47 bis 58. `green-ui-KetteGeruestUITests.txt`: Executed 6, 0 Fehler. Die Skriptmeldung heißt jetzt „alle 19 Paare (S3, S6 bis S9) tragen delivery“ |
| F006 | LOW | Die Testwerte hängen als `accessibilityValue` im Release-Build; VoiceOver liest sie hinter dem Label mit („Tagsüber, day“, „kein Eintrag, empty“, „1/3 1/3“) | **offen, keine Entscheidung dokumentiert**: Der Dialog legt die Entscheidung beim Tech Lead (Vorschlag: nur im Testmodus setzen oder als `accessibilityHint`); Spec AC-G-25 (2) lässt die Werte ausdrücklich zu; die Zeilen sind im ausgelieferten Stand unverändert (`ChallengeTodayCard.swift` Z. 235, 262, 338, 362, 367). Weder Issue-Nummer noch Verwerfungsgrund in den Quellen: Beleg fehlt. Folge-Issue: noch anzulegen, Vorschlag „accessibilityValue der Testwerte nur im Testmodus (VoiceOver liest sie mit)“ |
| F007 | LOW | Zusammenfassungszeilen der Belege von Hand geschrieben, Skip nicht benannt | **behoben** (Runde 3): `green-dienst.txt`, `green-pruefer.txt`, `green-umfang.txt` nennen „1 übersprungen“ samt Datei bzw. „42 Prüfungen des Skripts“ |
| F008 | LOW | `item_update` mit `answer` als Zahl, null oder Text meldete „jetzt ohne Antwort“ (irreführender Grund; abgelehnt, nichts gespeichert) | **offen, in diesem Schnitt nicht behoben**: Der Dialog schlägt Korrektur an `write-tools.ts:237` vor; geändert wurde nur der Fall `answer: {type: 5}` (F004 aus Schnitt 0). Die Lieferung wird abgelehnt, nur der Grund irritiert. Issue-Nummer: Beleg fehlt, Folge-Issue noch anzulegen |
| F009 | LOW | neue Dateien (`tracker-saboteur-scale.json`, zehn Paare, Symlink `node_modules`) noch nicht eingecheckt | **behoben**: Paare und `invalid/tracker-saboteur-scale.json` sind versioniert (Commit 86d82b5, `git ls-files`); der Symlink `Contracts/validator/node_modules` bleibt ungetrackt |
| F010 | LOW | `challengeDots`/Tagesblatt in ChallengeHeuteKarteUITests (Rückgabe aus Validierung 08.12.) | **erledigt**: nicht nachstellbar (13 grüne Läufe inkl. CPU-Last, vor und nach 18 Uhr), Uhrzeit-Verdacht widerlegt, Adversary Runde 5 VERIFIED; Nachlauf 2026-12-09 11:03–11:13 Uhr MEZ beide Tests je 3× ohne Wiederholung grün (`validate-f010-nachlauf-*.txt`) |
| F011 | LOW | `testNoalcEintragFuelltTagDerZielStufe`: Zweig ab 18 Uhr | **erledigt**: 2026-12-08 19:28–19:31 Uhr MEZ grün (`validate-f011-abendzweig.txt`, Issue-Kommentar) |
| F012 | LOW | Stand nicht vollständig vorgemerkt (Auflösung, neue Paare) | **behoben**: alles in Commit 86d82b5 (`git ls-files`); `green-umfang.txt` danach gefahren |

**6b. Befunde aus Schnitt 0 (F001 bis F008, Spec O24, AC-G-51; #229 AC-18)**

| ID | Befund | Verbleib |
|---|---|---|
| F001 | `UITEST_SEED_DAYS_AGO` am Montag: nur ein Tag herstellbar, der Zweig `d > 0` in `seedEnd` nie in einem protokollierten Lauf, `AppleFirstWeekday`-Messung ohne Protokoll | **offen**: Test an einem Tag mit mindestens 3 herstellbaren Tagen nachholen, frühestens Mittwoch 2026-12-09 (Wochenbeginn Montag), mit Messprotokoll; vom Tech Lead mit Datum vermerkt. Heute (Dienstag 2026-12-08) sind `producibleDays(3)` = 2 Tage herstellbar. Der Test `testWocheErreichtNachDreiTagenAufEchtemWeg` ist grün (23/0), belegt am Dienstag aber nur „2 von 3“. Der Verbleib liegt bei #229 (Schnitt 3 oder später) |
| F002 | `test_AC16_163` Wackeln nicht nachstellbar | **verworfen mit Grund**: „Wackeln nicht nachstellbar, Test unverändert“; `AtemSectionsUITests` liegt außerhalb des Bereichs; Last-Bedingung: parallele Läufe |
| F003 | Parsing von `UITEST_SEED_*` parallel: `compactMap` gegen `map` | **behoben**: `testSeedListenSindParallel` in `KetteGeruestUITests.swift` (Executed 6, 0 Fehler); App-Parsing unverändert (nur DEBUG) |
| F004 | Dienst meldete nicht-textliche Antwortart als „ohne Antwort“; App-Test prüft Ausweg nicht | **behoben** für `answer: {type: 5}`: `write-tools.ts` (2 Zeilen), `testNichtTextAntwortartMeldetPrueferGrund`, `testChangingAnswerTypeRejectionNamesWayOut`; Rest siehe Dialog-F008 (offen) |
| F005 | Beleg-Logs der Kartenläufe ohne `Executed N` und uncommitted | **behoben**: `ok AC-G-51 alle 22 Beleg-Logs tragen Executed N (N >= 1) und sind eingecheckt` |
| F006 | kein Test für den Abschrift-Fall (Vergleich entfällt) | **behoben**: `testAbschriftNurUebergehtDenVergleich` |
| F007 | Neuplanung einer Erinnerung beim Löschen einer Karte; `ClaudeTrackerGateway.snapshots()` ohne eigenen automatischen Test (aus #178) | **offen bei #178**, in diesem Schnitt nicht behoben, weil Erinnerungen außerhalb des Bereichs liegen; an #229 übergeben |
| F008 | `cardIds` in `write-tools.ts` zählt Lieferungen mit `text` ohne höchste Revision (aus #178) | **offen bei #178**, wie F007; im Hauptstand wurde `cardIds` inzwischen durch #243 überarbeitet („je Kennung die höchste Revision“), ein Nachweis, dass F008 damit erledigt ist, steht nicht in den Quellen: Beleg fehlt |

Älteste Schulden `XCTSkip` in `LeanHealthTimerUITests.swift` (143, 248, 571): laut Spec sind die drei Editor-Tests im Bereich ohne `XCTSkip` umgebaut (Tracker aus dem Paar `zusatz-s6-bestand-zaehler`); `green-ui-Editor-test…` je Executed 1, 0 Fehler. Die übrigen älteren `XCTSkip` der Datei gehören zur Schulden-Liste in #229.

---

Teil von #229; #229 bleibt offen bis nach Schnitt 3.


**Nachträge Validierung 2026-12-09:** F006 und F008 an #229 übergeben (Kommentar vom 09.12.). F013 (LOW, Wartezeit `openCalendarToday`) nur vermerkt. F014 (LOW, Testaufbau): nach Neuinstallation der App fragt Health beim ersten „Abschließen“, das Blatt verdeckt das Abschlussblatt, `testDayDetailImpulseDayUnchanged` dann rot; mit erteilter Health-Antwort grün (`validate-f010-nachlauf-nach-neuinstallation.txt`). Schnitt-0-F001 am Mittwoch nachgeholt: `testWocheErreichtNachDreiTagenAufEchtemWeg` 3/3 grün (`validate-f001-woche-mittwoch.txt`).