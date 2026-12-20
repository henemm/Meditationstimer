# #229 Gesamtabschluss (Runde 8): Wirkungsnachweis aller Angaben

**Stand:** Runde 8 am 2026-12-14 auf `04c2775c` (umgesetzt auf `main` `17963505`, darin #308 Startgong); Nachtrag am 2026-12-15 auf `feat/229-runde8-nachtrag` (`main` bis #316).
**Zweck:** Ein Dokument, das jede Anforderung von #229 (AC-1 bis AC-51, dazu AC-52 aus dem Kommentar), D1 bis D14 je Bereich, die Tabelle Angabe → Wirkungstest, alle übersprungenen Tests, den UI-Gesamtlauf und den Verbleib aller Prüfernotizen mit Beleg führt. Der gleiche Text ist der Abschlusskommentar an #229. Vollständigkeit prüft `Tests/release/test-229-8-abschluss.sh`.
**Von Claude lieferbar: ja.** Jede lieferbare Angabe der drei Bereiche (Meditation `breath_create`, Workout `program_create`/`exercise_define`, Gewohnheiten `tracker_create`/`challenge_create`) und der Erinnerung (`reminder_create`) hat einen Test, der ihre Wirkung in der App oder ihre Ablehnung mit Grund belegt.

**Kurzfazit:** 49 von 51 ACs sind erfüllt, AC-25 ist nicht belegt (kein Einzelnachweis D1–D14 für #243 auffindbar), AC-27 ist mit seinen Restpunkten an #248 bis #251 übergeben, keine AC ist verworfen. Runde 8 hat die Reste aus Runde 2 und 7 behoben (AC-7 bis AC-11 der Runden-Spec), die doppelte Speicherprüfung zusammengelegt und den ersten vollständigen UI-Lauf seit Runde 4 gefahren: 60 Klassen mit Testmethoden, davon 52 einzeln am Stand `7dbefc63` ohne Wiederholung gelaufen, 48 grün, 4 rot. Alle 4 roten Klassen waren Testschuld (veraltete Kennungen aus #234 und Runde 6/7, das Rückmeldeblatt aus #49, die Reihenfolge des Health-Blatts aus #249), kein Produktfehler; nach der Korrektur liefen alle vier ganzen Klassen ohne Wiederholung grün. Die Kettenprobe lief über alle 7 Klassen grün; `RueckwegGewohnheitenUITests` war im ersten Lauf in einem Test wacklig (XCTest-Fehler bei `isHittable` direkt nach dem Wischen) und nach Umstellung auf den dosierten Helfer 12/12 grün. Dienst- und Vertragstests sind auf `04c2775c` grün, die Unit-Suite im Nachtrag auf `9bf0bdf7` (1431 Tests); die Meditations-Klassen sind nach #311 einzeln nachgefahren (Abschnitt 5.1).

Kommentar-Links zeigen auf Kommentare an #229, sofern nicht anders genannt. Protokolle dieser Runde liegen in `DOCS/artifacts/feat-229-runde8-gesamtabschluss/` (jede Datei mit Stand in Zeile 1; `zwischen/` hält Rot-/Grün-Zwischenprotokolle mit geändertem Arbeitsbaum).

## 1. Anforderungen AC-1 bis AC-52

Stand: `erfüllt`, `Issue #N` (Verbleib in einem anderen Issue), `verworfen: <Grund>` oder `nicht belegt: <Grund>` (ein verlangter Einzelbeleg war nicht auffindbar; die Zeile zählt nicht als erfüllt, der vorhandene Teilbeleg steht dabei).

| AC | Stand | Beleg |
|---|---|---|
| AC-1 | erfüllt | Bestandsaufnahme je Schritt: [#233 Kommentar 7550615365](https://github.com/henemm/Meditationstimer/issues/233#issuecomment-7550615365) §5 (Gewohnheiten, 59 Zeilen), [#247 Kommentar 7563259198](https://github.com/henemm/Meditationstimer/issues/247#issuecomment-7563259198) §2.2 (Meditation) und §4.2 (Workout), [#238 Kommentar 7498921702](https://github.com/henemm/Meditationstimer/issues/238#issuecomment-7498921702) (Erinnerung); Endstand `DOCS/vertrag/wirkungstabelle.md` ([Kommentar 7665771522](https://github.com/henemm/Meditationstimer/issues/229#issuecomment-7665771522)), hier in Abschnitt 3 übernommen |
| AC-2 | erfüllt | Wirkung je Angabe mit zwei Lieferungen (D3): Wirkungstabelle; Runde 3 `ClaudeTrackerWirkungTests`, `KetteStufenWirkungUITests` ([Kommentar 7581218992](https://github.com/henemm/Meditationstimer/issues/229#issuecomment-7581218992)); Runde 7 AC-47 ([Kommentar 7665771522](https://github.com/henemm/Meditationstimer/issues/229#issuecomment-7665771522)), Gegenprüfung [Kommentar 7665815467](https://github.com/henemm/Meditationstimer/issues/229#issuecomment-7665815467) |
| AC-3 | erfüllt | Kette Paar `input`/`delivery` (D2): Gewohnheiten 19 Paare (#233), Meditation 14 (#235), Workout 6 (#234) plus Varianten (#247), Erinnerung 13 s10b-Paare (#238) und s10c; Runde 7 AC-48a `server/test/reminder-s10.test.ts` erzeugt die s10c-Paare ([Kommentar 7665771522](https://github.com/henemm/Meditationstimer/issues/229#issuecomment-7665771522)) |
| AC-4 | erfüllt | Echter Weg und Neustart (D4): `testHandyBeimEssenWegUeberstehtNeustart`, `testStufenplanUeberstehtNeustart`, `testZielStufeUeberstehtNeustart`, `testWochenstandUeberstehtNeustart` ([#233 Kommentar 7550615365](https://github.com/henemm/Meditationstimer/issues/233#issuecomment-7550615365) §1); `KetteMeditationNeustartUITests/testGespielteMeditationUeberstehtNeustart`; `testGespieltesTrainingUeberstehtNeustart`, `testProgrammMitEigenerUebungUeberstehtNeustart`; `testRealSessionOfZazenCancelsTodaysNotificationAndSurvivesRestart` (#238) |
| AC-5 | erfüllt | Ältere App (D5): Dienst-Tests `testFassung…WartetBeiAlterApp` (Gewohnheiten, [#233 Kommentar 7550615365](https://github.com/henemm/Meditationstimer/issues/233#issuecomment-7550615365) §1), `testAeltereAppJeAngabe_*` (Meditation, [#247 Kommentar 7563259198](https://github.com/henemm/Meditationstimer/issues/247#issuecomment-7563259198) §2.1), `testNurPartsHebtAufFassung2` (Workout, §4.1), „old app does not get new targets“ (Erinnerung, #238) |
| AC-6 | erfüllt | Ändern und Zurücknehmen (D8): [#233 Kommentar 7550615365](https://github.com/henemm/Meditationstimer/issues/233#issuecomment-7550615365) §1, [#247 Kommentar 7563259198](https://github.com/henemm/Meditationstimer/issues/247#issuecomment-7563259198) §2.1/§4.1 (`KetteMeditationAendernUITests`, `testAenderungWirktUndRuecknahmeEntfernt`), #238 `testItemUpdateChangesRealPendingRequest` |
| AC-7 | erfüllt | Nebenbefunde Schnitt 0 ([Kommentar 7480190016](https://github.com/henemm/Meditationstimer/issues/229#issuecomment-7480190016)): S0-4 `green-dienst-5x.txt`, S0-5 `green-oauth-20x.txt`, S0-6 `test_AC16_163` 20/20 grün (nicht nachstellbar), S0-7/S0-8 `ANSWER_TYPE_CHANGED`; Grund bei falscher Antwortart: Runde 3 `antwortart-wechsel.test.ts` ([Kommentar 7581218992](https://github.com/henemm/Meditationstimer/issues/229#issuecomment-7581218992)) |
| AC-8 | erfüllt | Runde 8, alle Suiten am Endstand (Abschnitt 6): Unit `test-run-output.txt` (1431 Tests, 1 übersprungen, 0 Fehler, Stand `9bf0bdf7`; vorher `unit-suite.txt` 1421 auf `04c2775c`), Dienst `dienst-tests.txt` (1633/1633), Vertrag `vertrag.txt` (8/8), `release-alle.txt` (13 Skripte, Stand `b247e845`; rot nur `test-241-probe.sh` → #241); Tabellen in Abschnitt 2 und 3 dieses Dokuments |
| AC-9 | erfüllt | Zeit-Texte der Live Activity: [#235 Kommentar 7495379597](https://github.com/henemm/Meditationstimer/issues/235#issuecomment-7495379597); `MeditationZeitTextTests` (gemeinsame reine Funktion, [#247 Kommentar 7563259198](https://github.com/henemm/Meditationstimer/issues/247#issuecomment-7563259198) §2.1) |
| AC-10 | erfüllt | Übergabe an ActivityKit: `LiveActivityHeldUITests/testActivityKitHaeltStartUndSchrittwechsel`, Sonde `liveactivity.held` ([#247 Kommentar 7563259198](https://github.com/henemm/Meditationstimer/issues/247#issuecomment-7563259198) §5; Grenze: Widget selbst nicht lesbar); erweitert in Runde 6 AC-40 ([Kommentar 7657924199](https://github.com/henemm/Meditationstimer/issues/229#issuecomment-7657924199)); Runde 8 `ui-LiveActivityHeldUITests.txt` 3/3 grün |
| AC-11 | erfüllt | Toter Rest `liveActivityEndDate` entfernt: [#235 Kommentar 7495379597](https://github.com/henemm/Meditationstimer/issues/235#issuecomment-7495379597) (frühere Prüfung `test-229-3-umfang.sh`, in Runde 8 mit AC-52 entfernt) |
| AC-12 | erfüllt | Vermerk „Satz auf dem Sperrbildschirm“ und „Stille bis Tippen“ ([#247 Kommentar 7563259198](https://github.com/henemm/Meditationstimer/issues/247#issuecomment-7563259198) §3), wörtlich in Abschnitt 8.2 |
| AC-13 | erfüllt | Menü der Wochenkarten im Dunkelmodus: [Kommentar 7480190016](https://github.com/henemm/Meditationstimer/issues/229#issuecomment-7480190016) (S0-10, Bilder `DOCS/artifacts/feat-229-wirkungsnachweis/ac13-*.png`) |
| AC-14 | erfüllt | Woche erfüllt auf echtem Weg: `KarteWocheUITests/testWocheErreichtNachDreiTagenAufEchtemWeg` 3/3 am Mittwoch 2026-12-09 ([Kommentar 7549203837](https://github.com/henemm/Meditationstimer/issues/229#issuecomment-7549203837)), `testZweiMalErreichtNachZweiTagenAufEchtemWeg`; Runde 7 feste Uhr 28/28 (`green3-karte-woche.txt`); Runde 8 `ui-KarteWocheUITests.txt` 28/28 |
| AC-15 | erfüllt | `KarteWocheUITests` ohne festen deutschen Text: S0-12, `green-ui-karte-en.txt` ([Kommentar 7480190016](https://github.com/henemm/Meditationstimer/issues/229#issuecomment-7480190016)) |
| AC-16 | erfüllt | Lieferung im offenen Reiter: S0-13 nicht nachstellbar, kein App-Code, `green-s0-13-3x-ohne-wiederholung.txt` ([Kommentar 7480190016](https://github.com/henemm/Meditationstimer/issues/229#issuecomment-7480190016)) |
| AC-17 | erfüllt | Sprache in allen UI-Tests des Umbaus: Runde 3 ([Kommentar 7581218992](https://github.com/henemm/Meditationstimer/issues/229#issuecomment-7581218992)), Runde 3b ([Kommentar 7596555800](https://github.com/henemm/Meditationstimer/issues/229#issuecomment-7596555800)), Runde 6 `ClaudeFelderUITests` ([Kommentar 7657924199](https://github.com/henemm/Meditationstimer/issues/229#issuecomment-7657924199)); `test-234-sprache.sh` grün in `release-alle.txt`. Namentliche Ausnahmen (Altbestand außerhalb des Umbaus): `AtemKreisUITests`, `AtemSectionsUITests`, `SessionFeedbackUITests`, `ClaudeEinstellungenUITests` und fünf Atem-Methoden → #253; `LeanHealthTimerUITests.swift` |
| AC-18 | erfüllt | Prüfernotizen Schnitt 0 und aller Teile/Runden mit Verbleib: Abschnitt 8 dieses Dokuments (Runde 8) |
| AC-19 | erfüllt | `server/test/vertrag.test.ts` ohne `skip`/`todo` (Runde 3 Kriterium 9, [Kommentar 7581218992](https://github.com/henemm/Meditationstimer/issues/229#issuecomment-7581218992)); Runde 8 geprüft durch `test-229-8-abschluss.sh` (Zeile AC-2) |
| AC-20 | erfüllt | Abschluss Meditation (D1–D14, Tabelle): [#247 Kommentar 7563259198](https://github.com/henemm/Meditationstimer/issues/247#issuecomment-7563259198) §2.1–2.3, Gegenprüfung [#247 Kommentar 7563914753](https://github.com/henemm/Meditationstimer/issues/247#issuecomment-7563914753); Abschnitt 2 |
| AC-21 | erfüllt | Vermerk zu AC-12 und Checkbox in `DOCS/specs/features/feature-229-3-wirkungsnachweis-meditation.md:229` ([#247 Kommentar 7563259198](https://github.com/henemm/Meditationstimer/issues/247#issuecomment-7563259198) §3); Abschnitt 8.2 |
| AC-22 | erfüllt | AC-10 belegt mit Variante A ([#247 Kommentar 7563259198](https://github.com/henemm/Meditationstimer/issues/247#issuecomment-7563259198) §5), Grenze F003 (Widget nicht lesbar) benannt; Runde 6 AC-40 erweitert um Meditation/Atem und Zeitwerte (Gegenprüfung [Kommentar 7659657326](https://github.com/henemm/Meditationstimer/issues/229#issuecomment-7659657326)) |
| AC-23 | erfüllt | Systemgrenze 64: Budget 60 ([#246 Kommentar 7558005555](https://github.com/henemm/Meditationstimer/issues/246#issuecomment-7558005555), Gegenprüfung [#246 Kommentar 7560668776](https://github.com/henemm/Meditationstimer/issues/246#issuecomment-7560668776)); `ReminderCapTests`, `testSixClaudePlusOwnDailyStayWithinSystemLimit`, `testSixClaudePlusTenOwnDailyStayWithinSystemLimit`; Runde 5 Gegenprobe 120 → ≤ 60 ([Kommentar 7649222139](https://github.com/henemm/Meditationstimer/issues/229#issuecomment-7649222139)) |
| AC-24 | erfüllt | Aussagen stimmen: #246 AC-2; `DOCS/vertrag/lieferformat.md:185`; Spec #243 nennt Budget 60 |
| AC-25 | nicht belegt: kein Einzelnachweis D1–D14 für #243 auffindbar | Teilbeleg: Abschluss Erinnerung (D1–D14, F001/F002): [#246 Kommentar 7558005555](https://github.com/henemm/Meditationstimer/issues/246#issuecomment-7558005555) (D1–D14 einzeln nur für #246, für #243 „dort belegt“), [#238 Kommentar 7498921702](https://github.com/henemm/Meditationstimer/issues/238#issuecomment-7498921702); Tech Lead nahm #246 AC-3 an ([#246 Kommentar 7560668776](https://github.com/henemm/Meditationstimer/issues/246#issuecomment-7560668776)); F001/F002 Abschnitt 8; Abschnitt 2. Gesucht: an #243 führt [Kommentar 7508234223](https://github.com/henemm/Meditationstimer/issues/243#issuecomment-7508234223) nur AC-1 bis AC-7, die Gegenprüfung [Kommentar 7508365471](https://github.com/henemm/Meditationstimer/issues/243#issuecomment-7508365471) nennt „D1 bis D14 nicht einzeln“; an #229, #238, #241, #246 kein weiterer Kommentar mit D1–D14 für #243 |
| AC-26 | erfüllt | Abschluss Workout (Tabelle, D1–D14): [#247 Kommentar 7563259198](https://github.com/henemm/Meditationstimer/issues/247#issuecomment-7563259198) §4.1/§4.2; Abschnitt 2 |
| AC-27 | Issue #248 | Sechs offene Punkte aus #234 ([#247 Kommentar 7563259198](https://github.com/henemm/Meditationstimer/issues/247#issuecomment-7563259198) §4.3): `testWorkoutStartsWithAuftakt` behoben (`WorkoutSoundUITests.swift`), `displayName` behoben (`DisplayNameZwischenspeicherTests`); offen: XCTSkip → #248, `dismissHealthSheetIfAny` → #249, `DeleteConfirmHelper` → #250, `HealthSheetHelper` → #251 |
| AC-28 | erfüllt | Sprache vollständig: [#247 Kommentar 7563259198](https://github.com/henemm/Meditationstimer/issues/247#issuecomment-7563259198) §6 (`test-234-sprache.sh` Exit 0, Ausnahmen mit #253) |
| AC-29 | erfüllt | Kein handgeschriebenes JSON: [#247 Kommentar 7563259198](https://github.com/henemm/Meditationstimer/issues/247#issuecomment-7563259198) §7 (#252, #253); Runde 6 AC-42 `test-229-6-paare.sh`; Runde 7 AC-48c, zehn namentliche Ausnahmen mit Grund ([Kommentar 7665771522](https://github.com/henemm/Meditationstimer/issues/229#issuecomment-7665771522)); `test-229-6-paare.sh` grün in `release-alle.txt` |
| AC-30 | erfüllt | Workout `why`, Reihenfolge, Programmname: `KetteWorkoutUITests.testReihenfolgeDerTeileWirktImInfoBlatt`, `testReihenfolgeDerSchritteWirktImInfoBlatt`, `testProgrammnameWirktAufDerKarte`, `testBegruendungWirktImInfoBlatt`; Runde 8 `ui-KetteWorkoutUITests.txt` 22/22 |
| AC-31 | erfüllt | Keine hörbare Technik: Runde 1 ([Kommentar 7560411344](https://github.com/henemm/Meditationstimer/issues/229#issuecomment-7560411344)), `TestProbeGateTests`, Durchlauf ohne Testmodus (`DOCS/artifacts/feat-229-technik-uhr/ac9/`) |
| AC-32 | erfüllt | `levels[].effect`, `joker.maxOnHand`, `levels[].name`: `testWirkungDerMittlerenStufeAendertDieSerie`, `testStufenwirkungAendertDieSerieNachDemAntippen`, `testJokerVorratBegrenztDasHeilen`, `testStufennameErscheintImTagesblatt`; `test-wirkungstabelle.sh` ([Kommentar 7581218992](https://github.com/henemm/Meditationstimer/issues/229#issuecomment-7581218992)) |
| AC-33 | erfüllt | Feste App-Uhr: Runde 2 ([Kommentar 7569842525](https://github.com/henemm/Meditationstimer/issues/229#issuecomment-7569842525)); Reste F001–F003 in Runde 8 behoben (Abschnitt 8.3) |
| AC-34 | erfüllt | Ursache des roten Laufs F010/F014 (Health-Blatt auf fabrikneuem Simulator): [Kommentar 7570455477](https://github.com/henemm/Meditationstimer/issues/229#issuecomment-7570455477), Runde 3 `ac34/rot-neuer-simulator.txt` → `gruen-neuer-simulator.txt` |
| AC-35 | erfüllt | Verbleib F006/F008/F013/F014 und Schnitt-0-F007/F008: Runde 3 Tabelle „Verbleib der Altbefunde“ ([Kommentar 7581218992](https://github.com/henemm/Meditationstimer/issues/229#issuecomment-7581218992)) |
| AC-36 | erfüllt | Vorrangregel Woche-1-Einmal-Anfrage, Abweichung vom Wortlaut #246 in der Spec vermerkt ([Kommentar 7649222139](https://github.com/henemm/Meditationstimer/issues/229#issuecomment-7649222139)); `testCapKeepsNearerFireDatesFirst`, `testCapTieRepeatingBeforeOneShotThenOriginalOrder` |
| AC-37 | erfüllt | `DOCS/specs/features/feature-243-s10c-erinnerung-dauerhaft.md:129` und `:144` nennen „höchstens 60 (Sicherheitsabstand zur Grenze 64)“; „Reserve“ steht nur noch in `:66` als entfallen. Geändert in `c0857529` (Runde 5, #290, [Kommentar 7649222139](https://github.com/henemm/Meditationstimer/issues/229#issuecomment-7649222139)) |
| AC-38 | erfüllt | Fake-Center zählt `add`-Aufrufe: Runde 5 ([Kommentar 7649222139](https://github.com/henemm/Meditationstimer/issues/229#issuecomment-7649222139)), `DOCS/artifacts/feat-229-runde5-kappung/` |
| AC-39 | erfüllt | Zwei schnelle Planläufe nie > 60: Runde 5, Planläufe serialisiert, Rot/Grün 120 → ≤ 60 ([Kommentar 7649222139](https://github.com/henemm/Meditationstimer/issues/229#issuecomment-7649222139)) |
| AC-40 | erfüllt | Live Activity Meditation/Atem mit Zeitwert: `LiveActivityHeldUITests.testMeditationHaeltEndeUndAbschnittsende`, `testAtemHaeltAbschnittsende` ([Kommentar 7657924199](https://github.com/henemm/Meditationstimer/issues/229#issuecomment-7657924199), Gegenprüfung [Kommentar 7659657326](https://github.com/henemm/Meditationstimer/issues/229#issuecomment-7659657326)); Runde 8 `ui-LiveActivityHeldUITests.txt` 3/3 |
| AC-41 | erfüllt | `why` Meditation: `KetteMeditationAnzeigeUITests/testBegruendungImInfoBlatt`, Zeile `breath.why` in Abschnitt 3; Runde 8 `ui-KetteMeditationAnzeigeUITests.txt` 6/6 |
| AC-42 | erfüllt | Paare statt Handtext: `test-229-6-paare.sh`, `green-ClaudeSpeichernUITests.txt` ([Kommentar 7657924199](https://github.com/henemm/Meditationstimer/issues/229#issuecomment-7657924199)); Abweichung F002 hingenommen (`zusatz-s1-…` statt `s1-kraft-zu-hause`); Runde 8 `ui-ClaudeSpeichernUITests.txt` 10/10 |
| AC-43 | erfüllt | `ClaudeFelderUITests` über Kennungen: `green-ClaudeFelderUITests.txt`, `green-en-ClaudeFelderUITests.txt` ([Kommentar 7657924199](https://github.com/henemm/Meditationstimer/issues/229#issuecomment-7657924199)); Runde 8 `ui-ClaudeFelderUITests.txt` 1/1 |
| AC-44 | erfüllt | Reste zwischen Tests: Runde 4 ([Kommentar 7641366654](https://github.com/henemm/Meditationstimer/issues/229#issuecomment-7641366654)), `ResteZwischenTestsUITests`, `ClaudeWiringTests`; Runde 8 `ui-ResteZwischenTestsUITests.txt` 2/2. die drei Review-Tests (`testKraftDreimalDieWocheZeigtNullVonDrei`, `testWochenzeileGegenTaeglich`, `testKarteLoeschenEntferntKarteAusHeute`) in drei Klassenläufen hintereinander grün: `DOCS/artifacts/feat-229-runde4-saubere-laeufe/ac3-KarteWocheUITests-1.txt` bis `-3.txt`, `ac3-KarteFrageSkalaUITests-1.txt` bis `-3.txt` (KarteWoche Lauf 2 mit 2 Fehlern in anderen Tests über Mitternacht) |
| AC-45 | erfüllt | Kein verdecktes Rot: Runde 4 `Tests/release/test-229-4-wacklig.sh`, `Scripts/lib/uitest-auswertung.sh` (Rückgabe 3 bei wacklig); Wackelfall aus Runde 7 in Abschnitt 8.4 vermerkt |
| AC-46 | erfüllt | Countdown-Test ohne 60 s: Runde 4 ([Kommentar 7641366654](https://github.com/henemm/Meditationstimer/issues/229#issuecomment-7641366654)), `WorkoutCountdownUITests` 5× grün; Runde 8 `ui-WorkoutCountdownUITests.txt` 1/1 |
| AC-47 | erfüllt | Abdeckung neu bewertet: Runde 7 ([Kommentar 7665771522](https://github.com/henemm/Meditationstimer/issues/229#issuecomment-7665771522)), 37 Zeilen, keine `offen`; Gegenprüfung [Kommentar 7665815467](https://github.com/henemm/Meditationstimer/issues/229#issuecomment-7665815467); `test-wirkungstabelle.sh` grün in `release-alle.txt` |
| AC-48 | erfüllt | Paare vollständig genutzt: Runde 7 AC-48a–c (zehn namentliche Ausnahmen); `ReminderLieferungUITests.testKraftFolgewocheStehtNachErledigtInDerDiagnose`; Runde 8 `ui-ReminderLieferungUITests.txt` 26/26 |
| AC-49 | erfüllt | Runde 8: Liste übersprungener Tests in Abschnitt 4 (24 Stellen in 4 Dateien, je Grund und Verbleib); `server/test/vertrag.test.ts` ohne `skip`/`todo` |
| AC-50 | erfüllt | Runde 8: UI-Gesamtlauf am Stand `7dbefc63` ohne Wiederholung, je Klasse Ergebnis und Protokoll in Abschnitt 5; `KetteGeruestUITests` 6/6 (einschließlich `testAllFilesLiestDenOrdnerUndNurPaareMitDelivery`); `ClaudeGewohnheitUITests` 11/11 und `ReminderLieferungUITests` 26/26; vier rote Klassen korrigiert und als ganze Klasse grün nachgelaufen; Kettenprobe alle Klassen grün (`kettenprobe.txt`, `kettenprobe-rueckweg-neulauf.txt`) |
| AC-51 | erfüllt | Poster-Speicher vor jedem Lauf: Runde 5 ([Kommentar 7649222139](https://github.com/henemm/Meditationstimer/issues/229#issuecomment-7649222139)), `Scripts/lib/poster-speicher.sh`, `test-229-5-poster.sh`; doppelte Prüfung `simulator_speicher` in Runde 8 entfernt (Abschnitt 8.3); `test-229-5-poster.sh` grün in `release-alle.txt` |
| AC-52 | erfüllt | Kommentar [Kommentar 7602731200](https://github.com/henemm/Meditationstimer/issues/229#issuecomment-7602731200): alle `Tests/release/*.sh` grün oder entfernt, Sammelaufruf `Tests/release/alle.sh` (`release-alle.txt`). Neun alte Umfangsskripte entfernt (`test-175`, `-177`, `-178`, `-213`, `-229-0`, `-229-3`, `-233`, `-238`, `-243-umfang.sh`), weil sie nur den Unterschied gegen `origin/main` verglichen und am Endstand nichts mehr prüfen konnten. Ausnahme: `test-241-probe.sh` bleibt rot, Verbleib #241 ([#241 Kommentar 7666285062](https://github.com/henemm/Meditationstimer/issues/241#issuecomment-7666285062)) |


> Hinweis zu Ständen: Die Protokolle nennen die Commits zur Laufzeit (`7dbefc63`, `46b3fb5d`, `04c2775c`). Der Zweig wurde danach zweimal auf den Hauptstand umgesetzt (#309, #308/#310/#312, #313); diese Hashes sind darum keine Vorfahren des Endstands mehr. Inhaltlich sind App-, Test-, Skript- und Server-Pfade zwischen `04c2775c` und dem Endstand gleich; geändert haben sich danach nur Dokumentation, Protokolle, das Abschluss-Prüfskript und `DOCS/vertrag/kettenprobe-tabelle.md`. Zeile 1 einiger Protokolle vermerkt, dass der Lauf-Arbeitsbaum von früheren Kettenprobe-Läufen überschriebene, versionierte Protokolle unter `DOCS/artifacts/s13-kettenprobe-230` enthielt (`kettenprobe.sh` schreibt dorthin); Code und Tests waren unverändert.

## 2. D1 bis D14 je Bereich

Bedeutung (Epic #160, „Definition of Done für jeden Schritt“, verbindlich seit 2026-12-06):
D1 Lieferprobe (erster roter Test = Lieferung mit nie dagewesenem Inhalt, grün ohne Zutun, dazu zwei weitere Beispiele ohne Codeänderung) · D2 Kette geschlossen (Paar `input`/`delivery`, Dienst-Test, UI speist genau dieses `delivery`) · D3 Wirkung je Angabe (zwei Lieferungen, die sich nur in der Angabe unterscheiden, zeigen den Unterschied; sonst Ablehnung mit Grund) · D4 Wirkung auf dem echten Weg (echte Sitzung oder echter Eintrag, Neustart, Tageswechsel; sonst Grenze nennen) · D5 Ältere App (bekommt die neue Angabe nicht) · D6 Ablehnung (Feldpfad und Ausweg, nichts gespeichert) · D7 Bestand (Altes verhält sich wie vorher) · D8 Ändern und Zurücknehmen (Löschen in der App, `item_update`, `item_withdraw`) · D9 Oberfläche (keine neue Anlege-Oberfläche, kein „von Claude“, DE/EN, Tests sprachunabhängig) · D10 Vertrag (`lieferformat.md` fortgeschrieben) · D11 Tests (alle Suiten grün mit `Executed N tests`, N ≥ 1) · D12 Durchlauf (als Nutzer im Simulator, Bilder im Issue) · D13 Nebenbefunde (Verbleib) · D14 Gegenprüfung durch den Tech Lead.

Quellen: Meditation [#247 Kommentar 7563259198](https://github.com/henemm/Meditationstimer/issues/247#issuecomment-7563259198) §2.1, Workout §4.1, Gewohnheiten [#233 Kommentar 7550615365](https://github.com/henemm/Meditationstimer/issues/233#issuecomment-7550615365) §4, Erinnerung [#238 Kommentar 7498921702](https://github.com/henemm/Meditationstimer/issues/238#issuecomment-7498921702) (S10b) und [#246 Kommentar 7558005555](https://github.com/henemm/Meditationstimer/issues/246#issuecomment-7558005555) (Kappung). Aktueller Beleg für D11 ist der Runde-8-Lauf (Abschnitt 5 und 6); die UI-Klassen je Bereich sind dort genannt.

| Bereich | D | Stand | Beleg |
|---|---|---|---|
| Meditation | D1 | erfüllt | `MeditationLieferungUITests/testLieferprobeZazen25StartetOhneZutun`, `AtemLieferungUITests/testLieferprobeWimHofLaeuftOhneZutun`, `MeditationSatzUITests/testLieferprobeKoerperreiseZeigtSatzUnterDemRing`, `MeditationSperrbildschirmUITests/testLieferprobeWimHofMeldetAbschnittUndHalten`; 10 `zusatz-*`-Paare ([#247 Kommentar 7563259198](https://github.com/henemm/Meditationstimer/issues/247#issuecomment-7563259198) §2.1) |
| Meditation | D2 | erfüllt | 14 Paare; `kette-meditation.test.ts/testKetteJedesPaarInputErzeugtDelivery`; UI speist über `ChainDelivery` |
| Meditation | D3 | erfüllt | Wirkungstabelle Meditation (Abschnitt 3), Dienst `testVariantenErgebenAndereLieferung` |
| Meditation | D4 | erfüllt | `KetteMeditationNeustartUITests`, `KetteMeditationKlangUITests`; Grenzen: Schlussgong nur als Funktion (`endGongPlays`), Widget nicht lesbar |
| Meditation | D5 | erfüllt | Dienst `testAeltereAppJeAngabe_*` |
| Meditation | D6 | erfüllt | `meditation-stille.test.ts/testStilleBisTippenWirdAmDienstAbgelehnt`, `Contracts/deliveries/invalid/breath-untiltap-in-silence.json` |
| Meditation | D7 | erfüllt | `valid/` und `invalid/` unverändert, `BreathSectionsTests`; Runde 8 Bestandsklassen `AtemKreisUITests` 6/6, `IntervalBellsUITests` 9/9, `IntroTextUITests` 9/9 |
| Meditation | D8 | erfüllt | `testUpdateRevision2JeSchritt`, `testWithdrawJeSchritt`, `KetteMeditationAendernUITests` (Runde 8: 3/3) |
| Meditation | D9 | erfüllt | Keine neue Oberfläche; Sprache bis auf die Ausnahmen in #253 ([#247 Kommentar 7563259198](https://github.com/henemm/Meditationstimer/issues/247#issuecomment-7563259198) §6) |
| Meditation | D10 | erfüllt | `lieferformat.md` mit 14 Paaren; Runde 8 `vertrag.txt` 8/8 |
| Meditation | D11 | erfüllt | Runde 8: Unit 1431/0 (Nachtrag), Dienst 1633/0; UI `AtemKreis`, `AtemLieferung`, `IntervalBells`, `IntroText`, `KetteMeditationAblauf` 10/10, `KetteMeditationAendern`, `KetteMeditationAnzeige`, `KetteMeditationKlang`, `KetteMeditationNeustart`, `LiveActivityHeld`, `LiveActivityStep`, `MeditationLieferung`, `MeditationSatz`, `MeditationSperrbildschirm` grün; `AtemSectionsUITests` und `BackgroundMeditationUITests` nach Korrektur 13/13 und 5/5; `KettenprobeMeditationUITests` 10/10; nach #308 `AtemSectionsUITests` 13/13 und `KetteMeditationKlangUITests` 9/9 am Endstand (Abschnitt 5); Nachtrag: alle Meditations-Klassen einzeln am Stand nach #311 (`ui-<Klasse>-endstand.txt`, Abschnitt 5.1), grün; `AtemLieferungUITests` und `KetteMeditationAnzeigeUITests` je 1 Testschuld, behoben, Neulauf der ganzen Klasse grün; `BackgroundMeditationUITests` 5/5 am Stand `3fdba7c3` (Abschnitt 5.1) |
| Meditation | D12 | erfüllt | Durchlauf Zazen 25 hell/dunkel ([#247 Kommentar 7563259198](https://github.com/henemm/Meditationstimer/issues/247#issuecomment-7563259198) §11) |
| Meditation | D13 | erfüllt | [#247 Kommentar 7563259198](https://github.com/henemm/Meditationstimer/issues/247#issuecomment-7563259198) §2.3; Abschnitt 8 |
| Meditation | D14 | erfüllt | Tech Lead [#235 Kommentar 7495379597](https://github.com/henemm/Meditationstimer/issues/235#issuecomment-7495379597) (→ #247), Gegenprüfung #247 [#247 Kommentar 7563914753](https://github.com/henemm/Meditationstimer/issues/247#issuecomment-7563914753) |
| Workout | D1 | erfüllt | `KetteWorkoutUITests/testKetteTabataErscheintUndStartet` (`red-server.txt`, `red-app.txt`); #247 `reihenfolge-teile` zuerst rot ([#247 Kommentar 7563259198](https://github.com/henemm/Meditationstimer/issues/247#issuecomment-7563259198) §4.1) |
| Workout | D2 | erfüllt | 6 Paare; `kette-workout.test.ts` (`testKette…InputErzeugtDelivery`) |
| Workout | D3 | erfüllt | Wirkungstabelle Workout (Abschnitt 3, [#247 Kommentar 7563259198](https://github.com/henemm/Meditationstimer/issues/247#issuecomment-7563259198) §4.2) |
| Workout | D4 | erfüllt | `testGespieltesTrainingUeberstehtNeustart`; Live Activity `LiveActivityHeldUITests` |
| Workout | D5 | erfüllt | Dienst `testNurPartsHebtAufFassung2` u. a. |
| Workout | D6 | erfüllt | `mcp-write.test.ts`, Gleichlauf mit `invalid/` |
| Workout | D7 | erfüllt | Workout-Bestandstests unverändert grün; Runde 8 `WorkoutHint`, `WorkoutPauseText`, `WorkoutReps`, `WorkoutSides`, `WorkoutSound`, `WorkoutTeile` grün |
| Workout | D8 | erfüllt | `testKetteUpdateTabataErzeugtDelivery`, `testAenderungWirktUndRuecknahmeEntfernt` |
| Workout | D9 | erfüllt | Keine neue Oberfläche; Ausnahmen #248 bis #251, #253 |
| Workout | D10 | erfüllt | `lieferformat.md`, `felder.json`; Runde 8 `vertrag.txt` 8/8 |
| Workout | D11 | erfüllt | Runde 8: Unit 1431/0 (Nachtrag), Dienst 1633/0; UI `KetteWorkoutUITests` 22/22, `ProgrammFreigabe`, `ClaudeUebungsauswahl`, `WorkoutCountdown`, `WorkoutHint`, `WorkoutPauseText`, `WorkoutReps`, `WorkoutSides`, `WorkoutSound`, `WorkoutTeile` grün; `SessionFeedbackUITests` nach Korrektur 4/4; `KettenprobeWorkoutUITests` 6/6 (Abschnitt 5) |
| Workout | D12 | erfüllt | Tabata hell/dunkel ([#247 Kommentar 7563259198](https://github.com/henemm/Meditationstimer/issues/247#issuecomment-7563259198) §11), Bilder aus #234 |
| Workout | D13 | erfüllt | [#247 Kommentar 7563259198](https://github.com/henemm/Meditationstimer/issues/247#issuecomment-7563259198) §4.3; Abschnitt 8 |
| Workout | D14 | erfüllt | Tech Lead [#234 Kommentar 7509399822](https://github.com/henemm/Meditationstimer/issues/234#issuecomment-7509399822) (→ #247), Gegenprüfung #247 [#247 Kommentar 7563914753](https://github.com/henemm/Meditationstimer/issues/247#issuecomment-7563914753) |
| Gewohnheiten | D1 | erfüllt | Paar `s7-dehnen-einfuehren` (`testStufe1Von3AusDerKette`), `zusatz-s8-tracker-claude` (`testZielStufeAufClaudeTrackerZeigtTrackerName`); 10 neue Paare ([#233 Kommentar 7550615365](https://github.com/henemm/Meditationstimer/issues/233#issuecomment-7550615365) §4) |
| Gewohnheiten | D2 | erfüllt | 19 Paare; `testKette…InputErzeugtDelivery`, `testKetteVariantenErzeugenDelivery…` |
| Gewohnheiten | D3 | erfüllt | Wirkungstabelle (Abschnitt 3; 59 Zeilen aus [#233 Kommentar 7550615365](https://github.com/henemm/Meditationstimer/issues/233#issuecomment-7550615365) §5, Runde 3 Stufen/Joker) |
| Gewohnheiten | D4 | erfüllt | Neustart-Tests je Schritt (AC-4); Tageswechsel auf fester Uhr (Runde 2/7), Gegenprobe ohne feste Uhr Abschnitt 7 |
| Gewohnheiten | D5 | erfüllt | `testFassung…WartetBeiAlterApp`, `testRhythm…NurAnAppsMitFassung2` |
| Gewohnheiten | D6 | erfüllt | 38 Ablehnungen; Prüfer „saboteur mit Skala wird abgelehnt“ |
| Gewohnheiten | D7 | erfüllt | Bestandsklassen grün; Runde 8 `ChallengeHeuteKarteUITests` 19/19, `KarteFrageSkalaUITests` 14/14 |
| Gewohnheiten | D8 | erfüllt | Je Schritt `item_update`/`item_withdraw` in Dienst und UI ([#233 Kommentar 7550615365](https://github.com/henemm/Meditationstimer/issues/233#issuecomment-7550615365) §4) |
| Gewohnheiten | D9 | erfüllt | Kennungen statt Text; Runde 1 VoiceOver-Prüfwerte (`TestProbeGateTests`) |
| Gewohnheiten | D10 | erfüllt | `lieferformat.md`; Runde 8 `vertrag.txt` 8/8 |
| Gewohnheiten | D11 | erfüllt | Runde 8: Unit 1431/0 (Nachtrag), Dienst 1633/0; UI `ChallengeBeenden`, `ChallengeHeuteKarte`, `ChallengeQuelle`, `ChallengeStufen`, `ClaudeGewohnheit` 11/11, `ClaudeFelder`, `DayDetailHabits`, `HabitStrip`, `KarteFrageSkala`, `KarteWoche` 28/28, `KetteKarte` 28/28, `KetteStufenplan`, `KetteStufenWirkung`, `KetteZielStufe` grün; `KettenprobeGewohnheitenUITests` 9/9; `RueckwegGewohnheitenUITests` erst 12/1 (wacklig), nach Korrektur 12/12 (Abschnitt 5); Nachtrag am Stand `3fdba7c3`: `KettenprobeGewohnheitenUITests` 9/9, `RueckwegGewohnheitenUITests` erst 4 von 12 rot (Festplatte voll), Neulauf 12/12 (Abschnitt 5.1) |
| Gewohnheiten | D12 | erfüllt | D12-Durchlauf 2026-12-09 (`d12/*.png`, [#233 Kommentar 7550615365](https://github.com/henemm/Meditationstimer/issues/233#issuecomment-7550615365)) |
| Gewohnheiten | D13 | erfüllt | [#233 Kommentar 7550615365](https://github.com/henemm/Meditationstimer/issues/233#issuecomment-7550615365) §6; Abschnitt 8 |
| Gewohnheiten | D14 | erfüllt | Tech Lead [#233 Kommentar 7552885267](https://github.com/henemm/Meditationstimer/issues/233#issuecomment-7552885267) (fünf Abweichungen → AC-31 bis AC-35, in Runden 1–3 erledigt) |
| Erinnerung | D1 | erfüllt | `s10b-zazen-25-2000`, UI `testDoneTodayKeepsSameWeekdayNextWeek` (#238); #246 `testSixClaudePlusOwnDailyStayWithinSystemLimit` zuerst rot (70 Anfragen) |
| Erinnerung | D2 | erfüllt | 13 Paare, `reminder-s10.test.ts`; Runde 7 s10c-Paare aus `input` erzeugt ([Kommentar 7665771522](https://github.com/henemm/Meditationstimer/issues/229#issuecomment-7665771522)) |
| Erinnerung | D3 | erfüllt | Tabelle in [#238 Kommentar 7498921702](https://github.com/henemm/Meditationstimer/issues/238#issuecomment-7498921702) (Uhrzeit, Wochentage, Text, Ziele, Erledigt), Abschnitt 3; #246 ohne neue Angabe |
| Erinnerung | D4 | erfüllt | Echte Sitzung und Neustart (#238); Grenze: iOS-Verhalten am Gerät → #241 |
| Erinnerung | D5 | erfüllt | „old app does not get new targets“; #246 ohne neue Angabe |
| Erinnerung | D6 | erfüllt | „rejects target without stock…“, `ReminderItemIdTests`; #246 ohne neue Werte |
| Erinnerung | D7 | erfüllt | `testLegacyTargetsStillDecode`; Runde 8 `ReminderTapUITests` 9/9, `ReminderListUITests` 5/5 |
| Erinnerung | D8 | erfüllt | `testItemUpdateChangesRealPendingRequest`, `testDeletingZazenInAppRemovesPlannedRequestWithoutRestart`; #246 `testLadderFollowsUpdateWithdrawAndDelete` |
| Erinnerung | D9 | erfüllt | Nur Kennungen `reminder.row.*`; Sprache Runde 3, Kennungen Runde 6 (F001) |
| Erinnerung | D10 | erfüllt | `lieferformat.md` „Folgewoche“; #246 Budget und K-Formel; Runde 8 `vertrag.txt` 8/8 |
| Erinnerung | D11 | erfüllt | Runde 8: Unit 1431/0 (Nachtrag), Dienst 1633/0; UI `ReminderLieferungUITests` 26/26, `ReminderList` 5/5, `ReminderTap` 9/9, `KarteLoeschenErinnerung` 1/1 grün; `KettenprobeErinnerungenUITests` 5/5 (Abschnitt 5) |
| Erinnerung | D12 | erfüllt | Bilder hell/dunkel ([#238 Kommentar 7498921702](https://github.com/henemm/Meditationstimer/issues/238#issuecomment-7498921702)), zehn eigene Erinnerungen ([#246 Kommentar 7558005555](https://github.com/henemm/Meditationstimer/issues/246#issuecomment-7558005555)) |
| Erinnerung | D13 | erfüllt | #238 „Prüfgrenzen und Verbleib“, #246 „Verbleib“; Abschnitt 8 |
| Erinnerung | D14 | erfüllt | Tech Lead [#238 Kommentar 7499785656](https://github.com/henemm/Meditationstimer/issues/238#issuecomment-7499785656) (→ #243), [#243 Kommentar 7508365471](https://github.com/henemm/Meditationstimer/issues/243#issuecomment-7508365471) (→ #246), [#246 Kommentar 7560668776](https://github.com/henemm/Meditationstimer/issues/246#issuecomment-7560668776) (→ AC-36 bis AC-39, Runde 5); die Abweichungen daraus sind erledigt. D14 meint die Gegenprüfung selbst; dass für #243 kein Einzelnachweis D1–D14 vorliegt, ist unter AC-25 als nicht belegt geführt |

Übergreifende Klassen ohne festen Bereich (Runde 8): `KetteGeruestUITests` 6/6, `ClaudeEinstellungenUITests` 6/6, `ClaudeKennzeichenUITests` 6/6, `ClaudeSpeichernUITests` 10/10, `LoeschenRueckfrageUITests` 9/9, `ResteZwischenTestsUITests` 2/2 grün; `LeanHealthTimerUITests` nach Korrektur 77 Tests, 19 übersprungen, 0 Fehler; `KettenprobeLesen` 2/2, `KettenprobeLoeschen` 3/3, `KettenprobePaare` 5/5.

## 3. Angabe → Wirkungstest

Übernommen aus `DOCS/vertrag/wirkungstabelle.md` (Stand dieses Dokuments; Prüfung `Tests/release/test-wirkungstabelle.sh`, grün in `release-alle.txt`).

#### Meditation (`breath_create`)

| Angabe | Wirkung | Test | Stand |
|---|---|---|---|
| `breath.name` | Titel der Zeile in der Liste | `testNameAendernZeigtNeuenTitel` | belegt |
| `breath.symbol` | Symbol der Zeile | `testSymbolErscheintInDerZeile` | belegt |
| `breath.description` | Text im Info-Blatt | `testBeschreibungImInfoBlatt` | belegt |
| `breath.why` | Begründung im Info-Blatt (Basis und Variante `why` aus `zusatz-s4-stille-kurz`) | `testBegruendungImInfoBlatt`, `testBreathRowHasNoBadgeAndInfoShowsWhy` | belegt |
| `breath.inhaleSeconds` | Dauer der Atemphase und Gesamtdauer (flache Form) | `testFlacheZeitenAendernFlowSpec`, `testFlacheZeitenAendernPhasenzeit` | belegt |
| `breath.holdInSeconds` | Dauer der Atemphase und Gesamtdauer (flache Form) | `testFlacheEinzelzeitenWirkenEinzeln` | belegt |
| `breath.exhaleSeconds` | Dauer der Atemphase und Gesamtdauer (flache Form) | `testFlacheEinzelzeitenWirkenEinzeln` | belegt |
| `breath.holdOutSeconds` | Dauer der Atemphase und Gesamtdauer (flache Form) | `testFlacheEinzelzeitenWirkenEinzeln` | belegt |
| `breath.rounds` | Zahl der Runden, flach und als Folge | `testFlacheRoundsEndeNachEinerRunde`, `testFolgeRoundsAendertSchrittzahl` | belegt |
| `breath.display` | Kreis statt Ringe | `testDisplayKreisGegenRinge` | belegt |
| `breath.endGong` | Schlussgong am Ende oder keiner (Prüfwert `gong=` am Sitzungsende) | `testSchlussgongImKlangprotokoll` | belegt |
| `breath.sections` | Abschnitte als Folge statt der flachen Form | `testFolgeRoundsEineRundeEndetNachDerFolge` | belegt |
| `breath.sections[].type` | Stille oder Atem; `breath` gleicht der fehlenden Angabe | `testJedePaarLieferungWirdAngenommen`, `testTypeBreathAusdruecklichGleichOhneType` | belegt |
| `breath.sections[].title` | Name der Abschnittszeile | `testTitelErscheintInDerAbschnittszeile` | belegt |
| `breath.sections[].text` | Satz unter dem Ring | `testTextInStilleErscheintUnterDemRing`, `testTextImAtemAbschnitt` | belegt |
| `breath.sections[].seconds` | Dauer der Stille | `testStilleSecondsAendernGesamtdauer`, `testStilleSekundenKurzerAblauf` | belegt |
| `breath.sections[].inhaleSeconds` | Dauer der Atemphase im Abschnitt | `testAbschnittsAtemzeitenWirkenEinzeln` | belegt |
| `breath.sections[].exhaleSeconds` | Dauer der Atemphase im Abschnitt | `testAbschnittsAtemzeitenWirkenEinzeln` | belegt |
| `breath.sections[].holdInSeconds` | Halten nach dem Einatmen im Abschnitt | `testAbschnittsHaltenWirktEinzeln` | belegt |
| `breath.sections[].rounds` | Atemzüge des Abschnitts | `testAbschnittsRoundsVerkuerztDenAbschnitt` | belegt |
| `breath.sections[].untilTap` | Halten bis zum Tippen, ohne feste Dauer | `testHaltenBisTippenGegenFestesHalten`, `testUntilTapFlowStepHatKeineDauer` | belegt |
| `breath.sections[].bell` | Glocken im Abschnitt; leer wirkt wie fehlend | `testGlockeAmAbschnittsanfang` | belegt |
| `breath.sections[].bell.atStart` | Glocke am Anfang oder keine | `testGlockeAmAbschnittsanfang`, `testAtStartFalseOhneAnfangsglocke`, `KetteMeditationKlangUITests/testStartgongErsteGlockeUndFolgerunden` | belegt |
| `breath.sections[].bell.everyMinutes` | Zahl und Lage der Zwischenglocken | `testGlockenmarkenFolgenEveryMinutes`, `testEveryMinutesBellOffsets` | belegt |
| `breath.sections[].bell.soft` | leise statt normale Glocke | `testLeiseGlockeImKlangprotokoll`, `testKlangEntscheidungSoft`, `KetteMeditationKlangUITests/testStartgongErsteGlockeUndFolgerunden` | belegt |

#### Workout: Programm (`program_create`)

| Angabe | Wirkung | Test | Stand |
|---|---|---|---|
| `program.name` | Name auf der Karte | `testProgrammnameWirktAufDerKarte` | belegt |
| `program.symbol` | Symbol auf der Karte | `testSymbolWirktAufDerKarte` | belegt |
| `program.description` | Text im Info-Blatt | `testBeschreibungWirktImInfoBlatt` | belegt |
| `program.why` | Begründung im Info-Blatt | `testBegruendungWirktImInfoBlatt` | belegt |
| `program.rounds` | Zahl der Runden | `testRundenWirken` | belegt |
| `program.steps` | Schritte des Programms | `testUebungsnameWirktImTraining` | belegt |
| `program.steps[].exerciseId` | Übung im Training | `testUebungsnameWirktImTraining` | belegt |
| `program.steps[].workSeconds` | Arbeitszeit des Schritts | `testArbeitszeitWirkt` | belegt |
| `program.steps[].restSeconds` | Pause nach dem Schritt | `testPauseWirkt` | belegt |
| `program.steps[].reps` | Wiederholungen mit Ende auf „Fertig“, je Seite (`zusatz-s1-seitenwechsel.json`, #341) | `testSeitenloseUebungenLaufenMitZweiSeiten`, `testSeitenwechselLieferprobeMitKlang` | belegt |
| `program.steps[].hint` | Hinweis im Training | `testHinweisWirktImTraining` | belegt |
| `program.steps[].bothSides` | Seitenwechsel im Training | `testSeitenwechselWirktImTraining`, `testSeitenAusGleichtOhneAngabe` | belegt |
| `program.parts` | Reihenfolge der Teile | `testReihenfolgeDerTeileWirktImInfoBlatt` | belegt |
| `program.parts[].name` | Name des Teils in der Rundenzeile | `testTeilNameUndRundenWirkenInDerRundenzeile` | belegt |
| `program.parts[].rounds` | Runden des Teils in der Rundenzeile | `testTeilNameUndRundenWirkenInDerRundenzeile`, `testTeilRundenRollenAus` | belegt |
| `program.parts[].steps` | Reihenfolge der Schritte im Teil | `testReihenfolgeDerSchritteWirktImInfoBlatt` | belegt |
| `program.parts[].steps[].exerciseId` | Übung im Training | `testTeilUebungKommtAusDemKatalog` | belegt |
| `program.parts[].steps[].reps` | Wiederholungen mit Ende auf „Fertig“ | `testWiederholungenWirkenImTraining` | belegt |
| `program.parts[].steps[].workSeconds` | Arbeitszeit des Schritts im Teil | `testTeilArbeitszeitWirkt` | belegt |
| `program.parts[].steps[].restSeconds` | Pause nach dem Schritt im Teil | `testTeilPauseWirkt` | belegt |
| `program.parts[].steps[].hint` | Hinweis im Training | `testHuefteOeffnenLaeuftBisZumEndeMitHinweis` | belegt |
| `program.parts[].steps[].bothSides` | Seitenwechsel im Training | `testTeilSeitenwechselWirkt` | belegt |

#### Workout: eigene Übung (`exercise_define`)

| Angabe | Wirkung | Test | Stand |
|---|---|---|---|
| `exercise.name` | Name im laufenden Training | `testEigeneUebungLaeuftImProgramm` | belegt |
| `exercise.nameEn` | Name bei englischer App-Sprache | `testNameEnWirktBeiEnglischerSprache` | belegt |
| `exercise.category` | Kategorie im Übungs-Blatt | `testKategorieWirktImUebungsBlatt` | belegt |
| `exercise.effect` | Wirkung im Übungs-Blatt | `testWirkungWirktImUebungsBlatt` | belegt |
| `exercise.instructions` | Anleitung im Übungs-Blatt | `testAnleitungWirktImUebungsBlatt` | belegt |
| `exercise.notes` | Notizen im Übungs-Blatt | `testNotizenWirkenImUebungsBlatt` | belegt |
| `exercise.why` | Pflichtangabe der Lieferung, ohne Anzeige an der Übung | `testUebungOhneWhyWirdAbgelehnt` | Vermerk: Pflichtangabe der Lieferung ohne Anzeige an der Übung; belegt ist die Ablehnung ohne `why` |

#### Gewohnheiten: Stufenplan (`challenge_create`)

| Angabe | Wirkung | Test | Stand |
|---|---|---|---|
| `challenge.title` | Titel der Karte | `testVarianteTitelAendertDieKarte` | belegt |
| `challenge.symbol` | Symbol der Karte | `testVarianteSymbolAendertDieAnzeige` | belegt |
| `challenge.description` | Text vor dem Starttag | `testVarianteBeschreibungAendertDenText`, `testBeschreibungErscheintVorDemStarttag` | belegt |
| `challenge.startDate` | Starttag der Karte | `testBeschreibungVerschwindetAmStarttag`, `testStufe2NachDreiTagen` | belegt |
| `challenge.why` | Pflichtangabe der Lieferung, ohne Anzeige; leer oder zu lang wird abgelehnt | `testWhyLeerWirdAbgelehnt`, `testWhyUeberDreihundertZeichenWirdAbgelehnt` | belegt |
| `challenge.stages` | Zahl der Stufen | `testVarianteStufenzahlZwei`, `testVarianteStufenSechsZeigtSechsStufen` | belegt |
| `challenge.stages[].days` | Länge der Stufe („Tag x von y“) | `testStufe1Von3AusDerKette`, `testStufe2NachDreiTagen` | belegt |
| `challenge.stages[].content` | Inhalt je Tag | `testGemischteStufenZeigenJeTagDieRichtigeZeile` | belegt |
| `challenge.stages[].content.type` | Impulse oder Ziel | `testGemischteStufenZeigenJeTagDieRichtigeZeile` | belegt |
| `challenge.stages[].content.impulses` | Impuls je Tag | `testStufe1Von3AusDerKette` | belegt |
| `challenge.stages[].content.impulses[].text` | Text des Tages | `testVarianteImpulsTextAendertDieAnzeige` | belegt |
| `challenge.stages[].content.impulses[].moment` | Tag oder Abend | `testVarianteMomentEveningAnS3` | belegt |
| `challenge.stages[].content.impulses[].question` | Nachfrage als Überschrift im Blatt | `testVarianteNachfrageZeigtUeberschriftImBlatt` | belegt |
| `challenge.stages[].content.impulses[].kind` | Impuls oder Frage des Tages | `testVarianteKindImpulseZeigtImpulsText` | belegt |
| `challenge.stages[].content.goal` | Karte füllt sich aus der Quelle | `testSitzungFuelltTagDerZielStufe` | belegt |
| `challenge.stages[].content.goal.type` | Art der Quelle | `testNoalcQuelleMeditationFuelltNichtAusNoalc` | belegt |
| `challenge.stages[].content.goal.minutes` | Mindestdauer der Sitzung | `testBewegungAmTagVarianteMinutesAndereFuelltNichtBei20Minuten` | belegt |
| `challenge.stages[].content.goal.trackerId` | Gewohnheit als Quelle | `testZielStufeAufClaudeTrackerZeigtTrackerName` | belegt |

#### Gewohnheiten: Gewohnheit (`tracker_create`)

| Angabe | Wirkung | Test | Stand |
|---|---|---|---|
| `tracker.name` | Name in Liste und Tagesblatt | `testVarianteNameAendertDenZeilennamenImTagesblatt` | belegt |
| `tracker.symbol` | Symbol der Karte | `testVarianteSymbolSchlafCheckAendertDieKarte` | belegt |
| `tracker.type` | gute oder schlechte Gewohnheit | `testTypWirdAusDerLieferungUebernommen` | belegt |
| `tracker.text` | Frage der Karte | `testVarianteFrageTextAendertDieKarte` | belegt |
| `tracker.why` | Pflichtangabe der Lieferung, ohne Anzeige; leer oder zu lang wird abgelehnt | `testWhyLeerWirdAbgelehnt`, `testWhyUeberDreihundertZeichenWirdAbgelehnt` | belegt |
| `tracker.mode` | Art der Gewohnheit ohne Antwort; je Art Statusanzeige | `testModusBestimmtDieStatusanzeigeDerZeile` | belegt |
| `tracker.dailyGoal` | Tagesziel des Zählers | `testVarianteDailyGoalAendertZaehlerStand` | belegt |
| `tracker.levels` | Zahl der Stufen | `testBestandStufenZahlZeigtAnzahl` | belegt |
| `tracker.levels[].name` | Name der Stufe im Tagesblatt | `testStufennameErscheintImTagesblatt` | belegt |
| `tracker.levels[].icon` | Zeichen auf dem Stufenknopf der Zeile | `testStufenIconAendertDenKnopfDerZeile` | belegt |
| `tracker.levels[].effect` | Wirkung der Stufe auf die Serie: Erfolg 10, braucht Gnade 8, bricht 0 | `testWirkungDerMittlerenStufeAendertDieSerie`, `testStufenwirkungAendertDieSerieNachDemAntippen` | belegt |
| `tracker.joker` | heilt einen Gnade-Tag in der Serie | `testJokerAendertStreakBeiGleichenEintraegen` | belegt |
| `tracker.joker.earnEveryDays` | je so viele Tage Serie ein Joker; 0 und 31 werden abgelehnt | `testJokerEarnEveryDaysAendertDenStreakBeiGleichenEintraegen`, `testJokerEarnEveryDaysAusPaarBestandStufenNullUndEinunddreissigWerdenAbgelehnt` | belegt |
| `tracker.joker.maxOnHand` | Vorrat begrenzt das Heilen: 3 ergibt Serie 16, 1 ergibt 0 | `testJokerVorratBegrenztDasHeilen` | belegt |
| `tracker.dayStartHour` | Tagesgrenze des Eintrags | `testDayStartHourVerschiebtDenTag` | belegt |
| `tracker.answer` | Karte mit Antwort statt Zeile | `testSchlafCheckZeigtNotizfeld` | belegt |
| `tracker.answer.type` | Skala, Notiz oder aus der Quelle | `testVarianteArtNotizZeigtKeineSkala`, `testKraftDreimalDieWocheZeigtNullVonDrei` | belegt |
| `tracker.answer.note` | freiwilliges Notizfeld an der Skala | `testNoteBestimmtDasNotizfeldBeiGleicherSkala` | belegt |
| `tracker.answer.min` | nur 1 erlaubt, sonst Ablehnung | `testAnswerMinAusPaarSchlafCheckNullUndZweiWerdenAbgelehnt` | belegt |
| `tracker.answer.max` | nur 5 erlaubt, sonst Ablehnung | `testAnswerMaxAusPaarSchlafCheckSiebenUndVierWerdenAbgelehnt` | belegt |
| `tracker.answer.goal` | Karte füllt sich aus der Quelle | `testQuelleWorkoutGegenMeditation` | belegt |
| `tracker.answer.goal.type` | Art der Quelle | `testQuelleWorkoutGegenMeditation` | belegt |
| `tracker.answer.goal.minutes` | Mindestdauer der Sitzung | `testMinutenFuenfzehnGegenZwanzig` | belegt |
| `tracker.answer.goal.trackerId` | Gewohnheit als Quelle | `testQuelleTrackerAndererTrackerZaehltNoAlcNicht` | belegt |
| `tracker.fulfilled` | Regel, wann ein Tag zählt | `testErfuelltRegelBeiEintragDrei` | belegt |
| `tracker.fulfilled.rule` | jeder Eintrag, mindestens oder höchstens | `testErfuelltRegelBeiEintragDrei`, `testErfuelltRegelBeiEintragZwei` | belegt |
| `tracker.fulfilled.value` | Grenzwert der Regel | `testAtLeastAtMostBoundary` | belegt |
| `tracker.rhythm` | Wochenzeile statt täglich | `testWochenzeileGegenTaeglich` | belegt |
| `tracker.rhythm.unit` | nur Woche, sonst Ablehnung | `testWochenzeileGegenTaeglich`, `testRhythmUnitDayWirdAbgelehnt` | belegt |
| `tracker.rhythm.times` | Soll je Woche | `testZweiGegenDreiMalZeigtVonZweiGegenVonDrei` | belegt |

#### Gewohnheiten: Rückweg (#267)

| Art | Paar | Im Rückblick |
|---|---|---|
| Skala | `scale.json` | Wert, Notiz, Wochenstand |
| Notiz | `note.json` | Notiz |
| füllt sich selbst | `auto.json` | Tage mit erreichtem Ziel |
| Zähler | `counter.json` | Tagessumme |
| Ja/Nein | `yesNo.json` | Tag erfüllt |
| Stufen | `levels.json` | Name der Stufe |
| Wahrnehmen | `awareness.json` | Zahl der Einträge |
| Vermeiden | `avoidance.json` | Zahl der Einträge, 0 = gelungen |
| Impuls | `impulse.json` | Status, Notiz mit Impuls |
| Frage | `question.json` | Status, Notiz mit Frage |
| Ziel-Stufe | `goal.json` | Summe erreichter Tage |

#### Erinnerung (`reminder_create`)

| Angabe | Wirkung | Test | Stand |
|---|---|---|---|
| `reminder.title` | Titel der Mitteilung | `testTitelWirktAufDieMitteilung` | belegt |
| `reminder.message` | Text der Mitteilung | `testTextDifferenceChangesRequestBody`, `testTextDifferenceShowsInDiagnosis` | belegt |
| `reminder.time` | geplante Uhrzeit | `testTimeDifferenceChangesPlannedTrigger`, `testTimeDifferenceShowsInDiagnosis` | belegt |
| `reminder.weekdays` | geplante Wochentage | `testWeekdaysDifferenceChangesPlannedRequests`, `testWeekdaysDifferenceShowsInDiagnosis` | belegt |
| `reminder.lookbackHours` | Rückblick, in dem eine erledigte Einheit die Mitteilung aufhebt | `testRueckblickFensterEntscheidetUeberErledigt` | belegt |
| `reminder.target` | Ziel beim Antippen und für „erledigt“; Variante `ziel-ohne` zeigt auf NoAlc (ohne `target` lehnt der Dienst ab) | `testZielOhneIstNoAlcUndOhneInhalt` | belegt |
| `reminder.target.type` | Bereich des Ziels | `testTapTargetBreathOpensThatBreath`, `testTapTargetWorkoutOpensThatProgram` | belegt |
| `reminder.target.itemId` | genau dieser Inhalt | `testTapTargetMeditationOpensThatMeditation`, `testTapTargetCardOpensThatCard` | belegt |
| `reminder.why` | Pflichtangabe der Lieferung, ohne Anzeige | `testReminderOhneWhyWirdAbgelehnt` | Vermerk: Pflichtangabe der Lieferung ohne Anzeige in Mitteilung oder Liste; belegt ist die Ablehnung ohne `why` |
| `reminder.withdraw` | Rücknahme (`item_withdraw`): die Erinnerung geht, ihr Inhalt bleibt, nichts mehr geplant | `testRuecknahmeNimmtDieErinnerungZurueck` | belegt |

#### Gemeinsame Angaben

| Angabe | Wirkung | Test | Stand |
|---|---|---|---|
| `alle.reminder` | Erinnerung neben ihrem Inhalt in einer Lieferung | `testDiagShowsPlannedZazenRequest` | belegt |
| `alle.breathId` | Altes Erinnerungsziel Atemübung (Fassung 1) | `testAtemuebungsZielKaltstart` | belegt |
| `alle.programId` | Altes Erinnerungsziel Programm (Fassung 1) | `testProgrammZielWarmstart` | belegt |
| `alle.package` | gemeinsam geliefert, gemeinsam zurückgenommen | `testPackageNimmtTrackerUndChallengeZusammenZurueck`, `testPaketRuecknahmeNimmtKarteUndTrackerZurueck` | belegt |

## 4. Übersprungene Tests (XCTSkip)

Zahl = Codezeilen mit `XCTSkip` in der Datei am Stand `46b3fb5d`. Die im Issue (AC-49) genannten Stellen `DayDetailHabitsUITests.swift:145`, `ClaudeChallengeAnnahmeTests.swift:832` und `KarteWocheAnnahmeTests.swift:61` gibt es nicht mehr; `server/test/vertrag.test.ts` enthält kein `skip`/`todo`.

| Liste | Datei | Stellen | Grund | Verbleib |
|---|---|---|---|---|
| XCTSkip | `LeanHealthTimerTests/TrackerSchemaMigrationTests.swift` | 1 | bedingt: `TRACKER_FIXTURE_GENERATE` nicht gesetzt; `testGeneratorSchreibtFixture` erzeugt die Fixture nur auf Anforderung | bleibt bedingt, weil der Generator nur mit Zielordner laufen soll (in jedem Unit-Lauf „1 übersprungen“) |
| XCTSkip | `LeanHealthTimerUITests/BackgroundMeditationUITests.swift` | 1 | bedingt: „Atemübung konnte nicht gestartet werden“ in `test_breathingExercise_backgroundForeground_sessionStillRunning` | #30 (Preset-Namen und Springboard), dazu #124 neu bewerten |
| XCTSkip | `LeanHealthTimerUITests/KettenprobeUITestCase.swift` | 1 | bedingt: `KETTE_URL` fehlt, der lokale Prüfdienst läuft nicht (setUp aller Kettenprobe-Klassen) | bleibt bedingt, weil die Kettenprobe nur über `Scripts/kettenprobe.sh` mit Prüfdienst läuft (Abschnitt 5) |
| XCTSkip | `LeanHealthTimerUITests/LeanHealthTimerUITests.swift` | 21 | 7 unbedingt „Bug 36: SwiftData @Query crashes in UI tests“, 11 unbedingt „flaky / Needs manual UI verification“, 3 bedingt in einem Test (Programm, Play-Knopf, Start nicht gefunden) | #248 |

Einzelstellen in `LeanHealthTimerUITests.swift`: sieben unbedingte Skips „Bug 36: SwiftData @Query crashes in UI tests“ (`testTabSwitching`, `testNoAlcQuickLogButtonsExist`, `testFeelingsTrackerOpensFeelingsSelectionSheet`, `testGratitudeTrackerOpensGratitudeLogSheet`, `testCustomTrackerShowsLevelsMode`, `testLevelsModeShowsEditorSections`, `testTabSwitchingPreservesState`), elf unbedingte mit „flaky“ oder „Needs manual UI verification“ (u. a. `testErfolgeTabShowsEmbeddedCalendar`, `testWorkoutTabShowsTimerUI`, `testWorkoutLabelsNotUppercase`, `testNoAlcCardShowsJokerIcons`) und drei bedingte in `testGuidedWorkoutPauseButtonIsBelowProgressRing`. Im Gesamtlauf 19 übersprungen (die drei bedingten Stellen gehören zu einem Test). #248 löst sie auf oder löscht sie; ob Tests gelöscht statt repariert werden, entscheidet danach der PO.

## 5. UI-Gesamtlauf

Je Klasse einzeln (`Klasse/`) über `Scripts/mit-sperren.sh` mit `UITEST_NO_RETRY=1` auf eigenem Simulator `feat229-runde8`, Stand `7dbefc63` (sauberer Arbeitsbaum), 2026-12-13 05:53 bis 20:15 MEZ. Bis `46b3fb5d` blieb der App-Code unverändert (danach nur `server/` durch #309, Testcode, Prüfskripte und Doku). Neuläufe der korrigierten Klassen am 2026-12-14 auf `46b3fb5d`; Kettenprobe ohne Angabe auf `46b3fb5d` (07:40 bis 12:35 MEZ, Prüfdienst nur auf 127.0.0.1).

Endstand `04c2775c`: Mit dem Umsetzen auf `main` kam #308 (Startgong, App-Änderung in `Meditationstimer iOS/Tabs/AtemView.swift`, eigene Lieferung mit eigenem Nachweis) sowie `server/`-Änderungen aus #307, #310, #312 hinzu. Die davon berührten Klassen liefen auf dem Endstand erneut grün: `KetteMeditationKlangUITests` 9/9 (`ui-KetteMeditationKlangUITests-hauptstand.txt`), `AtemSectionsUITests` 13/13 (`ui-AtemSectionsUITests-hauptstand.txt`); dazu Unit-, Dienst- und Vertragstests (Abschnitt 6).

Zahl der Klassen: Das Issue nannte „31 UI-Klassen“ (Stand Review 2026-12-10). Im Code gibt es heute 60 Klassen mit mindestens einer Testmethode: 52 laufen einzeln im Gesamtlauf, 7 `Kettenprobe*UITests` und `RueckwegGewohnheitenUITests` (#267) brauchen den Prüfdienst und laufen nur über `Scripts/kettenprobe.sh` (sonst `XCTSkip` im setUp).

`LeanHealthTimerUITests`: Die Summenzeile fehlt im Protokoll, weil der Ausdruck des Laufskripts die Form „with K tests skipped and M failures“ nicht erkannte (das Protokoll zeigt deshalb „Executed 0 tests … (keine Zeile)“). Gezählt aus den Zeilen `Test Case '-[…]' passed/failed/skipped`: 44 bestanden, 14 rot, 19 übersprungen = 77 Tests; der Lauf endete regulär mit `** TEST FAILED **`.

| Klasse | Ergebnis | Protokoll | Verbleib |
|---|---|---|---|
| AtemKreisUITests | Executed 6 tests, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-AtemKreisUITests.txt | grün |
| AtemLieferungUITests | Executed 6 tests, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-AtemLieferungUITests.txt | grün |
| AtemSectionsUITests | Executed 13 tests, with 1 failure | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-AtemSectionsUITests.txt | behoben: DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-AtemSectionsUITests-neulauf.txt (Testschuld Runde 7 (3-s-Haltezeit)) |
| AtemSectionsUITests | Executed 13 tests, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-AtemSectionsUITests-neulauf.txt | Neulauf der ganzen Klasse 2026-12-14 auf `46b3fb5d`, ohne Wiederholung: grün |
| AtemSectionsUITests | Executed 13 tests, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-AtemSectionsUITests-hauptstand.txt | Endstand `04c2775c` nach #308: grün |
| BackgroundMeditationUITests | Executed 5 tests, with 3 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-BackgroundMeditationUITests.txt | behoben: DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-BackgroundMeditationUITests-neulauf.txt (Testschuld #234 (Kennungen), #49 (Rückmeldeblatt)) |
| BackgroundMeditationUITests | Executed 5 tests, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-BackgroundMeditationUITests-neulauf.txt | Neulauf der ganzen Klasse 2026-12-14 auf `46b3fb5d`, ohne Wiederholung: grün |
| ChallengeBeendenUITests | Executed 5 tests, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-ChallengeBeendenUITests.txt | grün |
| ChallengeHeuteKarteUITests | Executed 19 tests, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-ChallengeHeuteKarteUITests.txt | grün |
| ChallengeQuelleUITests | Executed 8 tests, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-ChallengeQuelleUITests.txt | grün |
| ChallengeStufenUITests | Executed 4 tests, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-ChallengeStufenUITests.txt | grün |
| ClaudeEinstellungenUITests | Executed 6 tests, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-ClaudeEinstellungenUITests.txt | grün |
| ClaudeFelderUITests | Executed 1 test, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-ClaudeFelderUITests.txt | grün |
| ClaudeGewohnheitUITests | Executed 11 tests, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-ClaudeGewohnheitUITests.txt | grün |
| ClaudeKennzeichenUITests | Executed 6 tests, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-ClaudeKennzeichenUITests.txt | grün |
| ClaudeSpeichernUITests | Executed 10 tests, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-ClaudeSpeichernUITests.txt | grün |
| ClaudeUebungsauswahlUITests | Executed 6 tests, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-ClaudeUebungsauswahlUITests.txt | grün |
| DayDetailHabitsUITests | Executed 3 tests, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-DayDetailHabitsUITests.txt | grün |
| HabitStripUITests | Executed 5 tests, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-HabitStripUITests.txt | grün |
| IntervalBellsUITests | Executed 9 tests, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-IntervalBellsUITests.txt | grün |
| IntroTextUITests | Executed 9 tests, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-IntroTextUITests.txt | grün |
| KarteFrageSkalaUITests | Executed 14 tests, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-KarteFrageSkalaUITests.txt | grün |
| KarteLoeschenErinnerungUITests | Executed 1 test, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-KarteLoeschenErinnerungUITests.txt | grün |
| KarteWocheUITests | Executed 28 tests, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-KarteWocheUITests.txt | grün |
| KetteGeruestUITests | Executed 6 tests, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-KetteGeruestUITests.txt | grün |
| KetteKarteUITests | Executed 28 tests, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-KetteKarteUITests.txt | grün |
| KetteMeditationAblaufUITests | Executed 10 tests, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-KetteMeditationAblaufUITests.txt | grün |
| KetteMeditationAendernUITests | Executed 3 tests, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-KetteMeditationAendernUITests.txt | grün |
| KetteMeditationAnzeigeUITests | Executed 6 tests, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-KetteMeditationAnzeigeUITests.txt | grün |
| KetteMeditationKlangUITests | Executed 6 tests, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-KetteMeditationKlangUITests.txt | grün |
| KetteMeditationKlangUITests | Executed 9 tests, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-KetteMeditationKlangUITests-hauptstand.txt | Endstand `04c2775c` nach #308: grün |
| KetteMeditationNeustartUITests | Executed 1 test, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-KetteMeditationNeustartUITests.txt | grün |
| KetteStufenWirkungUITests | Executed 2 tests, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-KetteStufenWirkungUITests.txt | grün |
| KetteStufenplanUITests | Executed 10 tests, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-KetteStufenplanUITests.txt | grün |
| KetteWorkoutUITests | Executed 22 tests, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-KetteWorkoutUITests.txt | grün |
| KetteZielStufeUITests | Executed 15 tests, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-KetteZielStufeUITests.txt | grün |
| LeanHealthTimerUITests | Executed 77 tests, with 19 tests skipped and 14 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-LeanHealthTimerUITests.txt | behoben: DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-LeanHealthTimerUITests-neulauf.txt (Testschuld #234, Runde 6; Health-Blatt-Reihenfolge #249, #24) |
| LeanHealthTimerUITests | Executed 77 tests, with 19 tests skipped and 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-LeanHealthTimerUITests-neulauf.txt | Neulauf der ganzen Klasse 2026-12-14 auf `46b3fb5d`, ohne Wiederholung: grün |
| LiveActivityHeldUITests | Executed 3 tests, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-LiveActivityHeldUITests.txt | grün |
| LiveActivityStepUITests | Executed 2 tests, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-LiveActivityStepUITests.txt | grün |
| LoeschenRueckfrageUITests | Executed 9 tests, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-LoeschenRueckfrageUITests.txt | grün |
| MeditationLieferungUITests | Executed 5 tests, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-MeditationLieferungUITests.txt | grün |
| MeditationSatzUITests | Executed 5 tests, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-MeditationSatzUITests.txt | grün |
| MeditationSperrbildschirmUITests | Executed 5 tests, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-MeditationSperrbildschirmUITests.txt | grün |
| ProgrammFreigabeUITests | Executed 5 tests, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-ProgrammFreigabeUITests.txt | grün |
| ReminderLieferungUITests | Executed 26 tests, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-ReminderLieferungUITests.txt | grün |
| ReminderListUITests | Executed 5 tests, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-ReminderListUITests.txt | grün |
| ReminderTapUITests | Executed 9 tests, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-ReminderTapUITests.txt | grün |
| ResteZwischenTestsUITests | Executed 2 tests, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-ResteZwischenTestsUITests.txt | grün |
| SessionFeedbackUITests | Executed 4 tests, with 3 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-SessionFeedbackUITests.txt | behoben: DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-SessionFeedbackUITests-neulauf.txt (Testschuld #234 (Kennungen)) |
| SessionFeedbackUITests | Executed 4 tests, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-SessionFeedbackUITests-neulauf.txt | Neulauf der ganzen Klasse 2026-12-14 auf `46b3fb5d`, ohne Wiederholung: grün |
| WorkoutCountdownUITests | Executed 1 test, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-WorkoutCountdownUITests.txt | grün |
| WorkoutHintUITests | Executed 6 tests, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-WorkoutHintUITests.txt | grün |
| WorkoutPauseTextUITests | Executed 1 test, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-WorkoutPauseTextUITests.txt | grün |
| WorkoutRepsUITests | Executed 5 tests, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-WorkoutRepsUITests.txt | grün |
| WorkoutSidesUITests | Executed 5 tests, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-WorkoutSidesUITests.txt | grün |
| WorkoutSoundUITests | Executed 2 tests, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-WorkoutSoundUITests.txt | grün |
| WorkoutTeileUITests | Executed 6 tests, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-WorkoutTeileUITests.txt | grün |
| KettenprobeErinnerungenUITests | Executed 5 tests, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/kettenprobe.txt | grün (`Scripts/kettenprobe.sh` ohne Angabe, `46b3fb5d`) |
| KettenprobeGewohnheitenUITests | Executed 9 tests, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/kettenprobe.txt | grün (`Scripts/kettenprobe.sh` ohne Angabe, `46b3fb5d`) |
| KettenprobeLesenUITests | Executed 2 tests, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/kettenprobe.txt | grün (`Scripts/kettenprobe.sh` ohne Angabe, `46b3fb5d`) |
| KettenprobeLoeschenUITests | Executed 3 tests, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/kettenprobe.txt | grün (`Scripts/kettenprobe.sh` ohne Angabe, `46b3fb5d`) |
| KettenprobeMeditationUITests | Executed 10 tests, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/kettenprobe.txt | grün (`Scripts/kettenprobe.sh` ohne Angabe, `46b3fb5d`) |
| KettenprobePaareUITests | Executed 5 tests, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/kettenprobe.txt | grün (`Scripts/kettenprobe.sh` ohne Angabe, `46b3fb5d`) |
| KettenprobeWorkoutUITests | Executed 6 tests, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/kettenprobe.txt | grün (`Scripts/kettenprobe.sh` ohne Angabe, `46b3fb5d`) |
| RueckwegGewohnheitenUITests | Executed 12 tests, with 1 failure | DOCS/artifacts/feat-229-runde8-gesamtabschluss/kettenprobe-rueckweg.txt | behoben: DOCS/artifacts/feat-229-runde8-gesamtabschluss/kettenprobe-rueckweg-neulauf.txt (wacklig, `isHittable` nach Wischen, Testschuld) |
| RueckwegGewohnheitenUITests | Executed 12 tests, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/kettenprobe-rueckweg-neulauf.txt | Neulauf auf `04c2775c` nach Umstellung auf `scrollTo`/`legeFrei` (#262): grün |

Ursachen der roten Klassen (Einzelläufe der korrigierten Tests in `zwischen/einzel-*.txt`, Neuläufe der ganzen Klassen in `ui-<Klasse>-neulauf.txt`):

- `AtemSectionsUITests/test_AC9_163_haltenAlsLetzterSchrittSchliesstSofort`: Testschuld aus Runde 7. Die Atem-Sitzung hält im Testmodus nach dem automatischen Ende 3 s offen (#305, `AtemView.swift`); der Test prüfte „Beenden“ sofort mit `exists`. Korrektur: auf das Verschwinden warten.
- `BackgroundMeditationUITests` (3 Tests) und `SessionFeedbackUITests` (3 Tests): Testschuld aus #234. Der Schließen-Knopf heißt `workout.training.close`, der Start des freien Workouts `workout.free.start`; die Tests suchten noch `xmark` und `play.circle.fill`. `test_explicitStop_endsSession` scheiterte nach der Korrektur weiter, weil nach „Schließen“ gewollt das Rückmeldeblatt aus #49 („Wie anstrengend war das?“) erscheint (UI-Baum `zwischen/einzel-explicitStop-ui-baum.txt`); der Test überspringt es jetzt (`workout.effort.skip`). Der ursprüngliche Befund aus #124 war damit verdeckt und ist neu zu bewerten (Hinweis an #124 und #30).
- `LeanHealthTimerUITests` (14 Tests): 5 Workout-Tests mit Kennungen aus #234 (`workout.free.start`, `workout.free.close`); `testMeditationTabShowsAllCardsFlat` mit Kennung `atem.list.add` aus Runde 6; 5 Tracker-Tests, weil die Kette-Klassen im tearDown die Health-Freigabe zurücksetzen (`KetteUITestCase.swift:149`) und die nächste Klasse beim Start das Health-Blatt sieht (#249); `testGenericNoAlcTrackerAllLevelsDisplayInErfolge`, weil „Erfolge“ beim Erscheinen nach Health fragt (#24); `testLevelTrackerShowsDatePickerButton` und `testNoAlcButtonShowsFeedbackAfterTap` mit derselben Health-Blatt-Ursache, nach Ergänzung des Helfers im Einzellauf grün. Nebenbei: `testFreeWorkoutReachesRestPhaseForRoundAnnouncement` war falsch grün (endete still mit `return`) und scheitert jetzt laut, wenn das Workout nicht startet.

- `RueckwegGewohnheitenUITests/testAntwortUndSofortVerlassenKommtAn` (Kettenprobe, erster Lauf `kettenprobe-rueckweg.txt`, 12 Tests, 1 Fehler): XCTest zeichnete an `RueckwegGewohnheitenUITests.swift:369` den Fehler „Failed to determine hittability of "plus.circle.fill" Button: Activation point invalid and no suggested hit points based on element frame“ auf, bei der Abfrage `isHittable` direkt nach `app.swipeUp()`. Der Knopf existierte (Zusicherung davor grün) und lag laut UI-Baum zum Fehlerzeitpunkt frei; ein grüner Vergleichslauf aus #267 ging denselben Weg. Wacklig, Testschuld im Testhelfer, nicht durch Runde 8 verursacht (weder Testdatei noch Tracker-Ansichten seit dem grünen Lauf geändert). Korrektur in `04c2775c`: Knöpfe dosiert freilegen mit dem Helfer aus #262 (`scrollTo`/`legeFrei`) statt `isHittable` nach dem Wischen; Neulauf `kettenprobe-rueckweg-neulauf.txt` 12/12.

Alle Korrekturen sind reiner Testcode (`46b3fb5d`: 5 Dateien, +45/−25 Zeilen; `04c2775c`: `RueckwegGewohnheitenUITests.swift`); kein Produktfehler gefunden.

### 5.1 Meditation am Endstand nach #311 (Nachtrag)

Der Gesamtlauf oben lief vor #311 (Startgong, `AtemView.swift`). Der Nachtrag (Spec `docs/specs/fast/feat-229-runde8-nachtrag.md`) fährt deshalb jede Meditations-Klasse, dazu `ClaudeFelderUITests`, `ResteZwischenTestsUITests` und die Erinnerungsklassen, die `AtemView` öffnen, noch einmal einzeln am Stand nach `9a24db22` (#311): aus einer sauberen Kopie (Stand-Zeile „sauberer Arbeitsbaum (0 Änderungen)“), `UITEST_NO_RETRY=1`, eigener Simulator `feat229-nachtrag`, über `Scripts/mit-sperren.sh`, die `Kettenprobe*`-Klassen über `Scripts/kettenprobe.sh`. Zeitraum 2026-12-14 18:40 MEZ bis 2026-12-15 vormittags; Abendteil mit Xcode 27.2, Morgenteil ab 06:50 MEZ mit Xcode 27.3 (Update auf dem Rechner 03:33 MEZ, Simulator-Komponenten 06:51 MEZ nachinstalliert, vorher kein Lauf). Zwischen `9e526695` (main mit #311), `3377ca44` und `459157d0` liegt nur Testcode (die zwei Korrekturen unten); der App-Code ist überall derselbe. Nach den Läufen kamen auf `main` noch #315 (`f44768e7`: nur Probe-Skript und `DOCS/probe/`) und #316 (`94847c92`, #302: `ClaudeSync.swift`, `TrackerManager.swift`, `Scripts/kettenprobe.sh`, mit eigenem Nachweis samt Kettenläufen in `DOCS/artifacts/` von #302) hinzu; sie sind per Zusammenführung im Zweig, die Unit-Suite in Abschnitt 6 lief auf diesem Stand. Die Abschlussprüfung (`/60-validate`, 2026-12-15) fand drei weitere Klassen, die eine Meditation starten, ohne die gesuchten Kennungen zu nennen: `BackgroundMeditationUITests` (Knopf über Beschriftung), `KettenprobeGewohnheitenUITests` und `RueckwegGewohnheitenUITests` (Helfer `start(…)`); sie liefen am 2026-12-15 nachmittags auf `3fdba7c3` (mit #316) nach und stehen jetzt im Prüfskript. #302 berührt weder `AtemView` noch die Annahme von Lieferungen (nur das gestufte Neusenden der Abschrift nach Ablehnung 400 und das Speichern von Gewohnheiten).

| Klasse | Ergebnis | Protokoll | Verbleib |
|---|---|---|---|
| AtemKreisUITests | Executed 6 tests, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-AtemKreisUITests-endstand.txt | grün (`9e526695`) |
| AtemLieferungUITests | Executed 6 tests, with 1 failure | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-AtemLieferungUITests-endstand.txt | behoben: DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-AtemLieferungUITests-neulauf.txt (Testschuld, Bearbeiten-Knopf unter verdeckter letzter Karte) |
| AtemLieferungUITests | Executed 6 tests, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-AtemLieferungUITests-neulauf.txt | Neulauf der ganzen Klasse auf `3377ca44`, ohne Wiederholung: grün |
| AtemSectionsUITests | Executed 13 tests, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-AtemSectionsUITests-endstand.txt | grün (`9e526695`) |
| BackgroundMeditationUITests | Executed 5 tests, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-BackgroundMeditationUITests-endstand.txt | grün (`3fdba7c3`) |
| ClaudeFelderUITests | Executed 1 test, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-ClaudeFelderUITests-endstand.txt | grün (`3377ca44`) |
| IntervalBellsUITests | Executed 9 tests, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-IntervalBellsUITests-endstand.txt | grün (`3377ca44`) |
| IntroTextUITests | Executed 9 tests, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-IntroTextUITests-endstand.txt | grün (`3377ca44`) |
| KetteMeditationAblaufUITests | Executed 10 tests, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-KetteMeditationAblaufUITests-endstand.txt | grün (`3377ca44`) |
| KetteMeditationAendernUITests | Executed 3 tests, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-KetteMeditationAendernUITests-endstand.txt | grün (`3377ca44`) |
| KetteMeditationAnzeigeUITests | Executed 6 tests, with 1 failure | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-KetteMeditationAnzeigeUITests-endstand.txt | behoben: DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-KetteMeditationAnzeigeUITests-neulauf.txt (Testschuld, 15. Meditations-Paar aus #308) |
| KetteMeditationAnzeigeUITests | Executed 6 tests, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-KetteMeditationAnzeigeUITests-neulauf.txt | Neulauf der ganzen Klasse auf `459157d0`, ohne Wiederholung: grün |
| KetteMeditationKlangUITests | Executed 9 tests, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-KetteMeditationKlangUITests-endstand.txt | grün (`3377ca44`) |
| KetteMeditationNeustartUITests | Executed 1 test, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-KetteMeditationNeustartUITests-endstand.txt | grün (`3377ca44`) |
| LiveActivityHeldUITests | Executed 3 tests, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-LiveActivityHeldUITests-endstand.txt | grün (`3377ca44`) |
| LiveActivityStepUITests | Executed 2 tests, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-LiveActivityStepUITests-endstand.txt | grün (`3377ca44`) |
| MeditationLieferungUITests | Executed 5 tests, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-MeditationLieferungUITests-endstand.txt | grün (`459157d0`) |
| MeditationSatzUITests | Executed 5 tests, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-MeditationSatzUITests-endstand.txt | grün (`3377ca44`) |
| MeditationSperrbildschirmUITests | Executed 5 tests, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-MeditationSperrbildschirmUITests-endstand.txt | grün (`459157d0`) |
| ResteZwischenTestsUITests | Executed 2 tests, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-ResteZwischenTestsUITests-endstand.txt | grün (`3377ca44`) |
| ReminderLieferungUITests | Executed 26 tests, with 0 failures | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-ReminderLieferungUITests-endstand.txt | grün (`459157d0`) |
| KettenprobeMeditationUITests | Executed 10 tests, 0 übersprungen, 0 fehlgeschlagen | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-KettenprobeMeditationUITests-endstand.txt | grün (`459157d0`, `Scripts/kettenprobe.sh`) |
| KettenprobeErinnerungenUITests | Executed 5 tests, 0 übersprungen, 0 fehlgeschlagen | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-KettenprobeErinnerungenUITests-endstand.txt | grün (`459157d0`, `Scripts/kettenprobe.sh`) |
| KettenprobeGewohnheitenUITests | Executed 9 tests, 0 übersprungen, 0 fehlgeschlagen | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-KettenprobeGewohnheitenUITests-endstand.txt | grün (`3fdba7c3`, `Scripts/kettenprobe.sh`) |
| RueckwegGewohnheitenUITests | Executed 12 tests, 0 übersprungen, 4 fehlgeschlagen | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-RueckwegGewohnheitenUITests-endstand.txt | behoben: DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-RueckwegGewohnheitenUITests-neulauf.txt (Festplatte des Rechners voll) |
| RueckwegGewohnheitenUITests | Executed 12 tests, 0 übersprungen, 0 fehlgeschlagen | DOCS/artifacts/feat-229-runde8-gesamtabschluss/ui-RueckwegGewohnheitenUITests-neulauf.txt | Neulauf der ganzen Klasse auf `3fdba7c3`, ohne Wiederholung: grün |

| Ausnahme | Klasse | Grund |
|---|---|---|
| Ausnahme Endstand | LeanHealthTimerUITests | startet nur die freie Meditation (`MeditationTab.swift`, Knopf `play.circle.fill`), nie `AtemView`; #311 änderte an der App nur `AtemView.swift`. Letzter ganzer Lauf grün vor #311 (`ui-LeanHealthTimerUITests-neulauf.txt`, `46b3fb5d`), danach nicht neu gefahren |
| Ausnahme Endstand | DurchgangUITests | entstand erst mit #328, nach dem Gesamtlauf von #229; startet eine vom Modell gelieferte Meditation und braucht den Modell-Lauf davor (`Scripts/modellprobe.sh durchgang-app`). Nachweis an #328 |

Ursachen der drei roten Klassen (zwei Testschuld, einmal Rechner, kein Produktfehler):

- `AtemLieferungUITests/testBearbeitenBlattAendertNichts`: Die Liste „Meditationen“ trug am Lauf eine weitere Karte aus der vorigen Klasse (`AtemKreisUITests`, gleicher Simulator), sodass die geprüfte letzte Karte unten am Rand lag und ihr „Bearbeiten“-Knopf verdeckt war; der Test suchte den Knopf ohne Nachblättern. Grundlage: Bilder aus dem Ergebnisbündel des Laufs (nicht im Repo abgelegt; dort liegt nur die Fehlermeldung „Bearbeiten-Knopf fehlt“). #311 hat die Liste nicht verändert. Korrektur `3377ca44`: den Knopf unter dem Titel suchen und bis zu fünfmal nachblättern.
- `KetteMeditationAnzeigeUITests/testJedePaarLieferungWirdAngenommen`: Der Test erwartete fest 14 Meditations-Paare; #308 brachte mit `zusatz-s5-startgong-runden.json` ein fünfzehntes. Korrektur `459157d0`: 15 erwartet.
- `RueckwegGewohnheitenUITests` (4 von 12 Tests): Die Festplatte des iMac war ab 16:05 MEZ voll („No space left“ 273-mal im Testprotokoll); der Prüfdienst antwortete danach mit 500, das Video blieb leer, drei Tests scheiterten in unter 3 s schon an der Vorbereitung. Beleg: `DOCS/artifacts/feat-229-runde8-gesamtabschluss/zwischen/nachtrag-rueckweg-platte-voll.txt`. Kein Code geändert; nach Freigabe von Platz ganze Klasse neu gefahren.

Die erste Kettenprobe-Klasse schreibt ihre Mitschnitte in `DOCS/artifacts/s13-kettenprobe-230/` der Kopie; `ReminderLieferungUITests` und `KettenprobeErinnerungenUITests` liefen deshalb zuerst auf einer Kopie „mit Änderungen“ (nur diese Mitschnitte) und wurden nach dem Zurücksetzen auf sauberer Kopie wiederholt; gezählt sind nur die sauberen Läufe.

## 6. Suiten am Endstand (AC-5)

| Suite | Ergebnis | Protokoll |
|---|---|---|
| Unit `LeanHealthTimerTests` (Stand `9bf0bdf7`, `qa_gate.py --run`, Xcode 27.3) | 1431 Tests, 1 übersprungen (Fixture-Generator), 0 Fehler | `DOCS/artifacts/feat-229-runde8-gesamtabschluss/test-run-output.txt` (Bau vorab: `build-for-testing.txt`, TEST BUILD SUCCEEDED; früherer Lauf auf `04c2775c` mit 1421 Tests: `unit-suite.txt`) |
| Dienst `server/` (`node --test`, Postgres nur TCP, Stand `04c2775c`) | 1633 bestanden, 0 Fehler, 0 übersprungen, 0 todo | `DOCS/artifacts/feat-229-runde8-gesamtabschluss/dienst-tests.txt` |
| Vertrag `Scripts/test-vertrag.sh` (Stand `04c2775c`) | 8 von 8 Prüfungen | `DOCS/artifacts/feat-229-runde8-gesamtabschluss/vertrag.txt` |
| `Tests/release/alle.sh` (Stand `b247e845`) | 13 Skripte, 12 grün; rot nur `test-241-probe.sh` (Verbleib #241: AC-9 von #241 meldet „kein einheitlicher Stand“, weil die Stand-Zeile in `DOCS/probe/protokoll-lokal.md` 17963505 nennt, die Vorbedingungen in `DOCS/probe/geraetelauf.md` aber 91970e00; `DOCS/probe/` ist in Runde 8 unverändert, die Vorbedingungen sind im Rahmen von #241 neu zu erzeugen) | `DOCS/artifacts/feat-229-runde8-gesamtabschluss/release-alle.txt` |

**Qualitätstor (Nachtrag AC-3):** Der erste Lauf des Qualitätstors (`qa-gate-console.txt`, Stand `e1be1d27`, 2026-12-14 16:29 MEZ) endete trotz grüner Unit-Suite mit „CHECKLIST FAILED — 14 Checklisten-Punkt(e) noch offen“ und Exit 1. Ursache: Das Tor lief, bevor der Prüfdialog `adversary-dialog.md` fertig war (abgelegt 16:33 MEZ); es prüfte daher einen Dialog, in dem die 14 Punkte noch nicht belegt waren. Neuer Lauf am Stand `9bf0bdf7` (2026-12-15 13:42 MEZ, sauberer Arbeitsbaum, über `Scripts/mit-sperren.sh`): „Dialog valid: 14 Punkte bewiesen, 3 Runden, Verdict VERIFIED“, 1431 Tests ohne Fehler, Exit 0 (`qa-gate-console.txt`, `test-run-output.txt`, beide mit Stand-Zeile).

## 7. AC-11: Gegenprobe ohne feste Uhr

In einer Wegwerf-Kopie (git archive, Stand `156d33c5`) bekam `KarteWocheUITests` einen Schalter auf die echte Uhr und die Methode `testEinheitZaehltFuerDenTagIhresBeginnsEchteUhr`; der Hauptstand blieb unverändert.

| Lauf | Ergebnis | Protokoll |
|---|---|---|
| Echte Uhr, App unverändert | grün (1 Test, 0 Fehler) | `DOCS/artifacts/feat-229-runde8-gesamtabschluss/ac11-1-echte-uhr-ohne-fehler.txt` |
| Echte Uhr, Fehler eingebaut (`HealthKitManager.swift:687` ordnet Workouts nach `endDate` statt `startDate` zu), 16:18 MEZ | grün, der Fehler bleibt unentdeckt | `DOCS/artifacts/feat-229-runde8-gesamtabschluss/ac11-2-fehler-testEinheitZaehltFuerDenTagIhresBeginnsEchteUhr.txt` |
| Feste Uhr (`testEinheitVorMitternachtZaehltFuerDenVortag`, 00:05), gleicher Fehler | rot an `KarteWocheUITests.swift:674`: Tagespunkte `--x----` statt `-xo----` | `DOCS/artifacts/feat-229-runde8-gesamtabschluss/ac11-2-fehler-testEinheitVorMitternachtZaehltFuerDenVortag.txt` |

Begründung: Der Seed legt die Einheit von jetzt − 16 min bis jetzt − 1 min an (`Meditationstimer_iOSApp.swift`, `seedEnd`: Ende eine Minute vor jetzt). Die App ordnet Workouts nach `startDate` dem Tag zu (`Services/HealthKitManager.swift:687`). Zuordnung nach Beginn und nach Ende unterscheiden sich nur, wenn die Einheit über Mitternacht reicht, also nur, wenn die App-Uhr beim Seed kurz nach Mitternacht steht (Ende ab 00:00, Beginn vor 00:00; Fenster bis etwa 00:16). Zu jeder Tageszeit vor 23:59 ist der rote Zweig ohne feste Uhr nicht herstellbar; mit fester Uhr deckt der Test den Fehler auf.

## 8. Prüfernotizen mit Verbleib

### 8.1 Übersicht

| Herkunft | Notiz | Verbleib |
|---|---|---|
| Schnitt 0 F001 | „3 von 3“ am Montag nur mit einem herstellbaren Tag belegt | behoben: Mittwoch 2026-12-09 grün ([Kommentar 7549203837](https://github.com/henemm/Meditationstimer/issues/229#issuecomment-7549203837)); Runde 7 feste Uhr, `producibleDays` entfernt |
| Schnitt 0 F002 / Ursache `test_AC16_163` | Wackeln von `test_AC16_163` ungeklärt | verworfen: nicht nachstellbar (20/20 ohne Wiederholung, [Kommentar 7480190016](https://github.com/henemm/Meditationstimer/issues/229#issuecomment-7480190016)); Runde 4 `AtemSectionsUITests` AC9 auf Hauptstand als wacklig erkannt und korrigiert |
| Schnitt 0 F003 | `UITEST_SEED_*` unterschiedlich geparst | behoben: `testSeedListenSindParallel` |
| Schnitt 0 F004 | Nicht-textliche Antwortart „ohne Antwort“ gemeldet | behoben (`testNichtTextAntwortartMeldetPrueferGrund`, Rest Runde 3) |
| Schnitt 0 F005 | Beleg-Protokolle ohne `Executed N` | behoben (`ok AC-G-51`) |
| Schnitt 0 F006 | Kein Test für Abschrift-Fall | behoben: `testAbschriftNurUebergehtDenVergleich` |
| Schnitt 0 F007/F008 (aus #178) | Neuplanung beim Löschen; `cardIds` ohne höchste Revision | behoben: `KarteLoeschenErinnerungUITests` (Runde 3), „card target uses only highest revision“ (#238) |
| #233 F001–F014 | Gewohnheiten ([#233 Kommentar 7550615365](https://github.com/henemm/Meditationstimer/issues/233#issuecomment-7550615365) §6) | F001, F002, F003, F007, F009, F012 behoben; F004, F005 bewusst belassen; F006 Runde 1; F008, F013, F014 Runde 3; F010 Ursache Health-Blatt (AC-34); F011 feste Uhr (Runde 2) |
| #234 F001–F004 und sechs Punkte | Workout ([#234 Kommentar 7509239982](https://github.com/henemm/Meditationstimer/issues/234#issuecomment-7509239982), [#247 Kommentar 7563259198](https://github.com/henemm/Meditationstimer/issues/247#issuecomment-7563259198) §4.3) | F001, F002 bleiben so; F003 behoben (#247); F004 keine Maßnahme; Punkte → #248, #249, #250, #251, zwei behoben; Paket-Paare → #252; Sprache Atem → #253 |
| #235 F001–F004, GP 1–3 | Meditation ([#247 Kommentar 7563259198](https://github.com/henemm/Meditationstimer/issues/247#issuecomment-7563259198) §2.3, §8) | F001 bewusst belassen; F002, F004 behoben; F003 begründet belassen (Grenze D4); GP-Punkte in #247 behoben |
| #247 Adversary F001–F006 | Meditation/Workout-Abschluss | F001 → #253; F002 geschlossen; F003 → Runde 6 AC-40; F004 → §7; F005 keine Maßnahme; F006 behoben |
| #238 F1–F4, F008 | Erinnerung ([#238 Kommentar 7498921702](https://github.com/henemm/Meditationstimer/issues/238#issuecomment-7498921702)) | F1, F008 behoben; F2 Grenze → #241; F3 Runde 6 auf Kennungen; F4 Grenze 23:30–24:00 |
| #243 F001/F002 | Sommerzeit, R > 60 | F001 begründet erledigt; F002 behoben in #246 |
| #246 F001–F006 | Kappung ([#246 Kommentar 7558005555](https://github.com/henemm/Meditationstimer/issues/246#issuecomment-7558005555)) | F001, F004 begründet erledigt; F002, F003, F005 behoben; F006 ohne Regression; iOS > 64 am Gerät → #241 |
| Runde 1 | Adversary ohne Befund; „Mood“/„Stimmung“ | keine Maßnahme (Altbestand) |
| Runde 2 F001–F003 | `movedStart`-Kommentar, `otherDayOffset` ohne feste Uhr, `AppClockGateTests` rechnet selbst | behoben in Runde 8 (Abschnitt 8.3) |
| Runde 3 F001–F007 | Adversary-Dialog Runde 3 | alle behoben oder berichtigt; Restrisiko LOW (Wirkungstabelle prüft Existenz) hingenommen |
| Runde 3b F001–F003 | `MeditationLieferungUITests`, Löschhelfer | F001 Absicht; F002 Gesamtlauf Runde 8 (Abschnitt 5); F003 kein Test betroffen; `BackgroundMeditationUITests` rot → Runde 8 korrigiert, #124/#30 neu bewerten |
| Runde 4 F001, F004 | AC-8 ab letztem Tipp, `idleAnimationWaitEnabled = false` | im Issue genannt ([Kommentar 7641366654](https://github.com/henemm/Meditationstimer/issues/229#issuecomment-7641366654)) |
| Runde 5 F001–F010 | Kappung, Wachhund ([Kommentar 7649222139](https://github.com/henemm/Meditationstimer/issues/229#issuecomment-7649222139)) | F001, F003, F006, F007, F009 behoben; F002, F010 LOW; F004 Gerät geteilt; F005 Wachhund; doppelte Speicherprüfung → Runde 8 |
| Runde 6 F001–F003, GP 1–4 | [Kommentar 7657924199](https://github.com/henemm/Meditationstimer/issues/229#issuecomment-7657924199), [Kommentar 7659657326](https://github.com/henemm/Meditationstimer/issues/229#issuecomment-7659657326) | F001 behoben; F002, F003 hingenommen; GP (1) Stand in Zeile 1 → Runde 8 AC-14c; (4) Atem `end` nur > 0 bleibt Hinweis; Kettenprobe → Runde 8 |
| Runde 7 F001/F002, GP 1–4 | [Kommentar 7665771522](https://github.com/henemm/Meditationstimer/issues/229#issuecomment-7665771522), [Kommentar 7665815467](https://github.com/henemm/Meditationstimer/issues/229#issuecomment-7665815467) | F001, F002 behoben in Runde 8; GP (1) Gesamtlauf Runde 8; (2) `green3-karte-woche.txt` gilt; (3) Abschnitt 8.4; (4) Stand in Zeile 1 → Runde 8 AC-14c |
| Runde 8 (a) | Etwa 45 weitere Schleifen „`isHittable` nach `swipeUp`“ in UI-Tests mit demselben Risiko wie beim Rückweg (z. B. `KetteMeditationHilfe.swift:280`, `KetteWorkoutUITests.swift:165`, `KetteUITestCase.swift:312` und `:394`) | nicht geändert; Verbleib #251 (`HealthSheetHelper`/`isHittable`) |
| Runde 8 (b) | Die Kettenprobe belegt die rechnerweiten Sperren lange (Gewohnheiten etwa 51 min, Rückweg etwa 73 min); andere Sitzungen warten so lange | Vermerk, keine Maßnahme |
| Runde 8 (c) | `test_explicitStop_endsSession`: Die Karte blieb stehen, weil nach „Schließen“ das Rückmeldeblatt aus #49 erscheint; der Befund aus #124 war damit verdeckt | Vermerk: #124 und #30 neu bewerten |
| Runde 8 (d) | Tracker-Tests in `LeanHealthTimerUITests` nach Kette-Klassen (Health-Blatt beim Start) | korrigiert; Mechanismus → #249 |
| Runde 8 (e) | AC-45-Wackelfall und Rückweg: dieselbe XCTest-Ausnahme „Activation point invalid“ bei `isHittable` | Abschnitt 8.4; Verbleib #251 |

### 8.2 Vermerke AC-12 und AC-21

- **Satz auf dem Sperrbildschirm:** Eine Körperreise zeigt auf dem Sperrbildschirm den Titel des Abschnitts, nicht den Satz unter dem Ring (`LiveStepFieldsBreathTests/testKoerperreiseZeigtTitelNichtDenSatz`, [#247 Kommentar 7563259198](https://github.com/henemm/Meditationstimer/issues/247#issuecomment-7563259198) §3).
- **„Stille bis Tippen“ abgewiesen:** Ein Stille-Abschnitt mit „bis Tippen“ wird am Dienst abgelehnt (`meditation-stille.test.ts/testStilleBisTippenWirdAmDienstAbgelehnt`, `Contracts/deliveries/invalid/breath-untiltap-in-silence.json`).
- **AC-21:** Checkbox in `DOCS/specs/features/feature-229-3-wirkungsnachweis-meditation.md:229` gesetzt.

### 8.3 Runde 8 behoben

| Notiz | Korrektur | Beleg |
|---|---|---|
| F001 Runde 2 | Kommentar von `referenzZeit` steht über dem Doc-Kommentar von `movedStart` (`ChainDelivery.swift`) | Runden-Spec AC-7 |
| F002 Runde 2 | `DayDetailHabitsUITests` und `HabitStripUITests` starten mit fester Uhr; `test-229-7-feste-uhr.sh` prüft beide | `zwischen/green-ui-DayDetailHabitsUITests.txt`, `zwischen/green-ui-HabitStripUITests.txt`, `zwischen/green-test-229-7-feste-uhr.txt`; Gesamtlauf 3/3 und 5/5 |
| F003 Runde 2 | `AppClock.now(realNow:offset:)` als reine Funktion, Unit-Test mit festem `realNow` | `zwischen/green-unit.txt`, `unit-suite.txt` |
| F001 Runde 7 | Unit-Test Challenge vor Tracker in derselben Lieferung (und vertauscht) in `ClaudeChallengeAnnahmeTests` | `zwischen/red-gegenprobe-ac10.txt`, `unit-suite.txt` |
| F002 Runde 7 | Gegenprobe ohne feste Uhr gelaufen | Abschnitt 7 |
| Doppelte Speicherprüfung (Runde 5) | `simulator_speicher` entfernt, nur `poster_speicher_pruefen` | `zwischen/green-test-229-5-poster.txt` |

### 8.4 AC-45: Wackelfall aus Runde 7

`DOCS/artifacts/feat-229-runde7-abdeckung-paare/green2-ui.txt` (Stand `504512cf` + uncommitted), Klassenlauf `KarteWocheUITests`: `Executed 28 tests, with 1 failure`. Fehlschlag (Zeile 425) in `testEinheitNachMitternachtZaehltFuerHeute` an `HealthSheetHelper.swift:321` (`allowAllHealthSheets`, Bedingung `allow.isHittable`): „Failed to determine hittability of "UIA.Health.Allow.Button" … Activation point invalid and no suggested hit points based on element frame“. Einzellauf direkt danach grün (Zeile 665 ff., `Executed 1 test, with 0 failures`), Klassenlauf `green3-karte-woche.txt` (Stand `00697124`) 28/28, Runde 8 `ui-KarteWocheUITests.txt` 28/28.

Belegt: Das Health-Blatt erscheint in diesem Test gewollt, weil der Test vor dem ersten Seed-Start die Health-Freigabe selbst zurücksetzt (`KarteWocheUITests.swift:127`). Der Erlauben-Knopf existierte, XCUITest konnte für ihn aber noch keinen gültigen Aktivierungspunkt bestimmen; der Helfer scheiterte an der Abfrage `isHittable`, nicht am Produkt. Es ist dieselbe XCTest-Ausnahme bei `isHittable` („Activation point invalid and no suggested hit points based on element frame“) wie beim Rückweg-Fehlschlag der Kettenprobe (Abschnitt 5): Das Element existiert, XCTest liefert für es in diesem Moment keinen gültigen Rahmen und zeichnet einen Fehler auf, statt `false` zu liefern. Gleiche Familie wie F010/F014 (AC-34). Nicht belegt: warum das Blatt in diesem Lauf noch keinen gültigen Rahmen hatte. Einstufung: wacklig (Testhelfer); Verbleib #251 (`HealthSheetHelper`).
