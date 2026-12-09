# Adversary Dialog — feat-233-wirkung-gewohnheiten
Spec: DOCS/specs/features/feature-233-wirkung-gewohnheiten.md
Datum: 2026-12-08 07:40

## Checkliste
- [x] **AC-G-1 (Lieferprobe, Schritt 1 der roten Tests):** Die sechzehn Gewohnheiten-Paare (sechs erweiterte und zehn neue Dateien: vier `zusatz-s7-…`/`zusatz-s8-…` aus dem Grundumfang und sechs aus der zweiten Phase, nämlich fünf Bestand `tracker_create` und ein Paar für die Ziel-Stufe auf einen Claude-Tracker) tragen `delivery`, und der Dienst erzeugt aus `input` genau diese Lieferung (nach `normalized`). Die Lieferprobe ist das Paar `s7-dehnen-einfuehren.json` auf zwei Ebenen: Dienst `server/test/kette-gewohnheiten.test.ts/testKetteDehnenEinfuehrenInputErzeugtDelivery` (zuerst) **und** UI `KetteStufenplanUITests/testStufe1Von3AusDerKette` (siehe AC-G-14); beide waren in der ersten roten Phase rot am selben Grund (Paar ohne `delivery`). Danach ein Dienst-Test je Paar des Grundumfangs: `testKetteHandyBeimEssenWegInputErzeugtDelivery`, `testKetteSchlafCheckInputErzeugtDelivery`, `testKetteAbendrueckblickInputErzeugtDelivery`, `testKetteDankbarkeitInputErzeugtDelivery`, `testKetteMeditationEinuebenS7InputErzeugtDelivery`, `testKetteAbendroutineInputErzeugtDelivery`, `testKetteMeditationEinuebenS8InputErzeugtDelivery`, `testKetteBewegungAmTagInputErzeugtDelivery`, `testKetteNoalcInputErzeugtDelivery` (dazu `testKetteDehnenEinfuehrenInputErzeugtDelivery`, zusammen zehn). Für die sechs in der zweiten Phase neuen Paare je eine Kette: `testKetteBestandZaehlerInputErzeugtDelivery`, `testKetteBestandJaNeinInputErzeugtDelivery`, `testKetteBestandStufenInputErzeugtDelivery`, `testKetteBestandBewusstseinInputErzeugtDelivery`, `testKetteBestandVermeidenInputErzeugtDelivery`, `testKetteZielStufeAufClaudeTrackerInputErzeugtDelivery` (Letzterer über zwei Aufrufe, siehe AC-G-34). Dienst-Tests der Varianten, je Paar eine Schleife über alle Varianten des Paares (Variantentabelle unter „Paare“): `testKetteVariantenErzeugenDeliveryHandyBeimEssenWeg`, `testKetteVariantenErzeugenDeliverySchlafCheck`, `testKetteVariantenErzeugenDeliveryDehnenEinfuehren`, `testKetteVariantenErzeugenDeliveryMeditationEinuebenS8`, `testKetteVariantenErzeugenDeliveryBewegungAmTag`, `testKetteVariantenErzeugenDeliveryNoalc`, `testKetteVariantenErzeugenDeliveryAbendrueckblick`, `testKetteVariantenErzeugenDeliveryBestandZaehler`, `testKetteVariantenErzeugenDeliveryBestandStufen`, `testKetteVariantenErzeugenDeliveryBestandBewusstsein`, `testKetteVariantenErzeugenDeliveryZielStufeAufClaudeTracker`.
- [x] **AC-G-2 (Funktionstest von `normalized`):** `normalized` ersetzt `items[].startDate` durch den Versatz „+N“ zu `createdAt`; `kette.ts` hat `withStartDates` für `input` und `update.input.fields`. Dienst, `kette-geruest.test.ts`: `testNormalizedSetztStartdatumAlsVersatz` (an Beispiel-Lieferungen mit festem `createdAt`, `startDate` = Tag von `createdAt` plus 0, 1 und 30: erwartet „+0“, „+1“, „+30“), `testNormalizedLaesstTrackerOhneStartdatumUnveraendert`, `testWithStartDatesErsetztNurPlatzhalter` (festes Datum im `input` ist ein Fehler, wie in `vertrag.test.ts`).
- [x] **AC-G-3:** `ChainDelivery(file, startDaysAgo:)` setzt in `base`, `variant`, `update`, `withdraw` das Startdatum auf heute minus n Tage und ändert sonst nur `deliveryId` (E3); ohne Angabe bleibt der Versatz der Datei ab heute erhalten. UI ohne App-Start, `KetteGeruestUITests`: `testStartDaysAgoSetztNurStartdatumUndDeliveryId`, `testOhneStartDaysAgoBleibtVersatzDerDatei`.
- [x] **AC-G-4:** `ChainDelivery.allFiles` enthält genau die Paare mit `delivery`; nach diesem Schnitt gehören dazu die sechzehn Gewohnheiten-Paare plus die drei S9-Paare. UI ohne App-Start, `KetteGeruestUITests`: `testAllFilesEnthaeltDieSechzehnGewohnheitenPaare` (umbenannter Test: `allFiles` enthält die sechzehn Gewohnheiten-Paare plus die drei S9-Paare; zusätzlich zum Test aus Schnitt 0).
- [x] **AC-G-5:** `vertrag.test.ts` (nicht geändert) besteht mit den sechzehn Paaren: jede `delivery`, `variants[].delivery`, `update.delivery`, `withdraw.delivery` besteht `validateDelivery` ohne Kontext; `sN-` je genau einmal; alle Dateien erfüllen die Form. Dienst, `server/test/vertrag.test.ts`: bestehende Tests grün, `Executed N tests`, N ≥ 1.
- [x] **AC-G-6 (E1, Pfadregel):** `saboteur` mit `answer.type scale` wird abgelehnt mit Pfad `/items/0/type`, Grund und Ausweg („`good` setzen oder `answer` weglassen“), nichts gespeichert; `saboteur` mit `answer.type note` bleibt abgelehnt bei `/items/0/answer/type` (unverändert). Prüfer, `Contracts/validator/test/karte-s6.test.ts`: `saboteur mit Skala wird abgelehnt` (neu, plus `invalid/tracker-saboteur-scale.json`), `saboteur mit Antwort note wird abgelehnt` (unverändert), `good mit Skala oder Notiz sind gültig` (Rest des umgedrehten Tests); Dienst, `kette-gewohnheiten.test.ts`: `testSaboteurMitSkalaWirdAbgelehnt` (Pfad `/items/0/type`), `testSaboteurMitNotizWirdAbgelehnt` (Pfad `/items/0/answer/type`). Rot-Beleg: `red-pruefer.txt`, `red-dienst.txt`.
- [x] **AC-G-7 (E4):** `builtin.noalc` als `goal.trackerId` einer Stufe ist ohne Prüfkontext bekannt; die Kette `zusatz-s8-noalc` besteht. Prüfer, `rules.test.ts`: `knownTrackers fehlt: builtin.noalc ist immer bekannt` (umgedreht, vorher `… ist unbekannt`); Dienst: `testKetteNoalcInputErzeugtDelivery` (in der ersten roten Phase rot bis E4), `testUnbekannterTrackerBleibtAbgelehnt` (`own.…` ohne Lieferung weiter `/items/0/stages/0/content/goal/trackerId`).
- [x] **AC-G-8 (D10, Geklärte Frage 1):** E1 und E4 stehen im selben Änderungssatz in `DOCS/vertrag/lieferformat.md` (Satz der S6-Regeln **ersetzt**, Spalte Werkzeug berichtigt: `impulses` nur an `challenge_create`, neue Zeile in „Wirkt oder wird abgelehnt“, Satz zu `builtin.noalc` in den S8-Regeln, Beschreibung der Fassungsregel genau nach `usesV2` (siehe Geklärte Frage 1 (c): jedes `answer` löst `/2` aus, ein Impuls nur mit `moment` **und** `kind`), Satz zum Ziel einer Stufe auf einen Tracker laut „Doku“ in „Scope“) und in `server/src/forms.ts` (ein Satz); `./Scripts/test-vertrag.sh` ist grün ohne Änderung des Skripts (Prüfungen 1, 2, 3, 4, 5, 7, 8, 10 im Standardlauf); AC-9 und AC-6 laufen nicht im Standardlauf (Kopfkommentar des Skripts) und werden nicht gefahren; `felder.json` unverändert; die Wurzel-`CLAUDE.md` hat höchstens 2 Zeilen mehr gegen `BASE`. Ebene Skript `./Scripts/test-vertrag.sh`: `Checks: N passed`, Exit 0.
- [x] **AC-G-9 (maschinell prüfbar):** Jede lieferbare Angabe von `tracker_create` und `challenge_create` im Bereich hat in der Tabelle „Angabe → Wirkungstest“ eine Zeile mit Wirkung oder Ablehnung und mindestens einem Testnamen. Ausgenommen ist ausdrücklich nur, was nicht Feld eines Werkzeug-Eintrags ist (siehe Text vor der Tabelle). Ebene Skript: `Tests/release/test-233-umfang.sh` prüft die Tabelle in dieser Spec: keine Zeile enthält das Wort „fehlt“ in der Wirkungsspalte, keine Zeile hat eine leere Spalte, und jeder in der Spalte „Ebene und Test“ in Backticks genannte Testname kommt wörtlich in den Testdateien vor (`server/test/`, `Contracts/validator/test/`, `LeanHealthTimerUITests/`, `LeanHealthTimerTests/`). Zusätzlich im Abschlusskommentar von #233 (Gegenlesen gegen `DOCS/vertrag/lieferformat.md`, Abschnitt „Gewohnheiten“). Bestandstests, die die Tabelle nennt und die in keinem anderen Kriterium stehen (sie heißen genau wie in den Testdateien): `testWortlautKarteSkala`, `testWochenzeileGegenTaeglich`, `testRhythmUnitDayWirdAbgelehnt`, `testZweiGegenDreiMalZeigtVonZweiGegenVonDrei`, `testRhythmOhneAnswerWirdAbgelehnt`, `testKraftDreimalDieWocheZeigtNullVonDrei`, `testKraftWirdAngenommen`, `testAutoOhneRhythmWirdAbgelehnt`, `testQuelleWorkoutGegenMeditation`, `testWorkoutSourceIgnoresMeditationMinutes`, `testMeditationSourceIgnoresWorkoutMinutes`, `testAutoZielUnbekannterTypWirdAbgelehnt`, `testMinutenFuenfzehnGegenZwanzig`, `testFifteenMinutesFulfillDay`, `testFourteenMinutesDoNotFulfillDay`, `testKarteQuelleTrackerWirdAngenommen`, `testErfuelltRegelBeiEintragDrei`, `testErfuelltRegelBeiEintragZwei`, `testScaleAtLeastThreeRule`, `testScaleAtMostRule`, `testAtLeastAnTaeglicherKarteWirdAbgelehnt`, `testAutoMitFulfilledWirdAbgelehnt`, `testAtLeastAtMostBoundary`, `testAntwortVierOhneNotizUndNotizSpaeter`, `testSheetShowsQuestionAsHeading`, `testApplyChallengeResolvesBuiltinOwnAndClaudeTracker` sowie der Prüfer-Test `answer.max 7 wird abgelehnt`.
- [x] **AC-G-10:** Karte S6 und Notiz: Skala mit `note: false` zeigt kein Notizfeld (`challengeInlineNote` nicht vorhanden), mit `note: true` (Paar `s6-schlaf-check`) ist es da; `answer.type note` (Paar `zusatz-s6-dankbarkeit`) zeigt die Notiz-Karte; die Variante `kind-impulse` an `zusatz-s6-abendrueckblick` zeigt `challengeImpulseText` statt `challengeQuestionText`. UI, `KetteKarteUITests`: `testSchlafCheckZeigtNotizfeld`, `testVarianteNoteFalseZeigtKeinNotizfeld`, `testDankbarkeitKarteMitNotiz`, `testVarianteKindImpulseZeigtImpulsText`. Dazu die Antwortart an zwei Lieferungen: die Variante `art-notiz` an `s6-schlaf-check` (`answer` ohne `note`, `min`, `max`, mit `type: note`; `text` und `fulfilled` bleiben) zeigt die Notiz-Karte statt der Skala; UI, `KetteKarteUITests`: `testVarianteArtNotizZeigtKeineSkala` (Skala der Karte in der Grundfassung vorhanden, in der Variante nicht vorhanden; Notizfeld umgekehrt); Dienst: Namenliste von `testKetteVariantenErzeugenDeliverySchlafCheck`.
- [x] **AC-G-11:** Das Symbol der Karte hat die Kennung `challengeSymbol` (1 Zeile in `ChallengeTodayCard.swift`) und zeigt das gelieferte Symbol; die Variante `symbol` an `s3-handy-beim-essen-weg` zeigt das andere. UI, `KetteKarteUITests`: `testKarteZeigtGeliefertesSymbol` (Paar `s6-schlaf-check`, Lieferung von `tracker_create`; in der ersten roten Phase rot bis zur Kennung), `testVarianteSymbolAendertDieAnzeige` (Paar `s3-handy-beim-essen-weg`, Lieferung von `challenge_create`, Grundfassung gegen Variante); damit ist das Symbol für beide Werkzeuge belegt; verglichen wird der Wert der Kennung (das Symbol selbst), kein deutscher Text.
- [x] **AC-G-12 (festgelegt am Code):** `challengeMoment` steht bei `day` und bei `evening`; es fehlt bei keinem von beiden. Der Wert der Kennung (`accessibilityValue`, siehe „Kennungswerte“) ist `day` bzw. `evening`. UI, `KetteKarteUITests`: `testHandyBeimEssenWegZeigtMomentTag` (Wert `day`), `testAbendrueckblickZeigtMomentAbend` (Wert `evening`), `testVarianteMomentEveningAnS3` (Variante `moment-evening` an `s3-handy-beim-essen-weg`: Wert wechselt von `day` auf `evening`). `challengeMoment` ist nur bei Frage-Tagen im Kartenmodus nicht vorhanden (Bestand `testQuestionDayShowsHeaderQuestionNoteField`).
- [x] **AC-G-13:** `description` erscheint vor dem Starttag (Phase `upcoming`, `challengeDescription`); die Paare starten mit „+1“, die unveränderte Kette genügt. UI, `KetteKarteUITests`: `testBeschreibungErscheintVorDemStarttag`; ab dem Starttag (`startDaysAgo: 0`) ist sie weg: `testBeschreibungVerschwindetAmStarttag`.
- [x] **AC-G-14 (Lieferprobe UI):** Stufenzahl und Tagesanzeige: `challengeDayLabel` trägt den Wert `<stage>/<count> <dayInStage>/<stageLength>` (siehe „Kennungswerte“). `s7-dehnen-einfuehren` hat Stufen von 3, 4 und 7 Tagen: am ersten Tag (`startDaysAgo: 0`) `1/3 1/3`, nach `startDaysAgo: 3` `2/3 1/4`, am letzten Tag (`startDaysAgo: 13`) `3/3 7/7`; die Variante `stufen-zwei` (zwei Stufen) zeigt `1/2 1/3`; die zwei neuen S7-Paare zeigen am ersten Tag `1/3 …` (Zähler der Stufen). UI, `KetteStufenplanUITests`: `testStufe1Von3AusDerKette` (erster roter UI-Test, Teil der Lieferprobe), `testStufe2NachDreiTagen`, `testLetzterTagDerLetztenStufe`, `testVarianteStufenzahlZwei`, `testZusatzPaareS7ZeigenStufe1Von3`.
- [x] **AC-G-15 (Zahlen festgelegt):** Ziel-Stufen (S8), Erwartung über Kennungen und ihre Existenz (`challengeDoneState`, `challengeAutoLabel_<itemId>`, `challengeGoalLine_<itemId>`), nie über deutschen Text. Das Paar `s8-meditation-einueben` hat Stufen mit 2, 5 und 10 Minuten Meditation; am ersten Tag (`startDaysAgo: 0`) gilt 2 Minuten. Eine Sitzung von genau 2 Minuten (`uitest-seed-session`, Art `meditation`, `UITEST_SEED_MINUTES=2`) füllt den Tag (`challengeDoneState` da, kein Eintragen-Knopf, `challengeAutoLabel_<itemId>` da); eine Sitzung von 1 Minute füllt ihn nicht (`challengeDoneState` nicht vorhanden). Die Variante `minutes-andere` setzt das Stufenziel auf 3 Minuten: 2 Minuten füllen nicht, 3 füllen. `zusatz-s8-bewegung-am-tag` (Workout, 20 Minuten, 14 Tage, Annahme O10) wird von 20 Minuten Workout gefüllt, 19 Minuten Workout füllen nicht, 20 Minuten Meditation zählen nicht. `zusatz-s8-noalc` (Tracker `builtin.noalc`) zeigt `challengeGoalLine_<itemId>` und `challengeAutoLabel_<itemId>` ohne Eintragen-Knopf. Gemischte Stufen (Variante `stufen-gemischt`: Impuls-Stufe, dann Ziel-Stufe) zeigen am Impuls-Tag `challengeImpulseText`, am Ziel-Tag `challengeGoalLine_<itemId>`. UI, `KetteZielStufeUITests`: `testSitzungFuelltTagDerZielStufe` (2 Minuten), `testZuWenigMinutenFuelltNicht` (1 Minute), `testVarianteMinutesAendertSchwelle`, `testGemischteStufenZeigenJeTagDieRichtigeZeile`, `testBewegungAmTagFuelltNachWorkout`, `testBewegungAmTagMeditationZaehltNicht`, `testNoalcKarteIstQuelleTracker`.
- [x] **AC-G-16 (E8):** Bestand `tracker_create` am Bildschirm: die Statusanzeige trägt die Kennung `trackerStatus_<mode>` (an beiden Stellen in `TrackerRow.swift`, dazu zwei Zeilen `.accessibilityElement(children: .combine)`, AC-G-25); je Modus (Ja/Nein, Stufen, Bewusstsein, Vermeiden und die Felder `levels`, `dailyGoal`) zeigt der Bildschirm den gelieferten Wert. UI, `ClaudeGewohnheitUITests`: die sechs Fälle `testBestandJaNeinZeigtStatus`, `testBestandStufenZeigtStatus`, `testBestandBewusstseinZeigtStatus`, `testBestandVermeidenZeigtStatus`, `testBestandTagesZielZeigtZaehlerStand`, `testBestandStufenZahlZeigtAnzahl` existieren als Bestand aus der ersten roten Phase (Grundumfang) und werden in der zweiten Phase auf Paare umgestellt und berichtigt (Auswahl der sechs: Annahme O6). Berichtigung nach dem ersten Grün-Lauf (`testBestandStufenZeigtStatus` und `testBestandStufenZahlZeigtAnzahl` sind rot, weil die Annahme des Tests nicht zur Anzeige passt; die App verhält sich richtig): Die Statusanzeige wird innerhalb der Karte der Gewohnheit gesucht, nicht über einen Punktabstand (die Statusanzeige einer Stufen-Gewohnheit steht 83 Punkte unter dem Namen, der erste Entwurf erlaubte 80); die Stufenzahl steht nicht im Statustext, sondern ist die Zahl der Knöpfe `generic_<icon>` der Karte. Zahlen sonst aus dem Label, kein fester deutscher Text. Die Lieferungen der Fälle kommen aus den Paaren `zusatz-s6-bestand-*` (AC-G-39), nicht aus handgebautem JSON (`bestandDeliveryJSON` entfällt). Zwei Lieferungen je Angabe: `dailyGoal` an der Variante `ziel-andere` des Paares `zusatz-s6-bestand-zaehler` (6 gegen 10): neu in der zweiten Phase, UI, `ClaudeGewohnheitUITests`: `testVarianteDailyGoalAendertZaehlerStand` (Zahl im Statustext `trackerStatus_counter` entspricht dem gelieferten Wert); `levels` an der Variante `stufen-vier` (drei gegen vier Knöpfe `generic_<icon>`: `testBestandStufenZahlZeigtAnzahl`).
- [x] **AC-G-17 (E6):** `joker`, `dayStartHour` und `fulfilled.rule entered` wirken im Verhalten; die zwei Lieferungen je Angabe sind Varianten des Paares `zusatz-s6-bestand-stufen` (`mit-joker`: Joker hinzugefügt; `tagesstart-vier`: `dayStartHour` 4 hinzugefügt). Unit, `LeanHealthTimerTests/ClaudeTrackerWirkungTests`: `testJokerAendertStreakBeiGleichenEintraegen`, `testDayStartHourVerschiebtDenTag`, `testEnteredGleichFehlendeFulfilledRegel`. Der Typ des Trackers wirkt an zwei Lieferungen, die sich nur im Typ unterscheiden (Variante `typ-saboteur` am Paar `zusatz-s6-bestand-stufen`, Modus `levels` ist für beide Typen erlaubt): Unit, `ClaudeTrackerWirkungTests`: `testTypWirdAusDerLieferungUebernommen` (Grundfassung `good`, Variante `saboteur`). Ein Typ-Wechsel allein an `zusatz-s6-bestand-ja-nein` wird vom Dienst abgelehnt (Modus `yesNo` passt nicht zu `saboteur`): `testTypPasstNichtZumModusWirdAbgelehnt` (AC-G-19).
- [x] **AC-G-18 (Ziel-Stufe auf Tracker, ohne Grenze):** Die Kennung des Ziel-Trackers wirkt in allen drei Formen, jeweils mit eigener Ebene und eigenem Test: (a) `builtin.noalc`: Ebene UI, Datei `KetteZielStufeUITests.swift`, `testNoalcEintragFuelltTagDerZielStufe` (AC-G-31); (b) `claude.<id>`: Ebene UI, Datei `KetteZielStufeUITests.swift`, `testZielStufeAufClaudeTrackerZeigtTrackerName`, und Ebene Dienst, Datei `server/test/kette-gewohnheiten.test.ts`, `testKetteZielStufeAufClaudeTrackerInputErzeugtDelivery` (AC-G-34); (c) `own.<uuid>`: Ebene Unit, Datei `LeanHealthTimerTests/ClaudeTrackerAnnahmeTests.swift`, `testStoreApplyResolvesExistingOwnTrackerForGoalStage` (angenommen) gegen `testStoreApplyRejectsUnknownOwnTrackerForGoalStage` (abgelehnt), und Ebene Dienst, Datei `server/test/mcp-habit.test.ts`, `challenge_create: Ziel-Stufe auf Tracker aus der Abschrift (Claude, eigen, builtin.noalc)` gegen `challenge_create: Ziel-Stufe auf unbekannten Tracker -> isError mit Pfad, nichts gespeichert` (AC-G-34). Die Tabelle „Angabe → Wirkungstest“ führt für diese Angabe keine Zeile ohne Testnamen (Ebene Skript, AC-G-9).
- [x] **AC-G-19:** Der Dienst lehnt ab mit Feldpfad, Grund und Ausweg, nichts wird gespeichert (Anzahl Lieferungen unverändert). Ebene Dienst, Datei `kette-gewohnheiten.test.ts`, je Fall ein Test; Pfade aus dem Prüfer (`tracker.ts`, `challenge.ts`); 38 Ablehnungen im Endstand (21 im Grundumfang, 17 neu in der zweiten Phase):
- [x] **AC-G-20:** Fassung genau nach `usesV2` in `write-tools.ts` (`V2_FIELDS`): `hhhaven.delivery/2` schreibt der Dienst, sobald im Eintrag ein `answer` vorkommt (jede Art, ob `scale`, `note` oder `auto`; `note`, `min`, `max` sind keine eigenen Auslöser), ferner bei `goal` (Ziel-Stufe, Karte), `rhythm`, `fulfilled`, bei einem Stufenplan (`stages` mit mehr als einer Stufe) und bei einem Impuls, der `moment` **und** `kind` trägt (`kind` allein oder `moment` allein löst nichts aus); alles andere bleibt `/1`. Eine App, die nur `1` meldet, bekommt eine `/2`-Lieferung nicht (bleibt `waiting`). Dienst, `kette-gewohnheiten.test.ts`: `testFassungNotizIstZwei`, `testFassungKindQuestionIstZwei`, `testFassungKindImpulseIstZwei`, `testFassungStufenplanS7IstZweiUndWartetBeiAlterApp`, `testFassungZielStufeS8IstZweiUndWartetBeiAlterApp`. Isolierung des Auslösers `answer`: `testFassungBestandJaNeinKommtBeiAlterAppAn` (Paar `zusatz-s6-bestand-ja-nein` ohne `answer` bleibt `/1` und wird an eine App mit Kopfzeile `1` ausgeliefert) gegen `testFassungAnswerWartetBeiAlterApp` (AC-G-42). Isolierung des Auslösers `kind` mit `moment`: `testFassungHandyBeimEssenWegIstEinsUndKommtBeiAlterAppAn` (S3, AC-G-41: Impulse mit `moment` ohne `kind`) gegen `testFassungKindQuestionWartetBeiAlterApp`. **`fulfilled` und `rhythm`** sind allein nicht lieferbar und deshalb über die zweite zulässige Form gedeckt (Ablehnung mit Grund und Ausweg), je Angabe: `fulfilled` allein nicht lieferbar (Ablehnung: `testFulfilledOhneAnswerWirdAbgelehnt`, Prüfer `fulfilled ohne answer wird abgelehnt`); mit `answer` wartet die Lieferung bei älterer App (`testFassungAnswerWartetBeiAlterApp`, `testFulfilledAtLeastNurAnAppsMitFassung2`). `rhythm` allein nicht lieferbar (Ablehnung: `testRhythmOhneAnswerWirdAbgelehnt`); mit `answer` wartet die Lieferung bei älterer App (`testRhythmAnSkalaNurAnAppsMitFassung2`, `testRhythmAnNotizNurAnAppsMitFassung2`). Die UI-seitige Annahme je Angabe (Skala, Stufenplan, Ziel-Stufe) besteht schon im Bestand; kein neuer App-Test. Je Angabe, die `/2` auslöst, ein eigener Test gegen die ältere App (AC-G-42 bis AC-G-45).
- [x] **AC-G-21:** Neustart (AC-4): Karte S6, Stufenplan S7 und Ziel-Stufe S8 aus der Kette überstehen einen Neustart der App (`uitest-disk-store`, `uitest-reset-store` nur im ersten Start). UI: `KetteKarteUITests/testKarteUeberstehtNeustart`, `KetteStufenplanUITests/testStufenplanUeberstehtNeustart`, `KetteZielStufeUITests/testZielStufeUeberstehtNeustart`. Zusätzlich für S3 (AC-G-41) und S9 (vorhandener Test `testWochenstandUeberstehtNeustart`).
- [x] **AC-G-22:** Ändern (AC-6): `item_update` je S6, S7, S8 erzeugt `update.delivery` (Revision 2) wie in der Datei; Dienst-Test mit Startdatum (Geklärte Frage 2) und UI-Test „geänderte Angabe sichtbar“. Dienst, `kette-gewohnheiten.test.ts`: `testUpdateKarteSchlafCheck`, `testUpdateStufenplanDehnen` (Update mit `startDate` „+1“ wird angenommen und gleicht der Datei), `testUpdateZielStufeMeditation`, je `update.delivery` gleich der Datei und Revision 2; UI: `KetteKarteUITests/testUpdateAendertKarte`, `KetteStufenplanUITests/testUpdateAendertStufenplan`, `KetteZielStufeUITests/testUpdateAendertZielStufe`. Zusätzlich für S3 (AC-G-41) und S9 (vorhandener Test `testAktualisierungDreiAufZweiMalZeigtVonZwei`). Vier Paare des Bereichs tragen `update` und `withdraw` (`s3-handy-beim-essen-weg`, `s6-schlaf-check`, `s7-dehnen-einfuehren`, `s8-meditation-einueben`), dazu `s9-kraft-dreimal-die-woche` aus S9; Regel: je Schritt genügt ein Paar (Entscheidung E12).
- [x] **AC-G-23:** Zurücknehmen (AC-6): `item_withdraw` je S6, S7, S8 erzeugt `withdraw.delivery` (Fassung `/1`, `kind: withdrawal`); die Karte verschwindet aus „Heute“, nichts bleibt geplant (kein Punkt, keine Karte, keine Stufe), die Gewohnheit bleibt mit ihrem Verlauf. Dienst: `testWithdrawKarteSchlafCheck`, `testWithdrawStufenplanDehnen`, `testWithdrawZielStufeMeditation`; UI: `KetteKarteUITests/testWithdrawNimmtKarteAusHeute`, `KetteStufenplanUITests/testWithdrawNimmtStufenplanAusHeute`, `KetteZielStufeUITests/testWithdrawNimmtZielStufeAusHeute`, jeweils mit Prüfung „nichts bleibt geplant“. Zusätzlich für S3 (AC-G-41) und S9 (vorhandener Test `testRuecknahmeEntferntKarteAusHeute`).
- [x] **AC-G-24 (Umfang):** App-Code höchstens 250 Zeilen und höchstens 5 App-Dateien; gemessener Stand des Grundumfangs 14 Zeilen in 2 Dateien (Zählung des Skripts, einschließlich zweier `.accessibilityElement(children: .combine)`), dazu 13 neue Zeilen, erwartet 27, mit Zeilenumbrüchen höchstens 38, in 4 Dateien: `ChallengeTodayCard.swift`, `TrackerRow.swift`, `TrackerEditorSheet.swift`, `DayDetailSheet.swift`; keine Funktion über 50 Zeilen; „Nicht anfassen“ ohne Diff gegen `origin/main`. Ebene Skript `Tests/release/test-233-umfang.sh` (Prüfung „App-Umfang“).
- [x] **AC-G-25 (D9):** Kein neuer sichtbarer Text, kein neues Design, keine neue Oberfläche, kein Hinweis „von Claude“. Ausnahmen für Kennungen und Werte, ausdrücklich: (1) die Kennungen `challengeSymbol`, `trackerStatus_<mode>`, `challengeMenuEnd_<itemId>`, `challengeEndConfirm_<itemId>`, `trackerQuickLog_awareness`, `trackerQuickLog_avoidance`, `trackerEditorDone`, dazu zwei Zeilen `.accessibilityElement(children: .combine)` an der Statusanzeige in `TrackerRow.swift` (ohne sie liegt die Kennung `trackerStatus_<mode>` nicht auf einem lesbaren Element); (2) die `accessibilityValue` an `challengeMoment`, `challengeDayLabel`, `challengeStartsOn`, `challengeDoneState` (Skala), `challengeGoalLine_<itemId>`, `dayDetail.habitValue.<uuid>`; (3) Korrektur bei echtem Fehler, im Abschlusskommentar benannt (wie `fulfilled` in S9; er nennt Fehler, Stelle und Zeilen). Ebene Skript, Datei `Tests/release/test-233-umfang.sh`, Prüfung „Oberfläche“: Der Diff der Swift-Dateien unter `Meditationstimer iOS/` zeigt außer (3) nur `accessibilityIdentifier`-/`accessibilityValue`-Zeilen samt der kleinen Hilfsvariable für `challengeGoalLine` und den zwei `.accessibilityElement`-Zeilen; `Localizable.xcstrings` unverändert.
- [x] **AC-G-26 (D7, D11, D12):** Bestand und Durchlauf: die UI-Klassen `KarteFrageSkalaUITests`, `ChallengeHeuteKarteUITests`, `ChallengeStufenUITests`, `ChallengeQuelleUITests`, `ChallengeBeendenUITests`, `ClaudeGewohnheitUITests`, `HabitStripUITests`, `DayDetailHabitsUITests`, `KarteWocheUITests`, `KetteGeruestUITests` und die drei Kette-Klassen (`KetteKarteUITests`, `KetteStufenplanUITests`, `KetteZielStufeUITests`); dazu Unit `KarteWocheAnnahmeTests`, `ClaudeChallengeAnnahmeTests`, `ClaudeTrackerAnnahmeTests`, `WeekRhythmTests`, `ClaudeTrackerWirkungTests`, die Unit-Suite, Dienst-Suite, Prüfer-Suite und `Scripts/test-vertrag.sh` sind grün, jeweils mit `Executed N tests`, N ≥ 1 (Beleg je Lauf: `green-*.txt`, vom Skript geprüft, AC-G-51). Durchlauf im Simulator als Nutzer mit dem Stand, der ausgeliefert wird (iPhone 17 Pro, iOS 27.2): Lieferung `s7-dehnen-einfuehren` einspeisen, Karte „Stufe 1 von 3“, späterer Tag, Neustart, Aktualisieren, Zurücknehmen; Bilder über `simctl recordVideo` und `ffmpeg`; nichts auf Hennings Geräten.
- [x] **AC-G-27 (Anzeige-Texte):** Jeder Anzeige-Text hat eine Variante mit anderem Wert an einem Paar, und der UI-Test vergleicht zwei Lieferungen, die sich nur in diesem Text unterscheiden: Grundfassung und Variante werden nacheinander gestartet (`uitest-reset-store`), verglichen wird der Wert der Kennung mit dem Wert aus der gelieferten Datei (gelieferte Daten, kein fester Text). Varianten: `s3-handy-beim-essen-weg` `titel-andere` (`title`), `beschreibung-andere` (`description`), `impuls-text-andere` (`stages.0.content.impulses.0.text`); `s6-schlaf-check` `text-andere` (`text`), `name-andere` (`name`). Ebene UI, Datei `LeanHealthTimerUITests/KetteKarteUITests.swift`: `testVarianteTitelAendertDieKarte` (`challengeTitle`), `testVarianteBeschreibungAendertDenText` (`challengeDescription` vor dem Starttag), `testVarianteImpulsTextAendertDieAnzeige` (`challengeImpulseText`), `testVarianteFrageTextAendertDieKarte` (`challengeQuestionText`), `testVarianteNameAendertDenZeilennamenImTagesblatt` (Zeile in `dayDetail.habitRow.<uuid>`, Name über den gelieferten Text gefunden, O15). Ebene Dienst, Datei `server/test/kette-gewohnheiten.test.ts`: die Namenlisten in `testKetteVariantenErzeugenDeliveryHandyBeimEssenWeg` (`moment-evening`, `symbol`, `titel-andere`, `beschreibung-andere`, `impuls-text-andere`, `nachfrage`) und `testKetteVariantenErzeugenDeliverySchlafCheck` (`note-false`, `text-andere`, `name-andere`, `symbol-andere`, `art-notiz`) werden erweitert (geänderte rote Tests, keine neuen Namen).
- [x] **AC-G-28 (Symbol bei tracker_create):** Das Symbol der Karte eines Karten-Trackers wirkt an zwei Lieferungen, die sich nur im Symbol unterscheiden. Variante `symbol-andere` an `s6-schlaf-check` (`symbol` → anderes Symbol, Dienst-Variantenzeile in `testKetteVariantenErzeugenDeliverySchlafCheck`). Ebene UI, Datei `KetteKarteUITests.swift`: `testVarianteSymbolSchlafCheckAendertDieKarte` (Wert von `challengeSymbol`, Karte `challengeCard_card-<itemId>`). `testKarteZeigtGeliefertesSymbol` bleibt als Grundfall.
- [x] **AC-G-29 (Nachfrage vorhanden oder nicht vorhanden):** `impulses[].question` wirkt an zwei Lieferungen: Variante `nachfrage` an `s3-handy-beim-essen-weg` fügt `stages.0.content.impulses.0.question` hinzu. Ebene UI, Datei `KetteKarteUITests.swift`: `testVarianteNachfrageZeigtUeberschriftImBlatt` (Tipp auf `challengeCompleteButton`, dann `challengeSheetQuestion` vorhanden und mit dem gelieferten Wert; in der Grundfassung nicht vorhanden). Ebene Dienst: Namenliste von `testKetteVariantenErzeugenDeliveryHandyBeimEssenWeg` (siehe AC-G-27).
- [x] **AC-G-30 (sechs Stufen):** Die Variante `stufen-sechs` an `s7-dehnen-einfuehren` wirkt am Bildschirm: `challengeDayLabel` trägt am ersten Tag den Wert `1/6 1/<Tage der ersten Stufe>`, die Zahl der Tage liest der Test aus `stages[0].days` der gelieferten Variante. Ebene UI, Datei `LeanHealthTimerUITests/KetteStufenplanUITests.swift`: `testVarianteStufenSechsZeigtSechsStufen`.
- [x] **AC-G-31 (NoAlc füllt):** Eine Ziel-Stufe auf `builtin.noalc` füllt sich aus einem NoAlc-Eintrag und nicht aus einer Meditation; die Variante `quelle-meditation` an `zusatz-s8-noalc` kehrt das um. Muster: `KarteWocheUITests.swift` `testQuelleTrackerFuelltKarteAusTagesergebnis` samt Zeitzweig (vor 18 Uhr Ortszeit zählt der NoAlc-Tag für gestern, ab 18 Uhr für heute; O17). `tapNoAlcSteady()` wird aus `KarteWocheUITests.swift` in `KetteUITestCase.swift` gehoben. Ebene UI, Datei `LeanHealthTimerUITests/KetteZielStufeUITests.swift`: `testNoalcEintragFuelltTagDerZielStufe`, `testNoalcQuelleMeditationFuelltNichtAusNoalc`. Der bisherige `testNoalcKarteIstQuelleTracker` bleibt (Ziel-Zeile ohne Eintragen-Knopf).
- [x] **AC-G-32 (Bewegung, Minuten):** Die Variante `minutes-andere` an `zusatz-s8-bewegung-am-tag` (20 → 30) wirkt am Bildschirm: Eine Workout-Sitzung von 20 Minuten füllt die Grundfassung und füllt die Variante nicht. Ebene UI, Datei `KetteZielStufeUITests.swift`: `testBewegungAmTagVarianteMinutesAndereFuelltNichtBei20Minuten` (Sitzung per `uitest-seed-session`, Art `workout`).
- [x] **AC-G-33 (kind-impulse am Dienst):** Die Variante `kind-impulse` an `zusatz-s6-abendrueckblick` wird vom Dienst gegen `variant.delivery` verglichen, nicht nur auf `format` und `kind` geprüft. Ebene Dienst, Datei `server/test/kette-gewohnheiten.test.ts`: `testKetteVariantenErzeugenDeliveryAbendrueckblick` (Namenliste `kind-impulse`, Schleife `variantsGiveDelivery`). `testFassungKindImpulseIstZwei` bleibt.
- [x] **AC-G-34 (goal.trackerId):** Die Kennung des Ziel-Trackers wirkt in allen drei Formen, ohne Grenze (E5). (a) `claude.<id>`: Paar `zusatz-s8-tracker-claude` (Ziel-Stufe auf den Tracker aus dem Paar `zusatz-s6-bestand-ja-nein`) mit Variante `quelle-noalc` (`goal.trackerId` → `builtin.noalc`); die Zahl der Lieferungen ist zwei (erst Tracker, dann Challenge). Ebene UI, Datei `KetteZielStufeUITests.swift`: `testZielStufeAufClaudeTrackerZeigtTrackerName` (Wert von `challengeGoalLine_<itemId>` ist `tracker:<Name des gelieferten Trackers>` in der Grundfassung und ein anderer Wert in der Variante `quelle-noalc`). Ebene Dienst, Datei `kette-gewohnheiten.test.ts`: `testKetteZielStufeAufClaudeTrackerInputErzeugtDelivery` (Aufruf 1 `tracker_create` aus `zusatz-s6-bestand-ja-nein`, Aufruf 2 `challenge_create` mit der zurückgegebenen `itemId` statt der Datei-Kennung, Vergleich über `chainWithTracker` und `normalized`), `testKetteVariantenErzeugenDeliveryZielStufeAufClaudeTracker`, `testZielStufeAufUnbekanntenClaudeTrackerWirdAbgelehnt` (Ablehnung mit Feldpfad `/items/0/stages/0/content/goal/trackerId`, Grund, Ausweg). Der Dienst nimmt `claude.<id>` einer wartenden oder abgeholten `tracker_create`-Lieferung an (Beleg `write-tools.ts`, `trackers: idsOf(entries, "tracker")` aus Abschrift und Lieferungen; Test in `server/test/mcp-habit.test.ts`). (b) `own.<uuid>` ist belegt, nicht Grenze: zwei Lieferungen, die sich nur in der Kennung unterscheiden, in App und Dienst. Ebene Unit, Datei `LeanHealthTimerTests/ClaudeTrackerAnnahmeTests.swift`: `testStoreApplyResolvesExistingOwnTrackerForGoalStage` (bekannt: angenommen aus der Abschrift, Name im Ziel) gegen `testStoreApplyRejectsUnknownOwnTrackerForGoalStage` (unbekannt: `TARGET_UNKNOWN`, nichts gespeichert). Ebene Dienst, Datei `server/test/mcp-habit.test.ts`: `challenge_create: Ziel-Stufe auf Tracker aus der Abschrift (Claude, eigen, builtin.noalc)` (angenommen) gegen `challenge_create: Ziel-Stufe auf unbekannten Tracker -> isError mit Pfad, nichts gespeichert` (abgelehnt). Eine UI-Fassung für `own.<uuid>` gibt es nicht: die Kennung des eigenen Trackers entsteht erst zur Laufzeit in der App und lässt sich vor dem Start nicht in eine Paar-Datei schreiben (O22, Rückfall dort). (c) `builtin.noalc`: AC-G-31.
- [x] **AC-G-35 (why):** `why` ist Pflicht der Lieferung, 1 bis 300 Zeichen, eine Zeile (Prüfer `Contracts/validator/src/index.ts`, `single(300)`; Schema `server/src/mcp.ts`). Der Dienst lehnt leeres und zu langes `why` mit Feldpfad `/why`, Grund und Ausweg ab, nichts wird gespeichert (O18 zum Pfad). Ebene Dienst, Datei `server/test/kette-gewohnheiten.test.ts` (Hilfsfunktion `refused`, `challenge_create` und `tracker_create`, je Werkzeug im selben Test): `testWhyLeerWirdAbgelehnt` (nur Leerzeichen), `testWhyUeberDreihundertZeichenWirdAbgelehnt` (301 Zeichen). Die Zeilen `why` der Tabelle („keine Anzeige“) bleiben als Wirkung, dazu diese Ablehnung.
- [x] **AC-G-36 (S9 in den Tabellen):** Die drei S9-Paare (`s9-kraft-dreimal-die-woche`, `zusatz-s9-wochenrueckblick-sonntag`, `zusatz-s9-dehnen-zweimal-die-woche`, mit `delivery`, Varianten, `update`, `withdraw`, ausgeliefert in #177) stehen in „Paare“ und je Angabe in „Angabe → Wirkungstest“ (`rhythm.unit`, `rhythm.times`, `answer.type auto`, `answer.goal.type`, `answer.goal.minutes`, `answer.goal.trackerId`, `fulfilled.rule`, `fulfilled.value`, `answer.note`, `answer.min`, `answer.max`), alle Zeilen mit Testnamen. Ebene Skript, Datei `Tests/release/test-233-umfang.sh` (Tabellenprüfung wie AC-G-9).
- [x] **AC-G-37 (S9, Ablehnungen am Dienst-Aufruf):** Jede Ablehnung, die heute nur der Prüfer zeigt (`Contracts/validator/test/karte-s9.test.ts`), steht zusätzlich als Dienst-Test mit Feldpfad, Grund, Ausweg und „nichts gespeichert“ (Hilfsfunktion `refused` in `server/test/karte-s9.test.ts`). Ebene Dienst, Datei `server/test/karte-s9.test.ts`, je Fall ein Test (16, Pfad aus dem Prüfer): `testAutoOhneGoalWirdAbgelehnt` (`/items/0/answer/goal`), `testAutoMitSaboteurWirdAbgelehnt` (`/items/0/type`), `testGoalMinutenNullWirdAbgelehnt`, `testGoalMinutenEinhunderteinundachtzigWirdAbgelehnt` (beide `/items/0/answer/goal/minutes`), `testGoalTrackerOhneIdWirdAbgelehnt`, `testGoalTrackerUnbekanntWirdAbgelehnt` (beide `/items/0/answer/goal/trackerId`), `testGoalGemischtTrackerMitMinutenWirdAbgelehnt` (`/items/0/answer/goal/minutes`), `testGoalGemischtWorkoutMitTrackerIdWirdAbgelehnt` (`/items/0/answer/goal/trackerId`), `testGoalAnSkalaWirdAbgelehnt`, `testGoalAnNotizWirdAbgelehnt` (beide `/items/0/answer/goal`), `testAutoMitNoteWirdAbgelehnt` (`/items/0/answer/note`), `testAutoMitMinWirdAbgelehnt` (`/items/0/answer/min`), `testAutoMitMaxWirdAbgelehnt` (`/items/0/answer/max`), `testAutoMitTextWirdAbgelehnt` (`/items/0/text`), `testAtLeastAtMostAnNotizWirdAbgelehnt` (einer der Pfade `/items/0/fulfilled`, `…/fulfilled/rule`, `…/fulfilled/value`, wie im Prüfer-Test; beide Regeln im selben Test), `testAutoMitAtLeastWirdAbgelehnt` (`/items/0/fulfilled`). „`fulfilled.value` 0 und 6 bei Rhythmus“ ist schon AC-G-19 (`testFulfilledValueNullWirdAbgelehnt`, `testFulfilledValueSechsWirdAbgelehnt` mit wöchentlichem Rhythmus): kein neuer Test.
- [x] **AC-G-38 (S9, Randwerte rhythm.times):** `rhythm.times` 1 und 7 wirken im Verhalten, und die Anzeige nutzt dieselbe Rechnung: `ChallengeTodayState.cardItems` ruft `WeekRhythm.progress(… times: rhythm.times …)` in `ChallengeTodayCard.swift`, die Zeile `challengeWeekLine_<itemId>` zeigt `week.done`/`week.times` aus derselben `Progress`. Ebene Unit, Datei `LeanHealthTimerTests/WeekRhythmTests.swift`: `testTimesOneReachedAfterOneDay`, `testTimesSevenNeedsSevenDays`. Ebene Dienst, Datei `server/test/karte-s9.test.ts`: `testRhythmEinsUndSiebenWerdenAngenommen` (beide Randwerte, Vertragsgrenze 1 bis 7, Gegenstück zu `testRhythmNullMalWirdAbgelehntMitFeldpfadUndAusweg` und `testRhythmAchtMalWirdAbgelehntMitFeldpfadUndAusweg`).
- [x] **AC-G-39 (kein handgeschriebenes JSON):** Alle UI-Klassen des Bereichs beziehen jede Lieferung über `ChainDelivery` aus einem Paar unter `Contracts/deliveries/vertrag/`: `ChallengeHeuteKarteUITests`, `ChallengeBeendenUITests`, `ChallengeStufenUITests`, `ChallengeQuelleUITests`, `KarteFrageSkalaUITests`, `ClaudeGewohnheitUITests`, `HabitStripUITests`, `DayDetailHabitsUITests`; sie erben von `KetteUITestCase` (Start, Neustart, Abbau, Health, keine Sprache). In der zweiten Phase neue Paare (alle mit Dienst-Kette, `input` erzeugt `delivery`): `zusatz-s6-bestand-zaehler` (Zähler, `dailyGoal` 6; Variante `ziel-andere`), `zusatz-s6-bestand-ja-nein`, `zusatz-s6-bestand-stufen` (drei Stufen; Varianten `stufen-vier`, `typ-saboteur`, `mit-joker`, `tagesstart-vier`), `zusatz-s6-bestand-bewusstsein` (Variante `name-andere`, anderer Name und damit andere `itemId`, für zwei Karten in der Gewohnheitsleiste), `zusatz-s6-bestand-vermeiden`, `zusatz-s8-tracker-claude`. Abgrenzung: `*AnnahmeTests` (Unit) lesen weiter `valid/` und `invalid/`, weil sie den Leser prüfen und nicht die Kette. Gerüsttests ohne App-Start (`KetteGeruestUITests`, Wegwerf-Eingaben) bleiben die einzige Ausnahme. **Alle klasseneigenen Handbau-Helfer entfallen**, nicht nur `withdrawal(_:)` in `KetteUITestCase.swift`: in `ChallengeHeuteKarteUITests` `json(_:)`, `deliveryJSON(_:startOffset:days:question:…)` und `withdrawalJSON(itemId:)`; in `ChallengeBeendenUITests` `json(_:)`, `makeDelivery(startOffset:)` und `withdrawalJSON(itemId:)`; in `ChallengeQuelleUITests` und `ChallengeStufenUITests` je `json(_:)`, `makeDelivery(sample:daysAgo:)` und `withdrawalJSON(itemId:)`; in `KarteFrageSkalaUITests` `json(_:)` und `withdrawalJSON(itemId:)`; in `ClaudeGewohnheitUITests` `json(_:)`, `trackerDeliveryJSON(_:)`, `bestandDeliveryJSON(_:extra:)` und `withdrawalJSON(itemId:)`; in `HabitStripUITests` und `DayDetailHabitsUITests` jeder Helfer, der JSON einer Lieferung baut. Rücknahmen zum Aufräumen leitet `ChainDelivery` aus dem Paar ab (`Item.withdrawalJSON`: `withdraw.delivery`, sonst aus `delivery` gebaut). Aufräumen in `KetteUITestCase`: Challenge-Rahmen liegen in der Ablage `claudeChallenges` und überstehen `uitest-reset-store`; der Abbau nimmt jede im Test gelieferte Challenge zurück. Der Aufbau räumt zusätzlich alle Paar-Kennungen des Bereichs auf (Rücknahme aus dem Paar, `Item.withdrawalJSON`), damit ein abgebrochener Lauf den nächsten nicht rot färbt. Ebene UI, Datei `KetteKarteUITests.swift`: `testAufbauRaeumtLiegengebliebenePaarKennungenAuf` (eine Lieferung aus einem Paar bleibt ohne Abbau liegen, der nächste Start räumt sie auf und zeigt sie nicht mehr). Ebene UI, Datei `KetteGeruestUITests.swift`: `testAbgeleiteteRuecknahmeGleichtDemDienst` (abgeleitete Rücknahme gleicht `withdraw.delivery` von `s6-schlaf-check` bis auf `deliveryId`). Ebene Dienst, Datei `server/test/kette-gewohnheiten.test.ts`: die sechs Ketten der zweiten Phase aus AC-G-1; Datei `server/test/kette-geruest.test.ts`: `testNormalizedErsetztClaudeTrackerReferenz`, `testChainWithTrackerErsetztDieKennungDesTrackers`. Umgebaute Tests (alle Tests der Klasse): ChallengeHeuteKarteUITests 19, ChallengeBeendenUITests 5, ChallengeStufenUITests 4, ChallengeQuelleUITests 7, KarteFrageSkalaUITests 14, ClaudeGewohnheitUITests 9, HabitStripUITests 5, DayDetailHabitsUITests 3 (Namen unverändert, Zahlen laut `func test`-Zählung einschließlich des in der zweiten Phase neuen `testVarianteDailyGoalAendertZaehlerStand`).
- [x] **AC-G-40 (Skript, Kette):** `Tests/release/test-233-umfang.sh` schlägt fehl, wenn in den Dateien der Bereichsliste (AC-G-39 plus `KetteUITestCase.swift`, ohne `KetteGeruestUITests.swift` und `ChainDelivery.swift`) ein Lieferungs-Literal steht: `hhhaven.delivery`, `"kind"` als Zeichenkette in einem Wörterbuch, `Contracts/deliveries/valid`, `Contracts/deliveries/invalid`, oder wenn dort eine Funktion mit einem der Namen `json`, `withdrawalJSON`, `withdrawal`, `makeDelivery`, `deliveryJSON`, `trackerDeliveryJSON`, `bestandDeliveryJSON` definiert ist. Ebene Skript. Zusätzlich prüft es, dass jedes Paar der Schritte S3, S6, S7, S8, S9 mit Werkzeug `tracker_create` oder `challenge_create` ein `delivery` trägt.
- [x] **AC-G-41 (S3 #210):** Das Paar `s3-handy-beim-essen-weg` bekommt `update` (mit `startDate` „+1“ in `fields`, Änderung des Titels, Revision 2) und `withdraw`. S3 löst kein `/2` aus: die Impulse tragen `moment` ohne `kind`, die Lieferung ist `hhhaven.delivery/1` (auch in den Varianten `moment-evening`, `symbol`, `titel-andere`, `beschreibung-andere`, `impuls-text-andere`, `nachfrage`) und kommt bei Kopfzeile `1` an. Dienst, `kette-gewohnheiten.test.ts`: `testUpdateKarteHandyBeimEssenWeg`, `testWithdrawKarteHandyBeimEssenWeg` (Hilfsfunktionen `updateGivesDelivery`, `withdrawGivesDelivery`), `testFassungHandyBeimEssenWegIstEinsUndKommtBeiAlterAppAn` (Kopfzeile `1`: Lieferung wird ausgeliefert, nicht `waiting`; Format `/1` auch für die Variante `nachfrage`). UI, `KetteKarteUITests.swift`: `testHandyBeimEssenWegUpdateAendertTitel` (`challengeTitle` trägt nach `update.delivery` den neuen Titel), `testHandyBeimEssenWegWithdrawNimmtKarteAusHeute` (mit `assertNothingPlanned`), `testHandyBeimEssenWegUeberstehtNeustart` (Tag über das Blatt abschließen, Neustart ohne Lieferung, `challengeDoneState` bleibt). Das Beenden („Challenge beenden“) läuft über die neuen Kennungen in `ChallengeBeendenUITests` (AC-G-46).
- [x] **AC-G-42 (S6 #173, ältere App je Angabe, Neustart):** Der Auslöser von `/2` an Karten ist `answer` (jede Art), nicht `note`, `min`, `max` und nicht die Art; ein Tracker ohne `answer` bleibt `/1`. Der Dienst liefert eine Lieferung mit `answer` nicht an eine App mit Kopfzeile `1` (bleibt `waiting`), mit Kopfzeile `1,2` schon (Hilfsfunktion `onlyForVersion2`). Ebene Dienst, Datei `kette-gewohnheiten.test.ts`: `testFassungAnswerTypeNoteWartetBeiAlterApp` (`answer.type note`, Paar `zusatz-s6-dankbarkeit`), `testFassungKindQuestionWartetBeiAlterApp` (Paar `zusatz-s6-abendrueckblick`, Auslöser Impuls mit `moment` und `kind`), `testFassungKindImpulseWartetBeiAlterApp` (Variante `kind-impulse`, gleicher Auslöser), `testFassungAnswerWartetBeiAlterApp` (Paar `s6-schlaf-check` und Variante `note-false` warten beide: `note` ist kein Auslöser, `answer` ist es; Gegenprobe `testFassungBestandJaNeinKommtBeiAlterAppAn` aus AC-G-20). **`fulfilled` und `rhythm` (Deckung über Ablehnung mit Grund und Ausweg):** `fulfilled` allein nicht lieferbar (Ablehnung: `testFulfilledOhneAnswerWirdAbgelehnt`, Pfad `/items/0/fulfilled`, Beleg `Contracts/validator/src/tracker.ts`, `checkCard`: ohne `answer` sind `text`, `fulfilled` und `rhythm` verboten); mit `answer` wartet die Lieferung bei älterer App (`testFassungAnswerWartetBeiAlterApp` am Paar `s6-schlaf-check`, das `fulfilled` trägt). `rhythm` allein nicht lieferbar (Ablehnung: `testRhythmOhneAnswerWirdAbgelehnt`); mit `answer` wartet die Lieferung bei älterer App (`testRhythmAnSkalaNurAnAppsMitFassung2`, `testRhythmAnNotizNurAnAppsMitFassung2`, AC-G-45). Ebene UI, Datei `KetteKarteUITests.swift`: `testSchlafCheckAntwortUeberstehtNeustart` (Antwort 4 auf der Skala geben, Neustart ohne Lieferung, `challengeDoneState` mit Wert `4`).
- [x] **AC-G-43 (S7 #175):** Auslöser an Stufenplänen ist `stages` mit mehr als einer Stufe. Ältere App für die zwei Zusatz-Paare und die Variante `stufen-sechs`; echter Abschluss eines Tages über den Neustart. Ebene Dienst, Datei `kette-gewohnheiten.test.ts`: `testFassungMeditationEinuebenS7WartetBeiAlterApp`, `testFassungAbendroutineWartetBeiAlterApp`, `testFassungStufenSechsWartetBeiAlterApp`. Ebene UI, Datei `KetteStufenplanUITests.swift`: `testStufenplanTagAbschlussUeberstehtNeustart` (Tag 1 über das Blatt abschließen, Neustart ohne Lieferung, `challengeDoneState` bleibt, `challengeDayLabel` unverändert).
- [x] **AC-G-44 (S8 #213):** Auslöser an Ziel-Stufen ist `goal`. Ältere App für NoAlc und Bewegung (Meditation steht in `testFassungZielStufeS8IstZweiUndWartetBeiAlterApp`). Ebene Dienst, Datei `kette-gewohnheiten.test.ts`: `testFassungBewegungAmTagWartetBeiAlterApp`, `testFassungNoalcWartetBeiAlterApp`. Neustart, Ändern, Zurücknehmen für S8 stehen schon in AC-G-21 bis AC-G-23.
- [x] **AC-G-45 (S9 #177, ältere App je Angabe):** Jede Angabe der Wochenkarte, die `/2` auslöst, wird einzeln gegen die ältere App geprüft, nicht gebündelt am Paar Kraft: `rhythm` an Skala und `rhythm` an Notiz, `fulfilled`, `goal` (schon `testGoalNurAnAppsMitFassung2`). Ebene Dienst, Datei `server/test/karte-s9.test.ts`: `testRhythmAnSkalaNurAnAppsMitFassung2` (Eingabe aus `s6-schlaf-check` plus `rhythm`), `testRhythmAnNotizNurAnAppsMitFassung2` (Eingabe aus `zusatz-s6-dankbarkeit` plus `rhythm`), `testFulfilledAtLeastNurAnAppsMitFassung2` (Eingabe aus `zusatz-s9-dehnen-zweimal-die-woche`, Variante `erfuellt-atleast-4`). Vorhanden und unverändert: `testRhythmNurAnAppsMitFassung2`, `testGoalNurAnAppsMitFassung2`. **Deckung nach dem Maßstab über Ablehnung mit Grund und Ausweg, je Angabe:** `rhythm` allein nicht lieferbar (Ablehnung: `testRhythmOhneAnswerWirdAbgelehnt`); mit `answer` wartet die Lieferung bei älterer App (`testRhythmAnSkalaNurAnAppsMitFassung2`, `testRhythmAnNotizNurAnAppsMitFassung2`, `testRhythmNurAnAppsMitFassung2`). `fulfilled` allein nicht lieferbar (Ablehnung: `testFulfilledOhneAnswerWirdAbgelehnt`, AC-G-19); mit `answer` wartet die Lieferung bei älterer App (`testFulfilledAtLeastNurAnAppsMitFassung2`). Dass `answer` für sich schon `/2` auslöst, ist der Grund, warum die Angaben nur so prüfbar sind; es ist keine Lücke der Deckung.
- [x] **AC-G-46 (keine Sprache, kein fester Text, keine Ausnahme):** Kein UI-Test des Bereichs setzt `-AppleLanguages` oder `-AppleLocale` oder sucht über festen Text, auch nicht negativ; gefunden wird über Kennungen, ihre Werte und gelieferte Daten. Betrifft die Klassen aus AC-G-39. Neue Kennungen und Werte siehe Tabelle „Kennungen für Tests“ unter „Scope“. Ebene UI: Wirkung je Klasse über die vorhandenen Tests; neue Prüfung der Menüeinträge: `ChallengeBeendenUITests/testKarteHatNurBeendenImMenue` (Menü hat genau einen Eintrag, `challengeMenuEnd_<itemId>` da, `challengeMenuDelete_<itemId>` nicht vorhanden; Zählung ohne Text), `testChallengeBeendenUndNeustart` (Menü, `challengeMenuEnd_<itemId>`, `challengeEndConfirm_<itemId>`). **`ClaudeGewohnheitUITests/testGelieferteGewohnheitErscheintOhneKennzeichen` (kein Hinweis „von Claude“, PO 2026-11-30) wird ohne festen Text gebaut:** Die Zeile der gelieferten Gewohnheit wird über ihre Kennung gefunden (die Karte der Tracker-Liste, die das Element `trackerStatus_<mode>` enthält, O28); geprüft wird positiv gegen gelieferte Daten, dass die Texte der Zeile genau aus dem gelieferten Namen, dem gelieferten Symbol und den Werten der bekannten Kennungen der Zeile bestehen (Statusanzeige `trackerStatus_<mode>`, Streak-Abzeichen `trackerStreak`, Stufen-Knöpfe `generic_<icon>` bzw. `<icon>`, Knöpfe `trackerQuickLog_awareness` und `trackerQuickLog_avoidance`, `trackerEditButton`, `trackerDateButton`) und kein weiteres Textelement in der Zeile steht. Damit ist ein Herkunftskennzeichen in jeder Sprache ausgeschlossen, ohne nach „von Claude“ zu suchen. Gelesen in `TrackerRow.swift`: Die Zeile trägt Texte nur in Symbol, Name, Statusanzeige, Streak-Abzeichen und den Knöpfen „Notice“ (`awareness`) und „Relapse“ (`avoidance`); Zähler- und Ja/Nein-Knöpfe und der Bearbeiten-Knopf sind Bilder ohne Text. Eine Kennung fehlte nur am Knopf „Relapse“: `trackerQuickLog_avoidance` kommt als App-Zeile in die Tabelle „Kennungen für Tests“ (AC-G-25). `KarteFrageSkalaUITests/testKeineVorlageCheckInUndKeinBearbeitenBlatt` verliert die Textsuche nach „Check-in“; ihr Inhalt steht als Unit `LeanHealthTimerTests/ClaudeTrackerAnnahmeTests.swift` `testPresetsContainNoCheckIn`.
- [x] **AC-G-47 (Skript, Sprache und Text):** `Tests/release/test-233-umfang.sh` schlägt fehl bei `AppleLanguages` oder `AppleLocale` in den Dateien der Bereichsliste (AC-G-40), bei Zugriffen mit Zeichenketten-Literal der Form `staticTexts["…"]`, `buttons["…"]` und bei `label == '…'` oder `label CONTAINS '…'` mit Literal sowie bei den Zeichenketten „von Claude“ und „from Claude“; es gibt keine erlaubte Ausnahme. Ebene Skript.
- [x] **AC-G-48 (Unit, Dienst, UI):** Kein Test des Bereichs überspringt eine Beispieldatei oder einen Fall still. Ebene Unit: `LeanHealthTimerTests/KarteWocheAnnahmeTests.swift` (`throw XCTSkip("\(file): kein Tracker")` in `readCard`) und `LeanHealthTimerTests/ClaudeChallengeAnnahmeTests.swift` (`throw XCTSkip("keine challenge")` in `firstImpulse`) schlagen mit `XCTFail` fehl (kein neuer Testname, geänderte Hilfen). Ebene Dienst, Datei `server/test/mcp-write.test.ts`: Der Prüfer-Gleichlauf (`plan()`) übergeht heute `tracker`- und `challenge`-Dateien still, weil `KINDS` nur `exercise`, `program`, `breath` kennt; das ist die Ursache des Rots. Der Test erweitert `KINDS` um `tracker` (`tracker_create`) und `challenge` (`challenge_create`; Startdatum der Challenge „+1“ wie `challengeInputFrom`), bildet den Kontext `knownTrackers` (`builtin.…`, `own.…`, `claude.…`) als Abschrift nach (`transcriptFor`) und führt jede Datei unter `valid/` und `invalid/`, die er nicht ausführt, in der Konstanten `SKIPPED` mit Grund; `testGleichlaufUebersprungeneDateienSindFesteListe` vergleicht sie mit den tatsächlich übersprungenen Dateien. **Soll-Liste, abgeleitet aus der Logik des Tests (Regel, Grund):** (1) Dateien, deren `delivery.items` nicht genau einen Eintrag trägt: Das Werkzeug nimmt einen Eintrag je Aufruf. (2) Dateien, deren `kind` nicht zu einem Werkzeug in `KINDS` gehört: `reminder` (Werkzeug `reminder_create` gehört zu S10, nicht zum Bereich; Dateien `reminder-*` unter `valid/` und `invalid/`) und `withdrawal` (`item_withdraw` hat eine andere Eingabe). (3) `invalid/`-Dateien, deren erwartete Pfade nicht unter `/items/0/` liegen oder `itemId`, `revision`, `kind` treffen (`why-*`, `source-not-claude`, `unknown-field-root`, `root-array`, `revision-*`): Umschlag und Kennung setzt der Dienst selbst, der Aufruf kann den Fehler nicht ausdrücken (Regel des Tests „Fehler außerhalb des Eintrags“). (4) Bestehend: Aktualisierung derselben Übung (`exercise` mit `knownExercises`, `itemId` vergibt der Dienst). (5) `tracker`- und `challenge`-Dateien, deren Kontext die Abschrift nicht nachbilden kann (Grund je Datei im ersten Lauf). Die Dateien je Regel hält die Konstante; O21 bleibt nur für Abweichungen im ersten Lauf (Dateien, die gegen die Erwartung abgelehnt oder angenommen werden). Der bestehende Test „mindestens 30 Dateien werden geprüft“ bleibt. Ebene UI, Datei `LeanHealthTimerUITests/DayDetailHabitsUITests.swift`: `test_dayWithOnlyEmptyTrackers_doesNotOpenSheet` überspringt nicht mehr am Monatsersten, sondern nimmt wie `HabitStripUITests.otherDay` den folgenden Tag. Ebene UI, Datei `LeanHealthTimerUITests/LeanHealthTimerUITests.swift`: `testEditorSheetShowsHistoryLink`, `testEditorSheetShowsIntegrationToggles`, `testEditorSheetShowsHealthKitToggleForCompatibleTracker` schlagen fehl statt zu überspringen und legen ihren Tracker aus dem Paar `zusatz-s6-bestand-zaehler` an (O19). Namentlich bleibt: `LeanHealthTimerTests/TrackerSchemaMigrationTests.swift` (`TRACKER_FIXTURE_GENERATE nicht gesetzt`), ein bewusst abschaltbarer Generatorlauf, kein Prüffall; Grund und Name stehen im Abschlusskommentar. Die übrigen `XCTSkip` in `LeanHealthTimerUITests.swift` (Bug 36, Workout, Meditation, Layout) liegen außerhalb des Bereichs und werden nicht angefasst; sie stehen nicht in der Liste.
- [x] **AC-G-49 (Skript, XCTSkip):** `Tests/release/test-233-umfang.sh` schlägt fehl bei `XCTSkip` oder `t.skip` in den Dateien der Bereichsliste sowie in den drei benannten Funktionen von `LeanHealthTimerUITests.swift` (awk je `func`); erlaubt ist allein die Zeile `TRACKER_FIXTURE_GENERATE nicht gesetzt` in `TrackerSchemaMigrationTests.swift`. Ebene Skript.
- [x] **AC-G-50 (F004 und F006, Antwortart-Wechsel):** Der Dienst meldet bei einer nicht-textlichen Antwortart den richtigen Grund; die App nennt im Ablehnungstext den Ausweg; der Fall „nur Abschrift“ ist geprüft. Beleg: `answerTypeChange` in `write-tools.ts` (`const now = … typeof fields.answer.type === "string" ? … : undefined`, danach „jetzt ohne Antwort“ für `answer: {type: 5}`); Korrektur: ist `answer.type` vorhanden und kein Text, gibt `answerTypeChange` `undefined` zurück und der Prüfer meldet `/items/0/answer/type` („ein Text“); Umfang 2 Zeilen in `server/src` (zählt nicht zur Grenze). Ebene Dienst, Datei `server/test/antwortart-wechsel.test.ts`: `testNichtTextAntwortartMeldetPrueferGrund` (Pfad `/items/0/answer/type`, Text enthält nicht „ohne Antwort“), `testAbschriftNurUebergehtDenVergleich` (höchste Fassung nur in der Abschrift, `source: "transcript"`: kein Vergleich, F006; Fixture wie `withTranscript` in `mcp-write.test.ts`, O20). Ebene Unit, Datei `LeanHealthTimerTests/ClaudeTrackerAnnahmeTests.swift`: `testChangingAnswerTypeRejectionNamesWayOut` (Ablehnungstext enthält „neuen itemId“; die App-Meldung in `ClaudeStore.swift` lautet „liefere sie unter einer neuen itemId neu“, der Test hält sie fest).
- [x] **AC-G-51 (Verbleib F001 bis F008):** Der Abschlusskommentar von #233 nennt je Befund F001 bis F008 einen Verbleib (Tabelle in „Offene Annahmen“, O24); F005 wird durch das Skript geprüft: jede Datei `DOCS/artifacts/feat-233-wirkung-gewohnheiten/green-*.txt` trägt eine Zeile `Executed N tests` mit N ≥ 1 und ist eingecheckt. Ebene Skript, Datei `test-233-umfang.sh`. F003 wird im Test abgefangen: Ebene UI, Datei `KetteGeruestUITests.swift`: `testSeedListenSindParallel` (`KetteSeed` weist unterschiedlich lange Listen von Minuten und Tagen ab).
- [x] **AC-G-52 (Abschluss, D1 bis D14 einzeln):** Der Abschlusskommentar von #233 nennt D1 bis D14 einzeln mit Beleg (Testname und Protokollzeile `Executed N tests`) und enthält die Tabelle „Angabe → Wirkungstest“ vollständig, einschließlich S9, ohne Zeile „fehlt“ und ohne Zeile „Grenze“, die keinen Test nennt. Er nennt je Angabe, die `/2` auslöst, aber allein nicht lieferbar ist: `fulfilled` allein nicht lieferbar (Ablehnung: `testFulfilledOhneAnswerWirdAbgelehnt`); mit `answer` wartet die Lieferung bei älterer App (`testFassungAnswerWartetBeiAlterApp`, `testFulfilledAtLeastNurAnAppsMitFassung2`); `rhythm` allein nicht lieferbar (Ablehnung: `testRhythmOhneAnswerWirdAbgelehnt`); mit `answer` wartet die Lieferung bei älterer App (`testRhythmAnSkalaNurAnAppsMitFassung2`, `testRhythmAnNotizNurAnAppsMitFassung2`). Dazu nennt er den Generatorlauf in `TrackerSchemaMigrationTests` (AC-G-48), den einzigen benannten Rest. Ebene Skript: `test-233-umfang.sh` prüft die Tabelle und zusätzlich: kein Wort „Grenze“ in der Spalte Wirkung ohne Testnamen in der Spalte Ebene.
- [x] **AC-G-53 (Reihenfolge, Lieferprobe):** Der erste rote Test bleibt die Lieferprobe (Paar `s7-dehnen-einfuehren`, Dienst und UI). Die zweite Lieferprobe ist das Paar `zusatz-s8-tracker-claude` mit `zusatz-s6-bestand-ja-nein`: eine Lieferung von Claude mit einem Inhalt, den es vorher nie gab, die in der Karte ohne Zutun läuft. Ebene UI, Datei `LeanHealthTimerUITests/KetteZielStufeUITests.swift`: `testZielStufeAufClaudeTrackerZeigtTrackerName`; Ebene Dienst, Datei `server/test/kette-gewohnheiten.test.ts`: `testKetteZielStufeAufClaudeTrackerInputErzeugtDelivery`. Beide rot, weil Paare und Wert fehlen; der Rot-Beleg steht vor der Umsetzung im Issue.

## Dialog

### Runde 1
**Adversary:** Beweis je Punkt verlangt, nicht die Berichte. Eigene Läufe: Prüfer (npm test: 972 Tests, 972 pass, 0 fail, 0 skipped); Dienst (node --test test/*.test.ts mit Postgres: 1186 Tests, 1185 pass, 0 fail, 1 skipped); Scripts/test-vertrag.sh (Checks: 8 passed, Exit 0); Tests/release/test-233-umfang.sh mit BASE=6b8106c (41 ok, 0 FAIL). Jeder in AC-G-1 bis AC-G-53 in Backticks genannte Testname (221) existiert in den Testdateien; Stichprobe der Hilfsfunktionen (refused, onlyForVersion2, arrivesAtOldApp, variantsGiveDelivery) zeigt echte Prüfungen (Feldpfad, Ausweg, nichts gespeichert, Header 1 gegen 1,2, Namensliste gegen Datei). App-Diff vollständig gelesen: nur Kennungen, Werte, Hilfsvariablen und zwei .combine. Grün-Belege: 15 UI-Logs und Unit-Log mit Executed N, 0 Failures; Zeitstempel der UI-Logs liegen nach der letzten Änderung der App-Dateien.
**Implementierer:** (nicht gesehen, nur Spec und Belege). Die Belege tragen die Behauptungen, mit den Ausnahmen in Runde 2.

### Runde 2
**Adversary:** Gezielte Angriffe. (a) Validator-Proben saboteur mit scale, note, auto, answer als Zahl oder null: richtige Pfade. (b) builtin.noalc mit Großschreibung, Leerzeichen, builtin.water, own.abc: korrekt abgelehnt. (c) item_update mit answer als Zahl, null, Text: lehnt ab, nennt aber „jetzt ohne Antwort“ (F008). (d) why-Randfälle: alle richtig. (e) Spec-Kette gegen Belege: UI-Klasse KarteWocheUITests ist in AC-G-26 verlangt, es gibt kein Beleg-Log (F002). (f) Unit-Tests zu joker/dayStartHour/Typ lesen Contracts/deliveries/vertrag nie, die Varianten mit-joker, tagesstart-vier, typ-saboteur werden von keinem App-Test benutzt (F001). (g) NoAlc-Test: Grün-Lauf lag vor 18 Uhr; dort prüft er nur „bleibt offen“, das Füllen ist nicht belegt (F003).
**Implementierer:** (nicht gesehen).

## Findings

Finding:
  ID: F001
  Severity: MEDIUM
  Category: spec_violation
  Code reference: LeanHealthTimerTests/ClaudeTrackerWirkungTests.swift:61
  Description: levelsTracker baut die Lieferung aus Contracts/deliveries/valid/tracker-levels-full.json (fünf Stufen, Typ saboteur, joker 30/10) und setzt joker, dayStartHour und type von Hand (apply(...) Z.34 bis 55). Keiner der Unit-Tests liest ein Paar unter Contracts/deliveries/vertrag. Die Varianten mit-joker (earnEveryDays 7, maxOnHand 3), tagesstart-vier und typ-saboteur des Paares zusatz-s6-bestand-stufen werden nur im Dienst (variantsGiveDelivery) geprüft, in der App von keinem Test (grep nach den Namen in LeanHealthTimerUITests: keine Treffer, in LeanHealthTimerTests: keine).
  Spec requirement: AC-G-17 — die zwei Lieferungen je Angabe sind Varianten des Paares zusatz-s6-bestand-stufen; der Maßstab D2 verlangt die geschlossene Kette Eingabe, Dienst, Lieferung, App.
  Conflict: Der Teilweg-Aufbau (Ausgangszustand selbst hergestellt) belegt die Rechnung der App für eine andere Lieferung, nicht dass die vom Dienst erzeugte Variante in der App wirkt. Ändert sich die Variante (Werte, Form), merkt es kein App-Test.
  Remediation: Unit-Tests lesen delivery und variants[].delivery des Paares aus Contracts/deliveries/vertrag/zusatz-s6-bestand-stufen.json (itemId je Aufruf neu) und rechnen daran Streak, Tagesgrenze und Typ; oder die Spec auf valid/ ändern und das als Abweichung benennen.

Finding:
  ID: F002
  Severity: MEDIUM
  Category: spec_violation
  Code reference: LeanHealthTimerUITests/KarteWocheUITests.swift:26
  Description: AC-G-26 nennt KarteWocheUITests (23 Tests) als Klasse, die grün mit Executed N sein und als green-*.txt belegt sein muss. Unter DOCS/artifacts/feat-233-wirkung-gewohnheiten gibt es kein Log dafür (grep nach KarteWocheUITests in allen green-ui-*.txt: 0 Treffer; das Skript prüft die Beleg-Logs nur auf Executed N, nicht auf Vollständigkeit der Klassenliste). Folge: Die S9-Teile von AC-G-21 (testWochenstandUeberstehtNeustart), AC-G-22 (testAktualisierungDreiAufZweiMalZeigtVonZwei), AC-G-23 (testRuecknahmeEntferntKarteAusHeute), AC-G-31 (Muster testQuelleTrackerFuelltKarteAusTagesergebnis) und AC-G-45 sind ohne Beleg. Die App-Änderungen dieses Schnitts (challengeDayLabel-Wert, TrackerRow) liegen in der Nähe der Kennungen, die die Klasse liest (challengeDayLabel nur auf Existenz, Z.318, 484, 490), ein Regressionsrisiko ist gering, aber nicht belegt. Ich habe die Klasse nicht selbst gefahren: fremder xcodebuild-Lauf (pid 26341) und fremde Sperren /tmp/heavy-build.lock und /tmp/loose-ends-testlauf.lock.
  Spec requirement: AC-G-26 — Durchlauf aller genannten Klassen mit Executed N, N >= 1, Beleg je Lauf.
  Conflict: Beleg fehlt für eine der 15 verlangten UI-Klassen.
  Remediation: UITEST_NO_RETRY=1 ./Scripts/run-uitests.sh KarteWocheUITests/ unter den Sperren fahren, Log als green-ui-KarteWocheUITests.txt ablegen; im Skript die Klassenliste aus AC-G-26 gegen die Logs prüfen.

Finding:
  ID: F003
  Severity: MEDIUM
  Category: edge_case
  Code reference: LeanHealthTimerUITests/KetteZielStufeUITests.swift:296
  Description: testNoalcEintragFuelltTagDerZielStufe verzweigt nach Uhrzeit (Z.306). Vor 18 Uhr Ortszeit prüft er nur, dass die Karte offen bleibt (assertFalse doneState). Der Grün-Lauf (Log 12-08 02:30) lief vor 18 Uhr, der Test bestand also, ohne dass je belegt wurde, dass ein NoAlc-Eintrag die Ziel-Stufe füllt; er bliebe auch grün, wenn NoAlc nie füllte. Der Zweig vor 18 Uhr prüft auch nicht den gestrigen Tag (startDaysAgo 1), dem der Eintrag dann zählt.
  Spec requirement: AC-G-31 — eine Ziel-Stufe auf builtin.noalc füllt sich aus einem NoAlc-Eintrag (Zeitzweig O17 ist vorgesehen).
  Conflict: Die Wirkung (Füllen) ist im Beleg ungeprüft; die Spec nimmt den Zeitzweig in Kauf, die Aussage AC-G-31 wird damit tagsüber nur negativ belegt.
  Remediation: Im Zweig vor 18 Uhr den gestrigen Tag prüfen (Punkt im challengeDots-Wert oder Anzahl erfüllter Tage), oder den Lauf nach 18 Uhr wiederholen und beide Zweige belegen.

Finding:
  ID: F004
  Severity: LOW
  Category: spec_violation
  Code reference: DOCS/vertrag/felder.json:53
  Description: Die Datei wurde um icon und effect (area habits, status bestand) erweitert, weil lieferformat.md sie jetzt in Backticks nennt.
  Spec requirement: AC-G-8 und Geklärte Frage 1 (d) — felder.json bleibt unverändert.
  Conflict: Wortlaut verletzt; vom Tech Lead am 2026-12-08 freigegeben (bekannte Abweichung 2), test-vertrag.sh bleibt grün (Checks: 8 passed). Sachlich folgerichtig, die Spec ist nicht nachgezogen.
  Remediation: Spec (AC-G-8, Geklärte Frage 1 (d)) um die Ausnahme ergänzen oder im Abschlusskommentar benennen.

Finding:
  ID: F005
  Severity: LOW
  Category: spec_violation
  Code reference: LeanHealthTimerUITests/KetteGeruestUITests.swift:43
  Description: Die Negativprüfung auf s10- in allFiles entfiel. Die vier s10-Paare aus main tragen delivery, allFiles hat daher 23 statt 19 Einträge; AC-G-4 und AC-G-40 sprechen von 16 plus 3 und das Skript zählt „19 Paare (S3, S6 bis S9)“.
  Spec requirement: AC-G-4 — allFiles enthält genau die Paare mit delivery (16 Gewohnheiten plus 3 S9).
  Conflict: Zahl in der Spec veraltet nach dem Einarbeiten von S10; die Änderung am Test ist richtig (bekannte Abweichung 2), die Spec nennt sie nicht. Nebenwirkung: withdrawalOfAllPairsJSON räumt in jedem Aufbau auch die S10-Paare ab (ChainDelivery.swift:157 ff.), das ist harmlos.
  Remediation: Spec-Zahl und Skriptmeldung nachziehen.

Finding:
  ID: F006
  Severity: LOW
  Category: anti_pattern
  Code reference: Meditationstimer iOS/Tracker/ChallengeTodayCard.swift:408
  Description: Die Testwerte (day/evening, yyyy-MM-dd, 1/3 1/3, workout:20, filled/empty, Skalenzahl) hängen als accessibilityValue im Release-Build, nicht unter #if DEBUG. VoiceOver liest sie hinter dem Label vor („Tagsüber, day“; „kein Eintrag, empty“; „… 1/3 1/3“), in englischer Technikschreibweise.
  Spec requirement: AC-G-25 (2) lässt diese Werte ausdrücklich zu und verlangt keinen neuen sichtbaren Text.
  Conflict: Keine Spec-Verletzung, aber ein hörbarer Zugänglichkeitsnachteil für Nutzer mit VoiceOver, der kein neuer sichtbarer Text ist, aber „kein neues Design“ im Geist berührt.
  Remediation: Werte nur im Testmodus setzen (Startargument enable-testing / #if DEBUG), oder accessibilityHint statt Wert; Entscheidung beim Tech Lead.

Finding:
  ID: F007
  Severity: LOW
  Category: anti_pattern
  Code reference: DOCS/artifacts/feat-233-wirkung-gewohnheiten/green-dienst.txt:1
  Description: Die Zusammenfassungszeilen der Belege sind von Hand geschrieben: green-dienst.txt „Executed 1186 tests, with 0 failures“ (tatsächlich 1185 pass, 1 skipped), green-pruefer.txt und green-umfang.txt „Executed 41 tests“ (keine Testzahl, sondern Zahl der Skript-Prüfungen). Das Protokoll erfasst den Skip nicht. Das Log erstgruen-ui-KetteZielStufeUITests-x3.txt (Beleg für den früher einmal roten Test) endet ohne Executed-Zeile.
  Spec requirement: AC-G-51 / AC-G-48 — Belege mit Executed N; kein stilles Überspringen.
  Conflict: Der Skip (vertrag.test.ts „Ablehnung: nur bekannte neue Felder“, gesperrte, unveränderte Datei, nicht im Bereich) ist harmlos, aber im Beleg nicht benannt.
  Remediation: Zusammenfassungszeile mit „1 skipped“ und Verweis auf vertrag.test.ts ergänzen.

Finding:
  ID: F008
  Severity: LOW
  Category: edge_case
  Code reference: server/src/write-tools.ts:237
  Description: Der F004-Schutz greift nur, wenn answer ein Objekt mit nicht-textlichem type ist. Bei item_update mit answer als Zahl, null oder Text (z. B. "scale") meldet der Dienst weiter „bisher „scale“, jetzt ohne Antwort“ (eigene Probe, Pfad /items/0/answer/type), obwohl eine Antwort mitgeliefert wurde; der Prüfer meldet für denselben Fall /items/0/answer (falscher Typ).
  Spec requirement: AC-G-50 — der Dienst meldet bei nicht-textlicher Antwortart den richtigen Grund (Spec nennt nur answer: {type: 5}).
  Conflict: Gleiche Fehlerklasse, anderer Auslöser; abgelehnt und nichts gespeichert, nur der Grund irreführt.
  Remediation: Auch bei vorhandenem, aber nicht-objektförmigem answer undefined zurückgeben, damit der Prüfer meldet.

Finding:
  ID: F009
  Severity: LOW
  Category: anti_pattern
  Code reference: Contracts/deliveries/invalid/tracker-saboteur-scale.json:1
  Description: Neue Dateien sind noch untracked: tracker-saboteur-scale.json, die zehn neuen Paare zusatz-s6-bestand-*, zusatz-s7-*, zusatz-s8-* und der Symlink Contracts/validator/node_modules. Prüfer, Dienst und UI-Helfer lesen die Dateien vom Datenträger.
  Spec requirement: AC-G-1, AC-G-5 — Paare sind Teil der Lieferung.
  Conflict: Beim Commit müssen die Dateien dabei sein, der Symlink node_modules darf nicht eingecheckt werden (git status: ?? Contracts/validator/node_modules).
  Remediation: Dateien gezielt hinzufügen, Symlink ausnehmen (nicht per git add -A).

## Confirmations

Confirmation:
  AC: AC-G-1
Code reference: server/test/kette-gewohnheiten.test.ts:77
  Evidence: testKetteDehnenEinfuehrenInputErzeugtDelivery und 20 weitere Ketten-/Varianten-Tests; Dienst-Lauf 1186 Tests, 1185 pass, 0 fail, 1 skipped (vertrag.test.ts, nicht im Bereich); alle 221 in den ACs genannten Testnamen existieren; Varianten-Helfer prüft die Namensliste gegen die Datei (kette-gewohnheiten.test.ts:134)
  Status: CONFIRMED

Confirmation:
  AC: AC-G-2
Code reference: server/test/kette.ts:61
  Evidence: normalized setzt startDate als Versatz +N; Tests in kette-geruest.test.ts:31 grün im Dienst-Lauf
  Status: CONFIRMED

Confirmation:
  AC: AC-G-3
Code reference: LeanHealthTimerUITests/ChainDelivery.swift:111
  Evidence: movedStart ändert nur startDate; deliveryId neu in item(from:); green-ui-KetteGeruestUITests.txt: Executed 6 tests, 0 failures
  Status: CONFIRMED

Confirmation:
  AC: AC-G-4
Code reference: LeanHealthTimerUITests/KetteGeruestUITests.swift:169
  Evidence: allFiles = Paare mit delivery; die Negativprüfung auf s10- entfiel zu Recht, weil die vier s10-Paare aus main jetzt delivery tragen (bekannte Abweichung 2, beanstandungsfrei, siehe F005)
  Status: CONFIRMED

Confirmation:
  AC: AC-G-5
Code reference: server/test/vertrag.test.ts:1
  Evidence: vertrag.test.ts unverändert (git diff leer), im Dienst-Lauf grün mit den 16 Paaren; Scripts/test-vertrag.sh eigener Lauf: Checks: 8 passed, Exit 0
  Status: CONFIRMED

Confirmation:
  AC: AC-G-6
Code reference: Contracts/validator/src/tracker.ts:162
  Evidence: Eigene Probe: saboteur+scale -> /items/0/type, saboteur+note -> /items/0/answer/type, saboteur+auto -> /items/0/type, answer=5 -> /items/0/answer; Dienst-Test server/test/kette-gewohnheiten.test.ts:290; Prüfer-Lauf 972 pass
  Status: CONFIRMED

Confirmation:
  AC: AC-G-7
Code reference: Contracts/validator/src/challenge.ts:58
  Evidence: Eigene Probe: builtin.noalc ohne Kontext gültig, builtin.NoAlc/Leerzeichen-Variante INVALID_ID, builtin.water und own.abc TARGET_UNKNOWN; Prüfer-Test rules.test.ts:883
  Status: CONFIRMED

Confirmation:
  AC: AC-G-8
Code reference: DOCS/vertrag/lieferformat.md:140
  Evidence: E1-Satz ersetzt (Z.128), builtin.noalc-Satz (Z.132), Fassungsregel nach usesV2 (Z.140), forms.ts Z.82/86; test-vertrag.sh Checks: 8 passed; Abweichung felder.json siehe F004
  Status: CONFIRMED

Confirmation:
  AC: AC-G-9
Code reference: Tests/release/test-233-umfang.sh:17
  Evidence: Eigener Lauf mit BASE=6b8106c: 41 ok, 0 FAIL, Tabelle mit 59 Zeilen, alle Testnamen vorhanden
  Status: CONFIRMED

Confirmation:
  AC: AC-G-10
Code reference: LeanHealthTimerUITests/KetteKarteUITests.swift:63
  Evidence: testSchlafCheckZeigtNotizfeld, testVarianteNoteFalseZeigtKeinNotizfeld (Z.75), art-notiz, kind-impulse im Grün-Log bestanden (27 Tests, 0 Failures)
  Status: CONFIRMED

Confirmation:
  AC: AC-G-11
Code reference: Meditationstimer iOS/Tracker/ChallengeTodayCard.swift:254
  Evidence: Kennung challengeSymbol an Text(item.symbol); testVarianteSymbolAendertDieAnzeige KetteKarteUITests.swift:109
  Status: CONFIRMED

Confirmation:
  AC: AC-G-12
Code reference: Meditationstimer iOS/Tracker/ChallengeTodayCard.swift:408
  Evidence: accessibilityValue day/evening an challengeMoment; testVarianteMomentEveningAnS3 KetteKarteUITests.swift:147
  Status: CONFIRMED

Confirmation:
  AC: AC-G-13
Code reference: LeanHealthTimerUITests/KetteKarteUITests.swift:185
  Evidence: testBeschreibungErscheintVorDemStarttag, testBeschreibungVerschwindetAmStarttag im Grün-Log
  Status: CONFIRMED

Confirmation:
  AC: AC-G-14
Code reference: Meditationstimer iOS/Tracker/ChallengeTodayCard.swift:262
  Evidence: dayValue gibt <stage>/<count> <dayInStage>/<stageLength>; testStufe1Von3AusDerKette KetteStufenplanUITests.swift:10; 10 Tests, 0 Failures
  Status: CONFIRMED

Confirmation:
  AC: AC-G-15
Code reference: LeanHealthTimerUITests/KetteZielStufeUITests.swift:75
  Evidence: testSitzungFuelltTagDerZielStufe, testZuWenigMinutenFuelltNicht (Z.87), Bewegung (Z.138), Variante minutes-andere; 14 Tests, 0 Failures
  Status: CONFIRMED

Confirmation:
  AC: AC-G-16
Code reference: Meditationstimer iOS/Tracker/TrackerRow.swift:127
  Evidence: trackerStatus_<mode> an beiden Stellen (Z.127, Z.177) mit .combine; testVarianteDailyGoalAendertZaehlerStand ClaudeGewohnheitUITests.swift:146, testBestandStufenZahlZeigtAnzahl Z.123; 9 Tests, 0 Failures
  Status: CONFIRMED

Confirmation:
  AC: AC-G-18
Code reference: LeanHealthTimerUITests/KetteZielStufeUITests.swift:268
  Evidence: claude.<id> UI testZielStufeAufClaudeTrackerZeigtTrackerName und Dienst (kette-gewohnheiten.test.ts:109); own.<uuid> Unit ClaudeTrackerAnnahmeTests.swift:883; builtin.noalc UI (Wirkung des Füllens siehe F003)
  Status: CONFIRMED

Confirmation:
  AC: AC-G-19
Code reference: server/test/kette-gewohnheiten.test.ts:256
  Evidence: Helfer refused prüft Feldpfad am Zeilenanfang, Ausweg, Anzahl Lieferungen unverändert; Stichproben testTypPasstNichtZumModusWirdAbgelehnt Z.361, testUpdateOhneStartdatumWirdAbgelehnt Z.320; eigene why-Proben (leer, Leerzeichen, Umbruch, Tab, 301 Zeichen, Zahl, fehlend) alle abgelehnt, 300 Zeichen angenommen
  Status: CONFIRMED

Confirmation:
  AC: AC-G-20
Code reference: server/src/write-tools.ts:130
  Evidence: usesV2 entspricht der Beschreibung in lieferformat.md:140; Helfer onlyForVersion2/arrivesAtOldApp prüft Header 1 gegen 1,2 (kette-gewohnheiten.test.ts:438, 460); Isolierung testFassungBestandJaNeinKommtBeiAlterAppAn gegen testFassungAnswerWartetBeiAlterApp (Z.480)
  Status: CONFIRMED

Confirmation:
  AC: AC-G-21
Code reference: LeanHealthTimerUITests/KetteKarteUITests.swift:206
  Evidence: Neustart-Tests testKarteUeberstehtNeustart, testStufenplanUeberstehtNeustart, testZielStufeUeberstehtNeustart (KetteZielStufeUITests.swift:173) im Grün-Log; S9-Teil siehe F002
  Status: CONFIRMED

Confirmation:
  AC: AC-G-22
Code reference: server/test/kette-gewohnheiten.test.ts:204
  Evidence: testUpdateStufenplanDehnen und Geschwister: update.delivery gleicht der Datei, Revision 2; UI testUpdateAendertKarte/Stufenplan/ZielStufe grün; S9-Teil siehe F002
  Status: CONFIRMED

Confirmation:
  AC: AC-G-23
Code reference: server/test/kette-gewohnheiten.test.ts:231
  Evidence: testWithdrawKarteSchlafCheck und Geschwister; UI testWithdrawNimmt...AusHeute grün; S9-Teil siehe F002
  Status: CONFIRMED

Confirmation:
  AC: AC-G-24
Code reference: Tests/release/test-233-umfang.sh:17
  Evidence: Skript meldet App-Code 40 Zeilen in 4 Dateien (Grenze 250/5); git diff --numstat gegen 6b8106c: ChallengeTodayCard 20/6, EditorSheet 1/1, TrackerRow 6/2, DayDetailSheet 2/2; keine Funktion über 50 Zeilen
  Status: CONFIRMED

Confirmation:
  AC: AC-G-25
Code reference: Meditationstimer iOS/Views/DayDetailSheet.swift:463
  Evidence: Diff selbst gelesen: nur accessibilityIdentifier/-Value, zwei .combine, Hilfsvariablen dayValue/goalValue; kein neuer Text, Localizable.xcstrings unverändert; Skript-Prüfung ok; Hinweis F006 zur Auslesung per VoiceOver
  Status: CONFIRMED

Confirmation:
  AC: AC-G-27
Code reference: server/test/kette-gewohnheiten.test.ts:341
  Evidence: Varianten titel-andere, beschreibung-andere, impuls-text-andere, text-andere, name-andere je am Dienst gegen variant.delivery verglichen; UI-Gegenstücke im Grün-Log
  Status: CONFIRMED

Confirmation:
  AC: AC-G-28
Code reference: LeanHealthTimerUITests/KetteKarteUITests.swift:109
  Evidence: Variante symbol-andere an s6-schlaf-check im Dienst (Namensliste) und UI
  Status: CONFIRMED

Confirmation:
  AC: AC-G-29
Code reference: server/test/kette-gewohnheiten.test.ts:341
  Evidence: Variante nachfrage an s3 im Dienst und UI (KetteKarteUITests, Überschrift im Blatt Z.411)
  Status: CONFIRMED

Confirmation:
  AC: AC-G-30
Code reference: LeanHealthTimerUITests/KetteStufenplanUITests.swift:78
  Evidence: Variante stufen-sechs: Dienst-Namensliste (DEHNEN) und UI-Test im Grün-Log
  Status: CONFIRMED

Confirmation:
  AC: AC-G-32
Code reference: LeanHealthTimerUITests/KetteZielStufeUITests.swift:338
  Evidence: testBewegungAmTagVarianteMinutesAndereFuelltNichtBei20Minuten prüft 20 gegen mehr als 20; im endgültigen Grün-Log bestanden (14 Tests); der frühere Rotlauf ist nicht reproduziert (erstgruen-...-x3.txt trägt keine Executed-Zeile, siehe F007)
  Status: CONFIRMED

Confirmation:
  AC: AC-G-33
Code reference: server/test/kette-gewohnheiten.test.ts:431
  Evidence: Variante kind-impulse wird gegen variant.delivery verglichen (variantsGiveDelivery) und Format /2 plus kind impulse geprüft
  Status: CONFIRMED

Confirmation:
  AC: AC-G-34
Code reference: server/test/kette.ts:107
  Evidence: chainWithTracker: zwei Aufrufe, Kennung ersetzt, Vergleich nach normalized; Rückfall O23 (Tracker als zweiter Eintrag der Dateilieferung, Vergleich nur gegen den Challenge-Eintrag) ist in der Spec Z.751 ausdrücklich als Rückfall vorgesehen und wirkt; UI-Test liefert Tracker und Challenge getrennt (KetteZielStufeUITests.swift:268)
  Status: CONFIRMED

Confirmation:
  AC: AC-G-35
Code reference: server/test/kette-gewohnheiten.test.ts:347
  Evidence: testWhyLeerWirdAbgelehnt, testWhyUeberDreihundertZeichenWirdAbgelehnt; eigene Probe bestätigt Pfad /why und keine Speicherung
  Status: CONFIRMED

Confirmation:
  AC: AC-G-36
Code reference: Tests/release/test-233-umfang.sh:17
  Evidence: Tabellenprüfung grün (S9-Zeilen mit Testnamen, alle vorhanden)
  Status: CONFIRMED

Confirmation:
  AC: AC-G-37
Code reference: server/test/karte-s9.test.ts:148
  Evidence: testAutoMitSaboteurWirdAbgelehnt und die Geschwister prüfen refused(...) mit Feldpfad; Dienst-Lauf grün
  Status: CONFIRMED

Confirmation:
  AC: AC-G-38
Code reference: server/test/karte-s9.test.ts:202
  Evidence: testRhythmEinsUndSiebenWerdenAngenommen; Unit WeekRhythmTests.swift:277 testTimesSevenNeedsSevenDays im Unit-Beleg bestanden (27 Tests der Klasse, 0 Failures)
  Status: CONFIRMED

Confirmation:
  AC: AC-G-39
Code reference: LeanHealthTimerUITests/ChallengeHeuteKarteUITests.swift:10
  Evidence: Skript: keine Handbau-Helfer, keine Literale hhhaven.delivery/valid/invalid in der Bereichsliste; alle 19 Paare tragen delivery
  Status: CONFIRMED

Confirmation:
  AC: AC-G-40
Code reference: Tests/release/test-233-umfang.sh:18
  Evidence: Skript-Läufe grün, 0 FAIL
  Status: CONFIRMED

Confirmation:
  AC: AC-G-41
Code reference: server/test/kette-gewohnheiten.test.ts:341
  Evidence: s3 trägt update (+1) und withdraw; testFassungHandyBeimEssenWegIstEinsUndKommtBeiAlterAppAn vorhanden, Dienst grün
  Status: CONFIRMED

Confirmation:
  AC: AC-G-42
Code reference: server/test/kette-gewohnheiten.test.ts:480
  Evidence: answer ist Auslöser, nicht note: Grundfassung und Variante note-false warten beide, Ja/Nein-Tracker ohne answer bleibt /1
  Status: CONFIRMED

Confirmation:
  AC: AC-G-43
Code reference: server/test/kette-gewohnheiten.test.ts:453
  Evidence: Stufenplan S7 und Zusatzpaare /2 und waiting bei Header 1
  Status: CONFIRMED

Confirmation:
  AC: AC-G-44
Code reference: server/test/kette-gewohnheiten.test.ts:453
  Evidence: S8 Meditation, NoAlc, Bewegung je /2 mit waiting
  Status: CONFIRMED

Confirmation:
  AC: AC-G-45
Code reference: server/test/kette-gewohnheiten.test.ts:480
  Evidence: Ältere-App-Tests je Angabe der Wochenkarte im Dienst grün (Namen vorhanden)
  Status: CONFIRMED

Confirmation:
  AC: AC-G-46
Code reference: Tests/release/test-233-umfang.sh:18
  Evidence: Eigene Grep-Probe: keine AppleLanguages/AppleLocale, keine staticTexts[".."]/buttons[".."]-Literale, label-Vergleiche nur gegen gelieferte Paar-Daten
  Status: CONFIRMED

Confirmation:
  AC: AC-G-47
Code reference: Tests/release/test-233-umfang.sh:18
  Evidence: Skript-Prüfungen AC-G-47 alle ok
  Status: CONFIRMED

Confirmation:
  AC: AC-G-48
Code reference: server/test/mcp-write.test.ts:271
  Evidence: Gleichlauf-Test führt tracker/challenge-Dateien mit und hat eine feste Liste mit Grund; Unit XCTSkip wurde zu XCTFail (Skript ok); im Dienst-Lauf steht ein Skip in vertrag.test.ts (gesperrt, unverändert, nicht im Bereich)
  Status: CONFIRMED

Confirmation:
  AC: AC-G-49
Code reference: Tests/release/test-233-umfang.sh:17
  Evidence: XCTSkip/t.skip in der Bereichsliste: keine Treffer; einzige erlaubte Stelle in TrackerSchemaMigrationTests (Generator, im Unit-Beleg die einzige Überspringung)
  Status: CONFIRMED

Confirmation:
  AC: AC-G-50
Code reference: server/test/antwortart-wechsel.test.ts:102
  Evidence: testNichtTextAntwortartMeldetPrueferGrund, testAbschriftNurUebergehtDenVergleich Z.114; App-Text ClaudeTrackerAnnahmeTests.swift:821; Randfall answer als Nicht-Objekt siehe F008
  Status: CONFIRMED

Confirmation:
  AC: AC-G-53
Code reference: server/test/kette-gewohnheiten.test.ts:77
  Evidence: Erster Rotlauf-Beleg red-dienst.txt, red-ui-lieferprobe.txt; die zweite Lieferprobe ist das Paar zusatz-s8-tracker-claude (Dienst Z.109, UI Z.268)
  Status: CONFIRMED

Confirmation:
  AC: AC-G-51
Code reference: DOCS/artifacts/feat-233-wirkung-gewohnheiten/green-dienst.txt:1
  Evidence: Skript prüft nur die Beleg-Logs (20, alle mit Executed N). Der Abschlusskommentar von #233 mit Verbleib F001 bis F008 existiert noch nicht; erst nach Auslieferung prüfbar. Kein Befund am Code.
  Status: AMBIGUOUS (nicht vor Auslieferung prüfbar)

Confirmation:
  AC: AC-G-52
Code reference: DOCS/artifacts/feat-233-wirkung-gewohnheiten/green-umfang.txt:1
  Evidence: Abschlusskommentar mit D1 bis D14 und der Tabelle existiert noch nicht; erst nach Auslieferung prüfbar. Kein Befund am Code.
  Status: AMBIGUOUS (nicht vor Auslieferung prüfbar)

Offene Punkte ohne Bestätigung: AC-G-17 (F001), AC-G-26 (F002), AC-G-31 (F003).

## Pflichtdateien (Code reference je Datei)

Code reference: Contracts/validator/src/challenge.ts:58
Code reference: Contracts/validator/src/tracker.ts:162
Code reference: Meditationstimer iOS/Tracker/ChallengeTodayCard.swift:254
Code reference: Meditationstimer iOS/Tracker/TrackerEditorSheet.swift:200
Code reference: Meditationstimer iOS/Tracker/TrackerRow.swift:127
Code reference: Meditationstimer iOS/Views/DayDetailSheet.swift:463
Code reference: server/src/forms.ts:82
Code reference: server/src/write-tools.ts:237

## Herkunft der Vorbedingungen

kein Sprachprofil konfiguriert (`precondition_origins.default_lang`)

## Runde 3: Nachprüfung nach BROKEN

**Adversary:** Eigene Beweise je blockierendem Punkt, ohne Entwicklerbericht.

Behoben F001 (AC-G-17). `ClaudeTrackerWirkungTests.swift` liest jetzt das Paar `vertrag/zusatz-s6-bestand-stufen.json` (`pairDelivery`, `pairItem`, `pairTracker` über `S10.root`) und nimmt Grundfassung, `mit-joker`, `tagesstart-vier`, `typ-saboteur` über `ClaudeStore.apply` an. Die Erwartungen sind nicht aufgeweicht: Der Joker kommt mit den Werten der Datei am Tracker an (`earnEveryDays`, `maxOnHand` gegen die Datei, zusätzlich fest 7); ohne Joker bleibt der Streak 1, mit Joker 9 (sieben Erfolgstage, Gnade gestern, Erfolg heute; ein nach sieben Tagen verdienter Joker heilt die Gnade); die Grundfassung hat keinen `dayStartHour`, die Variante 4; 03:30 gehört mit 4 zum Vortag und ohne zum selben Tag, 04:30 mit 4 zum selben Tag; der Typ der Grundfassung ist `good`, der der Variante `saboteur`, die Tracker unterscheiden sich. Die Zahlen sind mit den Werten des Paares verschoben (Joker alle 7 statt 2 Tage, Tagesstart 4 statt 23), die Prüfart (gleiche Einträge, anderer Streak; gleicher Zeitstempel, anderer Tag) ist dieselbe. Beleg: `green-unit.txt` (07:58, nach der Änderung 07:53) mit den Zeilen `testJokerAendertStreakBeiGleichenEintraegen passed`, `testDayStartHourVerschiebtDenTag passed`, `testTypWirdAusDerLieferungUebernommen passed`, `Executed 1096 tests, with 1 test skipped and 0 failures` (Skip: erlaubter Generator in `TrackerSchemaMigrationTests`); `test-run-output.txt` trägt dasselbe `** TEST SUCCEEDED **`. Die Datei `zusatz-s6-bestand-stufen.json` ist unverändert seit dem Vortag (21:29).

Behoben F002 (AC-G-26). `green-ui-KarteWocheUITests.txt` (08:41, nach allen App-Änderungen) trägt `Executed 23 tests, with 0 failures`, 46 `Test Case ... KarteWocheUITests ... passed`-Zeilen (23 Tests, im Protokoll doppelt), kein `skipped`. Die neue Prüfung „AC-G-26“ in `Tests/release/test-233-umfang.sh` prüft je der 13 genannten UI-Klassen Datei und Klassennamen im Log. Eigener Lauf `BASE=6b8106c bash Tests/release/test-233-umfang.sh`: „ok AC-G-26 alle 13 UI-Klassen haben ein Beleg-Log“, „ALLE PRÜFUNGEN BESTANDEN“, Exit 0 (auch AC-G-25 App-Diff, AC-G-47, AC-G-49, AC-G-51 mit 22 Logs). Die Prüfung ist schwach in einem Punkt: sie liest `Executed N` für AC-G-26 nicht selbst, das leistet AC-G-51 für alle Logs.

Behoben F003 (AC-G-31). `testNoalcEintragFuelltTagDerZielStufe` (`KetteZielStufeUITests.swift`) liest `challengeDots` vor und nach dem Eintrag: 30 Zeichen, Tag des Eintrags vorher `-` (vor 18 Uhr) oder `o` (ab 18 Uhr), nachher `x`; vor 18 Uhr zusätzlich: die heutige Karte bleibt offen. Beleg `green-ui-KetteZielStufe-noalc.txt` (08:02, nach App- und Teständerung 07:54/07:55): `F003-BELEG noalc abend=false tag=1 challengeDots vorher=-o---------------------------- nachher=xo----------------------------`, `Executed 1 test, with 0 failures`. Das Füllen ist also belegt: Tag 1 wird `x`, der heutige Tag bleibt `o`. Der Zweig ab 18 Uhr (Index 1, `o` zu `x`, `waitForDone`) ist im Code angelegt, konnte aber nicht laufen (es ist vor 18 Uhr MEZ; O17 verlangt ohnehin zeitabhängige Zweige). Die App-Zeile in `ChallengeTodayCard.swift` (`.accessibilityValue(Text(verbatim: String(item.dots.map ...)))` an `challengeDots`) ist eine reine Kennungs-/Werte-Zeile: das Skript prüft AC-G-25 (Regex jetzt auch vor schließender Klammer derselben Zeile) und meldet „ok AC-G-25 App-Diff nur Kennungen, Werte und Hilfsvariable“; keine Layout-, Text- oder Logikänderung (Diff gelesen).

Behoben F007. `green-dienst.txt` Zeile `Executed 1186 tests, with 0 failures: 1185 bestanden, 1 übersprungen (...)`, `green-pruefer.txt` Zeile `Executed 972 tests, with 0 failures: 972 bestanden, 0 übersprungen`, `green-umfang.txt` Zeile `Executed 42 tests ... 42 ok, 0 FAIL`. Eigener Lauf des Prüfers: `npm test` 972 tests, 972 pass, 0 fail, 0 skipped.

Regressionen. Seit Runde 1 haben sich nur geändert: `ClaudeTrackerWirkungTests.swift`, `ChallengeTodayCard.swift` (eine Zeile), `KetteZielStufeUITests.swift`, `test-233-umfang.sh` und Belege. Die UI-Logs der Klassen ChallengeHeuteKarte, ChallengeStufen und anderer sind älter (01:52) als die eine neue Wert-Zeile an `challengeDots` (07:54). Das Risiko ist klein (ein Wert an einem bestehenden, nur vom Test gelesenen Element, `accessibilityElement(children: .ignore)` bleibt, Kennung unverändert), aber nicht durch einen frischen Lauf dieser Klassen belegt; die Klasse KarteWoche (08:41) und der NoAlc-Test (08:02) laufen gegen den neuen Stand. Als LOW (F010) vermerkt, nicht blockierend.

AC-G-51 und AC-G-52 (Abschlusskommentar mit Verbleib F001 bis F008 und D1 bis D14): nicht vor Auslieferung prüfbar, AMBIGUOUS-nicht-vor-Auslieferung, kein Befund. Die Skript-Teile (Logs mit Executed N, Tabelle ohne „Grenze“ ohne Test) sind grün.

Finding:
  ID: F010
  Severity: LOW
  Category: regression
  Code reference: Meditationstimer iOS/Tracker/ChallengeTodayCard.swift:397
  Description: Die Zeile `.accessibilityValue(Text(verbatim: String(item.dots.map { ... })))` an `challengeDots` kam nach den UI-Belegen der Klassen ChallengeHeuteKarte, ChallengeStufen, ChallengeQuelle, ChallengeBeenden, KetteKarte und KetteStufenplan (01:52); für sie gibt es keinen Lauf danach.
  Spec requirement: AC-G-25 — nur Kennungen und Werte, keine Verhaltensänderung.
  Conflict: Der Beleg zeigt nicht, dass die Klassen danach noch grün sind; Risiko gering, da nur ein Wert an einem Element hinzukommt.
  Remediation: Beim Abschluss-Lauf der UI-Suite mit abdecken.

Finding:
  ID: F011
  Severity: LOW
  Category: edge_case
  Code reference: LeanHealthTimerUITests/KetteZielStufeUITests.swift:325
  Description: `testNoalcEintragFuelltTagDerZielStufe` hat zwei Zeitzweige (vor und ab 18 Uhr); nur der Zweig vor 18 Uhr ist belegt (Beleg abend=false).
  Spec requirement: AC-G-31 — Zeitzweig nach O17.
  Conflict: Der Zweig ab 18 Uhr ist ungelaufen; der Code ist symmetrisch aufgebaut und folgt dem Muster aus KarteWocheUITests.
  Remediation: Der Abschluss-Lauf nach 18 Uhr MEZ belegt den zweiten Zweig, oder ein Lauf mit gesetzter Uhrzeit.

Confirmation:
  AC: AC-G-17
  Code reference: LeanHealthTimerTests/ClaudeTrackerWirkungTests.swift:40
  Evidence: Die Tests lesen Grundfassung und Varianten des Paares zusatz-s6-bestand-stufen aus dem Vertrag, Erwartungen wirkungsstark (Streak 1 gegen 9, Tagesgrenze 03:30/04:30, Typ good gegen saboteur), grün in green-unit.txt.
  Status: CONFIRMED

Confirmation:
  AC: AC-G-26
  Code reference: Tests/release/test-233-umfang.sh:215
  Evidence: Prüfung je UI-Klasse auf Log und Klassenname; eigener Lauf grün; KarteWocheUITests-Log mit Executed 23 tests, 0 Failures.
  Status: CONFIRMED

Confirmation:
  AC: AC-G-31
  Code reference: LeanHealthTimerUITests/KetteZielStufeUITests.swift:322
  Evidence: challengeDots vorher `-o---` nachher `xo---` (green-ui-KetteZielStufe-noalc.txt, F003-BELEG), Zweig vor 18 Uhr.
  Status: CONFIRMED

Confirmation:
  AC: AC-G-25
  Code reference: Meditationstimer iOS/Tracker/ChallengeTodayCard.swift:254
  Evidence: App-Diff nur Kennungen und Werte, Skriptprüfung grün.
  Status: CONFIRMED

Code reference: Contracts/validator/src/challenge.ts:58
Code reference: Contracts/validator/src/tracker.ts:162
Code reference: Meditationstimer iOS/Tracker/TrackerEditorSheet.swift:200
Code reference: Meditationstimer iOS/Tracker/TrackerRow.swift:127
Code reference: Meditationstimer iOS/Views/DayDetailSheet.swift:463
Code reference: server/src/forms.ts:82
Code reference: server/src/write-tools.ts:237

## Runde 4: Nachprüfung nach Zusammenführung mit dem Hauptstand

**Adversary:** Zusatzrunde (PO-Override), eigene Läufe, kein Entwicklerbericht. Gegenstand: Zusammenführungs-Commit 863352a (origin/main = #234, #235, #238, #243) und die Auflösung in `KetteGeruestUITests.swift` und `felder.json`. Keine Simulator-Läufe.

Eigene Läufe nach der Zusammenführung:
- Dienst `bash server/scripts/test-local.sh`: Exit 0, `tests 1300`, `pass 1299`, `fail 0`, `skipped 1` (die Skip-Zeile ist `Ablehnung: nur bekannte neue Felder und ersetzte Pflichtfelder` in `vertrag.test.ts`; die Datei ist gegen `origin/main` byte-gleich, der Skip stammt vom Hauptstand, nicht vom Schnitt).
- `./Scripts/test-vertrag.sh`: Exit 0, `Checks: 8 passed`, Gegenprobe 7 (unveränderter Baum) Exit 0, `AC-10 sieben Gegenproben wie erwartet`.
- `bash Tests/release/test-233-umfang.sh` (ohne BASE): Exit 0, `ALLE PRÜFUNGEN BESTANDEN`, 0 FAIL, darunter `AC-G-40 alle 19 Paare (S3, S6 bis S9) tragen delivery`, `AC-G-51 alle 22 Beleg-Logs tragen Executed N`, `AC-G-26 alle 13 UI-Klassen haben ein Beleg-Log`, `AC-G-25 App-Diff nur Kennungen, Werte und Hilfsvariable`.

Was der Hauptstand an Dateien dieses Schnitts berührt hat (Vergleich 6b8106c gegen origin/main): `ChainDelivery.swift`, `KetteUITestCase.swift`, `server/test/kette.ts`, `Contracts/validator/src`, `forms.ts`, `Tracker/*`, `DayDetailSheet.swift` und `test-233-umfang.sh` hat der Hauptstand nicht angefasst; dort kann keine semantische Kollision entstanden sein. Berührt hat er `lieferformat.md` (+8/-1: S12-Absätze, `bothSides: false`, Eigene Übung, Folgewoche, Leiter, Beispiele S10b), `write-tools.ts` (`cardIds` je Kennung die höchste Revision), `Scripts/test-vertrag.sh` (TOOLS, STEP, Dateinamenmuster für S10b/S10c), `felder.json` (+5 Workout-Felder inkl. `effect`), Wurzel-`CLAUDE.md` und `Meditationstimer iOS/CLAUDE.md`.
- `write-tools.ts`: Unterschied zu `origin/main` ist genau die eine Zeile aus F004 (Antwortart ohne Text, zwei Zeilen); die neue `cardIds` des Hauptstands steht unverändert daneben, getrennte Funktionen, Dienst 1300/0 Fehler.
- `lieferformat.md`: keine Konfliktmarker (`git grep` leer); der E1-Satz (Zeile 133), `builtin.noalc` (137), Fassungsregel (144) und die Absätze des Hauptstands stehen nebeneinander; Unterschied zu `origin/main` 11 Zeilen, `Scripts/test-vertrag.sh` und die Wurzel-`CLAUDE.md` sind gegen `origin/main` unverändert (also 0 Zeilen gegen BASE, AC-G-8 „höchstens 2 Zeilen“ gewahrt).
- `Meditationstimer iOS/CLAUDE.md`: Unterschied zu `origin/main` ist die eine Zeile „Tageskarte“ mit den Kennungen des Schnitts; die vier Zeilen des Hauptstands bleiben.
- `server/test/vertrag.test.ts` gegen `origin/main`: kein Unterschied (AC-G-5 „nicht geändert“ gewahrt).

Die zwei Auflösungen:
1. `KetteGeruestUITests.swift:43`: Die entfernte Zusicherung `allFiles` enthält kein `s10-` wäre falsch geworden. Alle 58 Dateien unter `Contracts/deliveries/vertrag/` tragen `delivery` (`grep -l '"delivery"'` 58 von 58; alle sechs `s1-`/`zusatz-s1-` und alle `s10*`-Dateien einzeln geprüft, keine ohne). Die Gleichheitsprüfung Zeile 33-37 (`allFiles == Ordnerdateien mit delivery, sortiert`, unabhängig neu berechnet) und der Wegwerf-Test Zeile 47-58 (Datei ohne `delivery` fehlt im Satz) decken „genau die Paare mit delivery“ ab. Es ist keine Prüfung aufgeweicht, die noch etwas ausschließen kann. Der AC-G-4-Test `testAllFilesEnthaeltDieSechzehnGewohnheitenPaare` (Zeile 169) ist unverändert; alle sechzehn Dateien tragen `delivery` (einzeln geprüft).
2. `felder.json`: `effect` (habits) entfällt, `effect` (workout, Zeile 37) bleibt. Das Prüfskript und `vertrag.test.ts` vergleichen nur Namen; `test-vertrag.sh` ist grün, also gibt es keinen doppelten Namen. Gegen BASE bleibt als einzige Abweichung `icon` (habits, Zeile 58), unverändert F004; der Wortlaut „felder.json unverändert“ ist damit weiter nur in diesem einen Eintrag verletzt, die Abweichung wurde kleiner, nicht größer.

Ergebnis: keine neue Verletzung von AC-G-4, AC-G-5, AC-G-8 oder der übrigen ACs; die Belege der UI-Klassen sind nicht neu gefahren (nicht verlangt, kein Simulator); die Teile des Hauptstands, die die App-Dateien betreffen, berühren die vom Schnitt geänderten Swift-Dateien nicht.

Finding:
  ID: F012
  Severity: LOW
  Category: anti_pattern
  Code reference: LeanHealthTimerUITests/KetteGeruestUITests.swift:43
  Description: Der Stand ist nicht vollständig vorgemerkt: `KetteGeruestUITests.swift` und `felder.json` (Auflösung) sind geändert, aber nicht vorgemerkt (`git status`: ` M` und `MM`); die zehn neuen Paare unter `Contracts/deliveries/vertrag/` (z. B. `zusatz-s6-bestand-*.json`) und `Contracts/deliveries/invalid/tracker-saboteur-scale.json` sind unversioniert (`??`).
  Spec requirement: AC-G-1, AC-G-4 — die Paare gehören zum Schnitt.
  Conflict: Wer nur das Vorgemerkte committet, liefert Tests aus (`KetteGeruestUITests`, Dienst-Tests), die auf fehlende Dateien stoßen; ein Commit mit nur den vorgemerkten Dateien wäre rot.
  Remediation: Vor dem Commit alle Dateien des Schnitts hinzufügen (inkl. der Auflösung) und `green-umfang.txt` danach erneut fahren.

Confirmation:
  AC: AC-G-4
  Code reference: LeanHealthTimerUITests/KetteGeruestUITests.swift:169
  Evidence: Alle sechzehn Paare tragen delivery (einzeln geprüft); Gleichheit allFiles gegen Ordner Zeile 33-37 unverändert; entfernte Negativprüfung deckt die Gleichheit ab, da alle 58 Dateien delivery tragen.
  Status: CONFIRMED

Confirmation:
  AC: AC-G-5
  Code reference: server/src/write-tools.ts:237
  Evidence: vertrag.test.ts gleich origin/main; Dienst 1300 Tests, 0 Fehler, 1 Skip (vom Hauptstand); write-tools.ts trägt neben der neuen cardIds nur die Zeile aus F004.
  Status: CONFIRMED

Confirmation:
  AC: AC-G-8
  Code reference: server/src/forms.ts:82
  Evidence: test-vertrag.sh 8 passed, Gegenprobe 7 Exit 0; Wurzel-CLAUDE.md und Scripts/test-vertrag.sh gleich origin/main; felder.json nur noch icon (F004) gegen BASE; lieferformat.md ohne Konfliktmarker, Sätze E1/noalc/usesV2 intakt.
  Status: CONFIRMED

Confirmation:
  AC: AC-G-1 bis AC-G-3, AC-G-6, AC-G-7, AC-G-9 bis AC-G-52 (außer AC-G-51/52)
  Code reference: Contracts/validator/src/challenge.ts:58
  Evidence: Prüfer-, Tracker-, App-Dateien des Schnitts vom Hauptstand nicht berührt (Vergleich 6b8106c gegen origin/main leer); Dienst 1300/0 Fehler, Umfang-Skript 0 FAIL.
  Status: CONFIRMED

Confirmation:
  AC: AC-G-25
  Code reference: Meditationstimer iOS/Tracker/TrackerRow.swift:127
  Evidence: Skriptprüfung AC-G-25 `App-Diff nur Kennungen, Werte und Hilfsvariable` ok nach der Zusammenführung; Tracker-Ordner gegen Hauptstand nur Schnitt-Änderungen.
  Status: CONFIRMED

Code reference: Contracts/validator/src/tracker.ts:162
Code reference: Meditationstimer iOS/Tracker/ChallengeTodayCard.swift:254
Code reference: Meditationstimer iOS/Tracker/TrackerEditorSheet.swift:200
Code reference: Meditationstimer iOS/Views/DayDetailSheet.swift:463

## Runde 5: Nachprüfung F010 aus der Validierung

**Adversary:** Zusatzrunde, eigene Lesung, keine Simulator-Läufe, kein Entwicklerbericht. Gegenstand: Validierungsbefund F010 (ChallengeHeuteKarteUITests `testDayDetailImpulseDayUnchanged` und `testDayDetailShowsQuestionAboveAnswerOnQuestionDay` rot am 08.12. 17:27 bis 17:35 MEZ, "dayDetail.habitsSection" fehlt).

**1. Uhrzeit-/cutoffHour-Abhängigkeit im Pfad: nicht vorhanden.**
- Der Challenge-Tracker entsteht mit `dayAssignmentRaw = nil` (`ChallengeEntryWriter.makeTracker`), `effectiveDayAssignment` liefert dann `.timestamp` (`Services/TrackerModels.swift:356`), also `startOfDay`, kein `cutoffHour`.
- Der Eintrag wird auf 12:00 Uhr des Tages gelegt (`calendar.date(bySettingHour: 12 ...)` in `Services/ChallengeProgress.swift`, `complete`), nicht auf Mitternacht; selbst bei `.cutoffHour(18)` läge 12:00 nach der Regel am Vortag, aber diese Regel greift hier nie.
- `TrackerDayEntries.group` nutzt nur `assignedDay` einmal (`Services/TrackerDayEntries.swift:43-50`), kein zweites cutoffHour. `DayDetailSheet.habitsSection` erscheint nur bei `!habitRows.isEmpty` (`Meditationstimer iOS/Views/DayDetailSheet.swift:124`), `CalendarView` öffnet das Blatt nur bei `hasActivity` (`Meditationstimer iOS/CalendarView.swift:605-608`); beides ohne Uhrzeitbezug. Die Karte schreibt mit `now = Date()` und `day: now`, bewertet über `startOfDay` (`Meditationstimer iOS/Tracker/ChallengeTodayCard.swift:435-439`).
- Die Verdachts-These "Tagesgrenze 18 Uhr" ist damit durch den Code nicht gestützt.

**2. App-Code seit dem roten Lauf:** `git diff --stat 86d82b5 HEAD -- '*.swift'` leer; `git status` zeigt nur unversionierte Hilfsdateien, keine Änderung an App-Code. Der rote Lauf und alle Nachläufe laufen gegen denselben App-Stand (86d82b5 / c8119c9).

**3. Belege der Nachläufe** (alle ohne Wiederholung; die Protokolle tragen unter Xcode 27 keine Zeile `Executed N tests`, daher zählen die Zeilen `Test Case ... passed` mit Zeitstempel):
- `DOCS/artifacts/feat-233-wirkung-gewohnheiten/validate-f010-ChallengeHeuteKarte-1745.txt` (08.12., Start 17:26 MEZ, Ende 17:47): beide Tests `failed` (je ca. 90 s, Zusicherung `ChallengeHeuteKarteUITests.swift:426` bzw. `:401`, `KetteUITestCase.openCalendarToday` Zeile 297), 10 andere Tests derselben Klasse `passed`.
- `DOCS/artifacts/feat-233-wirkung-gewohnheiten/validate-f010-ChallengeHeuteKarte-abend-klasse.txt` (08.12. 19:08, nach 18 Uhr, ganze Klasse): alle Tests der Klasse `passed`, darunter beide Verdachtstests (89 s und 84 s); Skript "ALLE TESTS BESTANDEN".
- `DOCS/artifacts/feat-233-wirkung-gewohnheiten/validate-f010-ChallengeHeuteKarte-1903.txt` (08.12. 19:03): `testDayDetailImpulseDayUnchanged` passed.
- `DOCS/artifacts/feat-233-wirkung-gewohnheiten/validate-f010-morgen-impuls.txt` (09.12. 08:32): passed (100 s).
- `DOCS/artifacts/feat-233-wirkung-gewohnheiten/validate-f010-morgen-klasse.txt` (09.12. 08:35, vor 18 Uhr, ganze Klasse): alle Tests passed, beide Verdachtstests dabei.
- `DOCS/artifacts/feat-233-wirkung-gewohnheiten/validate-f010-last-impuls.txt` (09.12. 09:57): ungültig; `** TEST FAILED **` ohne einen fehlgeschlagenen Test (nur "Fehlgeschlagene Tests:" leer, Suite beendet nach 63 s), also vom fremden Lauf abgebrochen, wie berichtet; nicht gewertet.
- `DOCS/artifacts/feat-233-wirkung-gewohnheiten/validate-f010-last2-impuls.txt` (09.12. 10:09, unter CPU-Last): passed (101 s).
- `DOCS/artifacts/feat-233-wirkung-gewohnheiten/validate-f010-iter-impuls.txt` (09.12. 10:12): 3 von 3 Durchläufen passed (93 s, 94 s, 95 s), "Iteration 1 of 3".
- `DOCS/artifacts/feat-233-wirkung-gewohnheiten/validate-f010-iter-frage.txt` (09.12. 10:17): 3 von 3 Durchläufen passed (89 s, 94 s, 93 s).
- Summe der Nachläufe: 2 mal vor 18 Uhr und 1 mal nach 18 Uhr als ganze Klasse bzw. Einzeltest plus 6 Wiederholungen, 0 Fehlschläge außer dem als ungültig belegten Abbruch. Eine Tageszeitabhängigkeit ist widerlegt, weil Abend-, Morgen- und Vormittagsläufe gleich grün sind.

**4. Urteil:** F010 ist als Produktfehler nicht belegt. Kein Codepfad hängt von Uhrzeit oder Tagesgrenze ab, der App-Code ist unverändert, und derselbe Stand besteht 13 von 13 gültigen Nachläufen zu drei verschiedenen Tageszeiten. Einstufung: nicht nachstellbarer Umgebungsbefund (wahrscheinlich Last oder Wartezeit beim Tippen auf die Tageszelle, Wartezeit in `openCalendarToday` 10 s) ohne Code-Ursache; vermerkt als Restrisiko, nicht als Mangel. Ein unabhängiger Beleg für die Last-These fehlt (im roten Protokoll steht keine CPU-Last); die Aussage "Umgebung" bleibt eine Einordnung, kein Beweis. Weitere Belege nur optional: ein ganzer Lauf der Klasse mit `UITEST_NO_RETRY=1 UITEST_ITERATIONS=3` zur Zeit eines parallelen zweiten Builds, falls ein Nachweis der Last-These gewünscht ist.

Finding:
  ID: F013
  Severity: LOW
  Category: anti_pattern
  Code reference: LeanHealthTimerUITests/KetteUITestCase.swift:297
  Description: Das Warten auf `dayDetail.habitsSection` ist auf 10 Sekunden begrenzt; bei einem verzögerten Öffnen des Tagesblatts (Last) ist der Test rot, ohne dass ein Produktfehler vorliegt. Das passt zum nicht wiederholbaren Rot vom 08.12.
  Spec requirement: keine; Robustheit der Prüfung.
  Conflict: Ein einmaliges Rot ohne Ursache im Code kann die Validierung blockieren.
  Remediation: Optional Wartezeit auf 20 Sekunden anheben; keine Änderung an App-Code nötig.

Confirmation:
  AC: AC-G-17 (Tagesblatt zeigt Gewohnheiten und Frage/Impuls des Tages)
  Code reference: Meditationstimer iOS/Views/DayDetailSheet.swift:124
  Evidence: Abschnitt erscheint ohne Uhrzeitbedingung; 13 gültige Nachläufe grün.
  Status: CONFIRMED

Code reference: Services/ChallengeProgress.swift:181
Code reference: Services/TrackerDayEntries.swift:38
Code reference: Services/TrackerModels.swift:355
Code reference: Meditationstimer iOS/Tracker/ChallengeTodayCard.swift:435
Code reference: Meditationstimer iOS/CalendarView.swift:605
Code reference: Meditationstimer iOS/Views/DayDetailSheet.swift:148
Code reference: LeanHealthTimerUITests/KetteUITestCase.swift:292
Code reference: LeanHealthTimerUITests/ChallengeHeuteKarteUITests.swift:426
Code reference: DOCS/artifacts/feat-233-wirkung-gewohnheiten/validate-f010-ChallengeHeuteKarte-1745.txt:214
Code reference: DOCS/artifacts/feat-233-wirkung-gewohnheiten/validate-f010-ChallengeHeuteKarte-abend-klasse.txt:1
Code reference: DOCS/artifacts/feat-233-wirkung-gewohnheiten/validate-f010-morgen-klasse.txt:1
Code reference: DOCS/artifacts/feat-233-wirkung-gewohnheiten/validate-f010-morgen-impuls.txt:1
Code reference: DOCS/artifacts/feat-233-wirkung-gewohnheiten/validate-f010-last-impuls.txt:1
Code reference: DOCS/artifacts/feat-233-wirkung-gewohnheiten/validate-f010-last2-impuls.txt:1
Code reference: DOCS/artifacts/feat-233-wirkung-gewohnheiten/validate-f010-iter-impuls.txt:1
Code reference: DOCS/artifacts/feat-233-wirkung-gewohnheiten/validate-f010-iter-frage.txt:1

## Altes Ergebnis Runde 1 (ersetzt, nur zur Nachvollziehbarkeit)

Ergebnis Runde 1: BROKEN (F001, F002, F003)

Tests: Prüfer 972 bestanden, 0 fehlgeschlagen, 0 übersprungen; Dienst 1185 bestanden, 0 fehlgeschlagen, 1 übersprungen (vertrag.test.ts, gesperrte unveränderte Datei); Skripte test-vertrag.sh 8 bestanden und test-233-umfang.sh 41 ok; UI und Unit aus den Belegen (nicht selbst gefahren): 15 UI-Klassen und 1096 Unit-Tests, 0 Failures, 1 Skip (TrackerSchemaMigrationTests Generator, erlaubt).
Kein CRITICAL und kein HIGH. Blockierend: F001 (AC-G-17), F002 (AC-G-26), F003 (AC-G-31, Beleg zu schwach). F004 bis F009 sind LOW.

## Verdict

**VERIFIED**

Nach Runde 5 (Nachprüfung F010): kein Codepfad zwischen Karte, Kalender und Tagesblatt hängt von Uhrzeit oder cutoffHour ab (Challenge-Tracker `.timestamp`, Eintrag um 12:00), der App-Code ist seit 86d82b5 unverändert, und beide Verdachtstests bestehen in 13 gültigen Nachläufen zu Abend-, Morgen- und Vormittagszeit (ein Lauf als abgebrochen ungültig). F010 ist ein nicht nachstellbarer Umgebungsbefund ohne Code-Ursache, kein Produktfehler; Vermerk als LOW F013 (10-Sekunden-Wartezeit in `openCalendarToday`). Offen nur LOW: F004 bis F006, F008 bis F013. Aus Runde 4 weiter: Dienst 1299 bestanden, `Scripts/test-vertrag.sh` 8 bestanden, Umfang-Skript 0 FAIL; AC-G-51 und AC-G-52 bleiben AMBIGUOUS-nicht-vor-Auslieferung, kein Befund.

## Geprüfte Dateien

- sha256:f2c0c228ec95b69bbda1f216d0b3b83d6cfd0fa92e945304ade2efc2102da6eb  Contracts/deliveries/invalid/tracker-saboteur-scale.json
- sha256:deba8477459de8b516d2817396413563fd7ae1ebf6f8694463c265a26bb1026f  Contracts/validator/src/challenge.ts
- sha256:9c54f057c1671d4c714cee327cb52c432edc1c6566f58217460fa3fa46b11b5f  Contracts/validator/src/tracker.ts
- sha256:17e5ac3b622cda900d5001ec971467e9483b6c4eb25387f64ac4bfa780400ab1  DOCS/artifacts/feat-233-wirkung-gewohnheiten/green-dienst.txt
- sha256:e9d0e6872b98999a75c94a717a9e782de2ab57b14e12caa7b82254b4dc6704b5  DOCS/artifacts/feat-233-wirkung-gewohnheiten/green-umfang.txt
- sha256:aca1e668da6f4481057c37ab51d3b39d5d67a1c58764f2af304af6a3a5a0aeb3  DOCS/vertrag/felder.json
- sha256:99a84d8ce781cbf6fb09a4a3b806cbff9201d9d39566d00d2cad28f2fefdedc9  DOCS/vertrag/lieferformat.md
- sha256:9b31a76b46bd6e8beb0e1d97420cf48fdb7b0a83c1b675f77e81d7322f56b3a0  LeanHealthTimerTests/ClaudeTrackerWirkungTests.swift
- sha256:98d9a2ce9c7bfd3952118d077e8440c318db9e69da98b7897187bdeaa08727fd  LeanHealthTimerUITests/ChainDelivery.swift
- sha256:f8aee4025a40454bf32157045c3884162a4977e51d6c399612338658e11fc078  LeanHealthTimerUITests/ChallengeHeuteKarteUITests.swift
- sha256:43842fe049cac085f3b2bc6692ef11d83b47d6e3e782c9a97b16b2e8dc0a3a17  LeanHealthTimerUITests/KarteWocheUITests.swift
- sha256:3ea1e7d1ceb6b1ac3b310ef4ce1c2a2f6161d1d63239f40c41d61d22fcf96635  LeanHealthTimerUITests/KetteGeruestUITests.swift
- sha256:ff1ad8c86381dbe589dff5ed314b9f1d36905c911c16827a203de7a089a7a471  LeanHealthTimerUITests/KetteKarteUITests.swift
- sha256:643204601dbb12dd00b7222bf8cd4f7acf5cbc6581c2c28db0401056b231f9f8  LeanHealthTimerUITests/KetteStufenplanUITests.swift
- sha256:761f75180a0cdc1bde48cb4f6fe49b90d18598de6b529ccadef6a0a25c73cd48  LeanHealthTimerUITests/KetteZielStufeUITests.swift
- sha256:9114a8a5612b1f5b2a83adf72bc64e2546e5a0bc35291d79419346dc0a415f03  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
- sha256:6e642d13a9264d5bb01f7486ad444d940f1953f534140efc1ab91a7977646d95  Meditationstimer iOS/Tracker/TrackerEditorSheet.swift
- sha256:9dc5d12fac60d7c610206e024afc1d1876485fe351d5408daf4174ee0fe35eba  Meditationstimer iOS/Tracker/TrackerRow.swift
- sha256:d918058d55f93521899add32cda6cb3e2ab3f40154a8c1af4857bd71fa57cd9e  Meditationstimer iOS/Views/DayDetailSheet.swift
- sha256:8176e9b7d8ed1cc1f8306cc928a5d3be57c7e47fd94cf9069de7b13e3039917b  Tests/release/test-233-umfang.sh
- sha256:996f31e3944475c02ae3a9283bab1e12758814aaf55e62c24926e1500f6ae976  server/src/forms.ts
- sha256:83aa5481223e8c250c10a0d76783590667dd0a110772f52492fd06178216f9e9  server/src/write-tools.ts
- sha256:6dd963aa91d33d1e9e371973d2593a565211b306acf2d617c0037dea0d7ac92a  server/test/antwortart-wechsel.test.ts
- sha256:e6f0316f6ed3babbd42d36da8d7cafdae5dde612d1adad01883d4b0c24a7c825  server/test/karte-s9.test.ts
- sha256:0e9d635dd4d3904f83db2f60312d961e9f93d3891cf4dd6fc4a7d3db998af693  server/test/kette-gewohnheiten.test.ts
- sha256:190272941c66e381a6b600be4b62a257ba8f0a1ba6b5f7f3b1b618d35a8355e8  server/test/kette.ts
- sha256:87a3978fba3318a996ca38dcd57c6f56b6fd5d24a38a7d4d82c26b297dd76d75  server/test/mcp-write.test.ts
- sha256:47ab2f4b449ce65477757a21bcdaf1e37f871753c6a32af8e8514ed6d313f626  server/test/vertrag.test.ts

## Prüfbasis

- base: c5148fb88fd7efa200bbd40d15e75fd76e258ac7
- blob:f7319589ac98de332e1e4bbe99cd59684e40e3f7  Contracts/deliveries/invalid/tracker-saboteur-scale.json
- blob:7447647ff44816593a49727428b48c7df30ff926  Contracts/validator/src/challenge.ts
- blob:2641406c1253fd13aef0529fc5dad08219c4a162  Contracts/validator/src/tracker.ts
- blob:55195998252e35e1af9a5af46b95334794a372c9  DOCS/artifacts/feat-233-wirkung-gewohnheiten/green-dienst.txt
- blob:9c9965952c086e43928540f5b1bb13c40a5969f4  DOCS/artifacts/feat-233-wirkung-gewohnheiten/green-umfang.txt
- blob:9422e6d0ae9371f980a9b6e331b9cb8ce6c5a486  DOCS/vertrag/felder.json
- blob:acd8eb7d2bbdff09eabe41cee92c655fcef65716  DOCS/vertrag/lieferformat.md
- blob:3d3b61fc4693a44343ba263aea48109377ac9e22  LeanHealthTimerTests/ClaudeTrackerWirkungTests.swift
- blob:ad54e4a74c2716845528983ea8dc8ccc80cc6794  LeanHealthTimerUITests/ChainDelivery.swift
- blob:6adcc39a1db13328e853fcee29980ee58c18dffb  LeanHealthTimerUITests/ChallengeHeuteKarteUITests.swift
- blob:0625279f8902f3679ee6343deefa6429c6be016d  LeanHealthTimerUITests/KarteWocheUITests.swift
- blob:758ca414bf4fa926ebd04b191af08e587bd0f878  LeanHealthTimerUITests/KetteGeruestUITests.swift
- blob:1e15245b18d1afe0940e3c523819fe9302940710  LeanHealthTimerUITests/KetteKarteUITests.swift
- blob:8eb9a9c05fd226645b9903de7b2c33bd2fe32364  LeanHealthTimerUITests/KetteStufenplanUITests.swift
- blob:030055b3a81bbca80c63382595efb41d916afee0  LeanHealthTimerUITests/KetteZielStufeUITests.swift
- blob:d3d8c305f53ec742c268ec203766dd402399b5ac  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
- blob:b36c8fd0c834cf268d0113ac9f5dd389602e3ac1  Meditationstimer iOS/Tracker/TrackerEditorSheet.swift
- blob:20a8fc87691dc416fcc7d18db17250659f671e9f  Meditationstimer iOS/Tracker/TrackerRow.swift
- blob:17ef5c540a4b622637284d4ebd20e2c4bcdbf0c4  Meditationstimer iOS/Views/DayDetailSheet.swift
- blob:933c8e3c50e8c9f82ee64d0e1f52b91d8b24b292  Tests/release/test-233-umfang.sh
- blob:4de40902500f8670f6aa01301ca7608cf6f89bcd  server/src/forms.ts
- blob:814eceefc3ee5afe932521fc45e73f65540d982f  server/src/write-tools.ts
- blob:5fda6aef1b6814ba27ef0b96b48287bbaf0359fb  server/test/antwortart-wechsel.test.ts
- blob:86d61c60cba9c8371db89bc0f2666733a9659b5d  server/test/karte-s9.test.ts
- blob:0df47ecb51d6289b2d1f05d000e462cc9d1d20bb  server/test/kette-gewohnheiten.test.ts
- blob:6501c7efa31fdca81519dfd74aa2155c0b562761  server/test/kette.ts
- blob:f471ce9e4afa1df153022ae2377a855383c7ce04  server/test/mcp-write.test.ts
- blob:3af8924745beefaa0e893b562c6fcf3f33f72c6b  server/test/vertrag.test.ts
- fp:2fefa0813a574a4da5a201ef8e1c32d0dbb50bb8bbd36076903f295fe41cca40  Contracts/deliveries/invalid/tracker-saboteur-scale.json
- fp:48db762acc05d9563b7be407a89dd4f9206b2f77b1588593bc28faa70d592b21  Contracts/validator/src/challenge.ts
- fp:afaee1bd62f79ebea4ed8a74092d32846ba315dd1c026c13422fb1ce91256699  Contracts/validator/src/tracker.ts
- fp:215250d2534ad50fa42b60c780210f8a51198119dcb7723e3c899dd963e3cee3  DOCS/artifacts/feat-233-wirkung-gewohnheiten/green-dienst.txt
- fp:bc493b55fc6d3f960ada2754fec6d4bdcf90e845dffd23b728386f7a85eab2a4  DOCS/artifacts/feat-233-wirkung-gewohnheiten/green-umfang.txt
- fp:9e8effa8a9cfbea3469e2b5e6e2ca94b891656d06915baaf8e4d29bbf8342779  DOCS/vertrag/felder.json
- fp:5e0f3595c814bc7283366de083174f754690beee7d75cf752b8c32cc5c0dc939  DOCS/vertrag/lieferformat.md
- fp:6ff952dc3fb369fd86728f35ebcd837f680dbebfd9d341f7dc07d514ed1ef46a  LeanHealthTimerTests/ClaudeTrackerWirkungTests.swift
- fp:0cf98243c6883ca06e8d9cd76f91aefaefa98c22d2b1cccfe959632b306d8f41  LeanHealthTimerUITests/ChainDelivery.swift
- fp:edc55c2ca218872f4013136cf938562d321c2a88494ff7ed5bdbacb61022d9f6  LeanHealthTimerUITests/ChallengeHeuteKarteUITests.swift
- fp:e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855  LeanHealthTimerUITests/KarteWocheUITests.swift
- fp:36b53e9e3fb272a0462ed9a753c2e0d5336dfecdb17766a2911497e8f6a801cf  LeanHealthTimerUITests/KetteGeruestUITests.swift
- fp:f9a5c9bcbde59f84505bab6cad4b379e3a9aaadca2d7b9bbef062947b7387874  LeanHealthTimerUITests/KetteKarteUITests.swift
- fp:f90467be4a2c6912295dc6e3d1cd39e88014e8572e133bc475e7df644a944b54  LeanHealthTimerUITests/KetteStufenplanUITests.swift
- fp:4e82adce0e7fc77b61f4b3528271114254b9d1e1e7acb983c42efdb23741dacd  LeanHealthTimerUITests/KetteZielStufeUITests.swift
- fp:3936ab984228717cfaef28b7edc47ef26994252d143510c9e5f517625f2d2945  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
- fp:29236fd0b2a24e4f773720a80be15c46f3600f1dc9f26c9c7824dbffd817f852  Meditationstimer iOS/Tracker/TrackerEditorSheet.swift
- fp:5c3cf24ba016e5c7eba5ea6ffc2fd9a61a947c4f07b23d0c80829baf307c2f49  Meditationstimer iOS/Tracker/TrackerRow.swift
- fp:14f04f1066f49ef005a1a158cb844f0417d815958f6ded910b049582f03faac0  Meditationstimer iOS/Views/DayDetailSheet.swift
- fp:ed74bbd2b2d3e30243686816da5901443a7bf33f5e96a7980d2f7cb4253bc77b  Tests/release/test-233-umfang.sh
- fp:358a7dabdc15aca4e15a19047ec8f65e33620134d0735d10521a89281ac59a48  server/src/forms.ts
- fp:b4ee13f63b98f06c32cf873beb1685e85733f430d290dd6aac49c27cefcfab71  server/src/write-tools.ts
- fp:c69043b7586ca1bbf8be268f67ed90a4a2dcde4a54808e84ff88a52a495b4e52  server/test/antwortart-wechsel.test.ts
- fp:be83ee39ebf04d3c90cc737bc9c1bff931fbeb0caaf747c8ac801711bee66ffc  server/test/karte-s9.test.ts
- fp:ca9fc10975ad9298b3d17937e3f7cee64720648560c26d9369e457320228550f  server/test/kette-gewohnheiten.test.ts
- fp:9227a0204345021a3423548b4a906a3281da35cb3ac7b3efa2fcb944e89b32d6  server/test/kette.ts
- fp:a9112a07ac94f2d6008c71f1a3c86016a53df6c510d5adc2d386f70d46811b24  server/test/mcp-write.test.ts
- fp:e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855  server/test/vertrag.test.ts

## Geprüfte Dateien

- sha256:f2c0c228ec95b69bbda1f216d0b3b83d6cfd0fa92e945304ade2efc2102da6eb  Contracts/deliveries/invalid/tracker-saboteur-scale.json
- sha256:deba8477459de8b516d2817396413563fd7ae1ebf6f8694463c265a26bb1026f  Contracts/validator/src/challenge.ts
- sha256:9c54f057c1671d4c714cee327cb52c432edc1c6566f58217460fa3fa46b11b5f  Contracts/validator/src/tracker.ts
- sha256:17e5ac3b622cda900d5001ec971467e9483b6c4eb25387f64ac4bfa780400ab1  DOCS/artifacts/feat-233-wirkung-gewohnheiten/green-dienst.txt
- sha256:e9d0e6872b98999a75c94a717a9e782de2ab57b14e12caa7b82254b4dc6704b5  DOCS/artifacts/feat-233-wirkung-gewohnheiten/green-umfang.txt
- sha256:568290a9aa0ca6f6a06a2850fbfe25d6f0e7245281e96f786d68e9e91b5380cd  DOCS/artifacts/feat-233-wirkung-gewohnheiten/validate-f010-ChallengeHeuteKarte-1745.txt
- sha256:79837ee2a5cf6f1e5dee10176f8ec2143401e182ac9542c07540dbe3f98d54ed  DOCS/artifacts/feat-233-wirkung-gewohnheiten/validate-f010-ChallengeHeuteKarte-abend-klasse.txt
- sha256:2768d4676472e3051079c10554be731147374712c4cf99119e2162e1024072a4  DOCS/artifacts/feat-233-wirkung-gewohnheiten/validate-f010-iter-frage.txt
- sha256:ca16fc92fa1c4560ef09b2946e0d8637cb8725630fb566ec973aeb2f57e03c20  DOCS/artifacts/feat-233-wirkung-gewohnheiten/validate-f010-iter-impuls.txt
- sha256:40c718cdb3a8d66c7ece500b33ad1851b26e820e6971a87c9abc26594be522f2  DOCS/artifacts/feat-233-wirkung-gewohnheiten/validate-f010-last-impuls.txt
- sha256:0b28446efd9c695818965251afff7b3344f7e5c642c291a1b6379c1091cf8a61  DOCS/artifacts/feat-233-wirkung-gewohnheiten/validate-f010-last2-impuls.txt
- sha256:acc2ed92397c219a6f4695cadb0d26b71a3b8917d2e4b30a8c61cbae12ba9cd5  DOCS/artifacts/feat-233-wirkung-gewohnheiten/validate-f010-morgen-impuls.txt
- sha256:25cfcb791a1f2fc33b2d6d9452c4267f10053abc79f438f839bddeb9b2a86e41  DOCS/artifacts/feat-233-wirkung-gewohnheiten/validate-f010-morgen-klasse.txt
- sha256:aca1e668da6f4481057c37ab51d3b39d5d67a1c58764f2af304af6a3a5a0aeb3  DOCS/vertrag/felder.json
- sha256:8792d020afbb49b993250b631a6992f8ea65cf2598bf07373eb3fd67322f3cc5  DOCS/vertrag/lieferformat.md
- sha256:9b31a76b46bd6e8beb0e1d97420cf48fdb7b0a83c1b675f77e81d7322f56b3a0  LeanHealthTimerTests/ClaudeTrackerWirkungTests.swift
- sha256:98d9a2ce9c7bfd3952118d077e8440c318db9e69da98b7897187bdeaa08727fd  LeanHealthTimerUITests/ChainDelivery.swift
- sha256:f8aee4025a40454bf32157045c3884162a4977e51d6c399612338658e11fc078  LeanHealthTimerUITests/ChallengeHeuteKarteUITests.swift
- sha256:43842fe049cac085f3b2bc6692ef11d83b47d6e3e782c9a97b16b2e8dc0a3a17  LeanHealthTimerUITests/KarteWocheUITests.swift
- sha256:3ea1e7d1ceb6b1ac3b310ef4ce1c2a2f6161d1d63239f40c41d61d22fcf96635  LeanHealthTimerUITests/KetteGeruestUITests.swift
- sha256:ff1ad8c86381dbe589dff5ed314b9f1d36905c911c16827a203de7a089a7a471  LeanHealthTimerUITests/KetteKarteUITests.swift
- sha256:643204601dbb12dd00b7222bf8cd4f7acf5cbc6581c2c28db0401056b231f9f8  LeanHealthTimerUITests/KetteStufenplanUITests.swift
- sha256:fb64855a3246e575bc9360636f413da85349cb780d27ceff9a9f0d5c7cc8100b  LeanHealthTimerUITests/KetteUITestCase.swift
- sha256:761f75180a0cdc1bde48cb4f6fe49b90d18598de6b529ccadef6a0a25c73cd48  LeanHealthTimerUITests/KetteZielStufeUITests.swift
- sha256:f02f0bcee4544feb4e4338a1b64fa9828759982d30ab927fddc459dbea0ec35b  Meditationstimer iOS/CalendarView.swift
- sha256:9114a8a5612b1f5b2a83adf72bc64e2546e5a0bc35291d79419346dc0a415f03  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
- sha256:6e642d13a9264d5bb01f7486ad444d940f1953f534140efc1ab91a7977646d95  Meditationstimer iOS/Tracker/TrackerEditorSheet.swift
- sha256:9dc5d12fac60d7c610206e024afc1d1876485fe351d5408daf4174ee0fe35eba  Meditationstimer iOS/Tracker/TrackerRow.swift
- sha256:d918058d55f93521899add32cda6cb3e2ab3f40154a8c1af4857bd71fa57cd9e  Meditationstimer iOS/Views/DayDetailSheet.swift
- sha256:e88b8cad9aede828b64a5bd44f5f1f8a29c187c11b690137abc9086e20d5de84  Services/ChallengeProgress.swift
- sha256:5ff2505d410ff097f4514723db3c47765d5aa9322abb1ddaaffa243c1640c58c  Services/TrackerDayEntries.swift
- sha256:1de4e273c9163f2abbd9354598d7b2c130a77580e297d5d92e070261ae3b68e4  Services/TrackerModels.swift
- sha256:8176e9b7d8ed1cc1f8306cc928a5d3be57c7e47fd94cf9069de7b13e3039917b  Tests/release/test-233-umfang.sh
- sha256:996f31e3944475c02ae3a9283bab1e12758814aaf55e62c24926e1500f6ae976  server/src/forms.ts
- sha256:83aa5481223e8c250c10a0d76783590667dd0a110772f52492fd06178216f9e9  server/src/write-tools.ts
- sha256:6dd963aa91d33d1e9e371973d2593a565211b306acf2d617c0037dea0d7ac92a  server/test/antwortart-wechsel.test.ts
- sha256:e6f0316f6ed3babbd42d36da8d7cafdae5dde612d1adad01883d4b0c24a7c825  server/test/karte-s9.test.ts
- sha256:0e9d635dd4d3904f83db2f60312d961e9f93d3891cf4dd6fc4a7d3db998af693  server/test/kette-gewohnheiten.test.ts
- sha256:190272941c66e381a6b600be4b62a257ba8f0a1ba6b5f7f3b1b618d35a8355e8  server/test/kette.ts
- sha256:87a3978fba3318a996ca38dcd57c6f56b6fd5d24a38a7d4d82c26b297dd76d75  server/test/mcp-write.test.ts
- sha256:47ab2f4b449ce65477757a21bcdaf1e37f871753c6a32af8e8514ed6d313f626  server/test/vertrag.test.ts

## Prüfbasis

- base: c5148fb88fd7efa200bbd40d15e75fd76e258ac7
- blob:f7319589ac98de332e1e4bbe99cd59684e40e3f7  Contracts/deliveries/invalid/tracker-saboteur-scale.json
- blob:7447647ff44816593a49727428b48c7df30ff926  Contracts/validator/src/challenge.ts
- blob:2641406c1253fd13aef0529fc5dad08219c4a162  Contracts/validator/src/tracker.ts
- blob:55195998252e35e1af9a5af46b95334794a372c9  DOCS/artifacts/feat-233-wirkung-gewohnheiten/green-dienst.txt
- blob:9c9965952c086e43928540f5b1bb13c40a5969f4  DOCS/artifacts/feat-233-wirkung-gewohnheiten/green-umfang.txt
- blob:ebb9de1249340c766493361f144539b8784f0e69  DOCS/artifacts/feat-233-wirkung-gewohnheiten/validate-f010-ChallengeHeuteKarte-1745.txt
- blob:69690961c2f13d6e4a1251ce8f29c0648b427559  DOCS/artifacts/feat-233-wirkung-gewohnheiten/validate-f010-ChallengeHeuteKarte-abend-klasse.txt
- blob:bd3f79c42f5b13fbb99904bda48d20e9004ca49d  DOCS/artifacts/feat-233-wirkung-gewohnheiten/validate-f010-iter-frage.txt
- blob:b5e9e2bf452cc942e0641b72d033e487dc52b9b7  DOCS/artifacts/feat-233-wirkung-gewohnheiten/validate-f010-iter-impuls.txt
- blob:98c2f584b4d4557750a5e9f8f4cfdafcc3767cf8  DOCS/artifacts/feat-233-wirkung-gewohnheiten/validate-f010-last-impuls.txt
- blob:d293331a8ce5667725c6c326d174b9ef01263226  DOCS/artifacts/feat-233-wirkung-gewohnheiten/validate-f010-last2-impuls.txt
- blob:a0cc0987f0987363ca1173cf99037c1556215107  DOCS/artifacts/feat-233-wirkung-gewohnheiten/validate-f010-morgen-impuls.txt
- blob:cbfe9e01f9e246c70d8979528cbc926672e3e938  DOCS/artifacts/feat-233-wirkung-gewohnheiten/validate-f010-morgen-klasse.txt
- blob:9422e6d0ae9371f980a9b6e331b9cb8ce6c5a486  DOCS/vertrag/felder.json
- blob:ae2a19195c15e5d11a3e37a8da4fae7940f39946  DOCS/vertrag/lieferformat.md
- blob:3d3b61fc4693a44343ba263aea48109377ac9e22  LeanHealthTimerTests/ClaudeTrackerWirkungTests.swift
- blob:ad54e4a74c2716845528983ea8dc8ccc80cc6794  LeanHealthTimerUITests/ChainDelivery.swift
- blob:6adcc39a1db13328e853fcee29980ee58c18dffb  LeanHealthTimerUITests/ChallengeHeuteKarteUITests.swift
- blob:0625279f8902f3679ee6343deefa6429c6be016d  LeanHealthTimerUITests/KarteWocheUITests.swift
- blob:758ca414bf4fa926ebd04b191af08e587bd0f878  LeanHealthTimerUITests/KetteGeruestUITests.swift
- blob:1e15245b18d1afe0940e3c523819fe9302940710  LeanHealthTimerUITests/KetteKarteUITests.swift
- blob:8eb9a9c05fd226645b9903de7b2c33bd2fe32364  LeanHealthTimerUITests/KetteStufenplanUITests.swift
- blob:36942705d1d783c964941b687acab4c2a7cdf069  LeanHealthTimerUITests/KetteUITestCase.swift
- blob:030055b3a81bbca80c63382595efb41d916afee0  LeanHealthTimerUITests/KetteZielStufeUITests.swift
- blob:f95d597f863e826c71fd1440da7191b22cc96fed  Meditationstimer iOS/CalendarView.swift
- blob:d3d8c305f53ec742c268ec203766dd402399b5ac  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
- blob:b36c8fd0c834cf268d0113ac9f5dd389602e3ac1  Meditationstimer iOS/Tracker/TrackerEditorSheet.swift
- blob:20a8fc87691dc416fcc7d18db17250659f671e9f  Meditationstimer iOS/Tracker/TrackerRow.swift
- blob:17ef5c540a4b622637284d4ebd20e2c4bcdbf0c4  Meditationstimer iOS/Views/DayDetailSheet.swift
- blob:87876f6d57a5f416f631ffc912ac2ad79ef9530a  Services/ChallengeProgress.swift
- blob:ed06696e5ffbdb837273e49d188997d920dd56ff  Services/TrackerDayEntries.swift
- blob:399135553dbff611b5aabc85d52757d9b6294118  Services/TrackerModels.swift
- blob:933c8e3c50e8c9f82ee64d0e1f52b91d8b24b292  Tests/release/test-233-umfang.sh
- blob:4de40902500f8670f6aa01301ca7608cf6f89bcd  server/src/forms.ts
- blob:814eceefc3ee5afe932521fc45e73f65540d982f  server/src/write-tools.ts
- blob:5fda6aef1b6814ba27ef0b96b48287bbaf0359fb  server/test/antwortart-wechsel.test.ts
- blob:86d61c60cba9c8371db89bc0f2666733a9659b5d  server/test/karte-s9.test.ts
- blob:0df47ecb51d6289b2d1f05d000e462cc9d1d20bb  server/test/kette-gewohnheiten.test.ts
- blob:6501c7efa31fdca81519dfd74aa2155c0b562761  server/test/kette.ts
- blob:f471ce9e4afa1df153022ae2377a855383c7ce04  server/test/mcp-write.test.ts
- blob:3af8924745beefaa0e893b562c6fcf3f33f72c6b  server/test/vertrag.test.ts
- fp:2fefa0813a574a4da5a201ef8e1c32d0dbb50bb8bbd36076903f295fe41cca40  Contracts/deliveries/invalid/tracker-saboteur-scale.json
- fp:48db762acc05d9563b7be407a89dd4f9206b2f77b1588593bc28faa70d592b21  Contracts/validator/src/challenge.ts
- fp:afaee1bd62f79ebea4ed8a74092d32846ba315dd1c026c13422fb1ce91256699  Contracts/validator/src/tracker.ts
- fp:215250d2534ad50fa42b60c780210f8a51198119dcb7723e3c899dd963e3cee3  DOCS/artifacts/feat-233-wirkung-gewohnheiten/green-dienst.txt
- fp:bc493b55fc6d3f960ada2754fec6d4bdcf90e845dffd23b728386f7a85eab2a4  DOCS/artifacts/feat-233-wirkung-gewohnheiten/green-umfang.txt
- fp:46badb2403f69653d404193462d2db011026f438d1af6ba005e11e03eb9dafe0  DOCS/artifacts/feat-233-wirkung-gewohnheiten/validate-f010-ChallengeHeuteKarte-1745.txt
- fp:b08274a4e271e96fd96b824f1da45edc8f8b51b00d2e6724887d8b08fa9ec33b  DOCS/artifacts/feat-233-wirkung-gewohnheiten/validate-f010-ChallengeHeuteKarte-abend-klasse.txt
- fp:b45712c79d9404fdb70b0991d1d2c36a71ed4a13d53879adf3f92985b26400c1  DOCS/artifacts/feat-233-wirkung-gewohnheiten/validate-f010-iter-frage.txt
- fp:9e1d47d4315557d90518c6f1d80d893fd2855cb283446afb095ef3491e7ac823  DOCS/artifacts/feat-233-wirkung-gewohnheiten/validate-f010-iter-impuls.txt
- fp:fb03c4f96ba3e0107dd8ac1efc4d6df5cc348094f5e82288a84667340b7ef37a  DOCS/artifacts/feat-233-wirkung-gewohnheiten/validate-f010-last-impuls.txt
- fp:a9512db4db389abfb9c6c4702a31680598804cd545f1fefffe68cc0f41cee513  DOCS/artifacts/feat-233-wirkung-gewohnheiten/validate-f010-last2-impuls.txt
- fp:0700ca63264bb34fb5d69be6891a04d54c2eb04c9a26661fddf6b26f10d6b5cf  DOCS/artifacts/feat-233-wirkung-gewohnheiten/validate-f010-morgen-impuls.txt
- fp:8fd7c777e7613d693742ebd9f7bf8ee8a7e64fa95231818309adf12a9810a5c3  DOCS/artifacts/feat-233-wirkung-gewohnheiten/validate-f010-morgen-klasse.txt
- fp:9e8effa8a9cfbea3469e2b5e6e2ca94b891656d06915baaf8e4d29bbf8342779  DOCS/vertrag/felder.json
- fp:907bc3677d996e428fd78469a952bc754a0e9f870c9a31f91fc7484a14f61add  DOCS/vertrag/lieferformat.md
- fp:6ff952dc3fb369fd86728f35ebcd837f680dbebfd9d341f7dc07d514ed1ef46a  LeanHealthTimerTests/ClaudeTrackerWirkungTests.swift
- fp:0cf98243c6883ca06e8d9cd76f91aefaefa98c22d2b1cccfe959632b306d8f41  LeanHealthTimerUITests/ChainDelivery.swift
- fp:edc55c2ca218872f4013136cf938562d321c2a88494ff7ed5bdbacb61022d9f6  LeanHealthTimerUITests/ChallengeHeuteKarteUITests.swift
- fp:e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855  LeanHealthTimerUITests/KarteWocheUITests.swift
- fp:36b53e9e3fb272a0462ed9a753c2e0d5336dfecdb17766a2911497e8f6a801cf  LeanHealthTimerUITests/KetteGeruestUITests.swift
- fp:f9a5c9bcbde59f84505bab6cad4b379e3a9aaadca2d7b9bbef062947b7387874  LeanHealthTimerUITests/KetteKarteUITests.swift
- fp:f90467be4a2c6912295dc6e3d1cd39e88014e8572e133bc475e7df644a944b54  LeanHealthTimerUITests/KetteStufenplanUITests.swift
- fp:ea64165024c84947dbbe4e38210f56a8f5e93fbb0584fe7d9ef0e92b37e2c730  LeanHealthTimerUITests/KetteUITestCase.swift
- fp:4e82adce0e7fc77b61f4b3528271114254b9d1e1e7acb983c42efdb23741dacd  LeanHealthTimerUITests/KetteZielStufeUITests.swift
- fp:e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855  Meditationstimer iOS/CalendarView.swift
- fp:3936ab984228717cfaef28b7edc47ef26994252d143510c9e5f517625f2d2945  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
- fp:29236fd0b2a24e4f773720a80be15c46f3600f1dc9f26c9c7824dbffd817f852  Meditationstimer iOS/Tracker/TrackerEditorSheet.swift
- fp:5c3cf24ba016e5c7eba5ea6ffc2fd9a61a947c4f07b23d0c80829baf307c2f49  Meditationstimer iOS/Tracker/TrackerRow.swift
- fp:14f04f1066f49ef005a1a158cb844f0417d815958f6ded910b049582f03faac0  Meditationstimer iOS/Views/DayDetailSheet.swift
- fp:e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855  Services/ChallengeProgress.swift
- fp:e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855  Services/TrackerDayEntries.swift
- fp:e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855  Services/TrackerModels.swift
- fp:ed74bbd2b2d3e30243686816da5901443a7bf33f5e96a7980d2f7cb4253bc77b  Tests/release/test-233-umfang.sh
- fp:358a7dabdc15aca4e15a19047ec8f65e33620134d0735d10521a89281ac59a48  server/src/forms.ts
- fp:b4ee13f63b98f06c32cf873beb1685e85733f430d290dd6aac49c27cefcfab71  server/src/write-tools.ts
- fp:c69043b7586ca1bbf8be268f67ed90a4a2dcde4a54808e84ff88a52a495b4e52  server/test/antwortart-wechsel.test.ts
- fp:be83ee39ebf04d3c90cc737bc9c1bff931fbeb0caaf747c8ac801711bee66ffc  server/test/karte-s9.test.ts
- fp:ca9fc10975ad9298b3d17937e3f7cee64720648560c26d9369e457320228550f  server/test/kette-gewohnheiten.test.ts
- fp:9227a0204345021a3423548b4a906a3281da35cb3ac7b3efa2fcb944e89b32d6  server/test/kette.ts
- fp:a9112a07ac94f2d6008c71f1a3c86016a53df6c510d5adc2d386f70d46811b24  server/test/mcp-write.test.ts
- fp:e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855  server/test/vertrag.test.ts
