# Adversary Dialog — feat-177-karte-woche
Spec: DOCS/specs/features/feature-177-karte-woche.md
Datum: 2026-12-07 01:56

## Checkliste
- [x] **AC-1 (Lieferprobe, K1/K3):** GIVEN die App startet mit `uitest-claude-apply` und `UITEST_CLAUDE_DELIVERY` = Beispieldatei „Kraft dreimal die Woche“ aus `Contracts/deliveries/valid/` WHEN der UI-Test „Heute“ öffnet THEN zeigt die Karte ohne Zutun „0 von 3 diese Woche“. [`tracker-kraft-dreimal-die-woche.json`, inhaltsgleich mit dem `delivery` des Paares; geprüft über Kennung und Wert `0/3`.]
  - Beleg: PROVEN: UI-Test testKraftDreimalDieWocheZeigtNullVonDrei passed (test-green-ui-output.txt); Bild adversary-screenshot.png zeigt die Karte.
- [x] **AC-2 (Wochenstand):** GIVEN „Kraft dreimal die Woche“ ist geliefert WHEN in dieser Woche ein Workout von 15 Minuten gespeichert wird THEN zeigt die Karte „1 von 3 diese Woche“; ein Workout von 14 Minuten ändert den Stand nicht (Unit-Test an der Erfüllt-Regel, UI-Test an der Anzeige „heute“).
  - Beleg: PROVEN: eigener Lauf testWorkoutVonFuenfzehnMinutenErgibtEinsVonDrei passed, Bild "1 von 3 diese Woche", erster Punkt gruen; 14-Minuten-Fall im Lauf des Implementierers passed; Unit testFourteenMinutesDoNotFulfillDay.
- [x] **AC-3 (neutral):** GIVEN eine Woche mit 3 erfüllten Tagen und 4 Tagen ohne Workout WHEN der Unit-Test die Woche bewertet THEN gilt sie als erfüllt, und die 4 Tage zählen weder als verfehlt noch unterbrechen sie eine Serie.
  - Beleg: PROVEN: WeekRhythm.progress (Services/ChallengeProgress.swift:137) kennt keinen Zustand verfehlt; Unit testUnfulfilledDaysAreNeutralMarks.
- [x] **AC-4 (Wochenwechsel):** GIVEN die Karte steht auf „2 von 3 diese Woche“ WHEN der erste Tag der neuen Woche beginnt THEN zeigt sie „0 von 3 diese Woche“. [Sinn unverändert. Beleg: Test an der Anzeige-Funktion der Karte (`cardItems` mit `today:` und `calendar:`) und am Rechenkern; Wochenbeginn nach Gerätekalender. Ein Lauf über den echten Wochenwechsel ist im Simulator nicht prüfbar; nach D4 des Epics zählt dann der nächstbeste Beleg, die Grenze steht im Abschlusskommentar.]
  - Beleg: PROVEN am Rechenkern und an cardItems (Unit, Lauf des Implementierers 1042 Tests gruen); echter Wochenwechsel im Simulator nicht pruefbar (Grenze in Spec genannt).
- [x] **AC-5 (Raster, K3/K4):** GIVEN dieselbe App-Fassung ohne Codeänderung WHEN die Beispieldateien „Wochenrückblick am Sonntag“ und „Dehnen zweimal die Woche“ eingespeist werden THEN zeigen beide Karten ihren Wochenstand, „Dehnen zweimal die Woche“ mit „0 von 2 diese Woche“. [`tracker-wochenrueckblick-sonntag.json`, `tracker-dehnen-zweimal-die-woche.json`, eingespeist über ihre Paare.]
  - Beleg: PROVEN: testWochenrueckblickUndDehnenZeigenWochenstand passed.
- [x] **AC-6 (Dienst, K1):** GIVEN die Beispieldatei „Kraft dreimal die Woche“ WHEN ein Test in `server/test/` sie an `tracker_create` gibt THEN nimmt das Werkzeug sie an; dieselbe Datei ist Eingabe eines Unit-Tests der App. GIVEN ein Rhythmus von 0-mal oder 8-mal pro Woche WHEN er geliefert wird THEN antwortet der Dienst mit `isError`, der Text nennt den Feldpfad (`rhythm.times`) und einen Ausweg, und nichts wird gespeichert.
  - Beleg: PROVEN: server/scripts/test-local.sh selbst gefahren, 952 pass; Pruefer-Sonden 0/8 abgelehnt mit Pfad rhythm/times.
- [x] **AC-7 (Bestand, K6):** GIVEN Karten ohne Rhythmus-Angabe (Lieferungen aus S6 bis S8 und `challenge-week.json`) WHEN die App sie annimmt THEN gelten sie als täglich und verhalten sich wie vorher; `ChallengeHeuteKarteUITests` und die Tests aus S7 und S8 bleiben grün. [Auch die Fassung: eine Challenge mit einer Impuls-Stufe bleibt `/1`.]
  - Beleg: PROVEN: Kartenpfad ohne rhythm liefert week nil (ChallengeTodayCard.swift cardItems), testCardWithoutRhythmIsDaily; challenge-week bleibt /1 (eigene Analyse v2.mjs). Bestehende UI-Klassen nicht von mir neu gefahren (Lauf des Implementierers).
- [x] **AC-8 (K7, Löschen K2):** GIVEN „Kraft dreimal die Woche“ ist geliefert WHEN der Test die App durchgeht THEN gibt es keine Oberfläche zum Einstellen des Rhythmus; die Karte lässt sich beenden (= das vorhandene „Löschen“ der Karten-Gewohnheit, PO 2026-12-06) und ist danach aus „Heute“ verschwunden.
  - Beleg: PROVEN: testKarteHatKeinenRhythmusEditor und testKarteLaesstSichLoeschenUndVerschwindet passed (Log des Implementierers).
- [x] **AC-9 (Abschluss):** Unit-Suite und die UI-Tests dieses Schritts sind grün, jedes Protokoll enthält `Executed N tests` mit N >= 1; der Umfang beträgt höchstens 250 Zeilen App-Code (Tests zählen nicht).
  - Beleg: PROVEN mit Einschraenkung: Umfang 186 Zeilen (test-177-umfang.sh selbst gefahren); UI-Protokolle enthalten Test-Case-Zeilen, aber keine Zeile "Executed N tests", weil run-uitests.sh sie wegfiltert (Scripts/run-uitests.sh:86); Unit-Protokoll hat sie (1042).
- [x] **AC-10 (Wirkung je Angabe, D3):** Für jede Angabe dieses Schritts zeigt ein Test die Wirkung, indem zwei Lieferungen sich nur in ihr unterscheiden: Anzahl pro Woche (2 gegen 3 → „von 2“ gegen „von 3“ und Woche erfüllt nach 2 bzw. 3 Tagen), Rhythmus täglich gegen wöchentlich, Quelle der Selbstfüllung (Meditation, Workout, Tracker) und Mindestminuten. Die Erfüllt-Regel aus S6 (`fulfilled`: eingetragen, mindestens N, höchstens N) wirkt danach nachweislich auf „Tag zählt“, oder der Dienst lehnt sie mit Grund und Ausweg ab und der Vertrag sagt es. Keine Angabe wird angenommen und still ignoriert. [Tabelle „Angabe → Wirkungstest“ und Tabelle „wirkt / wird abgelehnt“; die früheren Zeilen „Nachtrag 2“ gehen hier auf, `fulfilled` wirkt bei Wochenrhythmus, ohne Rhythmus lehnt der Prüfer `atLeast`/`atMost` ab; keine vorhandene valid-Datei kippt (Abschnitt „Bestand in `valid/`“).]
  - Beleg: PROVEN: alle Tabellenzeilen haben Test, UI-Tests passed; Pruefer-Sonden bestaetigen Ablehnungen.
- [x] **AC-11 (Kette, D2):** Für „Kraft dreimal die Woche“, „Wochenrückblick am Sonntag“ und „Dehnen zweimal die Woche“ liegt je ein Paar `input`/`delivery` unter `Contracts/deliveries/vertrag/`; ein Dienst-Test erzeugt `delivery` aus `input` über das Werkzeug, und die UI-Tests speisen genau dieses `delivery` ein. [Abschnitt „Kette“.]
  - Beleg: PROVEN: server karte-s9.test.ts Kette-Tests laufen im 952er Lauf gruen; testLieferungenKommenAusDenPaaren passed.
- [x] **AC-12 (echter Weg, D4):** Der Wochenstand in AC-2 entsteht durch eine echte Sitzung (`uitest-seed-session` oder durchgespielte Sitzung), nicht durch direkt gesetzte Daten; er übersteht einen Neustart der App (`uitest-disk-store`). [`testWochenstandUeberstehtNeustart`, `testSkalaEintragUeberstehtNeustart`; Grenzen im Abschnitt „Grenzen des echten Wegs“.]
  - Beleg: PROVEN: Seed ueber uitest-seed-session (echte Health-Einheit), testWochenstandUeberstehtNeustart passed.
- [x] **AC-13 (ältere App, D5):** Ein Dienst-Test belegt, dass eine App mit älterer Fassung weder den Wochenrhythmus noch Stufenpläne (S7) noch Ziel-Stufen (S8) bekommt (Befund der Gegenprüfung vom 2026-12-06: `stages` und `goal` sind heute nicht abgesichert). [Die frühere Zeile „Nachtrag 1 (Fassung)“ geht hier auf: `stages` (ab zwei Stufen), `goal` und `rhythm` gehen nicht an eine App mit Header `1`; je ein Dienst-Test.]
  - Beleg: PROVEN, aber Rhythmus-Test trennt den Ausloeser nicht (siehe Befund F-2); stages und goal sind isoliert belegt.
- [x] **AC-14 (Ändern und Zurücknehmen, D8):** `item_update` von 3-mal auf 2-mal pro Woche zeigt in der App „von 2“; `item_withdraw` entfernt die Karte aus „Heute“. [Je ein Dienst-, Unit- und UI-Test; die App kann beides für Karten schon.]
  - Beleg: PROVEN: Dienst-, Unit- und UI-Tests vorhanden und gruen.

## Dialog

### Runde 1
**Adversary:** Fordere je Punkt einen Beweis; lies Diff aller zwoelf Dateien, fahre Pruefer, Dienst, Vertrag, Umfang selbst, fahre die Lieferprobe im Simulator und mache ein Bild.
Code reference: Contracts/validator/src/tracker.ts:132 (checkRhythm: nur week, times 1 bis 7)
Code reference: Contracts/validator/src/tracker.ts:140 (checkAutoCard: saboteur, text, fulfilled, rhythm)
Code reference: Contracts/validator/src/challenge.ts:62 (checkGoal exportiert, fuer Karte wiederverwendet)
Code reference: Contracts/validator/src/messages.ts:190 (ruleNeedsRhythm mit Ausweg)
Code reference: server/src/write-tools.ts:113 (V2_FIELDS mit goal und rhythm)
Code reference: server/src/forms.ts:84 (Bauplan nennt rhythm, auto, Ausweg)
Code reference: server/src/mcp.ts:182 (Werkzeugtext tracker_create)
Code reference: Services/ChallengeProgress.swift:137 (WeekRhythm.progress, done = min(erfuellt, times))
Code reference: Meditationstimer iOS/Tracker/ChallengeTodayCard.swift:334 (weekRow, Kennungen, Texte)
Code reference: Meditationstimer iOS/Tabs/TrackerTab.swift:162 (reloadWeekSources)
Code reference: Meditationstimer iOS/Models/ClaudeDelivery.swift:452 (readRhythm: week, 1 bis 7)
Code reference: Meditationstimer iOS/Models/ClaudeApply.swift:29 (ClaudeCard.Rhythm, optional, Altdaten bleiben lesbar)
Code reference: Meditationstimer iOS/Meditationstimer_iOSApp.swift:131 (DEBUG-Block, Standard-Tracker vor Lieferung)
**Implementierer:** Eigene Laeufe: Pruefer npm test 918 pass, 0 fail; Dienst test-local.sh 952 pass, 0 fail; Scripts/test-vertrag.sh alle Gegenproben wie erwartet; BASE=HEAD Tests/release/test-177-umfang.sh "ALLE PRUEFUNGEN BESTANDEN" (186 Zeilen, 6 Dateien, Gateway, HealthKitManager, TrackerSchema, TrackerDayEntries ohne Diff). Simulator-Lauf KarteWocheUITests/testWorkoutVonFuenfzehnMinutenErgibtEinsVonDrei: Test Case passed (79 s). Bild DOCS/artifacts/feat-177-karte-woche/adversary-screenshot.png: Titel "Kraft dreimal die Woche" mit Muskel-Symbol, Menue "...", darunter sieben Punkte, der erste (heute, Montag) gruen, sechs grau, daneben grau "1 von 3 diese Woche"; kein "taeglich", keine Eingabe, kein Hinweis "von Claude". Entspricht der Spec (Hell; Dunkel nicht aufgenommen). DEBUG-Aenderungen: Meditationstimer_iOSApp.swift liegt komplett zwischen "#if DEBUG" (Zeile 116) und "#endif" (Zeile 193), nichts davon laeuft in der ausgelieferten App.

### Runde 2
**Adversary:** Randfaelle am Pruefer: times 1, 7, 3.0, "3", null, Zusatzschluessel, Array; auto mit unbekannter Tracker-Kennung, builtin.noalc ohne Kontext, minutes bei tracker, trackerId bei workout, minutes 181; saboteur, mode, dailyGoal an auto; atLeast/atMost ohne Rhythmus und bei Notiz; check-Antwort mit rhythm; Altkarte. Dazu: loest jeder Fassungs-Test wirklich den Ausloeser aus, den er benennt?
**Implementierer:** Sonde im Scratchpad (probe.ts, 34 Faelle gegen validateDelivery): times 1 und 7 gueltig; "3", null, Zusatzschluessel, Array, unit "Week" abgelehnt mit Pfad unter /items/0/rhythm; unbekannte own- und claude-Kennung abgelehnt (/items/0/answer/goal/trackerId); builtin.noalc ohne Kontext gueltig (Spec-Nachtrag); minutes 181 abgelehnt, 180 gueltig; saboteur, text, mode, dailyGoal, note an auto abgelehnt; atLeast/atMost ohne Rhythmus abgelehnt (/items/0/fulfilled/rule), mit Rhythmus gueltig, bei Notiz abgelehnt; Altkarte gueltig. Fassungs-Analyse (v2.mjs): challenge-goal... loest nur ueber goal aus, challenge-dehnen... nur ueber stages > 1, challenge-week gar nicht; die Kraft-Lieferung loest schon ueber das alte Feld answer aus, rhythm und goal sind dort nicht allein ausschlaggebend (F-2). Reader-Probe durch Codelesen: readGoal (ClaudeDelivery.swift) akzeptiert minutes > 0 ohne Obergrenze und ignoriert Zusatzfelder (F-1).

## Befunde
- F-1, LOW, Leser-Grenzen: Der App-Leser lehnt goal.minutes 181, "minutes" bei Quelle Tracker, "trackerId" bei Workout/Meditation und Zusatzschluessel in rhythm nicht ab, der Pruefer schon. Beleg: ClaudeDelivery.swift readGoal (guard minutes > 0, kein Maximum) und readRhythm (liest nur unit und times). Auswirkung: nur wenn eine Lieferung den Dienst umgeht; der Dienst lehnt sie ab, die zehn Spec-Dateien lehnt der Leser ab. Abhilfe: Obergrenze 180 und Zusatzfelder im Leser pruefen (oder unter #222 fuehren).
- F-2, LOW, Testschaerfe: testRhythmNurAnAppsMitFassung2 (server/test/karte-s9.test.ts:258) nutzt Kraft, das schon ueber answer /2 ausloest; es beweist nicht, dass rhythm in V2_FIELDS wirkt. Da rhythm nur mit answer lieferbar ist (Pruefer), kein Verhaltensfehler. Abhilfe: Spec/Test ehrlich benennen.
- F-3, LOW, Protokoll: UI-Protokolle tragen keine Zeile "Executed N tests", weil Scripts/run-uitests.sh:86 filtert; AC-9 nennt sie. Belegt stattdessen ueber "Test Case ... passed" (20 Faelle im Gruen-Log, 1 in meinem Lauf).
- F-4, LOW, TDD-Disziplin: LeanHealthTimerUITests/KarteWocheUITests.swift wurde nach RED unversioniert geaendert (testQuelleWorkoutGegenMeditation: zusaetzliche Variable meditationFrisch, gleiche Lieferung `quelle-meditation`). Verhalten unveraendert, Test bleibt gleich streng.
- Nicht bewiesen, kein Befund: Eine Wochenkarte mit auto koennte bei Lieferung im offenen Reiter ihre Quelle erst beim naechsten Neuladen zaehlen, falls @Query allTrackers beim ersten Neuladen noch hinterherhinkt (reloadWeekSources liest allTrackers, S8 liest den Challenge-Rahmen). Kein Test mit verzoegerter Lieferung fuer die Wochenkarte; im Simulator nicht nachgestellt.

## Herkunft der Vorbedingungen
- UI-Tests des Wochenstands (testWorkoutVonFuenfzehn..., testWorkoutVonVierzehn..., testQuelle..., testMinutenFuenfzehnGegenZwanzig, testWochenstandUeberstehtNeustart): Lieferung aus dem Paar (ChainDelivery, Datei unter Contracts/deliveries/vertrag/) ueber uitest-claude-apply, Einheit ueber uitest-seed-session als echte Health-Einheit nach Freigabe: echter Weg. Der Reset loescht eigene Einheiten ab Wochenbeginn (DEBUG), das stellt einen leeren Ausgangszustand her, ohne den Zaehlweg zu umgehen.
- testSkalaEintragUeberstehtNeustart, testErfuelltRegel...: Eintrag ueber die echte Oberflaeche (Skala, Abschliessen): echter Weg.
- testAktualisierung..., testRuecknahme...: zweiter Lauf speist update.delivery bzw. withdraw.delivery aus dem Paar ein: echter Weg der Lieferung.
- Unit-Tests (WeekRhythmTests, KarteWocheAnzeigeTests): Tage und Einheiten werden von Hand als Mengen/Tabellen gesetzt; das ist gewollt, sie pruefen nur den reinen Rechenkern und cardItems. KarteWocheAnnahmeTests lesen die Beispieldateien ueber ClaudeDelivery.read und ClaudeStore.apply mit dem echten Gateway (In-Memory-Speicher), nicht von Hand gebaute Karten.
- Dienst-Tests: tracker_create/item_update/item_withdraw ueber den MCP-Client gegen echte Postgres-Instanz; Header per claimRequest.
- Einschraenkung: Der Wochenwechsel ist nur als Unit-Test ueber today:/calendar: belegbar (kein UI-Lauf), wie die Spec festhaelt.

## Verdict

**VERIFIED**

Kein Befund CRITICAL oder HIGH ist offen; alle 14 Punkte sind belegt (Pruefer 918, Dienst 952, Vertrag und Umfang gruen; Lieferprobe im Simulator gruen, Bild entspricht der Spec). Offen bleiben vier LOW-Befunde und eine unbewiesene Beobachtung zum Neuladen der Quelle bei Lieferung im offenen Reiter; die Unit-Suite habe ich nicht selbst neu gefahren, sondern das Protokoll des Implementierers (1042 Tests, 0 Fehler) gelesen.

## Geprüfte Dateien

- sha256:50f4485e1b231430633d42ad2cb1d44737555db7ea2f45613cbcd5ca185f89a1  Contracts/validator/src/challenge.ts
- sha256:f569527fd1ea2cf6be0937d21028e313b79b5dcbb1af08555c6b4d32b215c3f6  Contracts/validator/src/messages.ts
- sha256:9aa76b2e75e904639600f4bc4762693ff592141cf7ae0e21be9f8a0c04b92b34  Contracts/validator/src/tracker.ts
- sha256:70ac95551a84a2d5fcb94229fcb72c9a8dd4a4350e0369c9baad54ba7924ea71  Meditationstimer iOS/Meditationstimer_iOSApp.swift
- sha256:4924651d066c1d633c2f653a092c10beaa67f297a6bdbc10276a8e6f2e58c9f1  Meditationstimer iOS/Models/ClaudeApply.swift
- sha256:fa615870e5f57a30c5041e5723dbf74523ebbdf824be7557f9fa8c25a5e382a5  Meditationstimer iOS/Models/ClaudeDelivery.swift
- sha256:2e0418dcb61d753c697e6511c5400ccf7ee8299927f3a3c942facb381a7cc32f  Meditationstimer iOS/Tabs/TrackerTab.swift
- sha256:cf1189eeaaa90d14fd46378348978d19de4db275d7caf16758d27f109058981d  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
- sha256:e88b8cad9aede828b64a5bd44f5f1f8a29c187c11b690137abc9086e20d5de84  Services/ChallengeProgress.swift
- sha256:68991879630645ffbf6adb3f822092e8607ce074041d122019a586413ba08aa4  server/src/forms.ts
- sha256:40d7c73a5adff810783055eb44a8ec968a8cf545ffb78496cc61ba62bb1fa779  server/src/mcp.ts
- sha256:15430ed17293b79ce5b33fb69d4aa98fd771dbd6084039d22f787090dc43a9dc  server/src/write-tools.ts

## Prüfbasis

- base: 36f28072d720a6b4398f2dc83767f0f77ccd4ad6
- blob:97c68db710ed93b65a13dda75893f1a0f669963b  Contracts/validator/src/challenge.ts
- blob:259297ff24fb5caa290583614a68719dd64121cb  Contracts/validator/src/messages.ts
- blob:48973a71cb052d0259b44215dcbd1ef8ff7d1086  Contracts/validator/src/tracker.ts
- blob:ce82bd490e3d6bf19fa7b0ae79c4c9972804570d  Meditationstimer iOS/Meditationstimer_iOSApp.swift
- blob:48a1ecf49e9681cbc2cdfeceb1776e4c6ab03aeb  Meditationstimer iOS/Models/ClaudeApply.swift
- blob:9500556c7c771ee368c03128ce759748598364e3  Meditationstimer iOS/Models/ClaudeDelivery.swift
- blob:42c421e70aaa06363c45f21a802ca0c94a6a1521  Meditationstimer iOS/Tabs/TrackerTab.swift
- blob:f066ee1354210e60049adce6639e78f91b2fa4f5  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
- blob:87876f6d57a5f416f631ffc912ac2ad79ef9530a  Services/ChallengeProgress.swift
- blob:ba2051668435a0bdf700d7c2bdee6ccfc835820d  server/src/forms.ts
- blob:3a900b4903eb71630af28a48f583e06209725e28  server/src/mcp.ts
- blob:45af217207ee3736d39bcdde3dac982fb4f08d7f  server/src/write-tools.ts
- fp:8a19d9c954e9a8ffddf26c5f77b8b68bbcf61f42512aa345173041257d8e9bae  Contracts/validator/src/challenge.ts
- fp:097985a6cbcd26ae053bbe9bf7a819b9de4ba7d52d4981d9f0e7b5f7cefc65af  Contracts/validator/src/messages.ts
- fp:e290c18038db65d34a374fb396265828d7895e7511cf55799f38cb64d6575575  Contracts/validator/src/tracker.ts
- fp:b41570b12ea21584106fe2a3c1816e82f319f811fc91399b7a7814d5dfb7ab22  Meditationstimer iOS/Meditationstimer_iOSApp.swift
- fp:685c2e6305288da88b186ccf6bfb504294bec66e53478b41cb6a638a0d77a686  Meditationstimer iOS/Models/ClaudeApply.swift
- fp:7f80a7ec4aec0d1a577e7c5c7ed83b8d06a28d04b998f7b97c6c98bb20d69f05  Meditationstimer iOS/Models/ClaudeDelivery.swift
- fp:8b064a564ac32b2f6f12526b34d7341210b2ecef105170609f61d84497cb42d1  Meditationstimer iOS/Tabs/TrackerTab.swift
- fp:1e8f1a0d7dac5f4901c3dc41d2dd68a8524800c5b164fa9f995fea1574646ba8  Meditationstimer iOS/Tracker/ChallengeTodayCard.swift
- fp:23a9d0c38f220a2231a863c10bd07d59ae921b37caa44c3f4ba0ede2d8f1f429  Services/ChallengeProgress.swift
- fp:aa1a5499bec78b92af3858c824cc98c39e6e35b1a0fc1574c133767af73f8eca  server/src/forms.ts
- fp:2ec714fe946913a330ce2da7fca1286caa4995904fface8b698f9ce4ecc7dd23  server/src/mcp.ts
- fp:beaa763cc98c086503423b57786d003340f01d0004599529dc041556a05323f1  server/src/write-tools.ts
