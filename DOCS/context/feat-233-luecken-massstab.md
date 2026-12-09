LÜCKENANALYSE #233 gegen den „Verbindlichen Maßstab“ (nur gelesen, nichts geändert)

Stand: Die roten Tests des Schnitts liegen im Arbeitsordner (server/test/kette-gewohnheiten.test.ts, KetteKarte/Stufenplan/ZielStufe/GeruestUITests, ClaudeTrackerWirkungTests, test-233-umfang.sh). Der andere Agent ändert noch Paare und App-Code. Deshalb habe ich keinen Test ausgeführt und prüfe die Tests nur auf ihren Wortlaut. Pfade sind relativ zum Arbeitsordner. Abkürzungen: LHTUI = LeanHealthTimerUITests/, LHT = LeanHealthTimerTests/.

WICHTIGSTE BEFUNDE IN KURZ
1. D2 ist im Bereich nur für S9 (KarteWocheUITests) und die neuen Kette*-Klassen erfüllt. Alle Bestandsklassen (ChallengeHeuteKarte, ChallengeBeenden, ChallengeStufen, ChallengeQuelle, KarteFrageSkala, ClaudeGewohnheit) nehmen ihre Lieferungen aus `valid/` oder bauen sie von Hand. Die `valid/`-Dateien sind NICHT inhaltsgleich mit den `delivery`-Blöcken der Paare (alle 10 per Node verglichen: ungleich in `deliveryId`, `createdAt`, `itemId`, teils `why`, Texte, `startDate`, und bei `s7` im `format`: Paar `/2`, `valid/challenge-dehnen-einfuehren.json` `/1`). Für S9 sichert `karte-s9.test.ts:189 testValidGleichtKettenDelivery` die Gleichheit, für S3 bis S8 gibt es nichts Entsprechendes. `valid/` darf laut D7 nicht geändert werden.
2. D9: `ChallengeQuelleUITests` zwingt Deutsch (Z. 124, 167) und sucht über festen Text (Z. 347, 350, 373, 376). Das trifft im Bereich 5 weitere Klassen. Die neuen Kette*-Klassen und KarteWocheUITests sind sauber.
3. Stilles Überspringen: `KarteWocheAnnahmeTests.swift:61` ist der genannte Fall, es gibt aber drei weitere Stellen (Punkt 5).
4. Spec und `test-233-umfang.sh` prüfen weder D9 noch D2 noch Überspringen maschinell (nicht gefunden). Die Spec lässt `ClaudeChallengeAnnahmeTests` und `ChallengeQuelleUITests` unbereinigt (D7/E7 „Bestand bleibt“). Das widerspricht dem neuen Maßstab ausdrücklich bei Sprache, siehe Punkt 4.

---------------------------------------------------------------
PUNKT 1: WIRKUNG JE ANGABE (D3)

Lesart: „Wirkung belegt“ heißt hier Zwei-Lieferungen-Test mit benanntem unterschiedlichem Ergebnis oder Ablehnung mit Pfad und Ausweg am Dienst-Aufruf. Der Hilfsprüfer `refused()` in `kette-gewohnheiten.test.ts:199` prüft Pfad und `/Ausweg/` und dass nichts gespeichert wurde.

ABGEDECKT (Auswahl, mit Beleg)
- Notizfeld: `note-false` gegen `note: true`, KetteKarteUITests:63, :75. `answer.type note`: :85.
- Symbol von `challenge_create`: Variante `symbol`, KetteKarteUITests:109.
- `moment day/evening`: KetteKarteUITests:130, :138, :147.
- `kind question/impulse`: KetteKarteUITests:165.
- `description` und `startDate`: KetteKarteUITests:185, :195 (verschiedene Starttage).
- Stufenzahl und Stufentag: KetteStufenplanUITests:43, :56, :63, :70.
- `goal.minutes`, gemischte Stufen, Workout gegen Meditation: KetteZielStufeUITests:95, :113, :138, :153.
- Rhythmus, `auto`/Selbstfüllung, `fulfilled` (S9): KarteWocheUITests:462 (3 gegen 2), :477 (Wochenzeile gegen täglich), :497 (Quelle Workout gegen Meditation), :517 (Quelle Tracker), :549 (15 gegen 20 Minuten), :582 und :590 (`entered`, `atLeast 4`, `atMost 2` bei gleichem Eintrag).
- `fulfilled.rule` und `fulfilled.value` als Verhalten: WeekRhythmTests (`testScaleAtLeastThreeRule`, `testScaleAtMostRule`, `testAtLeastAtMostBoundary`). `joker`, `dayStartHour`, `entered`: ClaudeTrackerWirkungTests:75, :104, :126.
- Ablehnungen am Dienst-Aufruf: kette-gewohnheiten.test.ts:204 bis 276, 21 Tests für `answer.type`, `min`, `fulfilled.value`/`atMost` täglich, `saboteur`, `answer` mit `levels` usw., `moment` an Ziel-Stufe, 0 Stufen, Stufe über 90 Tage, Gesamtdauer, Update ohne `startDate`, unbekannter Tracker, `impulses` an `tracker_create`.

LÜCKEN
S3, S6, S7, S8:
- L1-1 `text` (Frage), `name`, `title`, `description` und `impulses[].text` sind nur gegen EINE Lieferung verglichen (z. B. KetteKarteUITests:69, KetteStufenplanUITests:49/52), nie als zwei Lieferungen mit unterschiedlichem Text. Strenge Lesart: Lücke. Das ist eine Auslegungsfrage für den Tech Lead. Aufwand: je Paar 1 Variante `…-andere` (4 Paare), 1 UI-Test (generischer Helfer), 1 Dienst-Variantenzeile, kein App-Code.
- L1-2 `symbol` bei `tracker_create`: nur eine Lieferung (KetteKarteUITests:99). Die Variante `symbol` gibt es nur an S3. Aufwand: Variante `symbol` an `s6-schlaf-check`, 1 UI-Test, 1 Dienst-Namenszeile.
- L1-3 `impulses[].question` (Zusatzfrage) und `description` fehlt/vorhanden: nur Bestand von Hand (ChallengeHeuteKarteUITests:211 und :226). Kein Paar, keine Variante. Aufwand: 1 Variante `ohne-question` an S3 oder S6, 1 UI-Test.
- L1-4 S7 Variante `stufen-sechs` hat nur den Dienst-Test (kette-gewohnheiten.test.ts:115). Kein UI-Test, kein `1/6`-Wert. Aufwand: 1 UI-Test, keine neue Datei.
- L1-5 S8 `zusatz-s8-noalc`: UI-Test KetteZielStufeUITests:160 prüft nur, dass Ziel-Zeile und Auto-Label da sind. Es gibt keinen Fülltest mit NoAlc-Eintrag und keinen Test der Variante `quelle-meditation`. Gegenstück als Muster: KarteWocheUITests:517 (Zeitzweig 18 Uhr). Aufwand: 2 UI-Tests, kein App-Code.
- L1-6 S8 `zusatz-s8-bewegung-am-tag` Variante `minutes-andere`: nur Dienst (kette-gewohnheiten.test.ts:121). Die Spec begründet das mit gleicher Angabe an `s8-meditation-einueben`. Aufwand ggf. 0 bei Begründung, sonst 1 UI-Test.
- L1-7 Abendrückblick: Die Variante `kind-impulse` wird am Dienst nicht gegen `variant.delivery` verglichen. `testFassungKindImpulseIstZwei` (:294) prüft nur Format und `kind`. `variantsGiveDelivery` wird für ABENDRUECKBLICK nicht aufgerufen. Aufwand: 1 Dienst-Test (3 Zeilen).
- L1-8 `goal.trackerId` `own.<uuid>` und `claude.<id>`: bleibt „Grenze“ (E5). Der Maßstab kennt keine Grenze, nur Zwei-Lieferungen-Test oder Ablehnung. Belegt sind sie nur als Unit (ClaudeTrackerAnnahmeTests:852, ClaudeChallengeAnnahmeTests:484) und am Dienst (mcp-habit.test.ts:236 bis 252). Das ist ein Entscheid, ob „Grenze mit Beleg“ bleibt. Eine Umsetzung über zwei Lieferungen (Tracker-Paar und danach Challenge mit dessen `itemId`) wäre möglich, weil die Paare feste `itemId` tragen. Ob der Dienst das ohne Abschrift annimmt, habe ich nicht geprüft. Aufwand: Entscheid oder 1 Paar-Variante, 1 UI-Test.
- L1-9 `why`: nur Vermerk. Einen Dienst-Test, der `why` leer oder über 300 Zeichen ablehnt, habe ich nicht gefunden. Aufwand: 2 Dienst-Tests.
- L1-10 Bestand `tracker_create` am Bildschirm (ClaudeGewohnheitUITests:175 bis 220): Ja/Nein und Stufen prüfen nur Kennung und nichtleeren Text, `dailyGoal` hat kein Gegenstück ohne Ziel. Keine Zwei-Lieferungen-Tests, dazu handgeschriebenes JSON (D2). Aufwand: siehe L2-2.

S9 (Beleg: DOCS/vertrag/lieferformat.md:122 bis 158 und Contracts/validator/src/tracker.ts:12 bis 166). Lieferbare Angaben: `answer.type auto`, `answer.goal.type/minutes/trackerId`, `rhythm.unit/times`, `fulfilled.rule/value` (nur `scale`+`rhythm`), `answer.note/min/max`.
- Abgedeckt in der App: siehe oben, dazu KarteWocheAnnahmeTests:196 (Leser lehnt 10 `invalid/`-Dateien ab) und :158 bis 183 (Ändern, Zurücknehmen). Am Dienst lehnt `server/test/karte-s9.test.ts:99 bis 126` `rhythm.times` 0 und 8, `rhythm.unit day`, `rhythm` ohne `answer`, `auto` ohne `rhythm`, `auto` mit `fulfilled`, unbekannte Zielart und `atLeast` täglich ab.
- L1-11 Am Dienst-Aufruf FEHLEN (nur im Prüfer, Contracts/validator/test/karte-s9.test.ts:94 bis 193): `auto` ohne `goal`, `auto` mit `saboteur`, `goal.minutes` 0 oder 181, `goal.trackerId` fehlt oder unbekannt, `goal` gemischt, `goal` an `scale`/`note`, `auto` mit `note`/`min`/`max`/`text`, `atLeast`/`atMost` an Notiz, `fulfilled.value` 0 oder 6 bei Rhythmus, `auto` mit `atLeast`. Etwa 10 Dienst-Tests, kein App-Code, keine neuen Paare. Die Datei `karte-s9.test.ts` steht nicht unter „Nicht anfassen“.
- L1-12 S9 `goal.trackerId` `own`/`claude`: wie L1-8.
- L1-13 `rhythm.times` Randwerte (1 und 7) ohne Wirkungstest. Gering.

---------------------------------------------------------------
PUNKT 2: KETTE (D2), HANDGESCHRIEBENES JSON IM TESTCODE

UI, Lieferung ganz von Hand gebaut:
- ChallengeHeuteKarteUITests: `deliveryJSON` Z. 74 bis 87 (Challenge, 7 Impulse). Genutzt von 18 Tests: testCardShowsDayImpulseAndMoment (:166), testCompleteWithNoteShowsDoneAndNote (:190), testSheetShowsQuestionAsHeading (:211), testSheetWithoutQuestionHasNoHeading (:226), testCompleteWithEmptyNoteWorks (:235), testTapDoneChangesNote (:249), testCancelSheetWritesNothing (:277), testFutureStartShowsStartsOnWithoutButton (:294), testQuietClosingOneDayAfterLastDay (:324), testNoCardTwoDaysAfterEnd (:335), testTwoRunningChallengesStackedIndependent (:347), testQuestionDayShowsHeaderQuestionNoteField (:396), testQuestionDayCompleteWithNoteShowsDoneAndNoteWithoutSheet (:404), testQuestionDayCompleteWithEmptyNoteShowsDoneOnly (:420), testImpulseDayKeepsHeaderAndSheetFlow (:434), testQuestionOnlyOnMarkedDayInMixedChallenge (:450), testDayDetailShowsQuestionAboveAnswerOnQuestionDay (:482), testDayDetailImpulseDayUnchanged (:505). Dazu `withdrawalJSON` Z. 90 bis 94 (Aufräumen, :32).
- ClaudeGewohnheitUITests: `trackerDeliveryJSON` Z. 57 bis 62 (testGelieferteGewohnheitErscheintOhneKennzeichen :99, testGewohnheitBleibtNachRuecknahmeSichtbar :113), `bestandDeliveryJSON` Z. 132 bis 136 (:175, :182, :192, :200, :207, :216, mit eigenen `levels`-Wörterbüchern Z. 183 bis 186 und 217 bis 220), `withdrawalJSON` Z. 64 bis 68.
- Aufräum-Rücknahmen von Hand (das Muster auch in den `valid/`-Klassen): ChallengeBeendenUITests Z. 76 bis 80, ChallengeStufenUITests Z. 78 bis 82, ChallengeQuelleUITests Z. 115 bis 119, KarteFrageSkalaUITests Z. 72 bis 76 (`format /2`), KetteUITestCase.swift Z. 30 bis 35 (`withdrawal`, in der neuen Kette-Basisklasse).
- KetteGeruestUITests.swift Z. 52, 53 (Wegwerf-JSON-Strings) und Z. 80 bis 93 (Probelieferung `Probe`, `withdrawal`). Gerüsttest, aber nach dem Wortlaut handgeschrieben.

UI, Lieferung aus `valid/` statt aus einem Paar: ChallengeBeendenUITests Z. 55 (`challenge-handy-essen.json`, 5 Tests), ChallengeStufenUITests Z. 57 (4 Tests), ChallengeQuelleUITests Z. 94 (7 Tests), KarteFrageSkalaUITests Z. 54 (alle 14 Tests, `challenge-abendrueckblick.json` Z. 275 und 418).
KarteWocheUITests ist sauber (Kopfkommentar Z. 9; `testLieferungenKommenAusDenPaaren` Z. 648). Kette*UITests ziehen alles über `ChainDelivery`. Unit-Ebene: LHT/KarteWocheAnnahmeTests Z. 124 (Inline-JSON der gespeicherten Karte) und Z. 175 (`withdrawal` von Hand), `ClaudeTrackerWirkungTests` Z. 40 bis 50 ändert `valid/`-Dateien per Wörterbuch, `ClaudeChallengeAnnahmeTests` Z. ~822 (`challengeItemRaw`, `rawDelivery`).

Dienst: kette-gewohnheiten.test.ts nimmt Ketten, Varianten, Update und Withdraw aus Paaren (sauber). Die 21 Ablehnungen bauen Eingaben aus `valid/` plus Fragmenten (Z. 186 bis 195). Das sind Eingaben, keine Lieferungen, nach dem Wortlaut des Maßstabs („Lieferung in den App-Tests“) erlaubt.

LÜCKEN
- L2-1 Bestandsklassen auf Paare umstellen oder streichen. Das widerspricht E7 der Spec (Umhängen verworfen, 49 Tests). Der Tech Lead entscheidet. Aufwand für eine Umstellung: ChallengeHeuteKarte (18 Tests) ersetzt oder dupliziert über neue Paare (z. B. 2 bis 3 Paare mit Varianten für Frage-Tage/Moment/Notiz), ChallengeBeenden/Stufen/Quelle/KarteFrageSkala (30 Tests) auf `ChainDelivery` (`ChainDelivery(file)`), Rücknahmen über `pair.withdraw()` oder einen gemeinsamen Helfer (z. B. die Basisklasse KetteUITestCase). Rund 40 bis 50 geänderte Tests, 2 bis 4 neue Paare, kein App-Code.
- L2-2 Bestand `tracker_create` (ClaudeGewohnheitUITests) braucht eigene Paare (Zähler mit `dailyGoal`, Ja/Nein, Stufen, Bewusstsein, Vermeiden) plus 5 Dienst-Ketten und 6 umgestellte UI-Tests. Aufwand: 5 neue Paare, 5 Dienst-Tests, 6 UI-Tests umgebaut.
- L2-3 `KetteUITestCase.withdrawal` und `KetteGeruestUITests` Z. 52/53/80 bis 93 bereinigen oder ausdrücklich als Gerüst ausnehmen (Entscheid). Aufwand: 0 bis 2 Tests.
- L2-4 Es gibt keinen Gleichheitstest `valid/` gegen Paar für S3 bis S8 wie für S9 (karte-s9.test.ts:189). Wegen der Unterschiede oben (Z. 1) ist er nicht ohne Änderung an `valid/` möglich; der Entscheid fehlt. Aufwand: 1 Dienst-Test, falls gewünscht und `valid/`-Dateien angeglichen werden.
- L2-5 Die Prüfung dieser Regel fehlt im Skript test-233-umfang.sh (nicht gefunden): z. B. kein `"kind": "withdrawal"` oder `hhhaven.delivery` als Literal in den Klassen des Bereichs.

---------------------------------------------------------------
PUNKT 3: ECHTER WEG/NEUSTART (D4), ÄLTERE APP (D5), ÄNDERN/ZURÜCKNEHMEN (D8) JE SCHRITT

| Schritt | Neustart (D4) | Ältere App je Angabe (D5) | Ändern (D8) | Zurücknehmen (D8) |
|---|---|---|---|---|
| S3 (Impuls-Challenge, Paar `s3-handy-beim-essen-weg`) | Lücke (Kette): nur Bestand mit `valid/`: ChallengeBeendenUITests:140 `testChallengeBeendenUndNeustart` | Teil: karte-s9.test.ts:223 `testEineImpulsStufeBleibtFassung1` (`challenge-week.json`, nicht das Paar) | Lücke: Paar trägt kein `update` | Lücke: Paar trägt kein `withdraw` |
| S6 (Karte) | Karte da nach Neustart: KetteKarteUITests:206 (nur Frage). Antwort über Neustart: nur `valid/` KarteFrageSkalaUITests:229. Abendrückblick und Dankbarkeit: Lücke | Nur gebündelt: karte-s6.test.ts:96 (Schlaf-Check, mehrere Angaben zugleich). Je Angabe Lücke: `answer.type note` (nur Format `/2`, kette-gewohnheiten.test.ts:280), `kind question` (:287), `kind impulse` (:294), `answer.note`. `fulfilled` allein ist nicht lieferbar (ohne `answer` abgelehnt); als Grenze begründen | Schlaf-Check: Dienst :146, UI KetteKarteUITests:221. Abendrückblick und Dankbarkeit: Lücke (kein `update`) | Schlaf-Check: Dienst :173, UI :248. Abendrückblick und Dankbarkeit: Lücke |
| S7 (Stufenplan) | KetteStufenplanUITests:94 (nur Anzeige `2/3 1/4`; echter Abschluss eines Tages über die Kette fehlt) | Dienst :318 (Paar `s7`, Header 1 wartet). Zusatzpaare und `stufen-sechs`: Lücke (mit demselben Helfer `onlyForVersion2` je 1 Test) | Dienst :149, UI :107 | Dienst :176, UI :132 |
| S8 (Ziel-Stufe) | KetteZielStufeUITests:173 (echte Sitzung, Seed) | Dienst :321. NoAlc und Bewegung: Lücke (je 1 Test) | Dienst :152, UI :188 | Dienst :179, UI :219 |
| S9 (Wochenkarte) | KarteWocheUITests:672, :687 | Nur gebündelt: karte-s9.test.ts:214 (Kraft: `rhythm`+`auto`+`goal` zugleich). Je Angabe Lücke: `rhythm` an Skala/Notiz (Dehnen, Wochenrückblick), `fulfilled` (Variante `erfuellt-atleast-4`). Update an alte App: :253 nur Kraft | Dienst karte-s9.test.ts:237; UI KarteWocheUITests:706 | Dienst :268; UI :721; Unit KarteWocheAnnahmeTests:171 |

LÜCKEN (Zusammenfassung)
- L3-1 S3 komplett für D4/D8, falls S3 als eigener Schritt zählt: Paar um `update` und `withdraw` erweitern, 1 Neustart-Test, 2 UI-Tests (Update, Withdraw), 2 Dienst-Tests. Aufwand: 1 Paar erweitert, 5 Tests.
- L3-2 S6 „ältere App je Angabe“: 3 Dienst-Tests (Notiz, `kind question`, `kind impulse`) mit `onlyForVersion2`. Aufwand: 3 Tests, kein App-Code.
- L3-3 S6 Neustart: die Antwort aus dem Paar überlebt den Neustart nicht belegt (nur `valid/` in KarteFrageSkalaUITests:229). Aufwand: 1 UI-Test (Antwort eintragen, `restart()`), kein App-Code.
- L3-4 S6 Abendrückblick und Dankbarkeit ohne `update`/`withdraw`/Neustart. Entscheid, ob ein Paar je Schritt genügt (Schlaf-Check). Aufwand bei Ja: 0.
- L3-5 S7: zusätzliche Paare und `stufen-sechs` ohne ältere-App-Test, nur Anzeige ohne echten Abschluss. Aufwand: 2 Dienst-Tests, optional 1 UI-Test.
- L3-6 S9 je Angabe ältere App (siehe Tabelle): 2 bis 3 Dienst-Tests. Aufwand: 3 Tests, kein App-Code.
- L3-7 S8-Varianten NoAlc/Bewegung ältere App: 2 Dienst-Tests.

---------------------------------------------------------------
PUNKT 4: SPRACHE (D9)

`-AppleLanguages` oder `-AppleLocale` im Bereich:
- ChallengeQuelleUITests.swift:124 (`launch`, Deutsch), :167 (Start-Blatt-Start, Deutsch). Der Kopfkommentar Z. 12 sagt „CI laeuft englisch … nie ueber Fliesstext“, die Datei tut beides trotzdem.
- ChallengeStufenUITests.swift:87, ChallengeBeendenUITests.swift:85, ChallengeHeuteKarteUITests.swift:99, KarteFrageSkalaUITests.swift:81, ClaudeGewohnheitUITests.swift:74, jeweils `(de)`/`de_DE`.
- Nicht im Bereich der genannten Klassen, aber Gewohnheiten-nah: HabitStripUITests.swift:24, DayDetailHabitsUITests.swift:26 (beide Deutsch).
- Sauber: KarteWocheUITests, KetteUITestCase, Kette*UITests, KetteGeruestUITests (kein `-AppleLanguages`, kein Festtext; nur Kennungen, Werte und gelieferte Daten).

Suche über festen Text:
- ChallengeQuelleUITests: Z. 347, 373 `app.buttons["Challenge beenden"]`; Z. 350 `NSPredicate(format: "label == 'Challenge beenden'")`; Z. 376 `app.questionButton("Beenden")` (nicht in `Kette*`). Z. 244 prüft nur die Zahl 10 in einem Label, das ist sprachfrei.
- ChallengeBeendenUITests: Z. 129, 254 `buttons["Challenge beenden"]`; Z. 258 Prädikat `label == 'Challenge beenden'`; Z. 132, 183 `staticTexts["„\(title)“ beenden?"]`; Z. 164 `staticTexts["Tracker"]`; `questionButton("Beenden")` Z. 145, 180, 201, 226.
- ChallengeStufenUITests: Z. 185 `buttons["Challenge beenden"]`, Z. 187 Prädikat; Z. 197 `questionButton("Beenden")`.
- ChallengeHeuteKarteUITests: Z. 169 `"Heute"`, Z. 171/438 `"Tag 1 von 7"`, Z. 173 `contains("Tagsüber")`, Z. 176/373 `"Abschließen"`, Z. 179/313/336 `"Tracker"`, Z. 197/409 `contains("Erledigt")`, Z. 296 `"7 Tage"`, Z. 302 `"Startet am …"`, Z. 326 (Abschlusstext), Z. 496/515 `"„Notiz“"`/`"Notiz"`, Z. 497 `"✓"`.
- KarteFrageSkalaUITests: Z. 185/318 `"täglich"`, Z. 210/221/242/324 `"✓ 4 von 5"`, Z. 321 `"Abschließen"`, Z. 340/445 `"Schlaf-Check"`, Z. 354/370/373/426 `buttons["Löschen"]`, Z. 358/411 `"Tracker löschen?"`, Z. 376 `'Add Tracker'`/`'Tracker hinzufügen'`, Z. 385 `"Doomscrolling"`, Z. 386 `'Check-in'`, Z. 398/437 `questionButton("Löschen")`, Z. 425 `"Challenge beenden"`, Z. 443 `"Zusammenfassung"`.
- ClaudeGewohnheitUITests: Z. 105 `label CONTAINS 'von Claude' OR … 'from Claude'` (beide Sprachen, aber Text).
Die Zeilen mit Wörtern wie `"Waden"` (ChallengeStufenUITests:152) oder `dayQuestion` sind Vergleiche gegen gelieferte Daten und kein Befund.

LÜCKE
- L4-1 Bereinigung der 5 Klassen (ChallengeQuelle, ChallengeBeenden, ChallengeStufen, ChallengeHeuteKarte, KarteFrageSkala) und ClaudeGewohnheitUITests: `-AppleLanguages` entfernen und die Suche über Kennungen führen. Für „Beenden“, „Löschen“ und `questionButton` braucht es Kennungen in der App (z. B. Menüeintrag und Bestätigungsknopf). Die Kennung `challengeMenu_…` gibt es schon (ChallengeQuelleUITests:340), die Einträge und der rote Knopf haben nach meiner Lektüre keine. Das wäre App-Code (geschätzt 3 bis 8 Zeilen, nicht geprüft, wo genau). Die Spec zählt höchstens 250 Zeilen, es ist also Platz. Aufwand: rund 50 Tests angefasst (ChallengeHeuteKarte 19, KarteFrageSkala 14, ChallengeQuelle 7, ChallengeBeenden 5, ChallengeStufen 4, ClaudeGewohnheit 2) und 3 bis 8 Zeilen App-Code. Alternative laut Maßstab „bereinigt“ lässt keine Ausnahme zu; wer sie will, braucht den Entscheid des Tech Lead.
- L4-2 `test-233-umfang.sh` um eine Prüfung ergänzen: kein `-AppleLanguages` und kein `buttons["…"]`/`staticTexts["…"]` mit Klartext in den Klassen des Bereichs (nicht gefunden, bisher keine solche Prüfung). Aufwand: 1 Skriptblock.

---------------------------------------------------------------
PUNKT 5: STILLES ÜBERSPRINGEN

Bereich (Befund):
- LHT/KarteWocheAnnahmeTests.swift:61, `readCard(_:dir:)`: `guard case .tracker(let t) = … else { throw XCTSkip("\(file): kein Tracker") }`. Grund: das erste Element war kein Tracker. Aufrufer: Z. 97, 106, 114 (`kraft`, `rueckblick`, `dehnen`). Heute überspringt es nichts, weil alle drei `valid/`-Dateien Tracker sind; ändert sich die Datei, ist der Test „übersprungen“ statt rot. Fix: `XCTFail`/`XCTUnwrap`. Aufwand: 1 Zeile.
- LHT/ClaudeChallengeAnnahmeTests.swift:832, `firstImpulse(_:)`: `else { throw XCTSkip("keine challenge") }`. Gleicher Mangel bei den `kind`-Tests (Z. 822 bis 840). Aufwand: 1 Zeile.
- server/test/mcp-write.test.ts:281 bis 291 (Gleichlauf `valid/`/`invalid/` gegen Dienst): zwei stille `continue` („nicht über ein Werkzeug ausdrückbar“ Z. 281, „Fehler außerhalb des Eintrags“ Z. 283) und `skip` Z. 284/289 (Übung, `knownExercises`). Der Titel (Z. 332) nennt nur die Zahl der übersprungenen Dateien. Im Bereich sind das `valid/challenge-stages-plan.json`, `valid/tracker-goal-bounds.json` und `invalid/challenge-stages-91.json` (Berechnung per Node, `items.length !== 1`/Art/Pfad). Die Dateien sind in anderen Tests belegt (karte-s7.test.ts:71 für 91 Tage), aber nicht durch diesen Gleichlauf. Aufwand: Liste der übersprungenen Dateien im Test festschreiben und prüfen (1 Test), oder Gleichlauf nachziehen.
- Weitere XCTSkip im Gewohnheiten-Umfeld, nicht in den Kernklassen: LHTUI/LeanHealthTimerUITests.swift:2366, 2419, 2464 („No trackers … found“; Tracker bearbeiten), DayDetailHabitsUITests.swift:145 (am 1. des Monats), LHT/TrackerSchemaMigrationTests.swift:137 (Generatorlauf, absichtlich).
- Außerhalb des Bereichs (nur zur Orientierung): LeanHealthTimerUITests.swift enthält 25 `throw XCTSkip` (Z. 143, 248, 571, 616, 801, 852, 1001, 1168, 1201, 1303, 1431, 1464, 1550, 1625, 1649, 1689, 1894, 2030, 2134, 2142, 2159, …), BackgroundMeditationUITests.swift:398.
- Prüfer (Contracts/validator/test) und kette*/karte-s*.test.ts: kein `skip`, `todo`, `t.skip`, kein stilles `continue` gefunden.
- Kette*UITests, KetteGeruestUITests, KarteWocheUITests, ClaudeGewohnheitUITests, ClaudeTrackerWirkungTests: kein `XCTSkip`. `KetteUITestCase.swift:42` hat ein `guard … else { return }` im Aufräumen (kein Test).

LÜCKE: L5-1 die vier Stellen oben bereinigen oder mit Namen im Abschlusskommentar nennen; L5-2 `test-233-umfang.sh` prüft Überspringen nicht (nicht gefunden). Aufwand: 3 Codezeilen, 1 Test (mcp-write-Liste), 1 Skriptblock.

---------------------------------------------------------------
PUNKT 6: NEBENBEFUNDE (D13)

Gefunden:
- DOCS/artifacts/feat-229-wirkungsnachweis/adversary-dialog.md:76 bis 81 und :100: F001 bis F006, alle Stufe LOW. F001 `UITEST_SEED_DAYS_AGO` am Montag nur 1 Tag belegt; F002 `AtemSectionsUITests` 10/10 schon vor Änderung, Ursache offen; F003 Parsing `compactMap` gegen `map` (Meditationstimer_iOSApp.swift:164); F004 Dienst `answerTypeChange` meldet nicht-String-`type` als „ohne Antwort“ (write-tools.ts:221), App-Test prüft den Ausweg nicht; F005 Beleg-Logs ohne `Executed N`; F006 kein Test für den Abschrift-Fall.
- Verweis: DOCS/context/feat-233-wirkung-gewohnheiten.md:108 und Spec-Abschnitt „Nicht-Ziele“ (feature-233-…md:464): „bleiben für den Abschluss von #229“; F004 „berührt den Bereich nicht“. Das ist fraglich: der App-Test von F004 ist `LHT/ClaudeTrackerAnnahmeTests.swift:795` (Antwortart-Wechsel einer Karte, also S6-Karte), und der Dienst-Teil liegt in `antwortart-wechsel.test.ts`. Ich würde F004 dem Bereich zuordnen oder die Begründung nachschärfen.
- DOCS/context/feat-229-wirkungsnachweis.md Abschnitt „Nebenbefunde (AC-7, D13)“ (a bis d: migrate-Sperre/PR #218, ttl-Test, test_AC16_163, Antwortart-Wechsel): Die Spec nennt sie „Schnitt 0, erledigt“.
- Für #233 selbst: noch keine Datei `DOCS/artifacts/feat-233-wirkung-gewohnheiten/adversary-dialog.md` (nicht gefunden; das Verzeichnis enthält nur red/green-Protokolle). Ob ein Verbleib je F-Nummer (behoben, Issue-Nummer, verworfen mit Grund) irgendwo schon steht, habe ich nicht gefunden. Aufwand: 6 Zeilen im Abschlusskommentar, ggf. 1 bis 2 neue Issues (F002, F003), F004 prüfen.

---------------------------------------------------------------
GROBE GESAMTSCHÄTZUNG DER LÜCKEN

| Lücke | Neue/geänderte Tests | Neue Paare | App-Code |
|---|---|---|---|
| L1-1 Anzeige-Texte als Zwei-Lieferungen (Auslegung) | 4 Varianten, ca. 5 UI, 4 Dienst | 0 | nein |
| L1-2, L1-3, L1-4, L1-5, L1-7, L1-9 | ca. 9 (UI und Dienst) | 0 (2 Varianten) | nein |
| L1-8/L1-12 `trackerId` own/claude | Entscheid, sonst 1 bis 2 | 0 bis 1 | nein |
| L1-11 S9 Ablehnungen am Dienst | ca. 10 Dienst | 0 | nein |
| L2-1/L2-2 Bestandsklassen auf Paare | ca. 40 bis 50 geändert, 5 neue Dienst | 7 bis 9 | nein |
| L2-3/L2-4/L2-5 | 1 bis 3 | 0 | nein |
| L3-1 bis L3-7 | ca. 15 | 0 | nein |
| L4-1/L4-2 Sprache | ca. 50 geändert, 1 Skriptblock | 0 | ja, ca. 3 bis 8 Zeilen (nicht geprüft) |
| L5-1/L5-2 Überspringen | 3 Zeilen, 1 Test, 1 Skriptblock | 0 | nein |
| Punkt 6 | Kommentar, ggf. 1 bis 2 Issues | 0 | nein |

Die Spec rechnet bisher mit ca. 10 App-Zeilen, 41 UI-, 48 Dienst- und 3 Unit-Tests und 10 Paaren. Nach dem Maßstab kommen grob 15 bis 20 neue Tests, 50 bis 60 geänderte Tests (davon der große Block L2-1 und L4-1, die gemeinsam aus den Bestandsklassen kommen) und 7 bis 9 neue Paare hinzu. Der Hauptblock ist die Frage, ob die Bestandsklassen (E7 der Spec) doch umgestellt werden. Alles andere ist klein.

Nicht gefunden / nicht geprüft: ob der Dienst ein `goal.trackerId` `claude.<id>` ohne Abschrift annimmt; wo genau die Kennungen für „Challenge beenden“ und die Bestätigungsknöpfe in der App fehlen; ob `KarteWocheUITests` ohne gesetzte Sprache alle Kennungen sprachfrei findet (Kennungen belegt, kein Lauf).
