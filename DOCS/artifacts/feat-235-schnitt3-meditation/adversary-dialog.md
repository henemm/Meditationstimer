# Adversary Dialog — feat-235-schnitt3-meditation
Spec: DOCS/specs/features/feature-229-3-wirkungsnachweis-meditation.md
Datum: 2026-12-07 19:48

## Checkliste
- [x] **AC-S3-1 (Kette geschlossen, AC-3, D2):** Given jedes der 14 Paare (s2, s4, s5, s11, 10 `zusatz-…`) mit `input` und `delivery`, When der Dienst `breath_create` mit `input` aufruft, Then die gespeicherte Lieferung ist nach `normalized` gleich `delivery`, und When die App genau diese `delivery` einspeist, Then sie wird angenommen und erscheint in der Liste „Meditationen“. Beleg: Dienst `kette-meditation.test.ts/testKetteJedesPaarInputErzeugtDelivery` (je Paar ein Unterlauf mit Dateinamen); UI `KetteMeditationAnzeigeUITests/testJedePaarLieferungWirdAngenommen` (über `ChainDelivery.allFiles`, gefiltert auf `area: meditation`).
- [x] **AC-S3-2 (Wirkung je Angabe, AC-1, AC-2, D3):** Given Basis und Variante eines Paares, When beide abgespielt oder ausgerollt werden, Then das Ergebnis unterscheidet sich wie in der Tabelle „Wirkung je Angabe“. Beleg: die dort genannten Tests, Dienst: `testVariantenErgebenAndereLieferung` (je Variante gespeicherte Lieferung gleich `variants[i].delivery`).
- [x] **AC-S3-3 (Klang, D3, D4):** Given eine gespielte Meditation mit Glocken, When die Sitzung läuft, Then das Klangprotokoll im Prüfelement `atem.session.liveStep` nennt je gespielte Glocke `takt` mit `soft` oder `normal` in der Reihenfolge des Ablaufs; Given `endGong` und Art des Endes, Then `AtemView.endGongPlays(manual:endGong:)` liefert: `endGong` true → true, fehlt (nil) → true, false → false, `manual: true` → false bei jedem `endGong`; die Glocken-Entscheidung liefert `soft: true` → `takt:soft` (Lautstärke 0,35), `soft` false/fehlt → `takt:normal` (1,0). Beleg: UI `KetteMeditationKlangUITests/testGlockenProtokollNachAblauf` (Stille 2 bis 5 s je Abschnitt, `bell.atStart`, `soft`), `testLeiseGlockeImKlangprotokoll`; Unit `testSchlussgongEntscheidungMitAbschnitten`, `testSchlussgongEntscheidungFlach`, `testManuellBeendenOhneSchlussgong`, `testKlangEntscheidungSoft`. Kein Ton wird gemessen (UI-Läufe sind stumm); belegt ist die Entscheidung am Aufruf.
- [x] **AC-S3-4 (Echter Weg mit Neustart, AC-4, D4):** Given eine über die Kette gelieferte kurze Meditation (Stille 1 bis 5 s), When sie in der App gestartet und bis zum Ende gespielt wird (Ende belegt durch Rückkehr zur Liste: Info-Knopf der Zeile `atem.row.<name>.info` wieder erreichbar, Sitzungsansicht `atem.session.liveStep` verschwunden), und die App danach mit `uitest-disk-store` neu gestartet wird, Then Lieferung, Name, Symbol und Folge sind unverändert vorhanden und lassen sich ein zweites Mal starten. Beleg: UI `KetteMeditationNeustartUITests/testGespielteMeditationUeberstehtNeustart` (genau ein langer Test).
- [x] **AC-S3-5 (Ältere App, AC-5, D5):** Given eine Angabe mit Fassung `/2` (`sections`, `display`, `endGong`, `bell.soft`, `text`, Stille, flaches `display: circle`, flaches `endGong`), When eine ältere App mit Header `X-Delivery-Formats: 1` abholt, Then sie bekommt für diese Lieferung 204 (nichts), Angaben ohne /2-Feld bekommen sie mit Fassung /1. Beleg: Dienst `kette-meditation.test.ts/testAeltereAppJeAngabe_<angabe>` je /2-Angabe **einzeln** (eigener Test je `text`, `bell.soft`, flaches `display`, flaches `endGong`, `sections`, `type`/Stille, `bell`); Gegenprobe flache Atemübung ohne /2-Feld = Fassung /1 und wird abgeholt (`testFlacheUebungOhneNeueAngabeIstFassung1`).
- [x] **AC-S3-6 (Ändern und Zurücknehmen, AC-6, D8):** Given eine gelieferte Meditation (s2, s4, s5, s11), When `item_update` mit `basedOnRevision: 1` Revision 2 liefert, Then der Dienst speichert Revision 2 gleich `update.delivery`, die App zeigt die geänderte Angabe, und When `item_withdraw` folgt, Then die Meditation verschwindet aus der Liste, und nichts davon bleibt geplant (Erinnerung nicht Teil). Beleg: Dienst `testUpdateRevision2JeSchritt`, `testWithdrawJeSchritt`; UI `KetteMeditationAendernUITests/testAendernZeigtGeaenderteAngabe`, `testZuruecknehmenEntferntMeditation`.
- [x] **AC-S3-7 (Zeit-Texte der Live Activity, AC-9, D3):** Given ein Zustand der Live Activity (Atem-Schritt zählend, Halten bis Tippen, pausiert, Stille, `totalOpen`; die Workout-Zweige `reps`/`hold` des gemeinsamen Widgets laufen über dieselbe Funktion und werden nur als unverändert belegt, `testWorkoutZweigeUnveraendert`; keine Workout-Datei aus #234 wird angefasst) und ein Zeitpunkt, When die reine Funktion in `MeditationActivityAttributes.swift` aufgerufen wird, Then sie liefert je Zeile (groß/klein), was steht: Countdown bis Datum, hochzählend ab Datum oder fester Text (`m:ss` bei Pause), und das Widget bildet seine Zeilen über dieselbe Funktion. Beleg: Unit `MeditationZeitTextTests/testGrossKleinJeZustand`, `testHaltenZaehltHoch`, `testPausiertFesterText`, `testTotalOpenKeineKleineZeile`, `testZeitFormatDeutschUndEnglisch` (DE und EN, `%02d:%02d` einmal statt doppelt).
- [x] **AC-S3-8 (Übergabe an ActivityKit, AC-10, D4):** Given `LiveStepFields` für einen Atem-Schritt, When `LiveActivityController.contentState(…)` (`nonisolated static`) den Zustand baut, Then `endDate`, `phase`, `ownerId`, `isPaused`, `phaseEndDate` und die sechs Schrittfelder stehen wie erwartet; `start` und `update` bauen nur noch darüber. Beleg: Unit `LiveActivityContentStateTests/testContentStateZaehlenderAtemSchritt`, `testContentStateHaltenBisTippen`, `testContentStatePausiert`, `testStartUndUpdateNutzenDieselbeFunktion` (gleicher Zustand für gleiche Eingabe).
- [x] **AC-S3-9 (Toter Rest, AC-11, D7):** Given `AtemView.liveActivityEndDate` ohne Aufrufer im App-Code, When der Rest entfernt wird, Then die Funktion und ihre Testzeilen in `BreathSectionsTests` (Z. 222, 224, 347 bis 349) entfallen, und Suche in App-Code und Tests findet sie nicht mehr. Beleg: `BreathSectionsTests` übrige Tests grün (Anpassung, Testart Unit); Skript `Tests/release/test-229-3-umfang.sh` (Fund `liveActivityEndDate` = 0).
- [x] **AC-S3-10 (Satz auf dem Sperrbildschirm, AC-12, nur Vermerk):** Given eine Meditation mit `text`, Then der Satz steht nicht auf dem Sperrbildschirm (bewusst), und „Stille bis Tippen“ ist abgewiesen. Beleg-Testnamen im Abschlusskommentar: Unit `LiveStepFieldsBreathTests/testKoerperreiseZeigtTitelNichtDenSatz`; Dienst `meditation-stille.test.ts/testStilleBisTippenWirdAmDienstAbgelehnt` und Datei `Contracts/deliveries/invalid/breath-untiltap-in-silence.json` (Schnitt 0, S0-9). Kein neuer Test, keine Änderung.
- [x] **AC-S3-11 (Sprache, D9):** Given `MeditationSatzUITests` und `MeditationSperrbildschirmUITests`, Then sie erzwingen keine Sprache (`-AppleLanguages`/`-AppleLocale` entfallen), suchen keinen festen deutschen Text für „Start“, „Beenden“, „Löschen“, „Abschnitt n von m“ (Kennungen oder `accessibilityValue`), und laufen deutsch und englisch grün. Beleg: UI beide Klassen, einmal mit englischer Sprache des Simulators; Skript `test-229-3-umfang.sh` prüft Abwesenheit von `AppleLanguages` und festen Texten in diesen zwei Dateien und den neuen `KetteMeditation…`-Klassen.
- [x] **AC-S3-12 (Bestand, Umfang, D7, D11, D13):** Given der Schnitt ist fertig, Then App-Code höchstens 250 Zeilen (Schätzung 95 bis 125) in höchstens 5 Dateien, keine Funktion über 50 Zeilen, keine neue Berechtigung, kein AppStorage-Schlüssel, keine Audio-Datei, keine Abhängigkeit, kein neuer sichtbarer Text; die „Tabu“-Dateien ohne Diff gegen `origin/main`; Unit-Suite, UI-Klassen der Meditation, Dienst-Suite, Prüfer-Suite, `Scripts/test-vertrag.sh` grün mit `Executed N tests`, N ≥ 1. Beleg: Skript `Tests/release/test-229-3-umfang.sh` (Muster `test-229-0-umfang.sh`) und die genannten Läufe.
- [x] **AC-S3-13 (Kein stilles Überspringen):** Given eine Angabe, deren Wirkung sich in diesem Schnitt nicht auf dem gewünschten Weg belegen lässt, Then die Grenze steht im Abschlusskommentar mit dem nächstbesten Beleg (D4). Bekannte Grenze: Schlussgong nur über Entscheidungsfunktion, Aufrufstelle `AtemView.swift:1067` nicht im UI-Test lesbar (Ansicht schließt sich, Prüfelement verschwindet).
- [x] **AC-S3-14 (Vertrag, D10):** Given neue Beispiele, Then `lieferformat.md` nennt im Abschnitt Meditation (S2, S4, S5, S11) im selben Änderungssatz die 14 Paare unter `Contracts/deliveries/vertrag/` und das Paar-Format (`input`, `delivery`, `variants`, `update`, `withdraw`), wie es der Abschnitt S9 bereits tut; `Scripts/test-vertrag.sh` grün.

## Dialog

### Runde 1
**Adversary:** Angriffe und Beweisforderungen je Punkt.
- Klang: Gibt es Glockenaufrufe, die am Protokoll vorbeilaufen? Suche `gong.play` in AtemView: nur Zeile 640 (`playBell`), 658/1048 (Atem-Phasenklang, keine Glocke), 1086 (`gong-ende`). Beide `takt`-Stellen (Startglocke und Schrittglocke) laufen über `playBell`. Schlussgong: Aufrufstelle muss `endGongPlays` nutzen, nicht die alte Inline-Bedingung.
- `contentState`: bleibt irgendwo ein direkter `ContentState(`-Aufruf in `start`/`update`? Suche in App und Widget.
- Widget: alte `big`/`small`/`StepElapsedText`/`countdown`-Logik gegen `bigLine`/`smallLine`/`stepElapsedLine`/`remainingText` verglichen (reps, hold, pausiert, negative Restzeit, `totalOpen`, nil-`phaseEndDate`).
- DEBUG: Ist `bellProbe`/Klangprotokoll aus dem Release-Pfad heraus? Ist das Prüfelement im `#if DEBUG`-Block?
- Umfang: Zeilen, Dateien, Tabu, neuer Text, Funktionslänge.
- Beweisqualität: Prüfen die Tests Verhalten (Klangprotokoll gegen Paar-Datei, Neustart mit Restzeit) oder nur Existenz? Sind die Protokolle jünger als die Quellen?
- Spec-Lücken gesucht: Barrierefreiheit der neuen Kennungen im Release-Pfad; Zeilenangabe der Spec zur Aufrufstelle; Abschlusskommentar (AC-S3-13).

**Implementierer:** Belege (vom Adversary selbst gelesen und nachgeprüft).
Code reference: Meditationstimer iOS/Tabs/AtemView.swift:639 (`playBell(soft:)` ruft `gong.play(named: "takt", soft:)` und hängt im DEBUG `AtemView.bellSound` an `bellProbe`); Aufrufstellen Zeile 652 (`startFirstStep`) und 1047 (Schritt-Glocke über das Closure `playBell` von Zeile 689/792); Prüfelement Zeile 721 `liveProbe + "|bells=" + ...` im `#if DEBUG`-Block (715 bis 722), `bellProbe` selbst nur in DEBUG (577, 641 bis 643). Schlussgong: Zeile 1085 `if AtemView.endGongPlays(manual: manual, endGong: preset.endGong)`; Funktion Zeile 194 `!manual && endGong != false` (true/nil → true, false → false, manual → false). Lautstärke: `GongPlayer.volume(soft:)` Zeile 334/345 (0,35 / 1,0), im Unit `testKlangEntscheidungSoft` geprüft; UI `KetteMeditationKlangUITests/testGlockenProtokollNachAblauf` vergleicht das Protokoll mit den aus der Paar-Datei berechneten Glocken in Reihenfolge, `testLeiseGlockeImKlangprotokoll` `takt:soft`/`takt:normal` je Variante.
Code reference: Meditationstimer iOS/LiveActivityController.swift:219 (`nonisolated static func contentState`), Aufrufer Zeile 82 (`start`) und 163 (`update`); `ContentState(` kommt im App-Code nur noch Zeile 221 vor. Unit `LiveActivityContentStateTests/testContentStateZaehlenderAtemSchritt`, `testContentStateHaltenBisTippen`, `testContentStatePausiert`, `testStartUndUpdateNutzenDieselbeFunktion` grün (green-unit.txt).
Code reference: Meditationstimer iOS/MeditationActivityAttributes.swift:56 (`bigLine`), :64 (`smallLine`), :70 (`stepElapsedLine`), :47 (`remainingText`, `max(...,0)`), :43 (`timeString` `%02d:%02d`). Vergleich mit der alten Widget-Logik: reps `"N×"` gleich; hold zählt hoch (pausiert oder ohne Start: `%d:%02d` aus `stepElapsed`) gleich; sonst Countdown bis `phaseEndDate ?? endDate`, pausiert fester Text der Restzeit, nie negativ, gleich; klein: reps → Zeit seit Schrittbeginn, `totalOpen == true` → keine Zeile, sonst Countdown bis `endDate`, gleich. Unit `MeditationZeitTextTests` (6 Tests, darunter `testWorkoutZweigeUnveraendert`, `testZeitFormatDeutschUndEnglisch`) grün. Die Datei ist laut `project.pbxproj:142/150` in App und Widget.
Code reference: MeditationstimerWidget/MeditationstimerWidgetLiveActivity.swift:18 (`TimeLineText`), :355 (`StepElapsedText` über `stepElapsedLine`), :388 und :396 (`big`/`small` über `bigLine`/`smallLine`); die verschachtelte zweite `timeString`-Kopie in `LockScreenView` ist entfallen, die Datei-Funktion Zeile 13 nutzt `remainingText`; die übrigen Aufrufer (136, 141, 169, 270, 421, 427, 512) behalten dasselbe Ergebnis. Widget-Ziel baute im Lauf mit (green-unit.txt: „Explicit dependency on target MeditationstimerWidgetExtension“).
Umfang: `Tests/release/test-229-3-umfang.sh` ALLE PRÜFUNGEN BESTANDEN (158 Zeilen, 4 Dateien, Tabu unverändert, keine Plist/xcstrings/Audio/Abhängigkeit, `liveActivityEndDate` 0 Funde). Keine Funktion über 50 Zeilen im Diff (größte neue: `contentState` 7 Zeilen, `bigLine` 7).
Protokolle (Zeit): alle `green-*` sind jünger als die letzte Änderung der App-Dateien (17:41).

Befunde Runde 1:
- F001, LOW, anti_pattern: `accessibilityLabel(preset.emoji)` und `accessibilityIdentifier` laufen auch im Release-Pfad (nicht `#if DEBUG`); das Label des Emoji ersetzt die VoiceOver-Standardlesung. Kein sichtbarer Text, die Spec nennt die Kennungen, aber nicht das Label. Evidence: Meditationstimer iOS/Tabs/AtemView.swift:383. Remediation: Label weglassen (Kennung genügt, Test liest Wert über `label`/`value`) oder bewusst in der Spec vermerken.
- F002, LOW, spec_violation (Dokumentation): AC-S3-13 nennt `AtemView.swift:1067` als Aufrufstelle des Schlussgongs, tatsächlich Zeile 1085; ein Abschlusskommentar mit der Grenze existiert noch nicht. Evidence: DOCS/specs/features/feature-229-3-wirkungsnachweis-meditation.md:146. Remediation: Zeile im Abschlusskommentar auf 1085 nennen.
- F003, LOW, edge_case: Die Entscheidung `endGongPlays` ist nur als reine Funktion bewiesen, nicht am Aufruf (Grenze von der Spec in AC-S3-13 ausdrücklich zugelassen, Aufruf per Lesen belegt). Evidence: Meditationstimer iOS/Tabs/AtemView.swift:1085. Remediation: keine, Grenze im Abschlusskommentar nennen.
- F004, LOW, anti_pattern: `Meditationstimer iOS/CLAUDE.md` nennt „AtemView um Z. 1020“ für `endGong`, tatsächlich um 1085 (veraltet). Evidence: Meditationstimer iOS/CLAUDE.md:9. Remediation: Zeilenangabe streichen.
Keine Findings ab MEDIUM.

### Runde 2
**Adversary:** Nachprüfung der offenen Punkte mit eigenem Beleg.
- Eigener Lauf `bash Tests/release/test-229-3-umfang.sh`: ALLE PRÜFUNGEN BESTANDEN.
- Eigener Lauf `cd server && npm run test:local`: Exit 0, `tests 1044, pass 1043, fail 0, skipped 1` (das eine Überspringen ist ein bestehender, im Test begründeter Fall „Ablehnung: nur bekannte neue Felder“, kein Test dieses Schnitts); `kette-meditation.test.ts` enthält die geforderten Tests je Angabe (`testAeltereAppJeAngabe_text/_bellSoft/_displayFlach/_endGongFlach/_sections/_stille/_bell`, `testFlacheUebungOhneNeueAngabeIstFassung1`, `testKetteJedesPaarInputErzeugtDelivery`, `testVariantenErgebenAndereLieferung`, `testUpdateRevision2JeSchritt`, `testWithdrawJeSchritt`).
- Eigener Lauf `bash Scripts/test-vertrag.sh`: Checks: 8 passed.
- Unit und UI konnte ich nicht selbst fahren: ein fremder xcodebuild (`ReminderLieferungUITests`) hielt `/tmp/heavy-build.lock`, `/tmp/loose-ends-testlauf.lock` und `/tmp/meditationstimer-uitest.lock`. Ich habe nichts beendet und keine Sperre genommen. Ersatz: die vorhandenen Protokolle. `green-unit.txt` zeigt die neuen Klassen einzeln `passed` (KetteMeditationUnitTests 14, LiveActivityContentStateTests 13 inkl. 4 neue, MeditationZeitTextTests 6) und `Executed N tests` mit N ≥ 1, 0 failures; UI-Protokolle zeigen `Test Case ... passed` je Methode (Ablauf 10, Anzeige 5, Klang 5, Neustart 1, Ändern 3, Satz 5 DE + 5 EN, Sperrbildschirm 5 DE + 5 EN), 0 failed.
- Mutationsgedanke je Beleg: Klangprotokoll würde bei vertauschter Glocke (soft/normal) in `testLeiseGlockeImKlangprotokoll` und bei ausgelassener Glocke in `testGlockenProtokollNachAblauf` rot; Neustart-Test prüft Symbol, Folge `section=1/n`, `ended=0` und Restzeit im Bereich des Sollwerts nach Neustart; Zeit-Texte bei negativer Restzeit: `remainingText` `max(...,0)`.
- Bestätigt: Release-Pfad enthält kein Klangprotokoll (nur das `playBell`-Closure, ohne Protokoll). Tabu-Dateien ohne Diff gegen `origin/main` (Skript).

**Implementierer:** Offene Punkte F001 bis F004 sind LOW und ändern das Ergebnis nicht; sie sind kein Verstoß gegen die Spec-Zeilen AC-S3-1 bis -14 außer als Hinweis auf den noch zu schreibenden Abschlusskommentar (AC-S3-13, D4).
Code reference: Meditationstimer iOS/Tabs/AtemView.swift:1085 (Aufrufstelle des Schlussgongs, im Abschlusskommentar so nennen).
Code reference: Meditationstimer iOS/LiveActivityController.swift:221
Code reference: Meditationstimer iOS/MeditationActivityAttributes.swift:56
Code reference: MeditationstimerWidget/MeditationstimerWidgetLiveActivity.swift:388

## Herkunft der Vorbedingungen

kein Sprachprofil konfiguriert (`precondition_origins.default_lang`)

Die Vorbedingungen der Tests stammen nicht aus Produktionsschreibstellen, sondern aus festen Eingaben: Die 14 Paar-Dateien unter `Contracts/deliveries/vertrag/` (`input`, `delivery`, `variants`, `update`, `withdraw`) werden vom Dienst-Test aus `input` erzeugt und von den UI-Tests mit `uitest-claude-apply` (`UITEST_CLAUDE_DELIVERY`) in die App eingespeist. Der Neustart-Test nutzt `uitest-disk-store` mit `uitest-reset-store` beim ersten Start und ohne Reset beim zweiten. Die Zustände der Live Activity (`ContentState`) bauen die Unit-Tests selbst aus festen Feldwerten. Kein Verdachtsfall mit höchstens einer Produktions-Schreibstelle.

## Verdict
**VERIFIED**

Alle 14 Kriterien sind durch Codestelle und Test belegt: Glocken laufen an allen `takt`-Aufrufstellen über `playBell`, der Schlussgong an Zeile 1085 über `endGongPlays`, `start` und `update` bauen nur über `contentState`, und die Widget-Zeitlogik ist gleich der alten (reps, hold, Pause, `totalOpen`, nie negative Restzeit). Eigene Läufe (Umfangsskript, Dienst-Suite 1043 grün bei 1 bestehendem Überspringen, Vertragsprüfung) sind grün; Unit- und UI-Läufe stützen sich auf Protokolle, weil ein fremder Lauf die Sperren hielt. Es bleiben vier Befunde der Stufe LOW (Release-Label am Emoji, Zeilenangabe 1067 statt 1085, Aufruf nur per Lesen belegt, veraltete Zeilenangabe in CLAUDE.md); der Abschlusskommentar mit der Grenze aus AC-S3-13 steht noch aus.

## Geprüfte Dateien

- sha256:887adc97570465a8b3d260098844bfd61b6c1528336895595ff1a18152959684  Meditationstimer iOS/LiveActivityController.swift
- sha256:27c34d0db0608fc22d58f1f7fa329fba088452e0281f75791ca85ce8f7768185  Meditationstimer iOS/MeditationActivityAttributes.swift
- sha256:e2adbd0d76a7828006d1e19ce740dd0deeba138668765022dc6a332a0d14a199  Meditationstimer iOS/Tabs/AtemView.swift
- sha256:60939860eaf6774b1205ca9b14ee6396be84ab0875358ec55a6a84d0a0068649  MeditationstimerWidget/MeditationstimerWidgetLiveActivity.swift

## Prüfbasis

- base: 6b8106cdfb203fb5789ce069dae9eaebe5eadc32
- blob:9437e24fb3eb47a7d9e11196e72fe92d420dcddc  Meditationstimer iOS/LiveActivityController.swift
- blob:f3f406fe0acddcc5b1d45d75147745596e6c1b3e  Meditationstimer iOS/MeditationActivityAttributes.swift
- blob:9beec23e3c86565e4b856e4742dd0d9e32fd1ab0  Meditationstimer iOS/Tabs/AtemView.swift
- blob:a140f2fcdd3b029f83edbde92bcc70ff896958b5  MeditationstimerWidget/MeditationstimerWidgetLiveActivity.swift
- fp:0a915f899a9c3e2fe7c1597a0f43bbcaddec12eee7d791cd2a697082899292ab  Meditationstimer iOS/LiveActivityController.swift
- fp:29c08e0bcde6f330aad52df02dcfa50537544e5bd995fdef29b6a7a39fe2c93b  Meditationstimer iOS/MeditationActivityAttributes.swift
- fp:b49e7ebd16a507c0d0de1562079c4d72fffdc6ee330dcbf10e4629125c93ded1  Meditationstimer iOS/Tabs/AtemView.swift
- fp:8622b3d2f052bb4bd6e38d36fab0da12cb1376ff571689501f0e483d26794166  MeditationstimerWidget/MeditationstimerWidgetLiveActivity.swift

## Geprüfte Dateien

- sha256:887adc97570465a8b3d260098844bfd61b6c1528336895595ff1a18152959684  Meditationstimer iOS/LiveActivityController.swift
- sha256:27c34d0db0608fc22d58f1f7fa329fba088452e0281f75791ca85ce8f7768185  Meditationstimer iOS/MeditationActivityAttributes.swift
- sha256:e2adbd0d76a7828006d1e19ce740dd0deeba138668765022dc6a332a0d14a199  Meditationstimer iOS/Tabs/AtemView.swift
- sha256:60939860eaf6774b1205ca9b14ee6396be84ab0875358ec55a6a84d0a0068649  MeditationstimerWidget/MeditationstimerWidgetLiveActivity.swift

## Prüfbasis

- base: 6b8106cdfb203fb5789ce069dae9eaebe5eadc32
- blob:9437e24fb3eb47a7d9e11196e72fe92d420dcddc  Meditationstimer iOS/LiveActivityController.swift
- blob:f3f406fe0acddcc5b1d45d75147745596e6c1b3e  Meditationstimer iOS/MeditationActivityAttributes.swift
- blob:9beec23e3c86565e4b856e4742dd0d9e32fd1ab0  Meditationstimer iOS/Tabs/AtemView.swift
- blob:a140f2fcdd3b029f83edbde92bcc70ff896958b5  MeditationstimerWidget/MeditationstimerWidgetLiveActivity.swift
- fp:0a915f899a9c3e2fe7c1597a0f43bbcaddec12eee7d791cd2a697082899292ab  Meditationstimer iOS/LiveActivityController.swift
- fp:29c08e0bcde6f330aad52df02dcfa50537544e5bd995fdef29b6a7a39fe2c93b  Meditationstimer iOS/MeditationActivityAttributes.swift
- fp:b49e7ebd16a507c0d0de1562079c4d72fffdc6ee330dcbf10e4629125c93ded1  Meditationstimer iOS/Tabs/AtemView.swift
- fp:8622b3d2f052bb4bd6e38d36fab0da12cb1376ff571689501f0e483d26794166  MeditationstimerWidget/MeditationstimerWidgetLiveActivity.swift

## Geprüfte Dateien

- sha256:887adc97570465a8b3d260098844bfd61b6c1528336895595ff1a18152959684  Meditationstimer iOS/LiveActivityController.swift
- sha256:27c34d0db0608fc22d58f1f7fa329fba088452e0281f75791ca85ce8f7768185  Meditationstimer iOS/MeditationActivityAttributes.swift
- sha256:e2adbd0d76a7828006d1e19ce740dd0deeba138668765022dc6a332a0d14a199  Meditationstimer iOS/Tabs/AtemView.swift
- sha256:60939860eaf6774b1205ca9b14ee6396be84ab0875358ec55a6a84d0a0068649  MeditationstimerWidget/MeditationstimerWidgetLiveActivity.swift

## Prüfbasis

- base: 6b8106cdfb203fb5789ce069dae9eaebe5eadc32
- blob:9437e24fb3eb47a7d9e11196e72fe92d420dcddc  Meditationstimer iOS/LiveActivityController.swift
- blob:f3f406fe0acddcc5b1d45d75147745596e6c1b3e  Meditationstimer iOS/MeditationActivityAttributes.swift
- blob:9beec23e3c86565e4b856e4742dd0d9e32fd1ab0  Meditationstimer iOS/Tabs/AtemView.swift
- blob:a140f2fcdd3b029f83edbde92bcc70ff896958b5  MeditationstimerWidget/MeditationstimerWidgetLiveActivity.swift
- fp:0a915f899a9c3e2fe7c1597a0f43bbcaddec12eee7d791cd2a697082899292ab  Meditationstimer iOS/LiveActivityController.swift
- fp:29c08e0bcde6f330aad52df02dcfa50537544e5bd995fdef29b6a7a39fe2c93b  Meditationstimer iOS/MeditationActivityAttributes.swift
- fp:b49e7ebd16a507c0d0de1562079c4d72fffdc6ee330dcbf10e4629125c93ded1  Meditationstimer iOS/Tabs/AtemView.swift
- fp:8622b3d2f052bb4bd6e38d36fab0da12cb1376ff571689501f0e483d26794166  MeditationstimerWidget/MeditationstimerWidgetLiveActivity.swift
