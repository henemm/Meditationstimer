# Adversary Dialog — feat-163-atem-halten
Spec: DOCS/specs/features/feature-163-atem-halten.md
Datum: 2026-12-02 19:00

## Checkliste
- [x] Input: ein Preset mit mindestens einem Halte-Abschnitt (im Editor angelegt oder gespeichert); Tipp des Nutzers auf den Ring.
- [x] Output: Haltenanzeige mit hochlaufender Zeit; nach dem Tipp weiter zum nächsten Abschnitt oder Übungsende; „Gehalten: m:ss“ sichtbar; Tagebucheintrag mit `holdSeconds`.
- [x] Side effects: `SessionDiaryEntry.holdSeconds` (optional) neu; Live-Activity-Endzeit nach dem Tipp angepasst. Kein neuer Speicher-Schlüssel, keine Berechtigung, kein Audio. Claude-Abschrift (`TranscriptBuilder`) unverändert; Claude sieht Halte-Abschnitte und Haltezeiten erst mit G19/G20.
- [x] **AC-1 (Alt-JSON):** Given JSON eines Presets und Abschnitts ohne `untilTap`, When es dekodiert wird, Then ist `untilTap == nil` und alle Felder sind unverändert.
- [x] **AC-2 (Rundreise):** Given ein Preset mit normalen Abschnitten und einem Halte-Abschnitt, When es kodiert und dekodiert wird, Then ist das Ergebnis gleich.
- [x] **AC-3 (Dauer):** Given ein Preset mit Halte-Abschnitt, Then zählt der Halte-Abschnitt 0 zu `totalSeconds`; Presets ohne Halte-Abschnitt liefern unveränderte Werte.
- [x] **AC-4 (Brücke):** Given ein Halte-Abschnitt, When `FlowSpec(preset)` gebildet wird, Then enthält der `FlowSection` genau einen Schritt `holdOut` mit `seconds` 0, `untilTap: true`, `rounds` 1. Die Golden-Tests aus #161 und #162 bleiben byte-gleich grün (`untilTap == nil` wird nicht kodiert).
- [x] **AC-5 (Cursor):** Given ein Preset mit Halte-Abschnitt in der Mitte oder am Ende, Then liefert der Cursor den Tipp-Schritt genau einmal an der richtigen Stelle und danach den nächsten Abschnitt oder „fertig“.
- [x] **AC-6 (Tipp-Schritt endet nie von selbst):** Given ein laufender Halte-Schritt, When beliebig viel Zeit vergeht oder die App in den Hintergrund und zurück wechselt, Then endet das Halten nicht, bis der Nutzer tippt; die angezeigte Zeit stimmt über das `phaseStart`-Datum.
- [x] **AC-7 (Fehltipp-Sperre):** Given ein Tipp in der ersten Sekunde nach Beginn des Haltens, Then wird er ignoriert; ein Tipp danach beendet das Halten.
- [x] **AC-8 (Anzeige):** Given der Halte-Schritt läuft, Then zeigt `atem.session.sectionLabel` „Abschnitt n von m · Luft anhalten“, die Ringmitte „m:ss“ hochlaufend plus „Tippen zum Beenden“; nach dem Tipp steht „Gehalten: m:ss“ (`atem.session.heldLabel`) bis zum Übungsende.
- [x] **AC-9 (Letzter Schritt):** Given das Halten ist der letzte Schritt, When der Nutzer tippt, Then schließt die Übung sofort wie heute; es gibt keine zusätzliche Ergebnisanzeige.
- [x] **AC-10 (Tagebuch):** Given eine Sitzung mit Halten, Then enthält der Tagebucheintrag `holdSeconds` mit der gehaltenen Zeit je Halten in Reihenfolge; ohne Halten ist `holdSeconds == nil`. Altbestand ohne Feld dekodiert unverändert.
- [x] **AC-11 (Abschrift unverändert):** Given Tagebucheinträge mit und ohne `holdSeconds`, Then ist die Ausgabe von `TranscriptBuilder` für beide gleich zum bisherigen Format (kein `holdSeconds` in der Abschrift, Schema bleibt gültig).
- [x] **AC-12 (Editor):** Given der Editor, When „＋ Halten bis Tippen“ (`atem.editor.addHold`) getippt wird, Then entsteht ein Halte-Abschnitt mit Zeile „Halten bis Tippen“, im Detail nur „Abschnitt entfernen“; „Gesamtdauer“ zeigt „≈ m:ss min + Halten“; höchstens 5 Abschnitte inklusive Halte-Abschnitte, bei 5 entfallen beide Hinzufügen-Zeilen; „＋ Abschnitt hinzufügen“ kopiert den letzten normalen Abschnitt.
- [x] **AC-13 (Live Activity):** Given nach dem Tipp, Then wird die Endzeit mit `liveActivityEndDate(…, held:)` um die gehaltene Zeit neu gerechnet; bestehende Aufrufe mit Standardwert 0 liefern denselben Zeitpunkt wie heute.
- [x] **AC-14 (Regression):** Alle bestehenden Unit-Tests und `test_breathingExercise_backgroundForeground_sessionStillRunning` bleiben grün.
- [x] **AC-15 (Umfang):** Produktiv-Diff höchstens 250 Zeilen App-Code; keine neue Audiodatei.
- [x] **AC-16 (Letzter Abschnitt bleibt, Nachtrag Adversary-Runde 1):** Given der Editor zeigt die Abschnittsliste, When nur noch ein Abschnitt übrig ist (auch ein einzelner Halte-Abschnitt), Then hat dessen Detail keinen Knopf „Abschnitt entfernen“; die Liste wird nie leer. Beispiel: neuer Atem, „＋ Halten bis Tippen“, Abschnitt 1 entfernen ⇒ Abschnitt „Halten bis Tippen“ bleibt, ohne „Abschnitt entfernen“; nach „Sichern“ und erneutem Öffnen steht genau dieser eine Halte-Abschnitt da.
- [x] **AC-17 (Vorgaben-Karte bei Halte-Anfang, Nachtrag Adversary-Runde 1):** Given ein gespeichertes Preset, dessen erster Abschnitt ein Halte-Abschnitt ist, gefolgt von einem normalen Abschnitt 4-4-4-4 mit 5 Runden, Then zeigt die Vorgaben-Karte „4-4-4-4 · 5x · ≈ 1:20 min + Halten“ (Muster und Runden des ersten normalen Abschnitts, Dauer in derselben Formulierung wie „Gesamtdauer“ im Editor), nie „0-0-0-0“ oder „≈ 0 sec“. Ein Preset ohne normalen Abschnitt zeigt „Halten bis Tippen · 1x · ≈ 0:00 min + Halten“. Presets ohne Halte-Abschnitt zeigen unverändert dieselbe Zeile wie heute. Keine neuen Texte.

## Dialog

### Runde 1
**Adversary:**
Belege je Punkt (Code und Testlauf, Stand dieser Runde; eigener Unit-Lauf per qa_gate: "Tests PASSED: 772 tests, 0 failures (1 skipped)", 19:02 MEZ nach letzter Änderung an AtemView; UI: test-green-ui-output.txt, AtemSectionsUITests 13/13 im Iteration-1-Versuch, "TEST SUCCEEDED"):
- Input/Output: Tipp-Fläche `atem.session.holdTap` nur bei `isHold` (AtemView.swift:712), `endHold()` hängt die Haltezeit an `holds` und ruft `advance()`. PROVEN (UI test_AC8_163_sitzungHaltenZeigtZeitUndGehaltenNachTipp passed 150.7 s).
- Side effects: `holdSeconds: [Int]?` optional, kein neuer Speicher-Schlüssel, keine neue Audiodatei (git diff gegen b04d40a: keine .caf/.wav/.mp3/.m4a). PROVEN.
- AC-1: testAC1_163_AltJsonOhneUntilTapIstNil passed. AC-2: testAC2_163_RundreiseMitHalteAbschnitt passed. AC-3: testAC3_163_GesamtdauerOhneHalteAbschnitt, ..._MusterTextHalteAbschnitt, ..._NurHalteAbschnittHatDauerNull passed; AtemView.swift:157 `totalSeconds` = 0 bei untilTap.
- AC-4: testAC4_163_HalteAbschnittWirdTippSchritt, ..._BestandsVorgabenOhneTippSchritt, ..._UntilTapNurBeiTippSchrittKodiert passed; FlowSpec.swift:53 Brücke, `untilTap: Bool? = nil` wird nicht kodiert, Golden-Tests unverändert grün.
- AC-5: testAC5_163_CursorHalteAbschnittInDerMitte/AmEnde passed (FlowCursor.next unverändert, Tipp-Schritt ist ein normaler Schritt mit steps.count 1, rounds 1).
- AC-6: einziger Beender ist `stepIsFinished` (AtemView.swift:177) mit `step.untilTap != true && ...`; Zeit über `phaseStart` (holdElapsedSeconds); testAC6_163_TippSchrittEndetNieVonSelbst und ..._HalteZeitAusPhaseStart passed. Kein scenePhase-Code, Hintergrund beendet das Halten nicht.
- AC-7: `holdTapAccepted` `>= 1.0` (AtemView.swift:171-173), `endHold` (:760) setzt `phaseStart = Date()` über `advance()` vor dem nächsten Tipp; testAC7_163_FehltippSperreEineSekunde passed.
- AC-8: sectionLabel "Abschnitt n von m · Luft anhalten", holdTimer, "Tippen zum Beenden", heldLabel; xcstrings DE/EN geprüft (alle 6 neuen Schlüssel `manual`/`translated`, DE-Wortlaut wie Spec); UI AC8 passed.
- AC-9: UI test_AC9_163_haltenAlsLetzterSchrittSchliesstSofort passed 106 s; `advance()` setzt bei `cursor.next == nil` nur `finished = true`, keine Ergebnisansicht.
- AC-10: `holdSeconds.isEmpty ? nil : map max(0)` (SessionDiary.swift:55), `endSession` übergibt `holds` (AtemView.swift:838); Tests zu holdSeconds in Tagebuch-Suite passed, Altbestand dekodiert (optionales Feld).
- AC-11: TranscriptBuilderTests.testAC11_163_HoldSecondsNichtInDerAbschrift passed.
- AC-12: UI test_AC12_163_addHoldLegtHalteAbschnittAn (76 s), ..._addSectionKopiertLetztenNormalenAbschnitt (97 s), ..._hoechstensFuenfAbschnitteMitHalten (80 s) passed; AtemView.swift:1028 kopiert `last(where: untilTap != true)`; testAC12_163_EinzelnerHalteAbschnittBleibtSections passed.
- AC-13: testAC13_163_LiveActivityEndeMitGehaltenerZeit passed; `held: holds.reduce(0,+)` an AtemView.swift:512 und :896, Standardwert 0 an :162.
- AC-14: Unit-Suite 772 Tests, 0 Fehler (eigener Lauf); Regression-UI test-regression-ac14-output.txt aus Runde 1 (AtemView seither nur im Editor/Karte geändert, Sitzungspfad unverändert).
- AC-15: git diff --shortstat gegen b04d40a: 3 Swift-Dateien +166/-51 plus Stringkatalog +6 = 223 Zeilen, unter 250 (Änderungsmenge, nicht Nettozeilen).
- AC-16: AtemView.swift:1092 `if sections.count > 1` umschließt den Knopf "Abschnitt entfernen"; bei genau einem Abschnitt (auch Halten) fehlt er, Liste bleibt nie leer. Zusätzlich `withSections([])` (AtemView.swift:104 `guard let first`) liefert das Preset unverändert. UI test_AC16_163_letzterAbschnittOhneEntfernen passed (91 s, zählt alle `.remove`/"Abschnitt entfernen"-Treffer = 0, danach Sichern und erneutes Öffnen: genau ein Halte-Abschnitt); Unit testAC16_163_LeereListeLaesstPresetUnveraendertGueltig passed.
- AC-17: AtemView.swift:139 `cardSummary` = summaryRhythm.pattern · rounds x · durationLabel; Halte-Anfang liefert Muster und Runden des ersten normalen Abschnitts, nur-Halten "Halten bis Tippen · 1x", ohne Halten identisch zur alten Zeile (testAC17_163_KarteOhneHaltenUnveraendert: exakt gleicher String wie vorher). Unit testAC17_163_KarteBeiHalteAnfangZeigtNormalesMuster/KarteNurHalteAbschnitt passed; UI test_AC17_163_karteBeiHalteAnfangZeigtNormalesMuster passed (110 s, "4-4-4-4 · 5x · ≈ 1:20 min"). Hinweis: Tests prüfen den Teil "+ Halten" nicht wörtlich (nur "1:20", Präfix "≈ "); der Code liefert ihn über `durationLabel` (AtemView.swift:122-127) mit DE "≈ %@ min + Halten".

Befunde dieser Runde (alle keine Spec-Verletzung):
F1 (LOW): Info-Blatt (AtemView.swift:419) nutzt für Dauer weiter `preset.totalDurationString`, nicht `durationLabel`. Bei Halte-Preset steht dort "N Repetitions · ≈ 1:20 min" ohne "+ Halten", bei nur Halten "1 Repetitions · ≈ 0 sec". Muster und Runden sind korrekt (summaryRhythm), nur die Dauerformulierung weicht von Karte und Editor ab. AC-17 nennt nur die Karte.
F2 (LOW): TranscriptBuilder.swift:130-133 liest `p.inhale/p.exhale/p.repetitions`. Bei Halte-Anfang sind die flachen Felder 0, die Abschrift meldet daher 1-0-1-0 mit 1 Runde (Klemmung). Sections waren schon seit #162 nicht in der Abschrift; Spec legt "Abschrift unverändert, Claude sieht Halten erst mit G19/G20" fest. Bekannt, nicht zu werten.
F3 (LOW, kosmetisch, aus Code abgeleitet, nicht im Simulator gesehen): `phaseDuration` = 0 beim Halten (AtemView.swift:~795 `Double(step.seconds)`), der Innenring teilt durch `max(0.001, ...)` und ist beim Halten daher voll; bei reinem Halte-Preset ist `sessionTotal` 0 und der Außenring ebenfalls voll. Spec definiert keine Ringdarstellung für diesen Fall.
F4 (LOW): Zwei von Henning bestätigte Altbefunde bleiben: 3-s-Regel (`sessionStart.distance(to: endDate) > 3`) und fehlender sectionLabel bei genau einem Abschnitt; Abbruch mitten im Halten speichert die laufende Haltezeit nicht. Bewusst nicht behoben, nicht als BROKEN gewertet.
**Implementierer:**

### Runde 2
**Adversary:**
Gegenposition (Versuch, die Umsetzung zu brechen) mit Gegenprobe je Nachbar von AC-16/AC-17:
- Editor-Gesamtdauer bei Halten: `totalString` = `draft.withSections(sections).durationLabel` (AtemView.swift:923). Bei [normal 4-4-4-4 x5, Halten] "≈ 1:20 min + Halten", bei [Halten] "≈ 0:00 min + Halten", ohne Halten alt. Kein Absturz bei `withSections` mit leerer Liste (guard). PROVEN.
- Halten als einziger Abschnitt: `withSections` behält `sections = [hold]` (AtemView.swift:111, Test testAC12_163_EinzelnerHalteAbschnittBleibtSections); Editor zeigt `sectionList` (AtemView.swift:959), nicht den Flach-Zweig mit Rädern; Sitzung: `FlowSpec` ein Abschnitt, ein Schritt, Tipp beendet und schließt (AC-9-Pfad). Gegenprobe Reihenfolge: nach Löschen von Abschnitt 1 aus [normal, Halten] bleibt [Halten] und der Entfernen-Knopf fehlt (Zeile 1092). Kein leerer Zustand erreichbar: Der einzige Löscher ist `sections.remove(at:)` hinter `count > 1`.
- Rückweg: [normal, Halten] -> Halten entfernen -> ein normaler Abschnitt -> `sections.count < 2 && first.untilTap != true` greift, Flach-Editor mit Rädern wieder da, `withSections` setzt `sections = nil`. Kein Zustand, der einen Halte-Abschnitt in flachen Feldern versteckt.
- Alt-Daten ohne `sections`: `resolved` fällt auf flache Felder zurück (AtemView.swift:96-99), `cardSummary` ohne Halte-Abschnitt = `(rhythmString, repetitions)` plus `"≈ \(totalDurationString)"`, byte-gleich zur alten Zeile (Unit-Test exakt gleich). `sections = []` wird ebenfalls auf die flachen Felder zurückgeführt.
- Karte nur Halte-Abschnitte (mehrere Halten, kein normaler): `summaryRhythm` liefert "Halten bis Tippen", 1; `durationLabel` "≈ 0:00 min + Halten". Entspricht AC-17 Satz 2.
- Mehrere Halten und Reihenfolge: `first(where: untilTap != true)` nimmt immer den ersten normalen Abschnitt, auch wenn Halten davor mehrfach steht; Rundenzahl und Muster dieses Abschnitts, `totalSeconds` summiert nur normale. Gegenprobe Dauer: totalSeconds für [Halten, 4-4-4-4 x5] = 80 -> "1:20".
- Zeitrennen: `endHold` hängt `holds` vor `advance()` an; `onPhaseChanged` liest `holds` im Task danach; Doppeltipp fällt in die Sperre, weil `advance()` `phaseStart` synchron neu setzt. Timer-Drosselung beim Halten (nur Sekundenwechsel) beeinflusst das Beenden nicht, weil Halten nie von selbst endet.
- Spielpfad mit Halten zuerst: `startFirstStep` setzt `phaseDuration = 0` und `phaseStart`; Sound `...-outhold` (kein neuer Klang); `sessionTotal` nur normale Abschnitte, Außenring zieht Haltezeit ab (AtemView.swift:~685).
- Regressionsnachbarn: `liveActivityEndDate`-Aufrufer haben Standardwert; `SessionDiary.record`-Aufrufer ohne `holdSeconds` kompilieren und liefern nil; TranscriptBuilderTests grün; keine anderen Verbraucher von `Preset.inhale/exhale` außer TranscriptBuilder und ClaudeApply (grep).
Ergebnis Runde 2: kein reproduzierbarer Defekt; AC-16 und AC-17 sind im Code und in UI- und Unit-Tests belegt. Offen bleibt nur LOW (F1 bis F4), keiner verletzt eine AC.
**Implementierer:**


## Herkunft der Vorbedingungen

Vorbedingung: Ein einzelner Halte-Abschnitt (AC-16) entsteht nur durch Nutzeraktion im Editor (Halten hinzufügen, anderen Abschnitt entfernen); Herkunft: Editor, nicht gespeicherter Altbestand. Vorbedingung der Karte (AC-17): ein gespeichertes Preset mit Halte-Abschnitt am Anfang; Herkunft: Editor-Sicherung.
Code reference: Meditationstimer iOS/Models/FlowSpec.swift:53 (Brücke Halte-Abschnitt -> ein Schritt holdOut, untilTap true)
Code reference: Meditationstimer iOS/Models/SessionDiary.swift:55 (holdSeconds leer -> nil, negative auf 0 geklemmt)
Code reference: Meditationstimer iOS/Tabs/AtemView.swift:139 (AC-17 cardSummary mit summaryRhythm und durationLabel)
Code reference: Meditationstimer iOS/Tabs/AtemView.swift:177 (stepIsFinished, Tipp-Schritt endet nie von selbst)
Code reference: Meditationstimer iOS/Tabs/AtemView.swift:1092 (AC-16 Entfernen-Knopf nur bei sections.count > 1)

## Verdict

**VERIFIED**

AC-1 bis AC-17 sind belegt (Unit 772 Tests / 0 Fehler im eigenen Lauf, AtemSectionsUITests 13/13, AC-14-Regression grün, Diff 223 Zeilen). Die beiden Defekte aus Runde 1 (AC-16, AC-17) sind behoben und durch UI- und Unit-Tests abgedeckt. Es bleiben vier LOW-Beobachtungen (Info-Blatt-Dauerformulierung, Abschrift bei Halte-Anfang, Ringdarstellung beim Halten, bewusst belassene Altbefunde), keine verletzt eine AC.

## Geprüfte Dateien

- sha256:c9baae9e742d18610224b672d141ece1458071ab3e5020aaca5c2e1adf99bc8d  Meditationstimer iOS/Models/FlowSpec.swift
- sha256:0786cf52f36fa138b282b3b4fc6b100121d9685a74ae3d495b25019be3071b39  Meditationstimer iOS/Models/SessionDiary.swift
- sha256:4885e0a61a6874ebced71f45f99adf029d7240d7e7539cce2b8a254f9e6c2dc6  Meditationstimer iOS/Tabs/AtemView.swift

## Prüfbasis

- base: b04d40a465338d9bc61ed2b8f27459d198b02c7c
- blob:de86a662942c84fd6f8fead77702a096a286c383  Meditationstimer iOS/Models/FlowSpec.swift
- blob:8bf4bb302920eccb827c049a0ddfd0128442a244  Meditationstimer iOS/Models/SessionDiary.swift
- blob:7c7025c6ca9bad70e5e173114123dc8ed2555399  Meditationstimer iOS/Tabs/AtemView.swift
- fp:01c58bdedc134a9f2520e92a556a8cf3924ba27c0d6dbe2cd9ee4d444e472449  Meditationstimer iOS/Models/FlowSpec.swift
- fp:fa124c600b53269cdb129f4255dfebfe1c06ba41dda7a28a51874fc310c77fbe  Meditationstimer iOS/Models/SessionDiary.swift
- fp:fd3865ff3c03c5558f5fea383cc4ef3597081c06daa1389d663cb9254b34a34c  Meditationstimer iOS/Tabs/AtemView.swift
