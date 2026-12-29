# Angabe → Wirkungstest

Je Angabe, die Claude liefern kann, der Test, der ihre Wirkung in der App (oder ihre Ablehnung) belegt. Gilt für Meditation, Workout, Gewohnheiten und Erinnerung und ersetzt die Tabellen der einzelnen Schnitte (#233, #234, #235, #238), die in ihren Specs als Historie stehen bleiben.

Prüfung: `Tests/release/test-wirkungstabelle.sh`. Das Skript leitet die verlangten Angaben aus `felder.json` und allen Paaren unter `Contracts/deliveries/vertrag/` ab, nie aus dieser Tabelle. Jeder genannte Test muss existieren.

Stand: `belegt` oder `Vermerk: <Grund>` (#229 Runde 7; `offen` ist nicht mehr zulässig). `belegt` heißt bei den AC-47-Angaben: ein Test speist Basis und Variante (genau diese Angabe geändert) aus einem Paar ein und zeigt beide Werte; Ablehnungen belegt ein Diensttest, der den Wert aus einem Paar ändert. Ein Vermerk steht nur bei Angaben ohne Wirkung in der App, mit dem Test des belegten Verhaltens. Eine neue Angabe kommt im selben Änderungssatz in `felder.json`, `lieferformat.md` und hierher.

## Meditation (`breath_create`)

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

## Meditation: Satz der freien Meditation (`meditation_text_set`, #396)

| Angabe | Wirkung | Test | Stand |
|---|---|---|---|
| `meditationText.text` | Satz im Meditations-Tab und beim Start über dem Ring; Variante `text-anders` zeigt den anderen Satz; Rücknahme stellt den Satz von vorher wieder her | `testGelieferterSatzStehtUeberDemRing`, `testVarianteZeigtAnderenSatz`, `testRuecknahmeStelltEigenenSatzWiederHer`, `testSatzErsetztEigenenUndMerktIhn` | belegt |
| `meditationText.why` | Pflichtangabe der Lieferung, ohne Anzeige (kein Hinweis auf die Herkunft) | `testLeserTrimmtUndLiestSatz` | Vermerk: Pflichtangabe der Lieferung ohne Anzeige in der App; belegt ist das Lesen der Lieferung samt Umschlag |

## Workout: Programm (`program_create`)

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
| `program.steps[].bothSides` | Seitenwechsel im Training, mit Klang am Wechsel (`zusatz-s1-seitenwechsel.json`, #341) | `testSeitenwechselWirktImTraining`, `testSeitenAusGleichtOhneAngabe`, `testSeitenloseUebungenLaufenMitZweiSeiten`, `testSeitenwechselLieferprobeMitKlang` | belegt |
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

## Workout: eigene Übung (`exercise_define`)

| Angabe | Wirkung | Test | Stand |
|---|---|---|---|
| `exercise.name` | Name im laufenden Training | `testEigeneUebungLaeuftImProgramm` | belegt |
| `exercise.nameEn` | Name bei englischer App-Sprache | `testNameEnWirktBeiEnglischerSprache` | belegt |
| `exercise.category` | Kategorie im Übungs-Blatt | `testKategorieWirktImUebungsBlatt` | belegt |
| `exercise.effect` | Wirkung im Übungs-Blatt | `testWirkungWirktImUebungsBlatt` | belegt |
| `exercise.instructions` | Anleitung im Übungs-Blatt | `testAnleitungWirktImUebungsBlatt` | belegt |
| `exercise.notes` | Notizen im Übungs-Blatt | `testNotizenWirkenImUebungsBlatt` | belegt |
| `exercise.why` | Pflichtangabe der Lieferung, ohne Anzeige an der Übung | `testUebungOhneWhyWirdAbgelehnt` | Vermerk: Pflichtangabe der Lieferung ohne Anzeige an der Übung; belegt ist die Ablehnung ohne `why` |

## Gewohnheiten: Stufenplan (`challenge_create`)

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

## Gewohnheiten: Gewohnheit (`tracker_create`)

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

## Gewohnheiten: Rückweg (#267)

Keine neue Angabe im Lieferformat, daher keine Zeile der Form Angabe → Wirkung. Je Art belegt ein Paar unter `Contracts/transcript/rueckweg/`, dass die Antwort im Rückblick (`history`) ankommt. Im Dienst prüft `server/test/rueckweg.test.ts` alle elf Arten (Annahme der Abschrift, Zeile Feld für Feld, Gegenprobe mit falschem Wert) und dass keine Art ohne Paar bleibt. In der App prüft `testPaareJeArtErgebenErwarteteAbschrift` dieselben elf Arten; für selbstfüllende Karten dazu `testSelbstfuellendeKarteMitMinutenZielStehtInDerAbschrift`, `testGewohnheitsZielAuchOhneLesbareMinuten` und `testMinutenNichtLesbarOhneProgressLeerMitNull`.

Vorzeitig beendeter Stufenplan (D5, Teil von #267): `challenges[].ended` steht nur in der Abschrift und im Rückblick, nicht im Lieferformat; Regeln in `openspec/specs/integrations/claude-rueckblick.md` Abschnitt 3a. In der App prüft `HabitTranscriptEndedTests` (Tag des Beendens, eingefrorener Stand, Rücknahme, Goldendatei), `testAbschriftTraegtBeendetenPlanMitEndeUndEingefrorenemStand` die Abschrift und `testPlanVorzeitigBeendenStehtOhneNeustartMitEndeImRueckblick` den Weg bis in den Rückblick.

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

## Erinnerung (`reminder_create`)

| Angabe | Wirkung | Test | Stand |
|---|---|---|---|
| `reminder.title` | Titel der Mitteilung | `testTitelWirktAufDieMitteilung` | belegt |
| `reminder.message` | Text der Mitteilung | `testTextDifferenceChangesRequestBody`, `testTextDifferenceShowsInDiagnosis` | belegt |
| `reminder.time` | geplante Uhrzeit | `testTimeDifferenceChangesPlannedTrigger`, `testTimeDifferenceShowsInDiagnosis` | belegt |
| `reminder.weekdays` | geplante Wochentage | `testWeekdaysDifferenceChangesPlannedRequests`, `testWeekdaysDifferenceShowsInDiagnosis` | belegt |
| `reminder.lookbackHours` | Rückblick, in dem eine erledigte Einheit die Mitteilung aufhebt; nur mit `target`, ohne `target` ignoriert und kein Rückblick; beim Ziel Stufenplan Pflicht, aber ohne Wirkung (es zählt der Tagesstand des Plans, der Editor zeigt keinen Rückblick) (#342) | `testRueckblickFensterEntscheidetUeberErledigt`, `testUngekoppelteErinnerungEntfaelltNieTrotzTagebuch`, `testEintragVonGesternAendertNichts`, `testEditorStufenplanOhneRueckblickErstNachArtwechsel` | belegt |
| `reminder.target` | Ziel beim Antippen und für „erledigt“; Variante `ziel-ohne` zeigt auf NoAlc; ohne `target` (Fassung 3, #342) ungekoppelt: steht in der Liste, Antippen öffnet die App ohne Sprungziel | `testZielOhneIstNoAlcUndOhneInhalt`, `testErinnerungOhneZielStehtInListeUndIstGeplant`, `testAntippenErinnerungOhneZielOeffnetOhneSprungziel` | belegt |
| `reminder.target.type` | Bereich des Ziels; `challenge` (Stufenplan, Fassung 3, #342): Mitteilungen nur an den Plantagen, heute erledigt entfällt, nach dem letzten Plantag still | `testTapTargetBreathOpensThatBreath`, `testTapTargetWorkoutOpensThatProgram`, `testErinnerungAufStufenplanIstAnJedemPlantagGeplant`, `testErledigterPlantagEntfaelltOhneNeustartFolgetageBleiben` | belegt |
| `reminder.target.itemId` | genau dieser Inhalt; bei `challenge` genau dieser Stufenplan unter „Heute“ mit Rahmen (#342) | `testTapTargetMeditationOpensThatMeditation`, `testTapTargetCardOpensThatCard`, `testAntippenStufenplanKaltstartOeffnetHeuteMitRahmen`, `testAntippenStufenplanWarmstartOeffnetHeuteMitRahmen` | belegt |
| `reminder.why` | Pflichtangabe der Lieferung, ohne Anzeige | `testReminderOhneWhyWirdAbgelehnt` | Vermerk: Pflichtangabe der Lieferung ohne Anzeige in Mitteilung oder Liste; belegt ist die Ablehnung ohne `why` |
| `reminder.withdraw` | Rücknahme (`item_withdraw`): die Erinnerung geht, ihr Inhalt bleibt, nichts mehr geplant | `testRuecknahmeNimmtDieErinnerungZurueck` | belegt |

## Gemeinsame Angaben

| Angabe | Wirkung | Test | Stand |
|---|---|---|---|
| `alle.reminder` | Erinnerung neben ihrem Inhalt in einer Lieferung | `testDiagShowsPlannedZazenRequest` | belegt |
| `alle.breathId` | Altes Erinnerungsziel Atemübung (Fassung 1) | `testAtemuebungsZielKaltstart` | belegt |
| `alle.programId` | Altes Erinnerungsziel Programm (Fassung 1) | `testProgrammZielWarmstart` | belegt |
| `exercise.package` | gemeinsam mit dem Programm geliefert (gleiche `packageId`, #252), gemeinsam zurückgenommen; kein Paketname in der App | `testKettePaketUebungUndProgrammErzeugenDelivery`, `testClaudeExerciseInfoShowsTextsOnFirstTap` | belegt |
| `program.package` | gemeinsam mit der Übung geliefert (gleiche `packageId`, #252), gemeinsam zurückgenommen; kein Paketname im Info-Blatt | `testKettePaketUebungUndProgrammErzeugenDelivery`, `testWorkoutRowHasNoBadgeAndInfoShowsWhy` | belegt |
| `tracker.package` | gemeinsam geliefert, gemeinsam zurückgenommen | `testPackageNimmtTrackerUndChallengeZusammenZurueck`, `testPaketRuecknahmeNimmtKarteUndTrackerZurueck` | belegt |
